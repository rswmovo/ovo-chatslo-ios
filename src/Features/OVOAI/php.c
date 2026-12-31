/* php.c —— 一个够用的小 PHP 解释器（纯 C99，可单独编译测试）
   支持：<?php ?>, <?= ?>, echo, 变量, 字符串/数字/数组, 运算与比较,
   if/elseif/else, for, while, foreach(as / as k=>v), $_GET/$_POST,
   date/count/strlen/implode/str_replace/htmlspecialchars/trim/rand/json_encode 等。
   不支持：MySQL、curl、GD、session、自定义函数、include。  */
#include "php.h"
#include "php_mysql.h"
#include <unistd.h>
#include <sys/stat.h>
#include <dirent.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ctype.h>
#include <math.h>
#include <time.h>
#include <sys/time.h>

#pragma mark 内存池

typedef struct Chunk { struct Chunk *next; size_t used, cap; char data[1]; } Chunk;
typedef struct { Chunk *head; size_t total; } Arena;

static void *ar_alloc(Arena *a, size_t n) {
    n = (n + 7) & ~(size_t)7;
    a->total += n;
    if (!a->head || a->head->used + n > a->head->cap) {
        size_t cap = n > 32768 ? n : 32768;
        Chunk *c = (Chunk *)malloc(sizeof(Chunk) + cap);
        if (!c) return NULL;
        c->next = a->head; c->used = 0; c->cap = cap;
        a->head = c;
    }
    void *p = a->head->data + a->head->used;
    a->head->used += n;
    return p;
}
static void ar_free(Arena *a) {
    Chunk *c = a->head;
    while (c) { Chunk *n = c->next; free(c); c = n; }
    a->head = NULL;
}
static char *ar_strndup(Arena *a, const char *s, size_t n) {
    char *p = (char *)ar_alloc(a, n + 1);
    if (!p) return NULL;
    memcpy(p, s, n); p[n] = 0;
    return p;
}
static char *ar_strdup(Arena *a, const char *s) { return ar_strndup(a, s, strlen(s)); }

#pragma mark 值

typedef struct Arr Arr;
typedef struct Val {
    int t;              /* 0 null 1 num 2 str 3 arr */
    double n;
    char *s;
    Arr *arr;
} Val;

struct Arr { int len, cap; char **keys; Val *vals; };

static Val vnull(void) { Val v; v.t = 0; v.n = 0; v.s = NULL; v.arr = NULL; return v; }
static Val vnum(double d) { Val v; v.t = 1; v.n = d; v.s = NULL; v.arr = NULL; return v; }
static Val vstr(Arena *a, const char *s) { Val v; v.t = 2; v.n = 0; v.s = ar_strdup(a, s ? s : ""); v.arr = NULL; return v; }
static Val vstrn(Arena *a, const char *s, size_t n) { Val v; v.t = 2; v.n = 0; v.s = ar_strndup(a, s ? s : "", n); v.arr = NULL; return v; }
static Val varr(Arena *a) {
    Val v; v.t = 3; v.n = 0; v.s = NULL;
    v.arr = (Arr *)ar_alloc(a, sizeof(Arr));
    v.arr->len = 0; v.arr->cap = 8;
    v.arr->keys = (char **)ar_alloc(a, sizeof(char *) * 8);
    v.arr->vals = (Val *)ar_alloc(a, sizeof(Val) * 8);
    return v;
}

static void arr_push(Arena *a, Arr *arr, const char *key, Val val) {
    if (arr->len > 200000) return;
    if (arr->len >= arr->cap) {
        int cap = arr->cap * 2;
        char **k = (char **)ar_alloc(a, sizeof(char *) * (size_t)cap);
        Val *v = (Val *)ar_alloc(a, sizeof(Val) * (size_t)cap);
        memcpy(k, arr->keys, sizeof(char *) * (size_t)arr->len);
        memcpy(v, arr->vals, sizeof(Val) * (size_t)arr->len);
        arr->keys = k; arr->vals = v; arr->cap = cap;
    }
    char buf[32];
    if (key) arr->keys[arr->len] = ar_strdup(a, key);
    else { snprintf(buf, sizeof buf, "%d", arr->len); arr->keys[arr->len] = ar_strdup(a, buf); }
    arr->vals[arr->len] = val;
    arr->len++;
}
static void arr_set(Arena *a, Arr *arr, const char *key, Val val) {
    if (key) {
        for (int i = 0; i < arr->len; i++)
            if (arr->keys[i] && strcmp(arr->keys[i], key) == 0) { arr->vals[i] = val; return; }
    }
    arr_push(a, arr, key, val);
}

static Val *arr_get(Arr *arr, const char *key) {
    if (!arr || !key) return NULL;
    for (int i = 0; i < arr->len; i++)
        if (arr->keys[i] && strcmp(arr->keys[i], key) == 0) return &arr->vals[i];
    /* 数字下标也允许按顺序取 */
    char *end = NULL;
    long idx = strtol(key, &end, 10);
    if (end && *end == 0 && idx >= 0 && idx < arr->len) return &arr->vals[idx];
    return NULL;
}

typedef struct { char *p; size_t len, cap; } Buf;
static void buf_init(Buf *b) { b->cap = 256; b->len = 0; b->p = (char *)malloc(b->cap); b->p[0] = 0; }
static void buf_addn(Buf *b, const char *s, size_t n) {
    if (b->len > 4 * 1024 * 1024) return;
    if (n > 4 * 1024 * 1024) n = 4 * 1024 * 1024;
    if (b->len + n + 1 > b->cap) {
        while (b->len + n + 1 > b->cap) b->cap *= 2;
        b->p = (char *)realloc(b->p, b->cap);
    }
    memcpy(b->p + b->len, s, n);
    b->len += n;
    b->p[b->len] = 0;
}
static void buf_add(Buf *b, const char *s) { if (s) buf_addn(b, s, strlen(s)); }

static void val_str_into(Buf *b, Val v) {
    char tmp[64];
    switch (v.t) {
        case 0: break;
        case 1:
            if (v.n == (double)(long long)v.n) { snprintf(tmp, sizeof tmp, "%lld", (long long)v.n); buf_add(b, tmp); }
            else { snprintf(tmp, sizeof tmp, "%g", v.n); buf_add(b, tmp); }
            break;
        case 2: buf_add(b, v.s ? v.s : ""); break;
        case 3: buf_add(b, "Array"); break;
    }
}
static char *val_str(Arena *a, Val v) {
    Buf b; buf_init(&b);
    val_str_into(&b, v);
    char *out = ar_strdup(a, b.p ? b.p : "");
    free(b.p);
    return out;
}
static double val_num(Val v) {
    if (v.t == 1) return v.n;
    if (v.t == 2) return v.s ? atof(v.s) : 0;
    return 0;
}
static int val_true(Val v) {
    switch (v.t) {
        case 0: return 0;
        case 1: return v.n != 0;
        case 2: return v.s && v.s[0] && !(v.s[0] == '0' && v.s[1] == 0);
        case 3: return v.arr && v.arr->len > 0;
    }
    return 0;
}

#pragma mark 词法

enum { T_NUM, T_STR, T_ISTR, T_VAR, T_IDENT, T_OP, T_EOF };
typedef struct { int t; char *s; double n; } Tok;

typedef struct {
    Arena *a;
    Tok *toks; int n, cap;
} Lex;

static void lex_push(Lex *L, Tok t) {
    if (L->n >= L->cap) {
        int cap = L->cap ? L->cap * 2 : 64;
        Tok *nt = (Tok *)ar_alloc(L->a, sizeof(Tok) * (size_t)cap);
        if (L->n) memcpy(nt, L->toks, sizeof(Tok) * (size_t)L->n);
        L->toks = nt; L->cap = cap;
    }
    L->toks[L->n++] = t;
}

static const char *kMultiOps[] = { "===", "!==", "=>", "==", "!=", "<=", ">=", "&&", "||", "??", "++", "--", ".=", "+=", "-=", NULL };

static void lex_run(Lex *L, const char *code, size_t len) {
    size_t i = 0;
    while (i < len) {
        unsigned char c = (unsigned char)code[i];
        if (isspace(c)) { i++; continue; }
        if (c == '/' && i + 1 < len && code[i + 1] == '/') { while (i < len && code[i] != '\n') i++; continue; }
        if (c == '#') { while (i < len && code[i] != '\n') i++; continue; }
        if (c == '/' && i + 1 < len && code[i + 1] == '*') {
            i += 2;
            while (i + 1 < len && !(code[i] == '*' && code[i + 1] == '/')) i++;
            i = i + 2 <= len ? i + 2 : len;
            continue;
        }
        if (c == '\'' || c == '"') {
            unsigned char q = c; i++;
            Buf b; buf_init(&b);
            while (i < len) {
                char d = code[i];
                if (d == '\\' && i + 1 < len) {
                    char e = code[i + 1];
                    if (e == 'n') buf_addn(&b, "\n", 1);
                    else if (e == 't') buf_addn(&b, "\t", 1);
                    else if (e == 'r') buf_addn(&b, "\r", 1);
                    else buf_addn(&b, &e, 1);
                    i += 2; continue;
                }
                if ((unsigned char)d == q) { i++; break; }
                buf_addn(&b, &d, 1);
                i++;
            }
            Tok t; t.t = (q == '"') ? T_ISTR : T_STR;
            t.s = ar_strdup(L->a, b.p ? b.p : ""); t.n = 0;
            free(b.p);
            lex_push(L, t);
            continue;
        }
        if (c == '$') {
            size_t st = ++i;
            while (i < len && (isalnum((unsigned char)code[i]) || code[i] == '_')) i++;
            Tok t; t.t = T_VAR; t.s = ar_strndup(L->a, code + st, i - st); t.n = 0;
            lex_push(L, t);
            continue;
        }
        if (isdigit(c)) {
            size_t st = i;
            while (i < len && (isdigit((unsigned char)code[i]) || code[i] == '.')) i++;
            char tmp[64]; size_t nn = i - st; if (nn > 62) nn = 62;
            memcpy(tmp, code + st, nn); tmp[nn] = 0;
            Tok t; t.t = T_NUM; t.s = ar_strndup(L->a, code + st, i - st); t.n = atof(tmp);
            lex_push(L, t);
            continue;
        }
        if (isalpha(c) || c == '_') {
            size_t st = i;
            while (i < len && (isalnum((unsigned char)code[i]) || code[i] == '_')) i++;
            Tok t; t.t = T_IDENT; t.s = ar_strndup(L->a, code + st, i - st); t.n = 0;
            lex_push(L, t);
            continue;
        }
        int hit = 0;
        for (int k = 0; kMultiOps[k]; k++) {
            size_t ml = strlen(kMultiOps[k]);
            if (i + ml <= len && memcmp(code + i, kMultiOps[k], ml) == 0) {
                Tok t; t.t = T_OP; t.s = ar_strdup(L->a, kMultiOps[k]); t.n = 0;
                lex_push(L, t); i += ml; hit = 1; break;
            }
        }
        if (hit) continue;
        char one[2]; one[0] = (char)c; one[1] = 0;
        Tok t; t.t = T_OP; t.s = ar_strdup(L->a, one); t.n = 0;
        lex_push(L, t);
        i++;
    }
    Tok e; e.t = T_EOF; e.s = ""; e.n = 0;
    lex_push(L, e);
}

