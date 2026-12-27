#ifndef NIXOS_SECURE_BOOT_FILES_H
#define NIXOS_SECURE_BOOT_FILES_H
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <fcntl.h>
#if defined(__linux__)
#include <linux/fs.h>
#endif
#include <signal.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#if defined(__linux__)
#include <sys/prctl.h>
#endif
#include <sys/resource.h>
#include <sys/stat.h>
#include <unistd.h>

static inline void keyFilesZero(void *memory, size_t size) {
#if defined(__linux__)
    explicit_bzero(memory, size);
#else
    volatile unsigned char *bytes = (volatile unsigned char *)memory;
    while (size-- > 0) *bytes++ = 0;
#endif
}

typedef struct KeySignalGuardStorage {
    sigset_t previous;
    bool active;
} KeySignalGuardStorage;

static inline void keySignalGuardClose(KeySignalGuardStorage *guard) {
    if (!guard || !guard->active) return;
    guard->active = false;
    sigprocmask(SIG_SETMASK, &guard->previous, NULL);
}

static inline void keySignalGuardRelease(KeySignalGuardStorage *guard) {
    if (!guard) return;
    keySignalGuardClose(guard);
    free(guard);
}

static inline KeySignalGuardStorage *keySignalGuardAcquire(void) {
    sigset_t blocked;
    sigemptyset(&blocked);
    sigaddset(&blocked, SIGINT);
    sigaddset(&blocked, SIGTERM);
    KeySignalGuardStorage *guard = (KeySignalGuardStorage *)calloc(1, sizeof(*guard));
    if (!guard) return NULL;
    if (sigprocmask(SIG_BLOCK, &blocked, &guard->previous) != 0) {
        free(guard);
        return NULL;
    }
    guard->active = true;
    return guard;
}

static inline bool keyFilesDisableDumps(void) {
    struct rlimit noCore = { 0, 0 };
#if defined(__linux__)
    return setrlimit(RLIMIT_CORE, &noCore) == 0 && prctl(PR_SET_DUMPABLE, 0, 0, 0, 0) == 0;
#else
    return setrlimit(RLIMIT_CORE, &noCore) == 0;
#endif
}

static inline bool keyFilesDirectoryValid(int descriptor) {
    struct stat info;
    return descriptor >= 0 && fstat(descriptor, &info) == 0 && S_ISDIR(info.st_mode) &&
        info.st_uid == 0 && (info.st_mode & 0022) == 0;
}

static inline int keyFilesOpenInitialDirectory(int initial) {
    int descriptor = initial < 0 ? open("/", O_RDONLY | O_DIRECTORY | O_CLOEXEC) : fcntl(initial, F_DUPFD_CLOEXEC, 3);
    if (!keyFilesDirectoryValid(descriptor)) {
        if (descriptor >= 0) close(descriptor);
        return -1;
    }
    return descriptor;
}

