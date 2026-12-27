#ifndef NIXOS_CREDENTIAL_STORAGE_H
#define NIXOS_CREDENTIAL_STORAGE_H
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>
#if defined(__linux__)
#include <shadow.h>
#endif

static inline bool credentialRootDirectory(const char *path) {
    struct stat info;
    return path && lstat(path, &info) == 0 && S_ISDIR(info.st_mode)
        && info.st_uid == 0 && (info.st_mode & 0022) == 0;
}

static inline int credentialOpenPrivateDir(const char *path) {
    if (!path || path[0] != '/') return -1;
    uid_t owner = geteuid();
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
            return -1;
        }
        char part[256];
        memcpy(part, cursor, partLen);
        part[partLen] = '\0';
        bool isLeaf = (slash == NULL);
        if (isLeaf) {
            if (mkdirat(current, part, 0700) != 0 && errno != EEXIST) {
                close(current);
                return -1;
            }
        }
        int child = openat(current, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
        close(current);
        if (child < 0) return -1;
        struct stat info;
        bool safe = fstat(child, &info) == 0 && S_ISDIR(info.st_mode)
            && (info.st_uid == 0 || info.st_uid == owner)
            && (info.st_mode & 0022) == 0;
        if (!safe) {
            close(child);
            return -1;
        }
        if (isLeaf) {
            if (info.st_uid != owner || fchmod(child, 0700) != 0) {
                close(child);
                return -1;
            }
        }
        current = child;
        if (!slash) break;
        cursor = slash + 1;
    }
    return current;
}

static inline int credentialAcquireLock(int dirfd, const char *lockName) {
    if (dirfd < 0 || !lockName || lockName[0] == '\0' || strchr(lockName, '/') != NULL) return -1;
    uid_t owner = geteuid();
    int fd = openat(dirfd, lockName, O_CREAT | O_RDWR | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return -1;
    struct stat info;
    if (fstat(fd, &info) != 0 || !S_ISREG(info.st_mode) || info.st_uid != owner
        || info.st_nlink != 1 || (info.st_mode & 0077) != 0) {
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

static inline bool credentialVerifySameDir(int dirfd, const char *path) {
    if (dirfd < 0 || !path) return false;
    struct stat opened;
    struct stat named;
    return fstat(dirfd, &opened) == 0 && lstat(path, &named) == 0
        && opened.st_ino == named.st_ino && opened.st_dev == named.st_dev;
}

static inline int credentialReadRegularChild(int dirfd, const char *name, unsigned char *out, int limit) {
    if (dirfd < 0 || !name || !out || limit < 0 || strchr(name, '/') != NULL) return -1;
    uid_t owner = geteuid();
    int fd = openat(dirfd, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    if (fd < 0) {
        return (errno == ENOENT) ? -4 : -1;
    }
    struct stat info;
    if (fstat(fd, &info) != 0 || !S_ISREG(info.st_mode) || info.st_uid != owner
        || info.st_nlink != 1 || (info.st_mode & 0077) != 0) {
        close(fd);
        return -1;
    }
    int total = 0;
    unsigned char buffer[4096];
    while (total <= limit) {
        ssize_t count = read(fd, buffer, sizeof(buffer));
        if (count == 0) {
            memset(buffer, 0, sizeof(buffer));
            close(fd);
            return total;
        }
        if (count < 0) {
            if (errno == EINTR) continue;
            memset(buffer, 0, sizeof(buffer));
            close(fd);
            return -2;
        }
        if (count > (ssize_t)(limit - total)) {
            memset(buffer, 0, sizeof(buffer));
            close(fd);
            return -3;
        }
        memcpy(out + total, buffer, (size_t)count);
        total += (int)count;
    }
    memset(buffer, 0, sizeof(buffer));
    close(fd);
    return -3;
}

static inline bool credentialReplaceRegularChild(int dirfd, const char *name, const unsigned char *data, int length) {
    if (dirfd < 0 || !name || !data || length < 0 || strchr(name, '/') != NULL) return false;
    char tmpName[128];
    snprintf(tmpName, sizeof(tmpName), ".secret.tmp.%ld", (long)getpid());
    unlinkat(dirfd, tmpName, 0);
    int fd = openat(dirfd, tmpName, O_CREAT | O_EXCL | O_WRONLY | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (fd < 0) return false;
    int written = 0;
    while (written < length) {
        ssize_t n = write(fd, data + written, (size_t)(length - written));
        if (n < 0 && errno == EINTR) continue;
        if (n <= 0) {
            close(fd);
            unlinkat(dirfd, tmpName, 0);
            return false;
        }
        written += (int)n;
    }
    bool ok = fsync(fd) == 0;
    if (close(fd) != 0) ok = false;
    if (ok && renameat(dirfd, tmpName, dirfd, name) != 0) ok = false;
    if (!ok) {
        unlinkat(dirfd, tmpName, 0);
        return false;
    }
    (void)fsync(dirfd);
    return true;
}

static inline bool credentialRemoveRegularChild(int dirfd, const char *name) {
    if (dirfd < 0 || !name || strchr(name, '/') != NULL) return false;
    if (unlinkat(dirfd, name, 0) != 0 && errno != ENOENT) return false;
    (void)fsync(dirfd);
    return true;
}

static inline void credentialCloseFd(int fd) {
    if (fd >= 0) close(fd);
}

static inline bool credentialPublicMarkerValid(const char *path) {
    struct stat info;
    return path && lstat(path, &info) == 0 && S_ISREG(info.st_mode)
        && info.st_uid == 0 && (info.st_mode & 07777) == 0644 && info.st_nlink == 1;
}

static inline int credentialPublicMarkerCreate(const char *path) {
    if (!path) return -1;
    int marker = open(path, O_WRONLY | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0644);
    if (marker < 0) return -1;
    int changed = fchmod(marker, 0644);
    close(marker);
    return changed == 0 ? 0 : -2;
}

typedef struct AccountHashStorage {
    char *buffer;
    const char *hash;
} AccountHashStorage;

static inline void accountHashRelease(AccountHashStorage *account) {
    if (!account) return;
    free(account->buffer);
    free(account);
}

static inline bool accountHashSupported(void) {
#if defined(__linux__)
    return true;
#else
    return false;
#endif
}

static inline AccountHashStorage *accountHashRead(const char *user) {
#if defined(__linux__)
    AccountHashStorage *account = calloc(1, sizeof(*account));
    if (!account) return NULL;
    for (size_t capacity = 1024; capacity <= 1048576; capacity *= 2) {
        char *buffer = realloc(account->buffer, capacity);
        if (!buffer) break;
        account->buffer = buffer;
        struct spwd entry, *found = NULL;
        int status = getspnam_r(user, &entry, buffer, capacity, &found);
        if (status == ERANGE) continue;
        if (status == 0 && found && found->sp_pwdp) {
            account->hash = found->sp_pwdp;
            return account;
        }
        break;
    }
    accountHashRelease(account);
#else
    (void)user;
#endif
    return NULL;
}

static inline const char *accountHashValue(AccountHashStorage *account) {
    return account && account->hash ? account->hash : "";
}
#endif
