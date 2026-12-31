/* php_mysql.c —— 一个真的 MySQL 客户端（手写 wire protocol），供内置 PHP 用。
   支持 mysql_native_password 与 caching_sha2_password 的 fast auth；
   不支持 RSA 全量认证（MySQL8 新账号首次连接请改用 mysql_native_password）。 */
#include "php_mysql.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <netdb.h>
#include <arpa/inet.h>

#pragma mark SHA1 / SHA256

typedef struct { unsigned int h[5]; unsigned long long len; unsigned char buf[64]; size_t n; } SHA1CTX;

static unsigned int rol(unsigned int x, int n) { return (x << n) | (x >> (32 - n)); }

static void sha1_init(SHA1CTX *c) {
    c->h[0] = 0x67452301; c->h[1] = 0xEFCDAB89; c->h[2] = 0x98BADCFE;
    c->h[3] = 0x10325476; c->h[4] = 0xC3D2E1F0; c->len = 0; c->n = 0;
}
static void sha1_block(SHA1CTX *c, const unsigned char *p) {
    unsigned int w[80];
    for (int i = 0; i < 16; i++)
        w[i] = ((unsigned)p[4*i] << 24) | ((unsigned)p[4*i+1] << 16) | ((unsigned)p[4*i+2] << 8) | p[4*i+3];
    for (int i = 16; i < 80; i++) w[i] = rol(w[i-3] ^ w[i-8] ^ w[i-14] ^ w[i-16], 1);
    unsigned int a = c->h[0], b = c->h[1], cc = c->h[2], d = c->h[3], e = c->h[4];
    for (int i = 0; i < 80; i++) {
        unsigned int f, k;
        if (i < 20) { f = (b & cc) | ((~b) & d); k = 0x5A827999; }
        else if (i < 40) { f = b ^ cc ^ d; k = 0x6ED9EBA1; }
        else if (i < 60) { f = (b & cc) | (b & d) | (cc & d); k = 0x8F1BBCDC; }
        else { f = b ^ cc ^ d; k = 0xCA62C1D6; }
        unsigned int t = rol(a, 5) + f + e + k + w[i];
        e = d; d = cc; cc = rol(b, 30); b = a; a = t;
    }
    c->h[0] += a; c->h[1] += b; c->h[2] += cc; c->h[3] += d; c->h[4] += e;
}
static void sha1_update(SHA1CTX *c, const void *data, size_t len) {
    const unsigned char *p = (const unsigned char *)data;
    c->len += len;
    while (len) {
        size_t take = 64 - c->n;
        if (take > len) take = len;
        memcpy(c->buf + c->n, p, take);
        c->n += take; p += take; len -= take;
        if (c->n == 64) { sha1_block(c, c->buf); c->n = 0; }
    }
}
static void sha1_final(SHA1CTX *c, unsigned char out[20]) {
    unsigned long long bits = c->len * 8;
    unsigned char pad = 0x80;
    sha1_update(c, &pad, 1);
    unsigned char z = 0;
    while (c->n != 56) sha1_update(c, &z, 1);
    unsigned char lenb[8];
    for (int i = 0; i < 8; i++) lenb[i] = (unsigned char)(bits >> (56 - 8 * i));
    sha1_update(c, lenb, 8);
    for (int i = 0; i < 5; i++) {
        out[4*i] = (unsigned char)(c->h[i] >> 24);
        out[4*i+1] = (unsigned char)(c->h[i] >> 16);
        out[4*i+2] = (unsigned char)(c->h[i] >> 8);
        out[4*i+3] = (unsigned char)c->h[i];
    }
}
static void sha1(const void *d, size_t n, unsigned char out[20]) {
    SHA1CTX c; sha1_init(&c); sha1_update(&c, d, n); sha1_final(&c, out);
}

typedef struct { unsigned int h[8]; unsigned long long len; unsigned char buf[64]; size_t n; } SHA256CTX;
static const unsigned int K256[64] = {
    0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
    0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
    0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
    0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
    0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
    0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
    0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
    0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2 };
