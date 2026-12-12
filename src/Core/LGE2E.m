#import "LGUmbrella.h"

#pragma mark - E2E：P-256 ECDH + AES-256-CTR + HMAC-SHA256

/* 每条消息一个随机 DEK，DEK 用「对方公钥 + 我私钥」协商出的 KEK 逐个包裹。
   服务端只存 E1: 密文，拿不到私钥就解不开。 */

NSString *LGUidStr(NSInteger uid) { return [NSString stringWithFormat:@"%ld", (long)uid]; }

NSMutableDictionary *LGE2EPubcache(void) {
    if (!gE2EPubCache) {
        NSDictionary *saved = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"lg.e2e.pub"];
        gE2EPubCache = saved ? [saved mutableCopy] : [NSMutableDictionary dictionary];
    }
    return gE2EPubCache;
}

void LGE2ESavePubcache(void) {
    [[NSUserDefaults standardUserDefaults] setObject:LGE2EPubcache() forKey:@"lg.e2e.pub"];
}

NSData *LGE2EKeychainRead(void) {
    NSDictionary *q = @{(id)kSecClass: (id)kSecClassGenericPassword,
                        (id)kSecAttrService: kLGE2EService,
                        (id)kSecAttrAccount: @"priv",
                        (id)kSecReturnData: @YES};
    CFTypeRef out = NULL;
    if (SecItemCopyMatching((__bridge CFDictionaryRef)q, &out) == errSecSuccess && out) {
        NSData *d = (__bridge_transfer NSData *)out;
        return d.length ? d : nil;
    }
    return nil;
}

void LGE2EKeychainWrite(NSData *data) {
    NSDictionary *base = @{(id)kSecClass: (id)kSecClassGenericPassword,
                           (id)kSecAttrService: kLGE2EService,
                           (id)kSecAttrAccount: @"priv"};
    SecItemDelete((__bridge CFDictionaryRef)base);
    NSMutableDictionary *add = [base mutableCopy];
    add[(id)kSecValueData] = data;
    add[(id)kSecAttrAccessible] = (id)kSecAttrAccessibleAfterFirstUnlock;
    SecItemAdd((__bridge CFDictionaryRef)add, NULL);
    /* 没签名的环境 Keychain 会失败，留一份到偏好里兜底 */
    if (!LGE2EKeychainRead().length) {
        [[NSUserDefaults standardUserDefaults] setObject:data forKey:@"lg.e2e.priv"];
    }
}

id LGE2EPubDataToKey(NSData *raw, BOOL priv) {
    if (raw.length < 65) { return nil; }
    NSDictionary *attrs = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom,
                            (id)kSecAttrKeyClass: priv ? (id)kSecAttrKeyClassPrivate : (id)kSecAttrKeyClassPublic,
                            (id)kSecAttrKeySizeInBits: @256};
    return (__bridge_transfer id)SecKeyCreateWithData((__bridge CFDataRef)raw, (__bridge CFDictionaryRef)attrs, NULL);
}

SecKeyRef LGE2EPrivate(void) {
    if (gE2EPriv) { return gE2EPriv; }
    NSData *raw = LGE2EKeychainRead();
    if (!raw.length) { raw = [[NSUserDefaults standardUserDefaults] dataForKey:@"lg.e2e.priv"]; }
    if (raw.length) {
        SecKeyRef key = (__bridge_retained SecKeyRef)LGE2EPubDataToKey(raw, YES);
        if (key) { gE2EPriv = key; return gE2EPriv; }
    }
    NSDictionary *cfg = @{(id)kSecAttrKeyType: (id)kSecAttrKeyTypeECSECPrimeRandom,
                          (id)kSecAttrKeySizeInBits: @256};
    SecKeyRef fresh = SecKeyCreateRandomKey((__bridge CFDictionaryRef)cfg, NULL);
    if (!fresh) { return NULL; }
    CFDataRef exported = SecKeyCopyExternalRepresentation(fresh, NULL);
    if (exported) {
        LGE2EKeychainWrite((__bridge_transfer NSData *)exported);
    }
    gE2EPriv = fresh;
    return gE2EPriv;
}

