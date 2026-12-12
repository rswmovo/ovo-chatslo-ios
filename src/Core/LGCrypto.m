#import "LGUmbrella.h"

#pragma mark - 通讯加密

/* 口令由服务端 /crypto_key 下发，这里内置同一份作为常量；AES-256-CBC，key = SHA256(口令) */
/* 客户端身份密钥：每次通讯都要带，服务端缺了就当改过的客户端，拒发消息 */

NSData *LGCryptoKeyData(void) {
    static NSData *key = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        const char *raw = LGCryptoSecret.UTF8String;
        unsigned char digest[CC_SHA256_DIGEST_LENGTH];
        CC_SHA256(raw, (CC_LONG)strlen(raw), digest);
        key = [NSData dataWithBytes:digest length:CC_SHA256_DIGEST_LENGTH];
    });
    return key;
}

NSString *LGEncryptText(NSString *plain) {
    if (![plain isKindOfClass:[NSString class]]) { return @""; }
    if (!plain.length) { return @""; }
    if ([plain hasPrefix:LGCryptoTag]) { return plain; }
    NSData *data = [plain dataUsingEncoding:NSUTF8StringEncoding];
    if (!data.length) { return @""; }
    unsigned char iv[kCCBlockSizeAES128];
    arc4random_buf(iv, sizeof(iv));
    size_t outLen = data.length + kCCBlockSizeAES128;
    NSMutableData *out = [NSMutableData dataWithLength:outLen];
    size_t moved = 0;
    CCCryptorStatus st = CCCrypt(kCCEncrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                 LGCryptoKeyData().bytes, kCCKeySizeAES256,
                                 iv, data.bytes, data.length,
                                 out.mutableBytes, outLen, &moved);
    if (st != kCCSuccess) { return plain; }
    [out setLength:moved];
    NSMutableData *blob = [NSMutableData dataWithBytes:iv length:sizeof(iv)];
    [blob appendData:out];
    return [LGCryptoTag stringByAppendingString:[blob base64EncodedStringWithOptions:0]];
}

NSString *LGDecryptText(NSString *cipher) {
    if (![cipher isKindOfClass:[NSString class]]) { return @""; }
    if (![cipher hasPrefix:LGCryptoTag]) { return cipher; }
    NSString *b64 = [cipher substringFromIndex:LGCryptoTag.length];
    NSData *blob = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
    if (blob.length <= kCCBlockSizeAES128) { return @""; }
    NSData *iv = [blob subdataWithRange:NSMakeRange(0, kCCBlockSizeAES128)];
    NSData *ct = [blob subdataWithRange:NSMakeRange(kCCBlockSizeAES128, blob.length - kCCBlockSizeAES128)];
    size_t outLen = ct.length + kCCBlockSizeAES128;
    NSMutableData *out = [NSMutableData dataWithLength:outLen];
    size_t moved = 0;
    CCCryptorStatus st = CCCrypt(kCCDecrypt, kCCAlgorithmAES, kCCOptionPKCS7Padding,
                                 LGCryptoKeyData().bytes, kCCKeySizeAES256,
                                 iv.bytes, ct.bytes, ct.length,
                                 out.mutableBytes, outLen, &moved);
    /* 解不开就原样返回，别把消息吞成空串 */
    if (st != kCCSuccess) { return cipher; }
    [out setLength:moved];
    NSString *text = [[NSString alloc] initWithData:out encoding:NSUTF8StringEncoding];
    return text ?: cipher;
}

/* 递归处理 content 字段：enc=YES 加密（上行），NO 解密（下行）。其它字段原样保留，保证速度与兼容 */
id LGCryptoWalk(id node, BOOL enc) {
    if ([node isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithCapacity:[(NSDictionary *)node count]];
        [(NSDictionary *)node enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
            BOOL isTextKey = [key isEqualToString:@"content"] || [key isEqualToString:@"text"];
            if (isTextKey && [value isKindOfClass:[NSString class]]) {
                dict[key] = enc ? LGEncryptText(value) : LGDecryptText(value);
            } else {
                id walked = LGCryptoWalk(value, enc);
                if (walked) { dict[key] = walked; }
            }
        }];
        return dict;
    }
    if ([node isKindOfClass:[NSArray class]]) {
        NSMutableArray *arr = [NSMutableArray arrayWithCapacity:[(NSArray *)node count]];
        for (id value in (NSArray *)node) {
            id walked = LGCryptoWalk(value, enc);
            [arr addObject:walked ?: [NSNull null]];
        }
        return arr;
    }
    return node;
}

void LGEncryptBody(NSMutableURLRequest *request, NSDictionary *body) {
    if (!body) { return; }
    id payload = LGCryptoWalk(body, YES);
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload ?: @{} options:0 error:nil];
    if (data) { request.HTTPBody = data; }
}

NSDictionary *LGDecryptJSON(NSDictionary *json) {
    if (![json isKindOfClass:[NSDictionary class]]) { return json; }
    id walked = LGCryptoWalk(json, NO);
    return [walked isKindOfClass:[NSDictionary class]] ? walked : json;
}