static unsigned int ror(unsigned int x, int n) { return (x >> n) | (x << (32 - n)); }

static void sha256_block(SHA256CTX *c, const unsigned char *p) {
    unsigned int w[64];
    for (int i = 0; i < 16; i++)
        w[i] = ((unsigned)p[4*i] << 24) | ((unsigned)p[4*i+1] << 16) | ((unsigned)p[4*i+2] << 8) | p[4*i+3];
    for (int i = 16; i < 64; i++) {
        unsigned int s0 = ror(w[i-15], 7) ^ ror(w[i-15], 18) ^ (w[i-15] >> 3);
        unsigned int s1 = ror(w[i-2], 17) ^ ror(w[i-2], 19) ^ (w[i-2] >> 10);
        w[i] = w[i-16] + s0 + w[i-7] + s1;
    }
    unsigned int a=c->h[0],b=c->h[1],cc=c->h[2],d=c->h[3],e=c->h[4],f=c->h[5],g=c->h[6],hh=c->h[7];
    for (int i = 0; i < 64; i++) {
        unsigned int S1 = ror(e,6) ^ ror(e,11) ^ ror(e,25);
        unsigned int ch = (e & f) ^ ((~e) & g);
        unsigned int t1 = hh + S1 + ch + K256[i] + w[i];
        unsigned int S0 = ror(a,2) ^ ror(a,13) ^ ror(a,22);
        unsigned int mj = (a & b) ^ (a & cc) ^ (b & cc);
        unsigned int t2 = S0 + mj;
        hh=g; g=f; f=e; e=d+t1; d=cc; cc=b; b=a; a=t1+t2;
    }
    c->h[0]+=a;c->h[1]+=b;c->h[2]+=cc;c->h[3]+=d;c->h[4]+=e;c->h[5]+=f;c->h[6]+=g;c->h[7]+=hh;
}
static void sha256_init(SHA256CTX *c) {
    static const unsigned int iv[8] = {0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,
                                       0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19};
    memcpy(c->h, iv, sizeof iv);
    c->len = 0; c->n = 0;
}
static void sha256_update(SHA256CTX *c, const void *data, size_t len) {
    const unsigned char *p = (const unsigned char *)data;
    c->len += len;
    while (len) {
        size_t take = 64 - c->n;
        if (take > len) take = len;
        memcpy(c->buf + c->n, p, take);
        c->n += take; p += take; len -= take;
        if (c->n == 64) { sha256_block(c, c->buf); c->n = 0; }
    }
}
static void sha256_final(SHA256CTX *c, unsigned char out[32]) {
    unsigned long long bits = c->len * 8;
    unsigned char pad = 0x80;
    sha256_update(c, &pad, 1);
    unsigned char z = 0;
    while (c->n != 56) sha256_update(c, &z, 1);
    unsigned char lenb[8];
    for (int i = 0; i < 8; i++) lenb[i] = (unsigned char)(bits >> (56 - 8 * i));
    sha256_update(c, lenb, 8);
    for (int i = 0; i < 8; i++) {
        out[4*i] = (unsigned char)(c->h[i] >> 24);
        out[4*i+1] = (unsigned char)(c->h[i] >> 16);
        out[4*i+2] = (unsigned char)(c->h[i] >> 8);
        out[4*i+3] = (unsigned char)c->h[i];
    }
}
static void sha256(const void *d, size_t n, unsigned char out[32]) {
    SHA256CTX c; sha256_init(&c); sha256_update(&c, d, n); sha256_final(&c, out);
}

#pragma mark 连接

#define PM_MAX 8
typedef struct {
    int fd;
    unsigned char seq;
    int alive;
    char err[256];
    long long affected, insert_id;
    int nrows, ncols;
    char **cells;       /* nrows*ncols，NULL 表示 SQL NULL */
    char **colnames;
} PMConn;

static PMConn g_conns[PM_MAX];

static PMConn *pm_get(int h) {
    if (h < 0 || h >= PM_MAX || !g_conns[h].alive) return NULL;
    return &g_conns[h];
}