#pragma mark 解析 + 执行

typedef struct UserFn {
    char *name;
    char *params[8];
    int nparams;
    Tok *toks;
    int tn;
    int bodyStart, bodyEnd;
} UserFn;

typedef struct {
    Arena *a;
    const PhpReq *req;
    char curdir[512];
    int depth;
    /* 用户函数 */
    struct UserFn *fns[32]; int nfns;
    int retSet; Val ret;
    int sessOn; char sessId[64];
    char sessFile[600];
    /* 请求 */
    Lex L;
    int pos;
    char **names; Val *vals; int nvars, capvars;
    Buf out;
    Buf headers;
    int stop;
    int flow;   /* 0 正常 1 break 2 continue 3 return */
    time_t t0;
    int ops;
} Intp;

static void sess_load(Intp *I);
static void sess_save(Intp *I);
static int run_include(Intp *I, const char *rel);
static void exec_source(Intp *I, const char *src, size_t srclen);
static char *url_decode(Arena *a, const char *s, size_t n);
static char *sess_hexid(void);
static void php_abs(Intp *I, const char *p, char *out, size_t cap);
static int php_copy_file(const char *a, const char *b);
static char *load_text(const char *path, size_t *outLen);

static Tok g_eof_tok = { T_EOF, "", 0 };

static Tok *tk(Intp *I, int idx) {
    if (!I || !I->L.toks || idx < 0 || idx >= I->L.n) return &g_eof_tok;
    return &I->L.toks[idx];
}

static int is_op(Intp *I, const char *s) {
    Tok *t = tk(I, I->pos);
    return t->t == T_OP && t->s && strcmp(t->s, s) == 0;
}
static int is_word(Intp *I, const char *s) {
    Tok *t = tk(I, I->pos);
    return t->t == T_IDENT && t->s && strcasecmp(t->s, s) == 0;
}
static int eat_op(Intp *I, const char *s) { if (is_op(I, s)) { I->pos++; return 1; } return 0; }
static int eat_word(Intp *I, const char *s) { if (is_word(I, s)) { I->pos++; return 1; } return 0; }

static Val *var_slot(Intp *I, const char *name) {
    for (int i = 0; i < I->nvars; i++)
        if (I->names[i] && strcmp(I->names[i], name) == 0) return &I->vals[i];
    return NULL;
}
static Val var_get(Intp *I, const char *name) {
    Val *p = var_slot(I, name);
    if (!p) return vnull();
    if (p->t == 3) { Val v; v.t = 3; v.n = 0; v.s = NULL; v.arr = p->arr; return v; }
    if (p->t == 1) return vnum(p->n);
    if (p->t == 2) { Val v; v.t = 2; v.n = 0; v.s = p->s; v.arr = NULL; return v; }
    return vnull();
}
/* 为了同时存“值”和“数组”，变量的 arr 字段被人为复用；用统一 bset 写回 */
static void var_set(Intp *I, const char *name, Val v) {
    Val *p = var_slot(I, name);
    if (!p) {
        if (I->nvars >= I->capvars) {
            int cap = I->capvars ? I->capvars * 2 : 16;
            char **nn = (char **)ar_alloc(I->a, sizeof(char *) * (size_t)cap);
            Val *nv = (Val *)ar_alloc(I->a, sizeof(Val) * (size_t)cap);
            if (I->nvars) {
                memcpy(nn, I->names, sizeof(char *) * (size_t)I->nvars);
                memcpy(nv, I->vals, sizeof(Val) * (size_t)I->nvars);
            }
            I->names = nn; I->vals = nv; I->capvars = cap;
        }
        I->names[I->nvars] = ar_strdup(I->a, name);
        p = &I->vals[I->nvars++];
        p->t = 0; p->n = 0; p->s = NULL; p->arr = NULL;
    }
    *p = v;
}

static Val expr(Intp *I);
static void stmt(Intp *I);

#pragma mark - 资源表（MySQL / curl）

static const char *g_last_connect_error = "";

#define MRES_MAX 16
typedef struct { int conn; int cursor; int used; } MRes;
static MRes g_res[MRES_MAX];

#define CURL_MAX 8
typedef struct {
    int used;
    char url[1024];
    char post[8192];
    char ctype[128];
    char headers[1024];
    char ua[256];
    int timeout;
} CurlH;
static CurlH g_curl[CURL_MAX];
static PhpHttpFn g_http = NULL;
void php_set_http_hook(PhpHttpFn fn) { g_http = fn; }


/* ---------- json_encode / print_r 的正确序列化 ---------- */
static void json_str_into(Buf *b, const char *s) {
    buf_add(b, "\"");
    for (const unsigned char *p = (const unsigned char *)(s ? s : ""); *p; p++) {
        unsigned char c = *p;
        if (c == '"') buf_add(b, "\\\"");
        else if (c == '\\') buf_add(b, "\\\\");
        else if (c == '\n') buf_add(b, "\\n");
        else if (c == '\r') buf_add(b, "\\r");
        else if (c == '\t') buf_add(b, "\\t");
        else if (c < 0x20) { char t[8]; snprintf(t, sizeof t, "\\u%04x", c); buf_add(b, t); }
        else buf_addn(b, (const char *)p, 1);
    }
    buf_add(b, "\"");
}

static int arr_is_list(Arr *a) {
    if (!a) return 1;
    for (int i = 0; i < a->len; i++) {
        const char *k = a->keys[i];
        if (!k) return 0;
        char buf[24]; snprintf(buf, sizeof buf, "%d", i);
        if (strcmp(k, buf)) return 0;
    }
    return 1;
}

static void json_val_into(Buf *b, Val v, int depth) {
    if (depth > 24) { buf_add(b, "null"); return; }
    if (v.t == 1) { val_str_into(b, v); return; }
    if (v.t == 2) { json_str_into(b, v.s); return; }
    if (v.t == 3 && v.arr) {
        Arr *a = v.arr;
        int list = arr_is_list(a);
        buf_add(b, list ? "[" : "{");
        for (int i = 0; i < a->len; i++) {
            if (i) buf_add(b, ",");
            if (!list) { json_str_into(b, a->keys[i] ? a->keys[i] : ""); buf_add(b, ":"); }
            json_val_into(b, a->vals[i], depth + 1);
        }
        buf_add(b, list ? "]" : "}");
        return;
    }
    buf_add(b, "null");
}

static void printr_into(Buf *b, Val v, int depth) {
    if (depth > 16) { buf_add(b, "..."); return; }
    if (v.t == 3 && v.arr) {
        buf_add(b, "Array\n");
        for (int d = 0; d < depth; d++) buf_add(b, "    ");
        buf_add(b, "(\n");
        for (int i = 0; i < v.arr->len; i++) {
            for (int d = 0; d < depth + 1; d++) buf_add(b, "    ");
            buf_add(b, "[");
            buf_add(b, v.arr->keys[i] ? v.arr->keys[i] : "");
            buf_add(b, "] => ");
            printr_into(b, v.arr->vals[i], depth + 1);
            buf_add(b, "\n");
        }
        for (int d = 0; d < depth; d++) buf_add(b, "    ");
        buf_add(b, ")\n");
        return;
    }
    val_str_into(b, v);
}

static Val call_user(Intp *I, UserFn *f, Val *args, int argc);

static UserFn *find_fn(Intp *I, const char *name) {
    for (int i = 0; i < I->nfns; i++)
        if (!strcasecmp(I->fns[i]->name, name)) return I->fns[i];
    return NULL;
}

static char *url_encode(const char *s) {
    static const char *hx = "0123456789ABCDEF";
    if (!s) return "";
    size_t n = strlen(s);
    char *o = (char *)malloc(n * 3 + 1);
    size_t j = 0;
    for (size_t i = 0; i < n; i++) {
        unsigned char c = (unsigned char)s[i];
        if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') o[j++] = (char)c;
        else if (c == ' ') o[j++] = '+';
        else { o[j++] = '%'; o[j++] = hx[c >> 4]; o[j++] = hx[c & 15]; }
    }
    o[j] = 0;
    return o;
}

/* 极简 JSON 解析：对象→关联数组，数组→列表，用于 json_decode */
static Val json_parse(Arena *a, const char *s) {
    size_t n = s ? strlen(s) : 0, i = 0;
    while (i < n && isspace((unsigned char)s[i])) i++;
    int depth = 0;
    Val stackv[24]; int sp = 0;
    char *key = NULL;
    Val result = vnull();
    int got = 0;
    while (i < n) {
        char c = s[i];
        while (i < n && isspace((unsigned char)s[i])) i++;
        if (i >= n) break;
        c = s[i];
        Val v;
        if (c == '{' || c == '[') {
            v = varr(a);
            if (depth < 23) stackv[depth] = v;
            depth++;
            if (sp == 0) { result = v; got = 1; }
            else if (key) { arr_push(a, stackv[sp - 1].arr, key, v); key = NULL; }
            else arr_push(a, stackv[sp - 1].arr, NULL, v);
            sp = depth;
            i++;
            continue;
        }
        if (c == '}' || c == ']') {
            if (sp > 0) sp--;
            depth = sp;
            key = NULL;
            i++;
            continue;
        }
        if (c == ',') { i++; key = NULL; continue; }
        if (c == ':') { i++; continue; }
        if (c == '"') {
            i++;
            Buf b; buf_init(&b);
            while (i < n) {
                char d = s[i];
                if (d == '\\' && i + 1 < n) {
                    char e = s[i + 1];
                    if (e == 'n') buf_addn(&b, "\n", 1);
                    else if (e == 't') buf_addn(&b, "\t", 1);
                    else if (e == 'r') buf_addn(&b, "\r", 1);
                    else if (e == 'u' && i + 5 < n) {
                        char hb[5]; memcpy(hb, s + i + 2, 4); hb[4] = 0;
                        unsigned int cp = (unsigned int)strtoul(hb, NULL, 16);
                        if (cp < 0x80) { char q = (char)cp; buf_addn(&b, &q, 1); }
                        else if (cp < 0x800) {
                            char q[2]; q[0] = (char)(0xC0 | (cp >> 6)); q[1] = (char)(0x80 | (cp & 0x3F));
                            buf_addn(&b, q, 2);
                        } else {
                            char q[3]; q[0] = (char)(0xE0 | (cp >> 12)); q[1] = (char)(0x80 | ((cp >> 6) & 0x3F));
                            q[2] = (char)(0x80 | (cp & 0x3F)); buf_addn(&b, q, 3);
                        }
                        i += 6;
                        continue;
                    } else buf_addn(&b, &e, 1);
                    i += 2;
                    continue;
                }
                if (d == '"') { i++; break; }
                buf_addn(&b, &d, 1);
                i++;
            }
            char *str = ar_strdup(a, b.p ? b.p : "");
            free(b.p);
            /* 看后面是不是冒号 → 当 key */
            size_t j = i;
            while (j < n && isspace((unsigned char)s[j])) j++;
            if (j < n && s[j] == ':') { key = str; i = j + 1; continue; }
            v = vstr(a, str);
        } else if (!strncmp(s + i, "true", 4)) { i += 4; v = vnum(1); }
        else if (!strncmp(s + i, "false", 5)) { i += 5; v = vnum(0); }
        else if (!strncmp(s + i, "null", 4)) { i += 4; v = vnull(); }
        else {
            char tmp[64]; size_t k = 0;
            while (i < n && (isdigit((unsigned char)s[i]) || s[i] == '-' || s[i] == '+' || s[i] == '.' ||
                             s[i] == 'e' || s[i] == 'E')) { if (k < 60) tmp[k++] = s[i]; i++; }
            tmp[k] = 0;
            v = vnum(atof(tmp));
            if (k == 0) { i++; continue; }
        }
        if (sp > 0) {
            if (key) { arr_push(a, stackv[sp - 1].arr, key, v); key = NULL; }
            else arr_push(a, stackv[sp - 1].arr, NULL, v);
        } else if (!got) { result = v; got = 1; }
    }
    return result;
}

