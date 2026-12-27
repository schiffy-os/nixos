#ifndef NIXOS_TEST_CPU_SET_H
#define NIXOS_TEST_CPU_SET_H
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <errno.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>

static inline int testCpuSetRead(char *out, int limit) {
    if (!out || limit <= 0) return -1;
    for (int capacity = 128; capacity <= 1048576; capacity *= 2) {
        cpu_set_t *bits = CPU_ALLOC(capacity);
        size_t bytes = CPU_ALLOC_SIZE(capacity);
        if (!bits) return -1;
        if (sched_getaffinity(0, bytes, bits) == 0) {
            int pos = 0;
            for (int cpu = 0; cpu < capacity; cpu++) {
                if (!CPU_ISSET_S(cpu, bytes, bits)) continue;
                int wrote = snprintf(out + pos, (size_t)(limit - pos), pos == 0 ? "%d" : ",%d", cpu);
                if (wrote < 0 || wrote >= limit - pos) {
                    CPU_FREE(bits);
                    return -1;
                }
                pos += wrote;
            }
            CPU_FREE(bits);
            return pos;
        }
        int error = errno;
        CPU_FREE(bits);
        if (error != EINVAL) break;
    }
    return -1;
}
#endif