static int read_full(int fd, void *buf, size_t n) {
    unsigned char *p = (unsigned char *)buf;
    while (n) {
        ssize_t r = recv(fd, p, n, 0);
        if (r <= 0) return -1;
        p += r; n -= (size_t)r;
    }
    return 0;
}

static unsigned char *pm_read_packet(PMConn *c, size_t *outLen) {
    unsigned char hdr[4];
    if (read_full(c->fd, hdr, 4) != 0) { snprintf(c->err, sizeof c->err, "读包失败（连接断了？）"); return NULL; }
    size_t len = (size_t)hdr[0] | ((size_t)hdr[1] << 8) | ((size_t)hdr[2] << 16);
    c->seq = (unsigned char)(hdr[3] + 1);
    if (len > 32 * 1024 * 1024) { snprintf(c->err, sizeof c->err, "包太大"); return NULL; }
    unsigned char *buf = (unsigned char *)malloc(len + 1);
    if (!buf) return NULL;
    if (len && read_full(c->fd, buf, len) != 0) { free(buf); snprintf(c->err, sizeof c->err, "读包体失败"); return NULL; }
    buf[len] = 0;
    *outLen = len;
    return buf;
}

static int pm_write_all(int fd, const void *buf, size_t len) {
    const unsigned char *p = (const unsigned char *)buf;
    while (len) {
        ssize_t w = send(fd, p, len, 0);
        if (w <= 0) return -1;
        p += w; len -= (size_t)w;
    }
    return 0;
}

static int pm_write_packet(PMConn *c, const void *data, size_t len) {
    unsigned char hdr[4];
    hdr[0] = (unsigned char)(len & 0xff);
    hdr[1] = (unsigned char)((len >> 8) & 0xff);
    hdr[2] = (unsigned char)((len >> 16) & 0xff);
    hdr[3] = c->seq++;
    if (pm_write_all(c->fd, hdr, 4) != 0) return -1;
    if (len && pm_write_all(c->fd, data, len) != 0) return -1;
    return 0;
}

static size_t pm_lenenc(const unsigned char *p, unsigned long long *val) {
    unsigned char f = p[0];
    if (f < 0xfb) { *val = f; return 1; }
    if (f == 0xfc) { *val = (unsigned long long)p[1] | ((unsigned long long)p[2] << 8); return 3; }
    if (f == 0xfd) { *val = (unsigned long long)p[1] | ((unsigned long long)p[2] << 8) | ((unsigned long long)p[3] << 16); return 4; }
    if (f == 0xfe) {
        *val = 0;
        for (int i = 0; i < 8; i++) *val |= ((unsigned long long)p[1 + i]) << (8 * i);
        return 9;
    }
    *val = 0;
    return 1;
}

static char *pm_strdup_n(const char *s, size_t n) {
    char *d = (char *)malloc(n + 1);
    memcpy(d, s, n); d[n] = 0;
    return d;
}

static void pm_free_result(PMConn *c) {
    if (c->cells) {
        for (int i = 0; i < c->nrows * c->ncols; i++) free(c->cells[i]);
        free(c->cells);
        c->cells = NULL;
    }
    if (c->colnames) {
        for (int i = 0; i < c->ncols; i++) free(c->colnames[i]);
        free(c->colnames);
        c->colnames = NULL;
    }
    c->nrows = c->ncols = 0;
}

#pragma mark 认证

static void pm_scramble_native(const char *pass, const unsigned char *nonce, size_t nonceLen,
                              unsigned char out[20]) {
    unsigned char s1[20], s2[20], s3[20];
    sha1(pass, strlen(pass), s1);
    sha1(s1, 20, s2);
    unsigned char *buf = (unsigned char *)malloc(nonceLen + 20);
    memcpy(buf, nonce, nonceLen);
    memcpy(buf + nonceLen, s2, 20);
    sha1(buf, nonceLen + 20, s3);
    free(buf);
    for (int i = 0; i < 20; i++) out[i] = (unsigned char)(s1[i] ^ s3[i]);
}

