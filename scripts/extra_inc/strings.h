/* strings.h shim per MSVC (usato da bdnav/meta_parse.c). */
#ifndef _STRINGS_H_SHIM_
#define _STRINGS_H_SHIM_
#include <string.h>
#ifndef strcasecmp
#define strcasecmp _stricmp
#endif
#ifndef strncasecmp
#define strncasecmp _strnicmp
#endif
#ifndef bzero
#define bzero(s, n) memset((s), 0, (n))
#endif
#ifndef bcopy
#define bcopy(s, d, n) memmove((d), (s), (n))
#endif
#endif