static inline int keyFilesStepDirectory(int descriptor, const char *part, bool create) {
    if (descriptor < 0 || !part) return -1;
    if (create) {
        if (mkdirat(descriptor, part, 0700) == 0) {
            if (fsync(descriptor) != 0) { close(descriptor); return -2; }
        } else if (errno != EEXIST) {
            close(descriptor);
            return -3;
        }
    }
    int child = openat(descriptor, part, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    close(descriptor);
    if (!keyFilesDirectoryValid(child)) {
        if (child >= 0) close(child);
        return -1;
    }
    return child;
}

static inline void keyFilesCloseDescriptor(int descriptor) {
    if (descriptor >= 0) close(descriptor);
}

static inline int keyFilesReadFd(int descriptor, unsigned char *out, int limit, int *outError) {
    if (outError) *outError = 0;
    if (descriptor < 0 || !out || limit <= 0) {
        if (outError) *outError = 1;
        return -1;
    }
    int total = 0;
    unsigned char chunk[8192];
    while (true) {
        ssize_t count = read(descriptor, chunk, sizeof(chunk));
        if (count < 0) {
            if (errno == EINTR) continue;
            keyFilesZero(chunk, sizeof(chunk));
            if (outError) *outError = 1;
            return -1;
        }
        if (count == 0) break;
        if (total > limit - (int)count) {
            keyFilesZero(chunk, sizeof(chunk));
            if (outError) *outError = 2;
            return -1;
        }
        memcpy(out + total, chunk, (size_t)count);
        total += (int)count;
    }
    keyFilesZero(chunk, sizeof(chunk));
    return total;
}

static inline int keyFilesReadStdin(unsigned char *out, int limit, int *outError) {
    return keyFilesReadFd(STDIN_FILENO, out, limit, outError);
}

static inline int keyFilesReadMember(int parent, const char *name, bool privateOnly, unsigned char *out, int limit, int *outError) {
    if (outError) *outError = 0;
    if (parent < 0 || !name || !out || limit <= 0) {
        if (outError) *outError = 10;
        return -1;
    }
    int descriptor = openat(parent, name, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC);
    struct stat info;
    if (descriptor < 0 || fstat(descriptor, &info) != 0) {
        if (descriptor >= 0) close(descriptor);
        if (outError) *outError = 10;
        return -1;
    }
    int mode = (int)(info.st_mode & 07777);
    bool permitted = mode == 0400 || mode == 0600 || (!privateOnly && (mode == 0444 || mode == 0644));
    if (!S_ISREG(info.st_mode) || info.st_uid != 0 || info.st_nlink != 1 || !permitted) {
        close(descriptor);
        if (outError) *outError = 11;
        return -1;
    }
    int readCount = keyFilesReadFd(descriptor, out, limit, outError);
    close(descriptor);
    if (readCount == 0 && (!outError || *outError == 0)) {
        if (outError) *outError = 12;
        return -1;
    }
    return readCount;
}

static inline bool keyFilesWriteFd(int descriptor, const unsigned char *data, int length) {
    if (descriptor < 0 || (!data && length > 0) || length < 0) return false;
    int offset = 0;
    while (offset < length) {
        ssize_t count = write(descriptor, data + offset, (size_t)(length - offset));
        if (count <= 0) {
            if (count < 0 && errno == EINTR) continue;
            return false;
        }
        offset += (int)count;
    }
    return true;
}

static inline bool keyFilesWriteStdout(const unsigned char *data, int length) {
    return keyFilesWriteFd(STDOUT_FILENO, data, length);
}

static inline bool keyFilesDestinationAbsent(int parent, const char *name) {
    struct stat existing;
    return parent >= 0 && name && fstatat(parent, name, &existing, AT_SYMLINK_NOFOLLOW) != 0 && errno == ENOENT;
}

static inline bool keyFilesCreateStagingRoot(int parent, const char *staged) {
    return parent >= 0 && staged && mkdirat(parent, staged, 0700) == 0;
}

static inline int keyFilesWriteStagedMember(int directory, const char *name, const unsigned char *data, int length) {
    if (directory < 0 || !name) return -1;
    int descriptor = openat(directory, name, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0600);
    if (descriptor < 0) return -1;
    if (!keyFilesWriteFd(descriptor, data, length)) {
        close(descriptor);
        return -2;
    }
    int synced = (fsync(descriptor) == 0 && fsync(directory) == 0) ? 0 : -3;
    close(descriptor);
    return synced;
}

static inline bool keyFilesPublishStaged(int parent, int stage, const char *staged, const char *name) {
#if defined(__linux__)
    return parent >= 0 && stage >= 0 && staged && name &&
        fsync(stage) == 0 && renameat2(parent, staged, parent, name, RENAME_NOREPLACE) == 0;
#elif defined(__APPLE__)
    return parent >= 0 && stage >= 0 && staged && name &&
        fsync(stage) == 0 && renameatx_np(parent, staged, parent, name, RENAME_EXCL) == 0;
#else
    (void)parent;
    (void)stage;
    (void)staged;
    (void)name;
    return false;
#endif
}

static inline bool keyFilesSyncDirectory(int descriptor) {
    return descriptor >= 0 && fsync(descriptor) == 0;
}

static inline void keyFilesRemoveStagedFile(int stage, const char *member) {
    if (stage >= 0 && member) unlinkat(stage, member, 0);
}

static inline void keyFilesRemoveStagedDirectory(int parent, const char *directory) {
    if (parent >= 0 && directory) unlinkat(parent, directory, AT_REMOVEDIR);
}
#endif