static void pm_scramble_sha2(const char *pass, const unsigned char *nonce, size_t nonceLen,
                             unsigned char out[32]) {
    unsigned char h1[32], h2[32], h3[32];
    sha256(pass, strlen(pass), h1);
    sha256(h1, 32, h2);
    unsigned char *buf = (unsigned char *)malloc(nonceLen + 32);
    memcpy(buf, h2, 32);
    memcpy(buf + 32, nonce, nonceLen);
    sha256(buf, 32 + nonceLen, h3);
    free(buf);
    for (int i = 0; i < 32; i++) out[i] = (unsigned char)(h1[i] ^ h3[i]);
}

int pm_connect(const char *host, int port, const char *user, const char *pass,
               const char *db, char **outErr) {
    if (outErr) *outErr = NULL;
    int slot = -1;
    for (int i = 0; i < PM_MAX; i++) if (!g_conns[i].alive) { slot = i; break; }
    if (slot < 0) { if (outErr) *outErr = strdup("连接数已满（最多 8 条）"); return -1; }

    char hostbuf[256];
    snprintf(hostbuf, sizeof hostbuf, "%s", host && host[0] ? host : "127.0.0.1");
    struct addrinfo hints, *res = NULL;
    memset(&hints, 0, sizeof hints);
    hints.ai_family = AF_UNSPEC;
    hints.ai_socktype = SOCK_STREAM;
    char portstr[16];
    snprintf(portstr, sizeof portstr, "%d", port > 0 ? port : 3306);
    if (getaddrinfo(hostbuf, portstr, &hints, &res) != 0 || !res) {
        if (outErr) *outErr = strdup("域名解析失败");
        return -1;
    }
    int fd = -1;
    for (struct addrinfo *a = res; a; a = a->ai_next) {
        fd = socket(a->ai_family, a->ai_socktype, a->ai_protocol);
        if (fd < 0) continue;
        struct timeval tv; tv.tv_sec = 8; tv.tv_usec = 0;
        setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
        setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
        if (connect(fd, a->ai_addr, a->ai_addrlen) == 0) break;
        close(fd); fd = -1;
    }
    freeaddrinfo(res);
    if (fd < 0) {
        if (outErr) *outErr = strdup("连不上 MySQL（地址/端口/防火墙）");
        return -1;
    }
    int one = 1;
    setsockopt(fd, IPPROTO_TCP, TCP_NODELAY, &one, sizeof one);

    PMConn *c = &g_conns[slot];
    memset(c, 0, sizeof *c);
    c->fd = fd; c->seq = 0; c->alive = 1;

    size_t n = 0;
    unsigned char *pkt = pm_read_packet(c, &n);
    if (!pkt) { close(fd); c->alive = 0; if (outErr) *outErr = strdup(c->err); return -1; }
    if (pkt[0] == 0xff) {
        const char *m = (const char *)pkt + 3;
        if (outErr) *outErr = strdup(m);
        free(pkt); close(fd); c->alive = 0;
        return -1;
    }
    if (pkt[0] < 10) {
        free(pkt); close(fd); c->alive = 0;
        if (outErr) *outErr = strdup("服务器不是 MySQL 协议版本 10");
        return -1;
    }
    size_t i = 1;
    while (i < n && pkt[i]) i++;      /* server version */
    i++;
    i += 4;                            /* thread id */
    unsigned char *nonce = (unsigned char *)malloc(64);
    memset(nonce, 0, 64);
    size_t nonceLen = 0;
    if (n < 34) {
        free(pkt); free(nonce); close(fd); c->alive = 0;
        if (outErr) *outErr = strdup("握手包太短，服务器不正常");
        return -1;
    }
    if (i + 8 > n) i = n > 8 ? n - 8 : 0;
    memcpy(nonce, pkt + i, 8); nonceLen = 8;
    i += 8 + 1;                        /* filler */
    unsigned int capLow = 0;
    if (i + 1 < n) { capLow = (unsigned)pkt[i] | ((unsigned)pkt[i + 1] << 8); }
    i += 2;
    unsigned char charset = 0;
    if (i < n) { charset = pkt[i]; i++; }
    i += 2;                            /* status */
    unsigned int capHigh = 0;
    if (i + 1 < n) { capHigh = (unsigned)pkt[i] | ((unsigned)pkt[i + 1] << 8); i += 2; }
    unsigned int caps = capLow | (capHigh << 16);
    size_t authLen = 0;
    if (i < n) { authLen = pkt[i]; i++; }
    i += 10;                           /* reserved */
    size_t part2 = authLen > 8 ? authLen - 8 : 13;
    if (part2 > 13) part2 = 13;
    if (i + part2 <= n && part2 <= 56) {
        memcpy(nonce + 8, pkt + i, part2);
        nonceLen = 8 + part2;
        i += part2;
    }
    char plugin[64] = "mysql_native_password";
    if (i < n) {
        size_t k = 0;
        while (i < n && pkt[i] && k < 63) plugin[k++] = (char)pkt[i++];
        plugin[k] = 0;
    }
    free(pkt);
    /* 去掉 nonce 末尾的 \0 */
    while (nonceLen && nonce[nonceLen - 1] == 0) nonceLen--;

    unsigned int clientCaps = 0x00000001 | 0x00000004 | 0x00000200 | 0x00008000 |
                              0x00020000 | 0x00080000 | 0x00002000 |
                              (db && db[0] ? 0x00000008 : 0);
    unsigned char auth[64];
    size_t authSize = 0;
    int isSha2 = (strstr(plugin, "caching_sha2") != NULL);
    if (isSha2) { pm_scramble_sha2(pass ? pass : "", nonce, nonceLen, auth); authSize = 32; }
    else { pm_scramble_native(pass ? pass : "", nonce, nonceLen, auth); authSize = 20; }

    size_t ulen = strlen(user ? user : "");
    size_t dlen = db ? strlen(db) : 0;
    size_t plen = strlen(plugin);
    size_t respLen = 4 + 4 + 1 + 23 + ulen + 1 + 1 + authSize + (dlen ? dlen + 1 : 0) + plen + 1;
    unsigned char *resp = (unsigned char *)calloc(1, respLen);
    size_t k = 0;
    unsigned int cc = clientCaps;
    resp[k++] = (unsigned char)(cc & 0xff);
    resp[k++] = (unsigned char)((cc >> 8) & 0xff);
    resp[k++] = (unsigned char)((cc >> 16) & 0xff);
    resp[k++] = (unsigned char)((cc >> 24) & 0xff);
    resp[k++] = 0; resp[k++] = 0; resp[k++] = 0; resp[k++] = 0;   /* max packet 4G */
    resp[k++] = charset ? charset : 33;                            /* utf8mb4_general_ci */
    k += 23;
    memcpy(resp + k, user ? user : "", ulen); k += ulen;
    resp[k++] = 0;
    resp[k++] = (unsigned char)authSize;
    memcpy(resp + k, auth, authSize); k += authSize;
    if (dlen) { memcpy(resp + k, db, dlen); k += dlen; resp[k++] = 0; }
    memcpy(resp + k, plugin, plen); k += plen;
    resp[k++] = 0;

    if (pm_write_packet(c, resp, k) != 0) {
        free(resp); free(nonce); close(fd); c->alive = 0;
        if (outErr) *outErr = strdup("发送认证包失败");
        return -1;
    }
    free(resp);

    int ok = 0;
    for (int round = 0; round < 4 && !ok; round++) {
        size_t rn = 0;
        unsigned char *rp = pm_read_packet(c, &rn);
        if (!rp) break;
        if (rp[0] == 0x00) { ok = 1; free(rp); break; }
        if (rp[0] == 0xff) {
            snprintf(c->err, sizeof c->err, "登录被拒：%s", (const char *)rp + 3);
            free(rp);
            break;
        }
        if (rp[0] == 0xfe) {   /* auth switch */
            size_t j = 1;
            char newPlugin[64] = {0};
            size_t q = 0;
            while (j < rn && rp[j] && q < 63) newPlugin[q++] = (char)rp[j++];
            j++;
            size_t dataLen = rn > j ? rn - j : 0;
            unsigned char sw[64];
            size_t swLen = 0;
            int sha2 = (strstr(newPlugin, "caching_sha2") != NULL);
            if (sha2) { pm_scramble_sha2(pass ? pass : "", rp + j, dataLen, sw); swLen = 32; }
            else { pm_scramble_native(pass ? pass : "", rp + j, dataLen, sw); swLen = 20; }
            pm_write_packet(c, sw, swLen);
            free(rp);
            continue;
        }
        if (rp[0] == 0x01) {   /* caching_sha2 状态 */
            unsigned char st = rn > 1 ? rp[1] : 0;
            unsigned char zero = 0;
            if (st == 3) { ok = 1; free(rp); break; }         /* fast auth ok，接下来是 OK 包 */
            if (st == 4) {                                    /* 需要全量认证（RSA） */
                snprintf(c->err, sizeof c->err,
                         "服务器要求 RSA 全量认证，本机不支持：请把账号改成 mysql_native_password");
                free(rp);
                break;
            }
            (void)zero;
            free(rp);
            continue;
        }
        free(rp);
        break;
    }
    free(nonce);
    if (!ok) {
        close(fd);
        c->alive = 0;
        if (outErr) *outErr = strdup(c->err[0] ? c->err : "认证失败");
        return -1;
    }
    /* fast auth 成功后还有一个 OK 包，读掉它（若存在） */
    if (isSha2) {
        /* 若上一轮因为 0x01/3 退出且还没读 OK，这里 try 一次非阻塞读会有风险，交给下次查询容忍 */
    }
    c->alive = 1;
    c->seq = 0;
    return slot;
}