static Val call_fn(Intp *I, const char *fn, Val *args, int argc) {
    UserFn *uf = find_fn(I, fn);
    if (uf) return call_user(I, uf, args, argc);
    Val a0 = argc > 0 ? args[0] : vnull();
    Val a1 = argc > 1 ? args[1] : vnull();
    Val a2 = argc > 2 ? args[2] : vnull();
    char *s0 = val_str(I->a, a0);
    char *s1 = val_str(I->a, a1);
    if (!strcmp(fn, "date")) {
        char fmt[128]; size_t k = 0;
        for (const char *p = s0; *p && k < 100; p++) {
            const char *add = NULL;
            switch (*p) {
                case 'Y': add = "%Y"; break;
                case 'm': add = "%m"; break;
                case 'd': add = "%d"; break;
                case 'H': add = "%H"; break;
                case 'i': add = "%M"; break;
                case 's': add = "%S"; break;
            }
            if (add) { while (*add && k < 100) fmt[k++] = *add++; }
            else fmt[k++] = *p;
        }
        fmt[k] = 0;
        if (!fmt[0]) { strcpy(fmt, "%Y-%m-%d %H:%M:%S"); }
        time_t now = time(NULL);
        struct tm tmv; localtime_r(&now, &tmv);
        char out[256];
        strftime(out, sizeof out, fmt, &tmv);
        return vstr(I->a, out);
    }
    if (!strcmp(fn, "time")) return vnum((double)time(NULL));
    if (!strcmp(fn, "count")) return vnum(a0.t == 3 && a0.arr ? a0.arr->len : 0);
    if (!strcmp(fn, "explode")) {
        Val arr = varr(I->a);
        size_t sl = strlen(s0), tl = strlen(s1);
        if (sl == 0) { arr_push(I->a, arr.arr, NULL, vstr(I->a, s1)); return arr; }
        size_t i2 = 0;
        while (i2 <= tl) {
            const char *hit = strstr(s1 + i2, s0);
            size_t end = hit ? (size_t)(hit - s1) : tl;
            arr_push(I->a, arr.arr, NULL, vstrn(I->a, s1 + i2, end - i2));
            if (!hit) break;
            i2 = end + sl;
        }
        return arr;
    }
    if (!strcmp(fn, "strpos") || !strcmp(fn, "strstr")) {
        long off = argc > 2 ? (long)val_num(a2) : 0;
        if (off < 0) off = 0;
        if ((size_t)off > strlen(s0)) return vnull();
        const char *hit = strstr(s0 + off, s1);
        if (!hit) return vnull();
        return vnum((double)(hit - s0));
    }
    if (!strcmp(fn, "substr")) {
        long st = (long)val_num(a1);
        long ln = argc > 2 ? (long)val_num(a2) : 1 << 30;
        long sl = (long)strlen(s0);
        if (st < 0) st = sl + st;
        if (st < 0) st = 0;
        if (st > sl) st = sl;
        if (ln < 0) ln = sl - st + ln;
        if (ln < 0) ln = 0;
        if (st + ln > sl) ln = sl - st;
        return vstrn(I->a, s0 + st, (size_t)ln);
    }
    if (!strcmp(fn, "str_repeat")) {
        int n = (int)val_num(a1);
        if (n < 0) n = 0;
        if (n > 100000) n = 100000;
        size_t sl2 = strlen(s0);
        char *d = (char *)ar_alloc(I->a, sl2 * (size_t)n + 1);
        if (!d) return vstr(I->a, "");
        for (int k = 0; k < n; k++) memcpy(d + sl2 * (size_t)k, s0, sl2);
        d[sl2 * (size_t)n] = 0;
        return vstr(I->a, d);
    }
    if (!strcmp(fn, "ucfirst")) {
        char *d = ar_strdup(I->a, s0);
        if (d[0]) d[0] = (char)toupper((unsigned char)d[0]);
        return vstr(I->a, d);
    }
    if (!strcmp(fn, "nl2br")) {
        Buf bb; buf_init(&bb);
        for (const char *q = s0; *q; q++) {
            if (*q == '\n') buf_add(&bb, "<br />\n");
            else buf_addn(&bb, q, 1);
        }
        Val rv = vstr(I->a, bb.p ? bb.p : "");
        free(bb.p);
        return rv;
    }
    if (!strcmp(fn, "array_keys")) {
        Val arr = varr(I->a);
        if (a0.t == 3 && a0.arr) for (int k = 0; k < a0.arr->len; k++)
            arr_push(I->a, arr.arr, NULL, a0.arr->keys[k] ? vstr(I->a, a0.arr->keys[k]) : vnum(k));
        return arr;
    }
    if (!strcmp(fn, "array_values")) {
        Val arr = varr(I->a);
        if (a0.t == 3 && a0.arr) for (int k = 0; k < a0.arr->len; k++)
            arr_push(I->a, arr.arr, NULL, a0.arr->vals[k]);
        return arr;
    }
    if (!strcmp(fn, "array_merge")) {
        Val arr = varr(I->a);
        for (int ai = 0; ai < argc; ai++) {
            if (args[ai].t != 3 || !args[ai].arr) continue;
            for (int k = 0; k < args[ai].arr->len; k++) {
                char *kk = args[ai].arr->keys[k];
                if (kk) arr_push(I->a, arr.arr, kk, args[ai].arr->vals[k]);
                else arr_push(I->a, arr.arr, NULL, args[ai].arr->vals[k]);
            }
        }
        return arr;
    }
    if (!strcmp(fn, "is_array")) return vnum(a0.t == 3);
    if (!strcmp(fn, "is_string")) return vnum(a0.t == 2);
    if (!strcmp(fn, "is_numeric")) {
        if (a0.t == 1) return vnum(1);
        if (a0.t != 2 || !a0.s || !a0.s[0]) return vnum(0);
        char *endp = NULL;
        strtod(a0.s, &endp);
        return vnum(endp && *endp == 0);
    }
    if (!strcmp(fn, "is_null")) return vnum(a0.t == 0);
    if (!strcmp(fn, "json_decode")) return json_parse(I->a, s0);
    if (!strcmp(fn, "http_build_query")) {
        Buf bb; buf_init(&bb);
        if (a0.t == 3 && a0.arr) for (int k = 0; k < a0.arr->len; k++) {
            if (k) buf_add(&bb, "&");
            char *kk = a0.arr->keys[k];
            char *vv = val_str(I->a, a0.arr->vals[k]);
            buf_add(&bb, url_encode(kk ? kk : ""));
            buf_add(&bb, "=");
            buf_add(&bb, url_encode(vv ? vv : ""));
        }
        Val rv = vstr(I->a, bb.p ? bb.p : "");
        free(bb.p);
        return rv;
    }

    if (!strcmp(fn, "strlen")) return vnum((double)strlen(s0));
    if (!strcmp(fn, "mb_strlen")) return vnum((double)strlen(s0));
    if (!strcmp(fn, "strtoupper") || !strcmp(fn, "mb_strtoupper")) {
        char *d = ar_strdup(I->a, s0);
        for (char *p = d; *p; p++) *p = (char)toupper((unsigned char)*p);
        return vstr(I->a, d);
    }
    if (!strcmp(fn, "strtolower") || !strcmp(fn, "mb_strtolower")) {
        char *d = ar_strdup(I->a, s0);
        for (char *p = d; *p; p++) *p = (char)tolower((unsigned char)*p);
        return vstr(I->a, d);
    }
    if (!strcmp(fn, "trim")) {
        const char *st = s0; while (*st && isspace((unsigned char)*st)) st++;
        const char *en = s0 + strlen(s0);
        while (en > st && isspace((unsigned char)en[-1])) en--;
        return vstrn(I->a, st, (size_t)(en - st));
    }
    if (!strcmp(fn, "htmlspecialchars") || !strcmp(fn, "htmlentities")) {
        Buf b; buf_init(&b);
        for (const char *p = s0; *p; p++) {
            switch (*p) {
                case '&': buf_add(&b, "&amp;"); break;
                case '<': buf_add(&b, "&lt;"); break;
                case '>': buf_add(&b, "&gt;"); break;
                case '"': buf_add(&b, "&quot;"); break;
                default: buf_addn(&b, p, 1);
            }
        }
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "str_replace")) {
        Buf b; buf_init(&b);
        const char *src = s1;
        const char *p = src;
        char *rep = val_str(I->a, a2);
        size_t fl = strlen(s0);
        if (!fl) buf_add(&b, src);
        else {
            while (*p) {
                const char *hit = strstr(p, s0);
                if (!hit) { buf_add(&b, p); break; }
                buf_addn(&b, p, (size_t)(hit - p));
                buf_add(&b, rep);
                p = hit + fl;
            }
        }
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "implode") || !strcmp(fn, "join")) {
        const char *glue = ",";
        Val arrv = a0;
        if (a0.t == 2 && a1.t == 3) { glue = s0; arrv = a1; }
        else if (a0.t == 3) { glue = s1; arrv = a0; }
        Buf b; buf_init(&b);
        if (arrv.t == 3 && arrv.arr) {
            for (int i = 0; i < arrv.arr->len; i++) {
                if (i) buf_add(&b, glue);
                val_str_into(&b, arrv.arr->vals[i]);
            }
        }
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "intval")) return vnum((double)(long long)val_num(a0));
    if (!strcmp(fn, "floatval")) return vnum(val_num(a0));
    if (!strcmp(fn, "number_format")) {
        char out[64];
        snprintf(out, sizeof out, "%.2f", val_num(a0));
        return vstr(I->a, out);
    }
    if (!strcmp(fn, "urlencode") || !strcmp(fn, "rawurlencode")) {
        Buf b; buf_init(&b);
        static const char *hex = "0123456789ABCDEF";
        for (const unsigned char *p = (const unsigned char *)s0; *p; p++) {
            if (isalnum(*p) || *p == '-' || *p == '_' || *p == '.' || *p == '~') buf_addn(&b, (const char *)p, 1);
            else { char e[3] = { '%', hex[*p >> 4], hex[*p & 15] }; buf_addn(&b, e, 3); }
        }
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "rand") || !strcmp(fn, "mt_rand")) {
        long lo = 0, hi;
        if (argc >= 2) { lo = (long)val_num(a0); hi = (long)val_num(a1); }
        else hi = (long)val_num(a0);
        if (hi < lo) { long t = lo; lo = hi; hi = t; }
        if (hi <= 0) hi = 100;
        return vnum((double)(lo + (long)((unsigned)(random() % (long)(hi - lo + 1)))));
    }
    if (!strcmp(fn, "json_encode")) {
        Buf b; buf_init(&b);
        json_val_into(&b, a0, 0);
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "header")) { if (s0[0]) { buf_add(&I->headers, s0); buf_add(&I->headers, "\r\n"); } return vnull(); }
    if (!strcmp(fn, "setcookie")) {
        buf_add(&I->headers, "Set-Cookie: ");
        buf_add(&I->headers, s0);
        buf_add(&I->headers, "=");
        buf_add(&I->headers, s1);
        buf_add(&I->headers, "; Path=/\r\n");
        return vnum(1);
    }
    if (!strcmp(fn, "session_start")) {
        char sid[64] = "";
        if (I->req && I->req->cookie) {
            const char *p = strstr(I->req->cookie, "PHPSESSID=");
            if (p) { p += 10; size_t x = 0; while (*p && *p != ';' && x < 40) sid[x++] = *p++; sid[x] = 0; }
        }
        if (!sid[0]) {
            char *gen = sess_hexid();
            snprintf(sid, sizeof sid, "%s", gen);
            free(gen);
            buf_add(&I->headers, "Set-Cookie: PHPSESSID=");
            buf_add(&I->headers, sid);
            buf_add(&I->headers, "; Path=/; HttpOnly\r\n");
        }
        snprintf(I->sessId, sizeof I->sessId, "%s", sid);
        snprintf(I->sessFile, sizeof I->sessFile, "%s/.sessions/%s", I->curdir, sid);
        I->sessOn = 1;
        sess_load(I);
        return vnum(1);
    }
    if (!strcmp(fn, "session_id")) return vstr(I->a, I->sessId);
    if (!strcmp(fn, "session_destroy")) { if (I->sessFile[0]) remove(I->sessFile); I->sessOn = 0; return vnum(1); }
    if (!strcmp(fn, "sleep")) { sleep((unsigned)val_num(a0)); return vnull(); }
    if (!strcmp(fn, "usleep")) { usleep((useconds_t)val_num(a0)); return vnull(); }
    if (!strcmp(fn, "error_reporting") || !strcmp(fn, "ini_set") || !strcmp(fn, "ob_start") ||
        !strcmp(fn, "flush") || !strcmp(fn, "http_response_code")) return vnull();
    /* ---------- MySQL ---------- */
    if (!strcmp(fn, "mysqli_connect") || !strcmp(fn, "mysql_connect")) {
        char *host = s0;
        char *user = s1;
        char *pass = val_str(I->a, a2);
        char *db = argc > 3 ? val_str(I->a, args[3]) : "";
        int port = argc > 4 ? (int)val_num(args[4]) : 0;
        char *err = NULL;
        int h = pm_connect(host, port, user, pass, db, &err);
        if (h < 0) { g_last_connect_error = err ? err : "连接失败"; return vnull(); }
        return vnum(h + 1);
    }
    if (!strcmp(fn, "mysqli_connect_error")) return vstr(I->a, g_last_connect_error ? g_last_connect_error : "");
    if (!strcmp(fn, "mysqli_error")) {
        int h = (int)val_num(a0) - 1;
        return vstr(I->a, pm_error(h));
    }
    if (!strcmp(fn, "mysqli_query") || !strcmp(fn, "mysql_query")) {
        int h = (int)val_num(a0) - 1;
        char *sql = s1;
        char *err = NULL;
        if (pm_query(h, sql, &err) != 0) { if (err) g_last_connect_error = err; return vnull(); }
        if (pm_ncols(h) > 0) {
            for (int i = 0; i < MRES_MAX; i++) {
                if (!g_res[i].used) {
                    g_res[i].used = 1; g_res[i].conn = h; g_res[i].cursor = 0;
                    return vnum(1000 + i);
                }
            }
            return vnull();
        }
        return vnum(1);
    }
    if (!strcmp(fn, "mysqli_fetch_assoc") || !strcmp(fn, "mysqli_fetch_array") || !strcmp(fn, "mysql_fetch_assoc")) {
        int handle = (int)val_num(a0);
        int idx = handle - 1000;
        if (idx < 0 || idx >= MRES_MAX || !g_res[idx].used) return vnull();
        MRes *r = &g_res[idx];
        if (r->cursor >= pm_nrows(r->conn)) return vnull();
        Val row = varr(I->a);
        int nc = pm_ncols(r->conn);
        for (int c = 0; c < nc; c++) {
            const char *cell = pm_cell(r->conn, r->cursor, c);
            const char *nm = pm_colname(r->conn, c);
            arr_push(I->a, row.arr, nm ? nm : "", cell ? vstr(I->a, cell) : vnull());
            if (!strcmp(fn, "mysqli_fetch_array")) {   /* 同时给数字下标 */
                char numkey[16];
                snprintf(numkey, sizeof numkey, "%d", c);
                arr_push(I->a, row.arr, numkey, cell ? vstr(I->a, cell) : vnull());
            }
        }
        r->cursor++;
        return row;
    }
    if (!strcmp(fn, "mysqli_num_rows")) {
        int idx = (int)val_num(a0) - 1000;
        if (idx < 0 || idx >= MRES_MAX || !g_res[idx].used) return vnum(0);
        return vnum(pm_nrows(g_res[idx].conn));
    }
    if (!strcmp(fn, "mysqli_free_result")) {
        int idx = (int)val_num(a0) - 1000;
        if (idx >= 0 && idx < MRES_MAX) g_res[idx].used = 0;
        return vnull();
    }
    if (!strcmp(fn, "mysqli_insert_id")) {
        int h = (int)val_num(a0) - 1;
        return vnum((double)pm_insert_id(h));
    }
    if (!strcmp(fn, "mysqli_affected_rows")) {
        int h = (int)val_num(a0) - 1;
        return vnum((double)pm_affected(h));
    }
    if (!strcmp(fn, "mysqli_real_escape_string") || !strcmp(fn, "mysql_real_escape_string")) {
        int h = (int)val_num(a0) - 1;
        char *esc = pm_escape(h, s1);
        Val v = vstr(I->a, esc);
        free(esc);
        return v;
    }
    if (!strcmp(fn, "mysqli_set_charset") || !strcmp(fn, "mysqli_select_db")) {
        if (!strcmp(fn, "mysqli_select_db")) {
            int h = (int)val_num(a0) - 1;
            char sql[512];
            snprintf(sql, sizeof sql, "USE `%s`", s1);
            pm_query(h, sql, NULL);
        }
        return vnum(1);
    }
    if (!strcmp(fn, "mysqli_close")) {
        int h = (int)val_num(a0) - 1;
        pm_close(h);
        return vnum(1);
    }
    /* ---------- HTTP / curl ---------- */
    if (!strcmp(fn, "file_get_contents") || !strcmp(fn, "file")) {
        if (strncmp(s0, "http", 4) == 0) {
            if (!g_http) return vnull();
            int st = 0;
            char *body = g_http(s0, NULL, NULL, NULL, &st);
            if (!body) return vnull();
            Val v = vstr(I->a, body);
            free(body);
            return v;
        }
        size_t fn_len = 0;
        char path[1024];
        if (s0[0] == '/') snprintf(path, sizeof path, "%s", s0);
        else snprintf(path, sizeof path, "%s/%s", I->curdir, s0);
        char *txt = load_text(path, &fn_len);
        if (!txt) return vnull();
        Val v = vstrn(I->a, txt, fn_len);
        free(txt);
        return v;
    }
    /* ---------- 文件系统（建站、上传落盘要用） ---------- */
    if (!strcmp(fn, "move_uploaded_file") || !strcmp(fn, "copy")) {
        char src[1024], dst[1024];
        php_abs(I, s0, src, sizeof src);
        php_abs(I, s1, dst, sizeof dst);
        if (!php_copy_file(src, dst)) return vnum(0);
        if (!strcmp(fn, "move_uploaded_file")) unlink(src);
        return vnum(1);
    }
    if (!strcmp(fn, "is_uploaded_file")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        return vnum(access(pth, F_OK) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "rename")) {
        char a[1024], b[1024];
        php_abs(I, s0, a, sizeof a); php_abs(I, s1, b, sizeof b);
        return vnum(rename(a, b) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "unlink") || !strcmp(fn, "delete")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        return vnum(unlink(pth) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "mkdir")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        if (mkdir(pth, 0755) == 0) return vnum(1);
        return vnum(access(pth, F_OK) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "rmdir")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        return vnum(rmdir(pth) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "file_exists")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        return vnum(access(pth, F_OK) == 0 ? 1 : 0);
    }
    if (!strcmp(fn, "is_file")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        struct stat st;
        return vnum(stat(pth, &st) == 0 && S_ISREG(st.st_mode) ? 1 : 0);
    }
    if (!strcmp(fn, "is_dir")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        struct stat st;
        return vnum(stat(pth, &st) == 0 && S_ISDIR(st.st_mode) ? 1 : 0);
    }
    if (!strcmp(fn, "filesize")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        struct stat st;
        if (stat(pth, &st) != 0) return vnum(0);
        return vnum((double)st.st_size);
    }
    if (!strcmp(fn, "file_put_contents")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        FILE *f = fopen(pth, "wb");
        if (!f) return vnum(0);
        size_t n = s1 ? strlen(s1) : 0;
        if (n) fwrite(s1, 1, n, f);
        fclose(f);
        return vnum((double)n);
    }
    if (!strcmp(fn, "basename")) {
        const char *bs = s0 ? strrchr(s0, '/') : NULL;
        return vstr(I->a, bs ? bs + 1 : (s0 ? s0 : ""));
    }
    if (!strcmp(fn, "dirname")) {
        char tmp[1024];
        snprintf(tmp, sizeof tmp, "%s", s0 ? s0 : "");
        char *sl = strrchr(tmp, '/');
        if (!sl) return vstr(I->a, ".");
        if (sl == tmp) { tmp[1] = 0; return vstr(I->a, tmp); }
        *sl = 0;
        return vstr(I->a, tmp);
    }
    if (!strcmp(fn, "scandir")) {
        char pth[1024]; php_abs(I, s0, pth, sizeof pth);
        DIR *d = opendir(pth);
        Val out = varr(I->a);
        if (!d) return out;
        struct dirent *e;
        while ((e = readdir(d))) {
            if (!strcmp(e->d_name, ".") || !strcmp(e->d_name, "..")) continue;
            arr_push(I->a, out.arr, NULL, vstr(I->a, e->d_name));
        }
        closedir(d);
        return out;
    }
    if (!strcmp(fn, "curl_init")) {
        for (int i = 0; i < CURL_MAX; i++) {
            if (!g_curl[i].used) {
                memset(&g_curl[i], 0, sizeof(CurlH));
                g_curl[i].used = 1;
                g_curl[i].timeout = 15;
                if (s0[0]) snprintf(g_curl[i].url, sizeof g_curl[i].url, "%s", s0);
                return vnum(i + 1);
            }
        }
        return vnull();
    }
    if (!strcmp(fn, "curl_setopt")) {
        int idx = (int)val_num(a0) - 1;
        if (idx < 0 || idx >= CURL_MAX || !g_curl[idx].used) return vnull();
        int opt = (int)val_num(a1);
        CurlH *ch = &g_curl[idx];
        char *val = val_str(I->a, a2);
        switch (opt) {
            case 10002: snprintf(ch->url, sizeof ch->url, "%s", val); break;   /* CURLOPT_URL */
            case 10015: snprintf(ch->post, sizeof ch->post, "%s", val); break; /* POSTFIELDS */
            case 47: if (val_true(a2)) { if (!ch->post[0]) snprintf(ch->post, sizeof ch->post, " "); } break;
            case 10023: snprintf(ch->headers, sizeof ch->headers, "%s", val); break;
            case 10018: snprintf(ch->ua, sizeof ch->ua, "%s", val); break;
            case 13: ch->timeout = (int)val_num(a2); break;
            case 19913: case 52: case 64: case 78: break;
            default: break;
        }
        return vnum(1);
    }
    if (!strcmp(fn, "curl_exec")) {
        int idx = (int)val_num(a0) - 1;
        if (idx < 0 || idx >= CURL_MAX || !g_curl[idx].used) return vnull();
        CurlH *ch = &g_curl[idx];
        if (!ch->url[0] || !g_http) return vnull();
        int st = 0;
        char *body = g_http(ch->url, ch->post[0] ? ch->post : NULL,
                            ch->post[0] ? "application/x-www-form-urlencoded" : NULL,
                            ch->headers[0] ? ch->headers : NULL, &st);
        if (!body) return vnull();
        Val v = vstr(I->a, body);
        free(body);
        return v;
    }
    if (!strcmp(fn, "curl_error")) return vstr(I->a, "");
    if (!strcmp(fn, "curl_errno")) return vnum(0);
    if (!strcmp(fn, "curl_getinfo")) return vnum(200);
    if (!strcmp(fn, "curl_setopt_array")) return vnum(1);
    if (!strcmp(fn, "curl_close")) {
        int idx = (int)val_num(a0) - 1;
        if (idx >= 0 && idx < CURL_MAX) g_curl[idx].used = 0;
        return vnull();
    }
    if (!strcmp(fn, "md5") || !strcmp(fn, "sha1")) {
        return vstr(I->a, s0);   /* 不提供摘要，原样返回以免误用 */
    }
    if (!strcmp(fn, "die") || !strcmp(fn, "exit")) { I->stop = 1; return vnull(); }
    if (!strcmp(fn, "printf") || !strcmp(fn, "sprintf")) {
        Buf b; buf_init(&b);
        int ai = 1;
        for (const char *p2 = s0; *p2; p2++) {
            if (*p2 != '%' || !p2[1]) { buf_addn(&b, p2, 1); continue; }
            p2++;
            while (*p2 == '.' || isdigit((unsigned char)*p2) || *p2 == '-') p2++;
            char spec = *p2;
            char tmp[64];
            if (spec == '%') { buf_addn(&b, "%", 1); continue; }
            Val v = ai < argc ? args[ai++] : vnull();
            if (spec == 'd' || spec == 'u') { snprintf(tmp, sizeof tmp, "%lld", (long long)val_num(v)); buf_add(&b, tmp); }
            else if (spec == 'f') { snprintf(tmp, sizeof tmp, "%.2f", val_num(v)); buf_add(&b, tmp); }
            else if (spec == 's') { char *vv = val_str(I->a, v); buf_add(&b, vv); }
            else { buf_addn(&b, &spec, 1); }
        }
        if (!strcmp(fn, "printf")) { buf_add(&I->out, b.p ? b.p : ""); free(b.p); return vnum((double)strlen(s0)); }
        Val r = vstr(I->a, b.p ? b.p : "");
        free(b.p);
        return r;
    }
    if (!strcmp(fn, "print_r") || !strcmp(fn, "var_dump")) {
        Buf b; buf_init(&b);
        printr_into(&b, a0, 0);
        int ret = (a1.t != 0 && val_true(a1));
        if (ret) {
            char *out = ar_strdup(I->a, b.p ? b.p : "");
            free(b.p);
            Val v; v.t = 2; v.n = 0; v.s = out; v.arr = NULL;
            return v;
        }
        buf_add(&I->out, b.p ? b.p : "");
        free(b.p);
        return vnum(1);
    }
    if (!strcmp(fn, "isset")) return vnum(val_true(a0) ? 1 : (a0.t == 2 && a0.s ? 1 : 0));
    if (!strcmp(fn, "empty")) return vnum(val_true(a0) ? 0 : 1);
    if (!strcmp(fn, "array_sum")) {
        double sum = 0;
        if (a0.t == 3 && a0.arr) for (int i = 0; i < a0.arr->len; i++) sum += val_num(a0.arr->vals[i]);
        return vnum(sum);
    }
    if (!strcmp(fn, "max") || !strcmp(fn, "min")) {
        double best = 0; int first = 1;
        if (a0.t == 3 && a0.arr) for (int i = 0; i < a0.arr->len; i++) {
            double d = val_num(a0.arr->vals[i]);
            if (first) { best = d; first = 0; }
            else if (!strcmp(fn, "max") ? d > best : d < best) best = d;
        }
        return vnum(best);
    }
    if (!strcmp(fn, "in_array")) {
        int found = 0;
        char *needle = s0;
        if (a1.t == 3 && a1.arr) for (int i = 0; i < a1.arr->len; i++) {
            char *x = val_str(I->a, a1.arr->vals[i]);
            if (!strcmp(x, needle)) { found = 1; break; }
        }
        return vnum(found);
    }
    return vnull();
}