NSString *LGE2EPub(void) {
    if (gE2EPubB64.length) { return gE2EPubB64; }
    SecKeyRef priv = LGE2EPrivate();
    if (!priv) { return @""; }
    SecKeyRef pub = SecKeyCopyPublicKey(priv);
    if (!pub) { return @""; }
    CFDataRef d = SecKeyCopyExternalRepresentation(pub, NULL);
    CFRelease(pub);
    if (!d) { return @""; }
    gE2EPubB64 = [(__bridge_transfer NSData *)d base64EncodedStringWithOptions:0];
    return gE2EPubB64 ?: @"";
}

NSData *LGE2ESHA256(NSData *a, NSData *b) {
    CC_SHA256_CTX ctx;
    CC_SHA256_Init(&ctx);
    if (a.length) { CC_SHA256_Update(&ctx, a.bytes, (CC_LONG)a.length); }
    if (b.length) { CC_SHA256_Update(&ctx, b.bytes, (CC_LONG)b.length); }
    unsigned char out[CC_SHA256_DIGEST_LENGTH];
    CC_SHA256_Final(out, &ctx);
    return [NSData dataWithBytes:out length:CC_SHA256_DIGEST_LENGTH];
}

NSData *LGE2ECTR(NSData *key, NSData *iv, NSData *in) {
    if (!key.length || !iv.length || !in.length) { return nil; }
    CCCryptorRef ref = NULL;
    if (CCCryptorCreateWithMode(kCCEncrypt, kCCModeCTR, kCCAlgorithmAES, ccNoPadding,
                                iv.bytes, key.bytes, key.length, NULL, 0, 0,
                                kCCModeOptionCTR_BE, &ref) != kCCSuccess) { return nil; }
    NSMutableData *out = [NSMutableData dataWithLength:in.length + 32];
    size_t moved = 0;
    CCCryptorUpdate(ref, in.bytes, in.length, out.mutableBytes, out.length, &moved);
    CCCryptorRelease(ref);
    out.length = moved;
    return moved ? out : nil;
}

NSData *LGE2EHMAC(NSData *key, NSData *data) {
    unsigned char out[CC_SHA256_DIGEST_LENGTH];
    CCHmac(kCCHmacAlgSHA256, key.bytes, key.length, data.bytes, data.length, out);
    return [NSData dataWithBytes:out length:16];
}

NSData *LGE2ERandom(int n) {
    NSMutableData *d = [NSMutableData dataWithLength:n];
    if (SecRandomCopyBytes(kSecRandomDefault, n, d.mutableBytes) != 0) { return nil; }
    return d;
}

/* 用我私钥 + 对方公钥推 KEK */
NSData *LGE2EKEKWith(NSString *pubB64) {
    SecKeyRef priv = LGE2EPrivate();
    if (!priv || !pubB64.length) { return nil; }
    NSData *raw = [[NSData alloc] initWithBase64EncodedString:pubB64 options:0];
    id peer = LGE2EPubDataToKey(raw, NO);
    if (!peer) { return nil; }
    CFErrorRef err = NULL;
    NSData *shared = (__bridge_transfer NSData *)SecKeyCopyKeyExchangeResult(
        priv, kSecKeyAlgorithmECDHKeyExchangeStandard, (__bridge SecKeyRef)peer,
        (__bridge CFDictionaryRef)@{}, &err);
    if (err) { CFRelease(err); }
    if (!shared.length) { return nil; }
    return LGE2ESHA256(shared, [@"ovo-e2e-v1" dataUsingEncoding:NSUTF8StringEncoding]);
}

