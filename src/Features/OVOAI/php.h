#ifndef OVO_PHP_H
#define OVO_PHP_H
#include <stddef.h>

typedef struct {
    const char *query;         /* ?a=1&b=2 原始串 */
    const char *post;          /* 请求体（可含二进制） */
    size_t post_len;           /* 请求体长度，0 表示按字符串算 */
    const char *content_type;  /* 请求头 Content-Type */
    const char *cookie;        /* 请求头 Cookie */
    const char *root;          /* 站点根目录（session、上传落盘用） */
    const char *path;          /* 当前脚本相对路径，如 index.php */
    const char *method;        /* GET / POST */
} PhpReq;

/* HTTP 取页钩子，由宿主实现（iOS 里走 NSURLSession，支持 https） */
typedef char *(*PhpHttpFn)(const char *url, const char *post, const char *ctype,
                           const char *extraHeaders, int *status);
void php_set_http_hook(PhpHttpFn fn);

/* 跑一段 PHP（常用语法子集 + mysqli + curl + session + 上传），
   返回 malloc 出来的正文；outHeaders 返回额外的响应头（可能为 NULL）。 */
char *php_run(const char *src, size_t srclen, const PhpReq *req, char **outHeaders);
#endif