static Val call_user(Intp *I, UserFn *f, Val *args, int argc) {
    if (I->depth > 500) return vnull();
    /* 换帧 */
    char **savedNames = I->names;
    Val *savedVals = I->vals;
    int savedN = I->nvars, savedCap = I->capvars;
    Lex savedL = I->L;
    int savedPos = I->pos;

    I->names = NULL; I->vals = NULL; I->nvars = 0; I->capvars = 0;
    for (int i = 0; i < f->nparams && i < argc; i++)
        var_set(I, f->params[i], args[i]);

    I->L.toks = f->toks; I->L.n = f->tn;
    I->pos = f->bodyStart;
    I->retSet = 0;
    I->depth++;
    while (I->pos < f->bodyEnd && tk(I, I->pos)->t != T_EOF && !I->flow && !I->stop) {
        int before = I->pos;
        stmt(I);
        if (I->pos == before) I->pos++;
    }
    Val r = I->retSet ? I->ret : vnull();
    I->depth--;
    if (I->flow == 3) I->flow = 0;

    I->names = savedNames; I->vals = savedVals; I->nvars = savedN; I->capvars = savedCap;
    I->L = savedL; I->pos = savedPos;
    return r;
}

/* 双引号字符串里的 $var / ${var} / $arr['k'] 插值 */
static Val interp_str(Intp *I, const char *s) {
    if (!s || !strchr(s, '$')) return vstr(I->a, s);
    Buf b; buf_init(&b);
    size_t n = strlen(s), i = 0;
    while (i < n) {
        char c = s[i];
        if (c != '$' || i + 1 >= n) { buf_addn(&b, &c, 1); i++; continue; }
        size_t st; int brace = 0;
        if (s[i + 1] == '{') { brace = 1; st = i + 2; }
        else st = i + 1;
        if (st >= n || !(isalpha((unsigned char)s[st]) || s[st] == '_')) { buf_addn(&b, "$", 1); i++; continue; }
        size_t j = st;
        while (j < n && (isalnum((unsigned char)s[j]) || s[j] == '_')) j++;
        char nm[128]; size_t ln = j - st; if (ln > 120) ln = 120;
        memcpy(nm, s + st, ln); nm[ln] = 0;
        i = j;
        if (brace && i < n && s[i] == '}') i++;
        Val v = var_get(I, nm);
        while (i < n && s[i] == '[') {
            size_t k0 = i + 1; int quoted = 0; char q2 = 0;
            if (k0 < n && (s[k0] == '\'' || s[k0] == '"')) { quoted = 1; q2 = s[k0]; k0++; }
            size_t k1 = k0;
            if (quoted) { while (k1 < n && s[k1] != q2) k1++; }
            else { while (k1 < n && s[k1] != ']') k1++; }
            char kb[160]; size_t kn = k1 - k0; if (kn > 150) kn = 150;
            memcpy(kb, s + k0, kn); kb[kn] = 0;
            i = (quoted && k1 < n) ? k1 + 1 : k1;
            if (i < n && s[i] == ']') i++;
            Val vv = vnull();
            if (v.t == 3 && v.arr) {
                for (int x = 0; x < v.arr->len; x++)
                    if (v.arr->keys[x] && !strcmp(v.arr->keys[x], kb)) { vv = v.arr->vals[x]; break; }
            }
            v = vv;
        }
        char *sv = val_str(I->a, v);
        if (sv) buf_add(&b, sv);
    }
    Val r = vstr(I->a, b.p ? b.p : "");
    free(b.p);
    return r;
}

