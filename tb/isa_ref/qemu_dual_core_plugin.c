/*
 * QEMU 9.x TCG plugin for Dual-Core SMP Differential Verification (Scheme B).
 * Emits per-CPU retired instruction + full 32-GPR post-commit state to
 * separate JSONL files (out_c0=..., out_c1=...) for lockstep/replay comparison
 * against dual-core MESI RTL traces.
 */
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#include <glib.h>
#include <qemu-plugin.h>

QEMU_PLUGIN_EXPORT int qemu_plugin_version = QEMU_PLUGIN_VERSION;

#define MAX_CPUS 2

typedef struct {
    uint64_t pc;
    uint32_t instr;
} InsnInfo;

typedef struct {
    bool valid;
    uint64_t pc;
    uint32_t instr;
    uint64_t seq;
    FILE *fp;
    struct qemu_plugin_register *gpr_handles[32];
    bool regs_ready;
} CpuState;

static CpuState cpus[MAX_CPUS];
static char *out_paths[MAX_CPUS];
static uint64_t max_records = 500000;
static GMutex lock;

static int parse_gpr_index(const char *name)
{
    static const char *const abi_names[32] = {
        "zero", "at", "v0", "v1", "a0", "a1", "a2", "a3",
        "t0", "t1", "t2", "t3", "t4", "t5", "t6", "t7",
        "s0", "s1", "s2", "s3", "s4", "s5", "s6", "s7",
        "t8", "t9", "k0", "k1", "gp", "sp", "fp", "ra"
    };
    if (!name) return -1;
    if (name[0] == 'r' && name[1] >= '0' && name[1] <= '9') {
        int idx = 0;
        const char *p = name + 1;
        while (*p >= '0' && *p <= '9') {
            idx = idx * 10 + (*p - '0');
            ++p;
        }
        if (*p == '\0' && idx >= 0 && idx < 32) return idx;
    }
    if (strcmp(name, "s8") == 0) return 30;
    for (int i = 0; i < 32; ++i) {
        if (strcmp(name, abi_names[i]) == 0) return i;
    }
    return -1;
}

static void vcpu_init(qemu_plugin_id_t id, unsigned int cpu_index)
{
    (void)id;
    if (cpu_index >= MAX_CPUS) return;
    g_autoptr(GArray) list = qemu_plugin_get_registers();
    g_mutex_lock(&lock);
    for (guint i = 0; i < list->len; ++i) {
        qemu_plugin_reg_descriptor *desc =
            &g_array_index(list, qemu_plugin_reg_descriptor, i);
        int idx = parse_gpr_index(desc->name);
        if (idx >= 0 && idx < 32 && !cpus[cpu_index].gpr_handles[idx]) {
            cpus[cpu_index].gpr_handles[idx] = desc->handle;
        }
    }
    cpus[cpu_index].regs_ready = true;
    g_mutex_unlock(&lock);
}

static void flush_pending(unsigned int cpu_index)
{
    CpuState *c = &cpus[cpu_index];
    if (!c->valid || !c->fp || c->seq >= max_records) {
        c->valid = false;
        return;
    }
    uint32_t gprs[32];
    memset(gprs, 0, sizeof(gprs));
    if (c->regs_ready) {
        g_autoptr(GByteArray) buf = g_byte_array_new();
        for (int i = 1; i < 32; ++i) {
            if (!c->gpr_handles[i]) continue;
            g_byte_array_set_size(buf, 0);
            int sz = qemu_plugin_read_register(c->gpr_handles[i], buf);
            if (sz >= 4) {
                uint32_t val = 0;
                memcpy(&val, buf->data, 4);
                gprs[i] = val;
            }
        }
    }
    fprintf(c->fp, "{\"cpu\":%u,\"seq\":%" PRIu64 ",\"pc\":\"%08" PRIx64 "\",\"instr\":\"%08x\",\"gprs\":[",
            cpu_index, c->seq, c->pc & 0xFFFFFFFFULL, c->instr);
    for (int i = 0; i < 32; ++i) {
        fprintf(c->fp, "%s\"%08x\"", i ? "," : "", gprs[i]);
    }
    fprintf(c->fp, "]}\n");
    c->seq++;
    c->valid = false;
}

static void vcpu_insn_exec(unsigned int cpu_index, void *userdata)
{
    InsnInfo *info = (InsnInfo *)userdata;
    if (cpu_index >= MAX_CPUS) return;
    g_mutex_lock(&lock);
    flush_pending(cpu_index);
    cpus[cpu_index].pc = info->pc;
    cpus[cpu_index].instr = info->instr;
    cpus[cpu_index].valid = true;
    g_mutex_unlock(&lock);
}

static void vcpu_tb_trans(qemu_plugin_id_t id, struct qemu_plugin_tb *tb)
{
    (void)id;
    size_t n = qemu_plugin_tb_n_insns(tb);
    for (size_t i = 0; i < n; ++i) {
        struct qemu_plugin_insn *insn = qemu_plugin_tb_get_insn(tb, i);
        InsnInfo *info = g_new0(InsnInfo, 1);
        info->pc = qemu_plugin_insn_vaddr(insn);
        uint32_t raw = 0;
        if (qemu_plugin_insn_size(insn) >= 4) {
            qemu_plugin_insn_data(insn, &raw, 4);
        }
        info->instr = raw;
        qemu_plugin_register_vcpu_insn_exec_cb(
            insn, vcpu_insn_exec, QEMU_PLUGIN_CB_R_REGS, info);
    }
}

static void plugin_exit(qemu_plugin_id_t id, void *p)
{
    (void)id;
    (void)p;
    g_mutex_lock(&lock);
    for (unsigned int i = 0; i < MAX_CPUS; ++i) {
        if (cpus[i].fp) {
            fflush(cpus[i].fp);
            fclose(cpus[i].fp);
            cpus[i].fp = NULL;
        }
    }
    g_mutex_unlock(&lock);
}

QEMU_PLUGIN_EXPORT int qemu_plugin_install(qemu_plugin_id_t id,
                                           const qemu_info_t *info,
                                           int argc, char **argv)
{
    (void)info;
    g_mutex_init(&lock);
    for (int i = 0; i < argc; ++i) {
        if (g_str_has_prefix(argv[i], "out_c0=")) {
            out_paths[0] = g_strdup(argv[i] + 7);
        } else if (g_str_has_prefix(argv[i], "out_c1=")) {
            out_paths[1] = g_strdup(argv[i] + 7);
        } else if (g_str_has_prefix(argv[i], "max_records=")) {
            max_records = g_ascii_strtoull(argv[i] + 12, NULL, 10);
        }
    }
    for (unsigned int i = 0; i < MAX_CPUS; ++i) {
        if (out_paths[i]) {
            cpus[i].fp = fopen(out_paths[i], "w");
            if (!cpus[i].fp) {
                fprintf(stderr, "qemu_dual_core_plugin: failed to open %s\n", out_paths[i]);
                return -1;
            }
        }
    }
    qemu_plugin_register_vcpu_init_cb(id, vcpu_init);
    qemu_plugin_register_vcpu_tb_trans_cb(id, vcpu_tb_trans);
    qemu_plugin_register_atexit_cb(id, plugin_exit, NULL);
    return 0;
}