NSString *LGE2EWrapDEK(NSData *dek, NSString *pubB64) {
    NSData *kek = LGE2EKEKWith(pubB64);
    if (!kek) { return nil; }
    NSData *iv = LGE2ERandom(16);
    NSData *wrapped = LGE2ECTR(kek, iv, dek);
    if (!wrapped) { return nil; }
    NSMutableData *macIn = [iv mutableCopy];
    [macIn appendData:wrapped];
    NSData *mac = LGE2EHMAC(kek, macIn);
    NSMutableData *all = [iv mutableCopy];
    [all appendData:wrapped];
    [all appendData:mac];
    return [all base64EncodedStringWithOptions:0];
}

NSData *LGE2EUnwrapDEK(NSString *b64, NSInteger fromUid) {
    if (!b64.length) { return nil; }
    NSData *all = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
    if (all.length != 64) { return nil; }
    NSString *peer = LGE2EPubcache()[LGUidStr(fromUid)];
    NSData *kek = LGE2EKEKWith(peer);
    if (!kek) { return nil; }
    NSData *iv = [all subdataWithRange:NSMakeRange(0, 16)];
    NSData *wrapped = [all subdataWithRange:NSMakeRange(16, 32)];
    NSData *mac = [all subdataWithRange:NSMakeRange(48, 16)];
    NSMutableData *macIn = [iv mutableCopy];
    [macIn appendData:wrapped];
    if (![LGE2EHMAC(kek, macIn) isEqualToData:mac]) { return nil; }
    return LGE2ECTR(kek, iv, wrapped);
}