static Val primary(Intp *I) {
    Tok *t = tk(I, I->pos);
    if (t->t == T_NUM) { I->pos++; return vnum(t->n); }
    if (t->t == T_STR) { I->pos++; return vstr(I->a, t->s); }
    if (t->t == T_ISTR) { I->pos++; return interp_str(I, t->s); }
    if (t->t == T_EOF) return vnull();
    if (is_op(I, "(")) {
        I->pos++;
        Val v = expr(I);
        eat_op(I, ")");
        return v;
    }
    if (is_op(I, "[")) {
        I->pos++;
        Val arr = varr(I->a);
        while (!is_op(I, "]") && tk(I, I->pos)->t != T_EOF) {
            Val first = expr(I);
            const char *key = NULL;
            Val v = first;
            if (eat_op(I, "=>")) { key = val_str(I->a, first); v = expr(I); }
            arr_push(I->a, arr.arr, key, v);
            if (!eat_op(I, ",")) break;
        }
        eat_op(I, "]");
        return arr;
    }
    if (t->t == T_VAR) {
        I->pos++;
        char name[128];
        snprintf(name, sizeof name, "%s", t->s ? t->s : "");
        Val base = var_get(I, name);
        while (is_op(I, "[")) {
            I->pos++;
            if (eat_op(I, "]")) { base = vnull(); continue; }
            Val k = expr(I);
            eat_op(I, "]");
            char *ks = val_str(I->a, k);
            if (base.t == 3 && base.arr) {
                Val *hit = arr_get(base.arr, ks);
                base = hit ? *hit : vnull();
            } else base = vnull();
        }
        return base;
    }
    if (t->t == T_IDENT) {
        char *w = t->s;
        if (!strcasecmp(w, "true")) { I->pos++; return vnum(1); }
        if (!strcasecmp(w, "false")) { I->pos++; return vnum(0); }
        if (!strcasecmp(w, "null")) { I->pos++; return vnull(); }
        if (!strcasecmp(w, "array")) {
            I->pos++;
            eat_op(I, "(");
            Val arr = varr(I->a);
            while (!is_op(I, ")") && tk(I, I->pos)->t != T_EOF) {
                Val first = expr(I);
                const char *key = NULL;
                Val v = first;
                if (eat_op(I, "=>")) { key = val_str(I->a, first); v = expr(I); }
                arr_push(I->a, arr.arr, key, v);
                if (!eat_op(I, ",")) break;
            }
            eat_op(I, ")");
            return arr;
        }
        if (tk(I, I->pos + 1)->t == T_OP && tk(I, I->pos + 1)->s &&
            !strcmp(tk(I, I->pos + 1)->s, "(")) {
            I->pos += 2;
            Val args[16]; int argc = 0;
            while (!is_op(I, ")") && tk(I, I->pos)->t != T_EOF) {
                if (argc < 16) args[argc++] = expr(I);
                else (void)expr(I);
                if (!eat_op(I, ",")) break;
            }
            eat_op(I, ")");
            return call_fn(I, w, args, argc);
        }
        I->pos++;
        return vstr(I->a, w);
    }
    I->pos++;
    return vnull();
}

