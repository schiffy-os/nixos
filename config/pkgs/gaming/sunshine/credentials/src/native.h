#ifndef NIXOS_SUNSHINE_CREDENTIALS_H
#define NIXOS_SUNSHINE_CREDENTIALS_H
#ifndef _GNU_SOURCE
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <fcntl.h>
#include <pwd.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <unistd.h>

static inline int sunshineReadDescriptor(int descriptor, unsigned char *out, int limit) {
    if (descriptor < 0 || !out || limit < 0) return -2;
    int total = 0;
    unsigned char buffer[4096];
    while (total <= limit) {
        ssize_t count = read(descriptor, buffer, sizeof(buffer));
        if (count == 0) {
            explicit_bzero(buffer, sizeof(buffer));
            return total;
        }
        if (count < 0) {
            if (errno == EINTR) continue;
            explicit_bzero(buffer, sizeof(buffer));
            return -2;
        }
        if (count > (ssize_t)(limit - total)) {
            explicit_bzero(buffer, sizeof(buffer));
            return -3;
        }
        memcpy(out + total, buffer, (size_t)count);
        total += (int)count;
    }
    explicit_bzero(buffer, sizeof(buffer));
    return -3;
}

static inline int sunshineReadStdin(unsigned char *out, int limit) {
    return sunshineReadDescriptor(STDIN_FILENO, out, limit);
}

static inline int sunshineOpenStoreDir(const char *path) {
    if (!path || path[0] != '/') return -2;
    int current = open("/", O_RDONLY | O_DIRECTORY | O_CLOEXEC);
    if (current < 0) return -1;
    const char *cursor = path + 1;
    while (*cursor != '\0') {
        const char *slash = strchr(cursor, '/');
        size_t partLen = slash ? (size_t)(slash - cursor) : strlen(cursor);
        if (partLen == 0 || partLen >= 256 ||
            (partLen == 1 && cursor[0] == '.') ||
            (partLen == 2 && cursor[0] == '.' && cursor[1] == '.')) {
            close(current);
            return -2;
        }
        char part[256];
        memcpy(part, cursor, partLen);
        part[partLen] = '\0';
        if (mkdirat(current, part, 0700) != 0 && errno != EEXIST) {
            close(current);
            return -3;
        }
        int child = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        if (child < 0) {
            close(current);
            return -2;
        }
        struct stat info;
        bool safe = fstat(child, &info) == 0 &&
            (info.st_uid == 0 || info.st_uid == getuid()) &&
            (info.st_mode & 0022) == 0;
        close(current);
        current = child;
        if (!safe) {
            close(current);
            return -2;
        }
        if (!slash) break;
        cursor = slash + 1;
    }
    struct stat info;
    if (fstat(current, &info) != 0 || info.st_uid != getuid() || fchmod(current, 0700) != 0) {
        close(current);
        return -4;
    }
    return current;
}

static inline int sunshineAcquireLock(int dirfd) {
    if (dirfd < 0) return -1;
    int fd = openat(dirfd, ".credentials.lock", O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    struct stat info;
    if (fstat(fd, &info) != 0 || !S_ISREG(info.st_mode) || info.st_uid != getuid() ||
        info.st_nlink != 1 || (info.st_mode & 0077) != 0) {
        close(fd);
        return -1;
    }
    while (flock(fd, LOCK_EX) < 0) {
        if (errno == EINTR) continue;
        close(fd);
        return -1;
    }
    return fd;
}

static inline bool sunshineVerifySameDir(int descriptor, const char *path) {
    if (descriptor < 0 || !path) return false;
    struct stat opened;
    struct stat named;
    return fstat(descriptor, &opened) == 0 &&
        lstat(path, &named) == 0 &&
        named.st_ino == opened.st_ino &&
        named.st_dev == opened.st_dev;
}

static inline int sunshineReadCredentialsFile(int dirfd, unsigned char *out, int limit) {
    if (dirfd < 0 || !out || limit < 0) return -1;
    int file = openat(dirfd, "credentials.json", O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (file < 0) {
        return (errno == ENOENT) ? -4 : -1;
    }
    struct stat info;
    if (fstat(file, &info) != 0 || !S_ISREG(info.st_mode) || info.st_uid != getuid() ||
        info.st_nlink != 1 || (info.st_mode & 0077) != 0) {
        close(file);
        return -1;
    }
    int count = sunshineReadDescriptor(file, out, limit);
    close(file);
    return count;
}

static inline bool sunshineReplaceCredentialsFile(int dirfd, const unsigned char *data, int length) {
    if (dirfd < 0 || !data || length < 0) return false;
    char tmpName[64];
    snprintf(tmpName, sizeof(tmpName), ".credentials.tmp.%ld", (long)getpid());
    unlinkat(dirfd, tmpName, 0);
    int file = openat(dirfd, tmpName, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (file < 0) return false;
    int written = 0;
    while (written < length) {
        ssize_t n = write(file, data + written, (size_t)(length - written));
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) {
            close(file);
            unlinkat(dirfd, tmpName, 0);
            return false;
        }
        written += (int)n;
    }
    bool ok = fsync(file) == 0;
    if (close(file) != 0) ok = false;
    if (ok && renameat(dirfd, tmpName, dirfd, "credentials.json") != 0) ok = false;
    if (!ok) {
        unlinkat(dirfd, tmpName, 0);
        return false;
    }
    (void)fsync(dirfd);
    return true;
}

static inline int sunshineReadLegacyState(int dirfd, unsigned char *out, int limit) {
    if (dirfd < 0 || !out || limit < 0) return -1;
    int file = openat(dirfd, "sunshine_state.json", O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (file < 0) {
        return (errno == ENOENT) ? -4 : -1;
    }
    struct stat info;
    if (fstat(file, &info) != 0 || !S_ISREG(info.st_mode) || info.st_uid != getuid() ||
        info.st_nlink != 1 || (info.st_mode & 0022) != 0) {
        close(file);
        return -1;
    }
    int count = sunshineReadDescriptor(file, out, limit);
    close(file);
    return count;
}

static inline void sunshineCloseDescriptor(int descriptor) {
    if (descriptor >= 0) close(descriptor);
}

static inline bool sunshinePrepareProcess(void) {
    struct rlimit limit = { 0, 0 };
    if (setrlimit(RLIMIT_CORE, &limit) != 0) return false;
    umask(0077);
    return true;
}

static inline int sunshineAccountMatchesCurrentUid(const char *username) {
    if (!username || username[0] == '\0') return 0;
    struct passwd account;
    struct passwd *found = NULL;
    char buffer[16384];
    if (getpwnam_r(username, &account, buffer, sizeof(buffer), &found) != 0) return -1;
    if (!found || getuid() != account.pw_uid) return 0;
    return 1;
}
#endif