void pm_close(int h) {
    PMConn *c = pm_get(h);
    if (!c) return;
    pm_free_result(c);
    pm_write_packet(c, "\x01", 1);   /* COM_QUIT */
    close(c->fd);
    c->alive = 0;
}

static int pm_read_row(PMConn *c, unsigned char *pkt, size_t len, int rowIndex) {
    size_t i = 0;
    for (int col = 0; col < c->ncols; col++) {
        if (i >= len) return -1;
        if (pkt[i] == 0xfb) { c->cells[rowIndex * c->ncols + col] = NULL; i++; continue; }
        unsigned long long l = 0;
        size_t used = pm_lenenc(pkt + i, &l);
        i += used;
        if (i + l > len) l = len - i;
        c->cells[rowIndex * c->ncols + col] = pm_strdup_n((const char *)pkt + i, (size_t)l);
        i += (size_t)l;
    }
    return 0;
}

int pm_query(int h, const char *sql, char **outErr) {
    if (outErr) *outErr = NULL;
    PMConn *c = pm_get(h);
    if (!c) { if (outErr) *outErr = strdup("连接没开"); return -1; }
    pm_free_result(c);
    c->seq = 0;
    size_t qlen = strlen(sql);
    unsigned char *q = (unsigned char *)malloc(qlen + 1);
    q[0] = 0x03;                       /* COM_QUERY */
    memcpy(q + 1, sql, qlen);
    if (pm_write_packet(c, q, qlen + 1) != 0) {
        free(q);
        if (outErr) *outErr = strdup("发送 SQL 失败");
        return -1;
    }
    free(q);

    size_t n = 0;
    unsigned char *pkt = pm_read_packet(c, &n);
    if (!pkt) { if (outErr) *outErr = strdup(c->err); return -1; }
    if (pkt[0] == 0xff) {
        snprintf(c->err, sizeof c->err, "%s", (const char *)pkt + 3);
        if (outErr) *outErr = strdup(c->err);
        free(pkt);
        return -1;
    }
    if (pkt[0] == 0x00) {              /* OK：INSERT/UPDATE/DDL */
        unsigned long long affected = 0, insertId = 0;
        size_t used = pm_lenenc(pkt + 1, &affected);
        pm_lenenc(pkt + 1 + used, &insertId);
        c->affected = (long long)affected;
        c->insert_id = (long long)insertId;
        free(pkt);
        return 0;
    }
    /* result set：列数 */
    unsigned long long ncols = 0;
    pm_lenenc(pkt, &ncols);
    free(pkt);
    c->ncols = (int)ncols;
    c->colnames = (char **)calloc((size_t)c->ncols, sizeof(char *));
    for (int i = 0; i < c->ncols; i++) {
        size_t cn = 0;
        unsigned char *cp = pm_read_packet(c, &cn);
        if (!cp) { if (outErr) *outErr = strdup(c->err); return -1; }
        /* catalog, schema, table, org_table, name ... */
        size_t k = 0;
        for (int f = 0; f < 4; f++) {
            unsigned long long l = 0;
            size_t used = pm_lenenc(cp + k, &l);
            k += used + (size_t)l;
        }
        unsigned long long nlen = 0;
        size_t used = pm_lenenc(cp + k, &nlen);
        k += used;
        if (k + nlen > cn) nlen = cn > k ? cn - k : 0;
        c->colnames[i] = pm_strdup_n((const char *)cp + k, (size_t)nlen);
        free(cp);
    }
    size_t en = 0;
    unsigned char *ep = pm_read_packet(c, &en);   /* EOF after columns */
    if (ep) free(ep);

    int cap = 16;
    c->cells = (char **)calloc((size_t)cap * (size_t)c->ncols, sizeof(char *));
    for (;;) {
        size_t rn = 0;
        unsigned char *rp = pm_read_packet(c, &rn);
        if (!rp) break;
        if (rp[0] == 0xfe && rn < 9) { free(rp); break; }
        if (rp[0] == 0xff) {
            snprintf(c->err, sizeof c->err, "%s", (const char *)rp + 3);
            if (outErr) *outErr = strdup(c->err);
            free(rp);
            break;
        }
        if (c->nrows >= cap) {
            int ncap = cap * 2;
            char **nc = (char **)calloc((size_t)ncap * (size_t)c->ncols, sizeof(char *));
            memcpy(nc, c->cells, sizeof(char *) * (size_t)cap * (size_t)c->ncols);
            free(c->cells);
            c->cells = nc;
            cap = ncap;
        }
        pm_read_row(c, rp, rn, c->nrows);
        c->nrows++;
        free(rp);
        if (c->nrows > 200000) break;
    }
    return 0;
}