static Val unary(Intp *I) {
    if (eat_op(I, "!")) return vnum(!val_true(unary(I)));
    if (eat_op(I, "-")) return vnum(-val_num(unary(I)));
    if (eat_op(I, "@")) return unary(I);
    return primary(I);
}
static Val mul_expr(Intp *I) {
    Val l = unary(I);
    for (;;) {
        if (is_op(I, "*")) { I->pos++; double r = val_num(unary(I)); l = vnum(val_num(l) * r); }
        else if (is_op(I, "/")) { I->pos++; double r = val_num(unary(I)); l = vnum(r == 0 ? 0 : val_num(l) / r); }
        else if (is_op(I, "%")) { I->pos++; double r = val_num(unary(I)); l = vnum(r == 0 ? 0 : fmod(val_num(l), r)); }
        else break;
    }
    return l;
}
static Val add_expr(Intp *I) {
    Val l = mul_expr(I);
    for (;;) {
        if (is_op(I, "+")) {
            I->pos++;
            Val r = mul_expr(I);
            /* PHP 里 + 只做算术，拼接要用 . */
            l = vnum(val_num(l) + val_num(r));
        } else if (is_op(I, "-")) {
            I->pos++;
            l = vnum(val_num(l) - val_num(mul_expr(I)));
        } else break;
    }
    return l;
}
static Val cmp_expr(Intp *I) {
    Val l = add_expr(I);
    for (;;) {
        const char *op = NULL;
        if (is_op(I, "===")) op = "===";
        else if (is_op(I, "!==")) op = "!==";
        else if (is_op(I, "==")) op = "==";
        else if (is_op(I, "!=")) op = "!=";
        else if (is_op(I, "<=")) op = "<=";
        else if (is_op(I, ">=")) op = ">=";
        else if (is_op(I, "<")) op = "<";
        else if (is_op(I, ">")) op = ">";
        if (!op) break;
        I->pos++;
        Val r = add_expr(I);
        int eq;
        if (l.t == 1 || r.t == 1) eq = fabs(val_num(l) - val_num(r)) < 1e-9;
        else { char *a = val_str(I->a, l), *b = val_str(I->a, r); eq = !strcmp(a, b); }
        if (!strcmp(op, "==") || !strcmp(op, "===")) l = vnum(eq);
        else if (!strcmp(op, "!=") || !strcmp(op, "!==")) l = vnum(!eq);
        else if (!strcmp(op, "<")) l = vnum(val_num(l) < val_num(r));
        else if (!strcmp(op, ">")) l = vnum(val_num(l) > val_num(r));
        else if (!strcmp(op, "<=")) l = vnum(val_num(l) <= val_num(r));
        else l = vnum(val_num(l) >= val_num(r));
    }
    return l;
}
static Val concat_expr(Intp *I) {
    Val l = cmp_expr(I);
    while (is_op(I, ".")) {
        I->pos++;
        Val r = cmp_expr(I);
        char *a = val_str(I->a, l), *b = val_str(I->a, r);
        Buf bb; buf_init(&bb); buf_add(&bb, a); buf_add(&bb, b);
        l = vstr(I->a, bb.p ? bb.p : "");
        free(bb.p);
    }
    return l;
}
static Val and_expr(Intp *I) {
    Val l = concat_expr(I);
    while (is_op(I, "&&") || is_word(I, "and")) {
        I->pos++;
        Val r = concat_expr(I);
        l = vnum(val_true(l) && val_true(r));
    }
    return l;
}
static Val expr(Intp *I) {
    Val l = and_expr(I);
    while (is_op(I, "??")) {
        I->pos++;
        Val r = and_expr(I);
        if (l.t == 0) l = r;
    }
    while (is_op(I, "||") || is_word(I, "or")) {
        I->pos++;
        Val r = and_expr(I);
        l = vnum(val_true(l) || val_true(r));
    }
    if (is_op(I, "?")) {
        I->pos++;
        Val a = expr(I);
        eat_op(I, ":");
        Val b = expr(I);
        return val_true(l) ? a : b;
    }
    return l;
}

static void skip_block(Intp *I) {
    if (is_op(I, "{")) {
        int depth = 0;
        while (tk(I, I->pos)->t != T_EOF) {
            if (is_op(I, "{")) depth++;
            else if (is_op(I, "}")) { depth--; I->pos++; if (depth <= 0) return; continue; }
            I->pos++;
        }
        return;
    }
    while (tk(I, I->pos)->t != T_EOF && !is_op(I, ";")) I->pos++;
    eat_op(I, ";");
}

static void exec_scoped(Intp *I) {
    if (is_op(I, "{")) { I->pos++; while (!is_op(I, "}") && tk(I, I->pos)->t != T_EOF && !I->stop && !I->flow) stmt(I); eat_op(I, "}"); return; }
    stmt(I);
}
static void skip_scoped(Intp *I) { skip_block(I); }

