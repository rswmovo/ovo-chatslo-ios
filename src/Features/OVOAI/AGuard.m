#import "ACore.h"
#include <signal.h>
#include <setjmp.h>

static sigjmp_buf g_guardJmp;
static volatile sig_atomic_t g_guardOn = 0;
static volatile sig_atomic_t g_guardSig = 0;

int AFCrashGuardBegin(void) {
    g_guardSig = 0;
    g_guardOn = 1;
    return sigsetjmp(g_guardJmp, 1);
}
void AFCrashGuardEnd(void) { g_guardOn = 0; }
int AFCrashGuardSig(void) { return (int)g_guardSig; }
