/* glibc 2.38 renamed the strto* used by GCC 14's static libstdc++; Debian
   bookworm has glibc 2.36: forward the new names to the old functions */
#include <stdlib.h>
#ifdef __cplusplus
extern "C" {
#endif
long __isoc23_strtol(const char *s, char **e, int b) { return strtol(s, e, b); }
unsigned long __isoc23_strtoul(const char *s, char **e, int b) { return strtoul(s, e, b); }
long long __isoc23_strtoll(const char *s, char **e, int b) { return strtoll(s, e, b); }
unsigned long long __isoc23_strtoull(const char *s, char **e, int b) { return strtoull(s, e, b); }
#ifdef __cplusplus
}
#endif
