#ifndef NIXOS_SUPPORT_POSIX_H
#define NIXOS_SUPPORT_POSIX_H
#include <errno.h>
#include <fcntl.h>
#include <stdbool.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

static inline int nixosOpenLockFile(const char *path, int mode) {
    return open(path, O_CREAT | O_RDWR | O_CLOEXEC, (mode_t)mode);
}

static inline int nixosFlock(int fd, bool blocking) {
    int op = blocking ? LOCK_EX : (LOCK_EX | LOCK_NB);
    while (flock(fd, op) < 0) {
        if (errno == EINTR) continue;
        return -1;
    }
    return 0;
}

static inline void nixosUnlockClose(int fd) {
    if (fd >= 0) {
        (void)flock(fd, LOCK_UN);
        close(fd);
    }
}

static inline void nixosSetUmask(unsigned int mask) {
    umask((mode_t)mask);
}

static inline int nixosExecvp(const char *file, char *const argv[]) {
    return execvp(file, argv);
}
#endif
