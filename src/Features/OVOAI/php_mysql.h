#ifndef OVO_PHP_MYSQL_H
#define OVO_PHP_MYSQL_H
#include <stddef.h>
int  pm_connect(const char *host, int port, const char *user, const char *pass, const char *db, char **outErr);
void pm_close(int h);
int  pm_query(int h, const char *sql, char **outErr);
int  pm_nrows(int h);
int  pm_ncols(int h);
const char *pm_cell(int h, int row, int col);
const char *pm_colname(int h, int col);
long long pm_affected(int h);
long long pm_insert_id(int h);
const char *pm_error(int h);
char *pm_escape(int h, const char *s);
#endif