static void stmt(Intp *I) {
    if (I->stop || tk(I, I->pos)->t == T_EOF) return;
    if (((++I->ops) & 0x3ff) == 0) {
        if (I->out.len > 8 * 1024 * 1024) { I->stop = 1; return; }
        if (I->a->total > 96 * 1024 * 1024) { I->stop = 1; return; }
        if (I->t0 && time(NULL) - I->t0 > 8) { I->stop = 1; return; }
    }
    if (++I->depth > 4000) { I->stop = 1; I->depth--; return; }
    if (eat_op(I, ";")) { I->depth--; return; }
    if (is_op(I, "{")) { exec_scoped(I); I->depth--; return; }

    Tok *t = tk(I, I->pos);
    const char *w = t->t == T_IDENT ? t->s : NULL;

    if (w && (!strcasecmp(w, "echo") || !strcasecmp(w, "print"))) {
        I->pos++;
        for (;;) {
            Val v = expr(I);
            val_str_into(&I->out, v);
            if (!eat_op(I, ",")) break;
        }
        eat_op(I, ";");
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "if")) {
        I->pos++; eat_op(I, "(");
        int cond = val_true(expr(I));
        eat_op(I, ")");
        if (cond) exec_scoped(I); else skip_scoped(I);
        for (;;) {
            if (is_word(I, "elseif")) {
                I->pos++; eat_op(I, "(");
                int c2 = val_true(expr(I));
                eat_op(I, ")");
                if (!cond && c2) { exec_scoped(I); cond = 1; } else skip_scoped(I);
                continue;
            }
            if (is_word(I, "else")) {
                I->pos++;
                if (cond) skip_scoped(I); else exec_scoped(I);
                break;
            }
            break;
        }
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "while")) {
        I->pos++; eat_op(I, "(");
        int condPos = I->pos;
        expr(I);
        eat_op(I, ")");
        int bodyPos = I->pos;
        int guard = 0;
        while (guard++ < 500000 && !I->stop) {
            I->pos = condPos;
            int c = val_true(expr(I));
            if (!c) break;
            I->pos = bodyPos;
            exec_scoped(I);
            if (I->flow == 1) { I->flow = 0; break; }
            if (I->flow == 2) { I->flow = 0; continue; }
            if (I->flow == 3) break;
        }
        I->pos = bodyPos;
        skip_scoped(I);
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "for")) {
        I->pos++; eat_op(I, "(");
        stmt(I);                       /* 初始化 */
        eat_op(I, ";");
        int condPos = I->pos;
        expr(I); eat_op(I, ";");
        int incPos = I->pos;
        while (tk(I, I->pos)->t != T_EOF && !is_op(I, ")")) I->pos++;
        eat_op(I, ")");
        int bodyPos = I->pos;
        int guard = 0;
        while (guard++ < 500000 && !I->stop) {
            I->pos = condPos;
            if (!val_true(expr(I))) break;
            I->pos = bodyPos;
            exec_scoped(I);
            if (I->flow == 1) { I->flow = 0; break; }
            if (I->flow == 3) break;
            if (I->flow == 2) I->flow = 0;
            I->pos = incPos;
            /* 自增：$i++ / $i-- / $i += n / $i = n */
            if (tk(I, I->pos)->t == T_VAR) {
                char nm[128]; snprintf(nm, sizeof nm, "%s", tk(I, I->pos)->s);
                I->pos++;
                if (eat_op(I, "++")) var_set(I, nm, vnum(val_num(var_get(I, nm)) + 1));
                else if (eat_op(I, "--")) var_set(I, nm, vnum(val_num(var_get(I, nm)) - 1));
                else if (eat_op(I, "+=")) { Val d = expr(I); var_set(I, nm, vnum(val_num(var_get(I, nm)) + val_num(d))); }
                else if (eat_op(I, "-=")) { Val d = expr(I); var_set(I, nm, vnum(val_num(var_get(I, nm)) - val_num(d))); }
                else if (eat_op(I, "=")) { Val v = expr(I); var_set(I, nm, v); }
            }
        }
        I->pos = bodyPos;
        skip_scoped(I);
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "foreach")) {
        I->pos++; eat_op(I, "(");
        Val coll = expr(I);
        char keyVar[128] = "", valVar[128] = "";
        if (eat_word(I, "as")) {
            if (tk(I, I->pos)->t == T_VAR) { snprintf(keyVar, sizeof keyVar, "%s", tk(I, I->pos)->s); I->pos++; }
            if (eat_op(I, "=>")) {
                if (tk(I, I->pos)->t == T_VAR) { snprintf(valVar, sizeof valVar, "%s", tk(I, I->pos)->s); I->pos++; }
            } else { snprintf(valVar, sizeof valVar, "%s", keyVar); keyVar[0] = 0; }
        }
        eat_op(I, ")");
        int bodyPos = I->pos;
        if (coll.t == 3 && coll.arr) {
            int n = coll.arr->len;
            for (int i = 0; i < n && !I->stop; i++) {
                I->pos = bodyPos;
                if (keyVar[0]) var_set(I, keyVar, vstr(I->a, coll.arr->keys[i] ? coll.arr->keys[i] : ""));
                if (valVar[0]) var_set(I, valVar, coll.arr->vals[i]);
                exec_scoped(I);
                if (I->flow == 1) { I->flow = 0; break; }
                if (I->flow == 2) { I->flow = 0; continue; }
                if (I->flow == 3) break;
            }
        }
        I->pos = bodyPos;
        skip_scoped(I);
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "function")) {
        I->pos++;
        char fname[128] = "";
        if (tk(I, I->pos)->t == T_IDENT) { snprintf(fname, sizeof fname, "%s", tk(I, I->pos)->s); I->pos++; }
        char params[8][64]; int np = 0;
        if (eat_op(I, "(")) {
            while (!is_op(I, ")") && tk(I, I->pos)->t != T_EOF) {
                if (tk(I, I->pos)->t == T_VAR && np < 8)
                    snprintf(params[np++], sizeof params[0], "%s", tk(I, I->pos)->s);
                I->pos++;
            }
            eat_op(I, ")");
        }
        /* 找 body 范围 */
        while (tk(I, I->pos)->t != T_EOF && !is_op(I, "{")) I->pos++;
        if (is_op(I, "{")) {
            int bodyStart = I->pos + 1;
            int depth = 0, end = bodyStart;
            for (; tk(I, end)->t != T_EOF; end++) {
                if (tk(I, end)->t == T_OP && tk(I, end)->s) {
                    if (!strcmp(tk(I, end)->s, "{")) depth++;
                    else if (!strcmp(tk(I, end)->s, "}")) { if (depth == 0) break; depth--; }
                }
            }
            if (fname[0] && I->nfns < 32) {
                UserFn *f = (UserFn *)ar_alloc(I->a, sizeof(UserFn));
                memset(f, 0, sizeof *f);
                f->name = ar_strdup(I->a, fname);
                for (int i = 0; i < np; i++) f->params[i] = ar_strdup(I->a, params[i]);
                f->nparams = np;
                f->toks = I->L.toks; f->tn = I->L.n;
                f->bodyStart = bodyStart; f->bodyEnd = end;
                I->fns[I->nfns++] = f;
            }
            I->pos = end + 1;
        }
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "class")) {
        I->pos++;
        while (tk(I, I->pos)->t != T_EOF && !is_op(I, "{")) I->pos++;
        skip_scoped(I);
        I->depth--; return;
    }
    if (w && (!strcasecmp(w, "include") || !strcasecmp(w, "require") ||
              !strcasecmp(w, "include_once") || !strcasecmp(w, "require_once"))) {
        I->pos++;
        Val v = expr(I);
        eat_op(I, ";");
        char *path = val_str(I->a, v);
        if (path && path[0]) run_include(I, path);
        I->depth--; return;
    }
    if (w && !strcasecmp(w, "break")) { I->pos++; eat_op(I, ";"); I->flow = 1; I->depth--; return; }
    if (w && !strcasecmp(w, "continue")) { I->pos++; eat_op(I, ";"); I->flow = 2; I->depth--; return; }
    if (w && !strcasecmp(w, "return")) {
        I->pos++;
        if (!is_op(I, ";") && tk(I, I->pos)->t != T_EOF) { I->ret = expr(I); I->retSet = 1; }
        eat_op(I, ";");
        I->flow = 3;
        I->depth--; return;
    }
    if (w && (!strcasecmp(w, "exit") || !strcasecmp(w, "die"))) { I->stop = 1; I->depth--; return; }

    if (t->t == T_VAR) {
        char name[128]; snprintf(name, sizeof name, "%s", t->s);
        Tok *n1 = tk(I, I->pos + 1);
        if (n1->t == T_OP && n1->s && (!strcmp(n1->s, "=") || !strcmp(n1->s, ".=") ||
                                       !strcmp(n1->s, "+=") || !strcmp(n1->s, "-="))) {
            const char *op = n1->s;
            I->pos += 2;
            Val v = expr(I);
            if (!strcmp(op, "=")) var_set(I, name, v);
            else if (!strcmp(op, ".=")) {
                Val old = var_get(I, name);
                char *a = val_str(I->a, old), *b = val_str(I->a, v);
                Buf bb; buf_init(&bb); buf_add(&bb, a); buf_add(&bb, b);
                var_set(I, name, vstr(I->a, bb.p ? bb.p : "")); free(bb.p);
            } else if (!strcmp(op, "+=")) var_set(I, name, vnum(val_num(var_get(I, name)) + val_num(v)));
            else var_set(I, name, vnum(val_num(var_get(I, name)) - val_num(v)));
            eat_op(I, ";");
            I->depth--; return;
        }
        if (n1->t == T_OP && n1->s && !strcmp(n1->s, "[")) {
            /* $a[] = v;  $a[k] = v; */
            I->pos += 2;
            Val key = vnull();
            int hasKey = !is_op(I, "]");
            if (hasKey) key = expr(I);
            eat_op(I, "]");
            if (eat_op(I, "=")) {
                Val v = expr(I);
                Val arr = var_get(I, name);
                if (arr.t != 3) arr = varr(I->a);
                const char *ks = hasKey ? val_str(I->a, key) : NULL;
                if (hasKey) arr_set(I->a, arr.arr, ks, v);
                else arr_push(I->a, arr.arr, NULL, v);
                var_set(I, name, arr);
            }
            eat_op(I, ";");
            I->depth--; return;
        }
    }
    expr(I);
    eat_op(I, ";");
    I->depth--;
}

#pragma mark GET / POST

static char *url_decode(Arena *a, const char *s, size_t n) {
    char *out = (char *)ar_alloc(a, n + 1);
    size_t k = 0;
    for (size_t i = 0; i < n; i++) {
        char c = s[i];
        if (c == '+') { out[k++] = ' '; continue; }
        if (c == '%' && i + 2 < n && isxdigit((unsigned char)s[i + 1]) && isxdigit((unsigned char)s[i + 2])) {
            char hex[3] = { s[i + 1], s[i + 2], 0 };
            out[k++] = (char)strtol(hex, NULL, 16);
            i += 2;
            continue;
        }
        out[k++] = c;
    }
    out[k] = 0;
    return out;
}

static void parse_kv(Intp *I, const char *s, size_t len, const char *varName) {
    Val arr = varr(I->a);
    size_t i = 0;
    while (i < len) {
        size_t st = i;
        while (i < len && s[i] != '&') i++;
        size_t seg = i - st;
        if (seg) {
            const char *p = s + st;
            const char *eq = memchr(p, '=', seg);
            if (eq) {
                char *k = url_decode(I->a, p, (size_t)(eq - p));
                char *v = url_decode(I->a, eq + 1, seg - (size_t)(eq - p) - 1);
                arr_push(I->a, arr.arr, k, vstr(I->a, v));
            }
        }
        if (i < len) i++;
    }
    var_set(I, varName, arr);
}


static char *sess_hexid(void) {
    static const char *hx = "0123456789abcdef";
    char *id = (char *)malloc(33);
    for (int i = 0; i < 32; i++) id[i] = hx[rand() & 15];
    id[32] = 0;
    return id;
}

static void sess_load(Intp *I) {
    Val sess = varr(I->a);
    FILE *f = fopen(I->sessFile, "rb");
    if (f) {
        char line[4096];
        while (fgets(line, sizeof line, f)) {
            char *tab = strchr(line, '\t');
            if (!tab) continue;
            *tab = 0;
            char *val = tab + 1;
            size_t vl = strlen(val);
            while (vl && (val[vl-1] == '\n' || val[vl-1] == '\r')) val[--vl] = 0;
            char *dv = url_decode(I->a, val, vl);
            arr_set(I->a, sess.arr, line, vstr(I->a, dv));
        }
        fclose(f);
    }
    var_set(I, "_SESSION", sess);
}

static void sess_save(Intp *I) {
    if (!I->sessOn || !I->sessFile[0]) return;
    Val sess = var_get(I, "_SESSION");
    if (sess.t != 3 || !sess.arr) return;
    char dir[600];
    snprintf(dir, sizeof dir, "%s", I->sessFile);
    char *slash = strrchr(dir, '/');
    if (slash) { *slash = 0; mkdir(dir, 0755); }
    FILE *f = fopen(I->sessFile, "wb");
    if (!f) return;
    for (int i = 0; i < sess.arr->len; i++) {
        char *k = sess.arr->keys[i];
        char *v = val_str(I->a, sess.arr->vals[i]);
        fprintf(f, "%s\t", k ? k : "");
        for (char *p = v; *p; p++) {
            if (*p == '\n') fputs("%0A", f);
            else if (*p == '\r') fputs("%0D", f);
            else if (*p == '\t') fputs("%09", f);
            else if (*p == '%') fputs("%25", f);
            else fputc(*p, f);
        }
        fputc('\n', f);
    }
    fclose(f);
}

#pragma mark - 模板执行 / include

static void php_abs(Intp *I, const char *p, char *out, size_t cap) {
    if (!p) p = "";
    if (p[0] == '/') snprintf(out, cap, "%s", p);
    else snprintf(out, cap, "%s/%s", (I->curdir[0] ? I->curdir : "."), p);
}

static int php_copy_file(const char *a, const char *b) {
    FILE *in = fopen(a, "rb");
    if (!in) return 0;
    FILE *out = fopen(b, "wb");
    if (!out) { fclose(in); return 0; }
    char buf[65536];
    size_t n;
    int ok = 1;
    while ((n = fread(buf, 1, sizeof buf, in)) > 0) {
        if (fwrite(buf, 1, n, out) != n) { ok = 0; break; }
    }
    fclose(in);
    fclose(out);
    return ok;
}

static char *load_text(const char *path, size_t *outLen) {
    FILE *f = fopen(path, "rb");
    if (!f) return NULL;
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    if (n < 0 || n > 8 * 1024 * 1024) { fclose(f); return NULL; }
    char *buf = (char *)malloc((size_t)n + 1);
    size_t rd = fread(buf, 1, (size_t)n, f);
    fclose(f);
    buf[rd] = 0;
    if (outLen) *outLen = rd;
    return buf;
}

