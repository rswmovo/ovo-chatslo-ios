#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

/* 消息翻译：结果按消息 id 缓存在内存里，界面按缓存决定显示原文还是译文。
   系统翻译只开放给系统自带的文本视图，取不回纯字符串，这里直接走在线引擎。 */

static NSMutableDictionary<NSString *, NSString *> *LGTrCache(void) {
  static NSMutableDictionary *cache = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ cache = [NSMutableDictionary dictionary]; });
  return cache;
}

static NSMutableSet<NSString *> *LGTrBusy(void) {
  static NSMutableSet *set = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ set = [NSMutableSet set]; });
  return set;
}

BOOL LGTranslateIsTranslating(NSString *mid) {
  return mid.length && [LGTrBusy() containsObject:mid];
}

void LGTranslateSetTranslating(NSString *mid, BOOL busy) {
  if (!mid.length) { return; }
  if (busy) { [LGTrBusy() addObject:mid]; } else { [LGTrBusy() removeObject:mid]; }
}

static NSMutableSet<NSString *> *LGTrShowOrg(void) {
  static NSMutableSet *set = nil;
  static dispatch_once_t once;
  dispatch_once(&once, ^{ set = [NSMutableSet set]; });
  return set;
}

NSString *LGTranslateCached(NSString *mid) {
  if (!mid.length) { return nil; }
  return LGTrCache()[mid];
}

void LGTranslateStore(NSString *mid, NSString *text) {
  if (!mid.length || !text.length) { return; }
  LGTrCache()[mid] = text;
  [LGTrShowOrg() removeObject:mid];
}

BOOL LGTranslateShowingOrg(NSString *mid) {
  return mid.length && [LGTrShowOrg() containsObject:mid];
}

void LGTranslateSetShowOrg(NSString *mid, BOOL org) {
  if (!mid.length) { return; }
  if (org) { [LGTrShowOrg() addObject:mid]; } else { [LGTrShowOrg() removeObject:mid]; }
}

/* 英文 / 日文才给翻译入口，中文消息不显示 */
BOOL LGTextIsForeign(NSString *text) {
  if (!text.length || text.length < 2) { return NO; }
  NSUInteger han = 0, kana = 0, latin = 0, total = 0;
  for (NSUInteger i = 0; i < text.length; i++) {
    unichar c = [text characterAtIndex:i];
    if (![[NSCharacterSet alphanumericCharacterSet] characterIsMember:c]) { continue; }
    total++;
    if (c >= 0x3040 && c <= 0x30FF) { kana++; }
    else if (c >= 0x4E00 && c <= 0x9FFF) { han++; }
    else if ((c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) { latin++; }
  }
  if (total == 0) { return NO; }
  if (kana > 0) { return YES; }
  if (han > 0 && latin == 0) { return NO; }
  return latin * 10 >= total * 6;
}

static void LGTranslateFetch(NSString *urlString, void (^done)(NSString *text)) {
  NSURL *url = [NSURL URLWithString:urlString];
  if (!url) { done(nil); return; }
  NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
  req.timeoutInterval = 12;
  [req setValue:@"Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) OVO" forHTTPHeaderField:@"User-Agent"];
  NSURLSessionDataTask *task = [[NSURLSession sharedSession] dataTaskWithRequest:req
    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
      if (error || !data.length) { done(nil); return; }
      done([[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]);
    }];
  [task resume];
}

void LGTranslateRun(NSString *text, void (^completion)(NSString *translated)) {
  if (!text.length) { completion(nil); return; }
  NSString *src = text.length > 4000 ? [text substringToIndex:4000] : text;
  NSCharacterSet *allowed = NSCharacterSet.URLQueryAllowedCharacterSet;
  NSString *q = [src stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
  NSString *google = [NSString stringWithFormat:
    @"https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=zh-CN&dt=t&q=%@", q];

  LGTranslateFetch(google, ^(NSString *body) {
    NSString *out = nil;
    if (body.length) {
      NSData *d = [body dataUsingEncoding:NSUTF8StringEncoding];
      id json = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
      if ([json isKindOfClass:[NSArray class]] && [json count]) {
        id seg = json[0];
        if ([seg isKindOfClass:[NSArray class]]) {
          NSMutableString *sb = [NSMutableString string];
          for (id one in seg) {
            if ([one isKindOfClass:[NSArray class]] && [one count]) {
              id piece = one[0];
              if ([piece isKindOfClass:[NSString class]]) { [sb appendString:piece]; }
            }
          }
          if (sb.length) { out = [sb stringByTrimmingCharactersInSet:
            [NSCharacterSet whitespaceAndNewlineCharacterSet]]; }
        }
      }
    }
    if (out.length) {
      dispatch_async(dispatch_get_main_queue(), ^{ completion(out); });
      return;
    }
    /* 第一路不通时换在线备用接口 */
    NSString *brief = src.length > 500 ? [src substringToIndex:500] : src;
    NSString *q2 = [brief stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
    /* 这个接口不认 auto，按内容给明确的源语言 */
    BOOL ja = NO;
    for (NSUInteger i = 0; i < brief.length; i++) {
      unichar c = [brief characterAtIndex:i];
      if (c >= 0x3040 && c <= 0x30FF) { ja = YES; break; }
    }
    NSString *pair = ja ? @"ja|zh-CN" : @"en|zh-CN";
    NSString *backup = [NSString stringWithFormat:
      @"https://api.mymemory.translated.net/get?q=%@&langpair=%@", q2, pair];
    LGTranslateFetch(backup, ^(NSString *body2) {
      NSString *text2 = nil;
      if (body2.length) {
        NSData *d2 = [body2 dataUsingEncoding:NSUTF8StringEncoding];
        id json2 = [NSJSONSerialization JSONObjectWithData:d2 options:0 error:nil];
        if ([json2 isKindOfClass:[NSDictionary class]]) {
          id rd = json2[@"responseData"];
          if ([rd isKindOfClass:[NSDictionary class]]) {
            id t = rd[@"translatedText"];
            if ([t isKindOfClass:[NSString class]] && [t length]
                && ![t hasPrefix:@"MYMEMORY WARNING"]) { text2 = t; }
          }
        }
      }
      dispatch_async(dispatch_get_main_queue(), ^{ completion(text2); });
    });
  });
}
