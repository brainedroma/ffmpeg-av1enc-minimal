/* Compat POSIX->MSVC per il build win32 di libudfread (force-include solo
 * sui file che usano pread/pwrite/ssize_t/O_*). */
#ifndef _UDF_COMPAT_H_
#define _UDF_COMPAT_H_
#include <io.h>
#include <fcntl.h>
#ifndef O_RDONLY
#define O_RDONLY 0
#endif
#ifndef O_WRONLY
#define O_WRONLY 1
#endif
#ifndef O_RDWR
#define O_RDWR 2
#endif
#ifndef O_BINARY
#define O_BINARY 0
#endif
#ifndef pread
#define pread _pread
#endif
#ifndef pwrite
#define pwrite _pwrite
#endif
#endif