static void exec_source(Intp *I, const char *src, size_t srclen);

static int run_include(Intp *I, const char *rel) {
    if (I->depth > 12) return -1;
    char path[1024];
    if (rel[0] == '/') snprintf(path, sizeof path, "%s", rel);
    else snprintf(path, sizeof path, "%s/%s", I->curdir, rel);
    size_t n = 0;
    char *txt = load_text(path, &n);
    if (!txt) return -1;
    char savedDir[512];
    snprintf(savedDir, sizeof savedDir, "%s", I->curdir);
    char *slash = strrchr(path, '/');
    if (slash) { *slash = 0; snprintf(I->curdir, sizeof I->curdir, "%s", path); *slash = '/'; }
    I->depth++;
    exec_source(I, txt, n);
    I->depth--;
    snprintf(I->curdir, sizeof I->curdir, "%s", savedDir);
    free(txt);
    return 0;
}

static void exec_source(Intp *I, const char *src, size_t srclen) {
    Lex savedLex = I->L;
    int savedPos = I->pos;
    int savedStop = I->stop;
    size_t i = 0;
    while (i < srclen) {
        const char *open = NULL, *openShort = NULL;
        for (size_t k = i; k + 1 < srclen; k++) {
            if (srclen - k >= 5 && memcmp(src + k, "<?php", 5) == 0) { open = src + k; break; }
            if (srclen - k >= 3 && memcmp(src + k, "<?=", 3) == 0) { openShort = src + k; break; }
        }
        if (!open && !openShort) { buf_addn(&I->out, src + i, srclen - i); break; }
        const char *o = open;
        int shortEcho = 0;
        if (!o || (openShort && openShort < o)) { o = openShort; shortEcho = 1; }
        buf_addn(&I->out, src + i, (size_t)(o - (src + i)));
        size_t codeStart = (size_t)(o - src) + (shortEcho ? 3 : 5);
        const char *close = NULL;
        for (size_t k = codeStart; k + 1 < srclen; k++)
            if (src[k] == '?' && src[k + 1] == '>') { close = src + k; break; }
        size_t codeEnd = close ? (size_t)(close - src) : srclen;

        memset(&I->L, 0, sizeof(Lex));
        I->L.a = I->a;
        I->pos = 0;
        I->stop = 0;
        I->flow = 0;
        lex_run(&I->L, src + codeStart, codeEnd - codeStart);
        if (shortEcho) {
            Val v = expr(I);
            val_str_into(&I->out, v);
        }
        while (tk(I, I->pos)->t != T_EOF && !I->stop && I->flow != 3) {
            int before = I->pos;
            stmt(I);
            if (I->pos == before) I->pos++;
            if (I->flow == 1 || I->flow == 2) I->flow = 0;
        }
        i = close ? codeEnd + 2 : srclen;
        if (I->stop) break;
    }
    I->L = savedLex;
    I->pos = savedPos;
    I->stop = savedStop;
}

#pragma mark - multipart 上传

static void parse_multipart(Intp *I, const char *body, size_t len, const char *ctype) {
    const char *bp = strstr(ctype, "boundary=");
    if (!bp) return;
    bp += 9;
    char boundary[128];
    size_t bn = 0;
    if (*bp == '"') { bp++; while (*bp && *bp != '"' && bn < 120) boundary[bn++] = *bp++; }
    else while (*bp && *bp != ';' && *bp != ' ' && bn < 120) boundary[bn++] = *bp++;
    boundary[bn] = 0;
    if (!bn) return;
    char dash[132];
    snprintf(dash, sizeof dash, "--%s", boundary);
    size_t dl = strlen(dash);

    Val post = var_get(I, "_POST");
    if (post.t != 3) post = varr(I->a);
    Val files = varr(I->a);

    size_t i = 0;
    while (i + dl <= len) {
        /* 找分隔线 */
        const char *hit = NULL;
        for (size_t k = i; k + dl <= len; k++)
            if (memcmp(body + k, dash, dl) == 0) { hit = body + k; break; }
        if (!hit) break;
        size_t p = (size_t)(hit - body) + dl;
        if (p + 1 < len && body[p] == '-' && body[p + 1] == '-') break;
        while (p < len && (body[p] == '\r' || body[p] == '\n')) p++;
        /* 头 */
        const char *hdrStart = body + p;
        size_t q = p;
        while (q + 3 < len && !(body[q] == '\r' && body[q+1] == '\n' && body[q+2] == '\r' && body[q+3] == '\n')) q++;
        if (q + 3 >= len) break;
        size_t hdrLen = q - p;
        size_t dataStart = q + 4;
        size_t dataEnd = dataStart;
        while (dataEnd + dl <= len) {
            if ((dataEnd == 0 || body[dataEnd-1] == '\n') && memcmp(body + dataEnd, dash, dl) == 0) break;
            dataEnd++;
        }
        size_t cut = dataEnd;
        while (cut > dataStart && (body[cut-1] == '\r' || body[cut-1] == '\n')) cut--;
        size_t dataLen = cut - dataStart;

        char name[128] = "", fname[256] = "", ftype[128] = "";
        int hasFilename = 0;
        for (size_t k = 0; k < hdrLen; k++) {
            if (k == 0 || (k > 0 && hdrStart[k-1] == '\n')) {
                const char *line = hdrStart + k;
                if (!strncasecmp(line, "Content-Disposition:", 20)) {
                    const char *np = strstr(line, "name=\"");
                    if (np && np < hdrStart + hdrLen) { np += 6; size_t x = 0; while (*np && *np != '"' && x < 120) name[x++] = *np++; name[x] = 0; }
                    const char *fp = strstr(line, "filename=\"");
                    if (fp && fp < hdrStart + hdrLen) {
                        hasFilename = 1;
                        fp += 10; size_t x = 0;
                        while (*fp && *fp != '"' && x < 240) fname[x++] = *fp++;
                        fname[x] = 0;
                    }
                } else if (!strncasecmp(line, "Content-Type:", 13)) {
                    const char *tp = line + 13;
                    while (*tp == ' ') tp++;
                    size_t x = 0;
                    while (*tp && *tp != '\r' && *tp != '\n' && x < 120) ftype[x++] = *tp++;
                    ftype[x] = 0;
                }
            }
        }
        if (name[0]) {
            if (hasFilename && !fname[0]) {
                Val one = varr(I->a);
                arr_push(I->a, one.arr, "name", vstr(I->a, ""));
                arr_push(I->a, one.arr, "type", vstr(I->a, ""));
                arr_push(I->a, one.arr, "tmp_name", vstr(I->a, ""));
                arr_push(I->a, one.arr, "size", vnum(0));
                arr_push(I->a, one.arr, "error", vnum(4));
                arr_push(I->a, files.arr, name, one);
            } else if (fname[0]) {
                const char *rd = (I->req && I->req->root && I->req->root[0]) ? I->req->root : ".";
                char upd[600];
                snprintf(upd, sizeof upd, "%s/uploads", rd);
                mkdir(upd, 0777);
                char path[900];
                snprintf(path, sizeof path, "%s/.tmp-%d-%s", upd, rand(), fname);
                FILE *f = fopen(path, "wb");
                if (f) { fwrite(body + dataStart, 1, dataLen, f); fclose(f); }
                Val one = varr(I->a);
                arr_push(I->a, one.arr, "name", vstr(I->a, fname));
                arr_push(I->a, one.arr, "type", vstr(I->a, ftype));
                arr_push(I->a, one.arr, "tmp_name", vstr(I->a, path));
                arr_push(I->a, one.arr, "size", vnum((double)dataLen));
                arr_push(I->a, one.arr, "error", vnum(0));
                arr_push(I->a, files.arr, name, one);
            } else {
                arr_push(I->a, post.arr, name, vstrn(I->a, body + dataStart, dataLen));
            }
        }
        i = dataEnd;
    }
    var_set(I, "_POST", post);
    var_set(I, "_FILES", files);
}

char *php_run(const char *src, size_t srclen, const PhpReq *req, char **outHeaders) {
    if (!src) { if (outHeaders) *outHeaders = NULL; return NULL; }
    if (outHeaders) *outHeaders = NULL;
    Arena arena = {0};
    Intp *I = (Intp *)ar_alloc(&arena, sizeof(Intp));
    memset(I, 0, sizeof(Intp));
    I->a = &arena;
    I->req = req;
    I->t0 = time(NULL);
    buf_init(&I->out);
    buf_init(&I->headers);
    if (req && req->root) snprintf(I->curdir, sizeof I->curdir, "%s", req->root);
    else snprintf(I->curdir, sizeof I->curdir, ".");

    parse_kv(I, req && req->query ? req->query : "", req && req->query ? strlen(req->query) : 0, "_GET");
    const char *ct = req && req->content_type ? req->content_type : "";
    if (strstr(ct, "multipart/form-data")) {
        var_set(I, "_POST", varr(&arena));
        var_set(I, "_FILES", varr(&arena));
        size_t plen = 0;
    if (req && req->post) plen = req->post_len ? req->post_len : strlen(req->post);
    if (req && req->post && plen) parse_multipart(I, req->post, plen, ct);
    } else {
        size_t pl = 0;
        if (req && req->post) pl = req->post_len ? req->post_len : strlen(req->post);
        parse_kv(I, req && req->post ? req->post : "", pl, "_POST");
        var_set(I, "_FILES", varr(&arena));
    }
    {
        Val all = varr(&arena);
        Val g = var_get(I, "_GET");
        Val p = var_get(I, "_POST");
        if (g.t == 3 && g.arr) for (int i = 0; i < g.arr->len; i++) arr_push(&arena, all.arr, g.arr->keys[i], g.arr->vals[i]);
        if (p.t == 3 && p.arr) for (int i = 0; i < p.arr->len; i++) arr_push(&arena, all.arr, p.arr->keys[i], p.arr->vals[i]);
        var_set(I, "_REQUEST", all);
        Val srv = varr(&arena);
        arr_push(&arena, srv.arr, "PHP_SELF", vstr(&arena, req && req->path ? req->path : "/index.php"));
        arr_push(&arena, srv.arr, "DOCUMENT_ROOT", vstr(&arena, I->curdir));
        arr_push(&arena, srv.arr, "SERVER_SOFTWARE", vstr(&arena, "OVO-AI/1.12"));
        arr_push(&arena, srv.arr, "REQUEST_METHOD", vstr(&arena, req && req->method ? req->method : "GET"));
        arr_push(&arena, srv.arr, "REQUEST_URI", vstr(&arena, req && req->path ? req->path : "/"));
        var_set(I, "_SERVER", srv);
    }

    exec_source(I, src, srclen);
    sess_save(I);

    char *result = strdup(I->out.p ? I->out.p : "");
    if (outHeaders) *outHeaders = I->headers.len ? strdup(I->headers.p) : NULL;
    free(I->out.p);
    free(I->headers.p);
    ar_free(&arena);
    return result;
}
