typedef enum ProbeState { PROBE_READY = 7 } ProbeState;
ProbeState inspect_name(const char *name);
typedef struct ProbeBufferStorage ProbeBufferStorage;
ProbeBufferStorage *probe_open(void);
void probe_close(ProbeBufferStorage *buffer);
int probe_read(ProbeBufferStorage *buffer, unsigned char *out, int capacity);
