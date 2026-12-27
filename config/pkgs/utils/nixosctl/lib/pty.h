#ifndef NIXOS_PTY_PROCESS_H
#define NIXOS_PTY_PROCESS_H
#if defined(__linux__) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE 1
#endif
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdbool.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <termios.h>
#include <unistd.h>
#if defined(__APPLE__)
#include <util.h>
#else
#include <pty.h>
#endif

typedef struct PtyProcessStorage {
    int master;
    pid_t pid;
    bool reaped;
    int exitCode;
} PtyProcessStorage;

static inline void ptyClose(PtyProcessStorage *proc) {
    if (!proc) return;
    if (proc->master >= 0) {
        close(proc->master);
        proc->master = -1;
    }
    if (proc->pid > 0 && !proc->reaped) {
        kill(proc->pid, SIGKILL);
        int status = 0;
        while (waitpid(proc->pid, &status, 0) < 0 && errno == EINTR) {}
        proc->reaped = true;
    }
}

static inline void ptyRelease(PtyProcessStorage *proc) {
    if (!proc) return;
    ptyClose(proc);
    free(proc);
}

static inline PtyProcessStorage *ptyStart(const char *program, char *const argv[], char *const envp[]) {
    if (!program || !argv) return NULL;
    int master = -1;
    int slave = -1;
    if (openpty(&master, &slave, NULL, NULL, NULL) != 0) return NULL;
    int flags = fcntl(master, F_GETFD);
    if (flags >= 0) fcntl(master, F_SETFD, flags | FD_CLOEXEC);
    pid_t pid = fork();
    if (pid < 0) {
        close(master);
        close(slave);
        return NULL;
    }
    if (pid == 0) {
        close(master);
        setsid();
        (void)ioctl(slave, TIOCSCTTY, 0);
        if (dup2(slave, STDIN_FILENO) < 0 || dup2(slave, STDOUT_FILENO) < 0 || dup2(slave, STDERR_FILENO) < 0) {
            _exit(127);
        }
        if (slave > STDERR_FILENO) close(slave);
        if (envp) {
            execve(program, argv, envp);
        } else {
            execv(program, argv);
        }
        _exit(127);
    }
    close(slave);
    PtyProcessStorage *proc = calloc(1, sizeof(*proc));
    if (!proc) {
        close(master);
        kill(pid, SIGKILL);
        int status = 0;
        while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {}
        return NULL;
    }
    proc->master = master;
    proc->pid = pid;
    proc->reaped = false;
    proc->exitCode = -1;
    return proc;
}

static inline int ptyRead(PtyProcessStorage *proc, unsigned char *out, int capacity, int timeoutMs) {
    if (!proc || proc->master < 0 || !out || capacity <= 0) return -1;
    struct pollfd pfd = { proc->master, POLLIN, 0 };
    int ready = poll(&pfd, 1, timeoutMs);
    if (ready == 0) return 0;
    if (ready < 0) return errno == EINTR ? 0 : -1;
    if ((pfd.revents & POLLIN) == 0) return -1;
    ssize_t n = read(proc->master, out, (size_t)capacity);
    if (n > 0) return (int)n;
    if (n == 0) return -1;
    return (errno == EINTR || errno == EAGAIN) ? 0 : -1;
}

static inline int ptyWrite(PtyProcessStorage *proc, const unsigned char *data, int length, int timeoutMs) {
    if (!proc || proc->master < 0 || !data || length <= 0) return -1;
    struct pollfd pfd = { proc->master, POLLOUT, 0 };
    int ready = poll(&pfd, 1, timeoutMs);
    if (ready <= 0) return ready == 0 ? 0 : (errno == EINTR ? 0 : -1);
    ssize_t n = write(proc->master, data, (size_t)length);
    if (n > 0) return (int)n;
    return (n < 0 && (errno == EINTR || errno == EAGAIN)) ? 0 : -1;
}

static inline bool ptyEchoDisabled(PtyProcessStorage *proc) {
    if (!proc || proc->master < 0) return false;
    struct termios mode;
    if (tcgetattr(proc->master, &mode) != 0) return false;
    return (mode.c_lflag & (tcflag_t)ECHO) == 0;
}

static inline int ptyWaitExit(PtyProcessStorage *proc, int timeoutMs) {
    if (!proc || proc->pid <= 0) return -1;
    if (proc->reaped) return proc->exitCode;
    int waited = 0;
    while (waited <= timeoutMs) {
        int status = 0;
        pid_t r = waitpid(proc->pid, &status, WNOHANG);
        if (r == proc->pid) {
            proc->reaped = true;
            proc->exitCode = WIFEXITED(status) ? WEXITSTATUS(status) : 128 + WTERMSIG(status);
            return proc->exitCode;
        }
        if (r < 0 && errno != EINTR) return -1;
        if (waited >= timeoutMs) break;
        int step = timeoutMs - waited < 20 ? timeoutMs - waited : 20;
        struct pollfd none = { -1, 0, 0 };
        poll(&none, 0, step);
        waited += step;
    }
    return -1;
}
#endif