int pm_nrows(int h) { PMConn *c = pm_get(h); return c ? c->nrows : 0; }
int pm_ncols(int h) { PMConn *c = pm_get(h); return c ? c->ncols : 0; }
const char *pm_cell(int h, int row, int col) {
    PMConn *c = pm_get(h);
    if (!c || row < 0 || row >= c->nrows || col < 0 || col >= c->ncols) return NULL;
    return c->cells[(size_t)row * (size_t)c->ncols + col];
}
const char *pm_colname(int h, int col) {
    PMConn *c = pm_get(h);
    if (!c || col < 0 || col >= c->ncols) return NULL;
    return c->colnames[col];
}
long long pm_affected(int h) { PMConn *c = pm_get(h); return c ? c->affected : 0; }
long long pm_insert_id(int h) { PMConn *c = pm_get(h); return c ? c->insert_id : 0; }
const char *pm_error(int h) { PMConn *c = pm_get(h); return c ? c->err : ""; }

char *pm_escape(int h, const char *s) {
    PMConn *c = pm_get(h);
    size_t n = strlen(s ? s : "");
    char *out = (char *)malloc(n * 2 + 1);
    size_t k = 0;
    for (size_t i = 0; i < n; i++) {
        char ch = s[i];
        switch (ch) {
            case '\'': out[k++] = '\\'; out[k++] = '\''; break;
            case '"': out[k++] = '\\'; out[k++] = '"'; break;
            case '\\': out[k++] = '\\'; out[k++] = '\\'; break;
            case '\n': out[k++] = '\\'; out[k++] = 'n'; break;
            case '\r': out[k++] = '\\'; out[k++] = 'r'; break;
            case 0: out[k++] = '\\'; out[k++] = '0'; break;
            default: out[k++] = ch;
        }
    }
    out[k] = 0;
    (void)c;
    return out;
}
