#ifndef NIXOS_SUPPORT_POSIX_H
#define NIXOS_SUPPORT_POSIX_H
#include <arpa/inet.h>
#include <errno.h>
#include <fcntl.h>
#include <netinet/in.h>
#include <stdbool.h>
#include <string.h>
#include <sys/file.h>
#include <sys/socket.h>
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

static inline bool nixosSendUdpBroadcast(const char *ipv4, int port, const unsigned char *data, int length) {
    if (!ipv4 || !data || length <= 0 || port <= 0 || port > 65535) return false;
    struct sockaddr_in addr;
    memset(&addr, 0, sizeof(addr));
    addr.sin_family = AF_INET;
    addr.sin_port = htons((uint16_t)port);
    if (inet_pton(AF_INET, ipv4, &addr.sin_addr) != 1) return false;
    int fd = socket(AF_INET, SOCK_DGRAM, 0);
    if (fd < 0) return false;
    int broadcast = 1;
    if (setsockopt(fd, SOL_SOCKET, SO_BROADCAST, &broadcast, sizeof(broadcast)) != 0) {
        close(fd);
        return false;
    }
    ssize_t sent = sendto(fd, data, (size_t)length, 0, (struct sockaddr *)&addr, sizeof(addr));
    close(fd);
    return sent == (ssize_t)length;
}
#endif