/* 把明文包成 E1: 密文；没有任何可用公钥时返回 nil（调用方退回明文） */
NSString *LGE2ESeal(NSString *text, NSString *quoteName, NSString *quoteText, NSArray *uids) {
    return nil;   /* 加密已停用：一律明文发送 */
    NSMutableDictionary *payload = [NSMutableDictionary dictionary];
    payload[@"t"] = text ?: @"";
    if (quoteText.length) { payload[@"qt"] = quoteText; }
    if (quoteName.length) { payload[@"qn"] = quoteName; }
    NSData *plain = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    if (!plain.length) { return nil; }
    NSData *dek = LGE2ERandom(32);
    NSData *iv = LGE2ERandom(16);
    NSData *ct = LGE2ECTR(dek, iv, plain);
    if (!dek || !ct) { return nil; }
    NSMutableData *macIn = [iv mutableCopy];
    [macIn appendData:ct];
    NSData *mac = LGE2EHMAC(dek, macIn);

    NSMutableDictionary *keys = [NSMutableDictionary dictionary];
    for (id one in uids) {
        NSString *u = LGUidStr([STR(one) integerValue]);
        NSString *pub = LGE2EPubcache()[u];
        if (!pub.length) { continue; }
        NSString *wrapped = LGE2EWrapDEK(dek, pub);
        if (wrapped) { keys[u] = wrapped; }
    }
    if (!keys.count) { return nil; }
    NSDictionary *box = @{@"iv": [iv base64EncodedStringWithOptions:0],
                          @"ct": [ct base64EncodedStringWithOptions:0],
                          @"tag": [mac base64EncodedStringWithOptions:0],
                          @"k": keys};
    NSData *json = [NSJSONSerialization dataWithJSONObject:box options:0 error:nil];
    if (!json.length) { return nil; }
    return [@"E1:" stringByAppendingString:[[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding]];
}

/* 解 E1: 密文，成功返回 {t, qt, qn} */
NSDictionary *LGE2EOpen(NSString *content, NSInteger fromUid) {
    if (![content isKindOfClass:[NSString class]] || ![content hasPrefix:@"E1:"]) { return nil; }
    NSData *d = [[content substringFromIndex:3] dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *box = [NSJSONSerialization JSONObjectWithData:d options:0 error:nil];
    if (![box isKindOfClass:[NSDictionary class]]) { return nil; }
    NSDictionary *k = box[@"k"];
    NSString *wrapped = [k isKindOfClass:[NSDictionary class]] ? STR(k[LGUidStr(fromUid)]) : @"";
    NSData *dek = LGE2EUnwrapDEK(wrapped, fromUid);
    if (!dek) { return nil; }
    NSData *iv = [[NSData alloc] initWithBase64EncodedString:STR(box[@"iv"]) options:0];
    NSData *ct = [[NSData alloc] initWithBase64EncodedString:STR(box[@"ct"]) options:0];
    NSData *mac = [[NSData alloc] initWithBase64EncodedString:STR(box[@"tag"]) options:0];
    if (!iv.length || !ct.length) { return nil; }
    NSMutableData *macIn = [iv mutableCopy];
    [macIn appendData:ct];
    if (![LGE2EHMAC(dek, macIn) isEqualToData:mac]) { return nil; }
    NSData *plain = LGE2ECTR(dek, iv, ct);
    if (!plain.length) { return nil; }
    id obj = [NSJSONSerialization JSONObjectWithData:plain options:0 error:nil];
    return [obj isKindOfClass:[NSDictionary class]] ? obj : nil;
}

/* 缺公钥就补一次，拿齐后回调（主线程） */

void LGE2EUploadPub(void) {
    if (gE2EPubUploaded) { return; }
    NSString *pub = LGE2EPub();
    if (!pub.length) { return; }
    gE2EPubUploaded = YES;
    [LGAPI post:@"/e2e_pub" body:@{@"pubkey": pub} completion:^(NSDictionary *json, NSError *error) {
        if (error || [json[@"ok"] isEqual:@NO]) { gE2EPubUploaded = NO; }
    }];
}

void LGE2EEnsurePubkeys(NSArray *uids, void (^done)(void)) {
    /* 加密停用后不再上传公钥、不再拉公钥 */
    dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(); } });
    return;
    LGE2EUploadPub();
    NSMutableArray *missing = [NSMutableArray array];
    for (id one in uids) {
        NSString *u = LGUidStr([one integerValue]);
        if (!STR(LGE2EPubcache()[u]).length && ![missing containsObject:u]) { [missing addObject:u]; }
    }
    if (!missing.count) {
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(); } });
        return;
    }
    NSString *ids = [missing componentsJoinedByString:@","];
    [LGAPI get:[NSString stringWithFormat:@"/e2e_keys?ids=%@", ids] completion:^(NSDictionary *json, NSError *error) {
        NSDictionary *keys = [json[@"keys"] isKindOfClass:[NSDictionary class]] ? json[@"keys"] : nil;
        if (keys.count) {
            for (NSString *k in keys) { if (STR(keys[k]).length) { LGE2EPubcache()[k] = STR(keys[k]); } }
            LGE2ESavePubcache();
        }
        dispatch_async(dispatch_get_main_queue(), ^{ if (done) { done(); } });
    }];
}


NSString *LGStickerURLForSid(NSString *sid) {
    if (!sid.length) { return @""; }
    if (!gStickerURLs) { gStickerURLs = [NSMutableDictionary dictionary]; }
    return gStickerURLs[sid] ?: @"";
}

void LGPreloadStickers(void) {
    [LGAPI get:@"/sticker_list" completion:^(NSDictionary *json, NSError *error) {
        if (error || ![json isKindOfClass:[NSDictionary class]]) { return; }
        NSArray *stickers = [json[@"stickers"] isKindOfClass:[NSArray class]] ? json[@"stickers"] : @[];
        if (!gStickerURLs) { gStickerURLs = [NSMutableDictionary dictionary]; }
        for (NSDictionary *sticker in stickers) {
            if (![sticker isKindOfClass:[NSDictionary class]]) { continue; }
            NSString *sid = STR(sticker[@"sid"] ?: sticker[@"id"]);
            NSString *url = STR(sticker[@"url"]);
            if (sid.length && url.length) { gStickerURLs[sid] = url; }
        }
    }];
}
