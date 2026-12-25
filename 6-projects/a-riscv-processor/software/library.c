// GCC may call these four functions even if the program does not. "int table[50] = {0};"
// becomes a call to memset. Normally the C library has them, but there is none here.
#include <stddef.h>

// Without this line GCC would see "that loop is a memset" and make memset call itself.
#pragma GCC optimize ("no-tree-loop-distribute-patterns")

void *memset(void *to, int value, size_t n) {
    unsigned char *t = to;
    while (n--) *t++ = value;
    return to;
}

void *memcpy(void *to, const void *from, size_t n) {
    unsigned char *t = to;
    const unsigned char *f = from;
    while (n--) *t++ = *f++;
    return to;
}

void *memmove(void *to, const void *from, size_t n) {       // the two places may overlap
    unsigned char *t = to;
    const unsigned char *f = from;
    if (t <= f) while (n--) *t++ = *f++;
    else        while (n--) t[n] = f[n];
    return to;
}

int memcmp(const void *a, const void *b, size_t n) {
    const unsigned char *x = a, *y = b;
    for (; n; n--, x++, y++) if (*x != *y) return *x - *y;
    return 0;
}
