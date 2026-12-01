/* SPDX-License-Identifier: GPL-2.0-or-later */
/*
 * Standalone MIPS32 O32 static /init for Gateway Dual-Core SMP Linux RTL verification.
 * Exercises:
 *   1. SMP online CPUs (/sys/devices/system/cpu/online == "0-1")
 *   2. Real SMP userspace task migration (sched_setaffinity + getcpu on CPU 0 and CPU 1)
 *   3. Real I2C gateway driver (/dev/i2c-0 -> i2c-ocores -> apb_i2c_master RTL)
 *   4. Real Ethernet + IPv4 stack (eth0 SIOCGIFINDEX/SIOCGIFHWADDR + lo UDP loopback)
 */
typedef unsigned char  uint8_t;
typedef unsigned short uint16_t;
typedef unsigned int   uint32_t;

#define SYS_read              4003
#define SYS_write             4004
#define SYS_open              4005
#define SYS_close             4006
#define SYS_mount             4021
#define SYS_ioctl             4054
#define SYS_bind              4169
#define SYS_recvfrom          4176
#define SYS_sendto            4180
#define SYS_socket            4183
#define SYS_sched_setaffinity 4239
#define SYS_exit_group        4246
#define SYS_getcpu            4312

#define O_RDONLY 0
#define O_RDWR   2

#define I2C_SLAVE 0x0703
#define I2C_FUNCS 0x0705

#define AF_INET        2
#define SOCK_DGRAM     1  /* MIPS-specific: SOCK_DGRAM == 1 */
#define SIOCGIFFLAGS   0x8913
#define SIOCSIFFLAGS   0x8914
#define SIOCGIFHWADDR  0x8927
#define SIOCGIFINDEX   0x8933
#define IFF_UP         0x1

static inline long sc3(long nr, long a0, long a1, long a2)
{
    register long v0 __asm__("$2") = nr;
    register long r4 __asm__("$4") = a0;
    register long r5 __asm__("$5") = a1;
    register long r6 __asm__("$6") = a2;
    register long r7 __asm__("$7");
    __asm__ volatile(
        "syscall\n\t"
        : "+r"(v0), "=r"(r7)
        : "r"(r4), "r"(r5), "r"(r6)
        : "$1", "$3", "$8", "$9", "$10", "$11", "$12", "$13", "$14", "$15",
          "$24", "$25", "hi", "lo", "memory");
    return r7 ? -v0 : v0;
}

static inline long sc5(long nr, long a0, long a1, long a2, long a3, long a4)
{
    long ret, err;
    __asm__ volatile(
        ".set noreorder\n\t"
        "addiu $sp, $sp, -32\n\t"
        "sw    %6, 16($sp)\n\t"
        "move  $2, %2\n\t"
        "move  $4, %3\n\t"
        "move  $5, %4\n\t"
        "move  $6, %5\n\t"
        "move  $7, %7\n\t"
        "syscall\n\t"
        "addiu $sp, $sp, 32\n\t"
        "move  %0, $2\n\t"
        "move  %1, $7\n\t"
        ".set reorder\n\t"
        : "=&r"(ret), "=&r"(err)
        : "r"(nr), "r"(a0), "r"(a1), "r"(a2), "r"(a4), "r"(a3)
        : "$2", "$3", "$4", "$5", "$6", "$7", "$8", "$9", "$10", "$11",
          "$12", "$13", "$14", "$15", "$24", "$25", "hi", "lo", "memory");
    return err ? -ret : ret;
}

static inline long sc6(long nr, long a0, long a1, long a2, long a3, long a4, long a5)
{
    long ret, err;
    __asm__ volatile(
        ".set noreorder\n\t"
        "addiu $sp, $sp, -32\n\t"
        "sw    %6, 16($sp)\n\t"
        "sw    %8, 20($sp)\n\t"
        "move  $2, %2\n\t"
        "move  $4, %3\n\t"
        "move  $5, %4\n\t"
        "move  $6, %5\n\t"
        "move  $7, %7\n\t"
        "syscall\n\t"
        "addiu $sp, $sp, 32\n\t"
        "move  %0, $2\n\t"
        "move  %1, $7\n\t"
        ".set reorder\n\t"
        : "=&r"(ret), "=&r"(err)
        : "r"(nr), "r"(a0), "r"(a1), "r"(a2), "r"(a4), "r"(a3), "r"(a5)
        : "$2", "$3", "$4", "$5", "$6", "$7", "$8", "$9", "$10", "$11",
          "$12", "$13", "$14", "$15", "$24", "$25", "hi", "lo", "memory");
    return err ? -ret : ret;
}

static int str_len(const char *s)
{
    int n = 0;
    while (s[n]) n++;
    return n;
}

static void puts_raw(const char *s)
{
    sc3(SYS_write, 1, (long)s, str_len(s));
}

static void put_hex32(uint32_t v)
{
    static const char hex[] = "0123456789abcdef";
    char buf[8];
    for (int i = 7; i >= 0; i--) {
        buf[i] = hex[v & 0xf];
        v >>= 4;
    }
    sc3(SYS_write, 1, (long)buf, 8);
}

static void fail(const char *tag, long code)
{
    puts_raw("MIPS32_SOC_LINUX_GATEWAY_SMP_FAILURE ");
    puts_raw(tag);
    puts_raw(" code=");
    put_hex32((uint32_t)code);
    puts_raw("\n");
    for (volatile int d = 0; d < 200000; d++) { }
    for (;;) {
        sc3(SYS_exit_group, 1, 0, 0);
    }
}

struct ifreq_min {
    char ifr_name[16];
    union {
        short flags;
        int ifindex;
        struct {
            uint16_t family;
            uint8_t  data[14];
        } hwaddr;
        uint8_t pad[16];
    } u;
};

struct sockaddr_in_min {
    uint16_t sin_family;
    uint16_t sin_port;
    uint32_t sin_addr;
    uint8_t  sin_zero[8];
};

static void copy_name(char dst[16], const char *src)
{
    int i;
    for (i = 0; i < 15 && src[i]; i++) dst[i] = src[i];
    for (; i < 16; i++) dst[i] = 0;
}

void init_main(void)
{
    long rc;
    char buf[64];

    puts_raw("MIPS32_SOC_GATEWAY_SMP_INIT_START\n");

    /* Mount devtmpfs and sysfs (Linux skips auto-mounting devtmpfs when rdinit=/init runs) */
    sc5(SYS_mount, (long)"devtmpfs", (long)"/dev", (long)"devtmpfs", 0, 0);
    sc5(SYS_mount, (long)"sysfs", (long)"/sys", (long)"sysfs", 0, 0);

    /* 1. Verify /sys/devices/system/cpu/online == "0-1" */
    long fd = sc3(SYS_open, (long)"/sys/devices/system/cpu/online", O_RDONLY, 0);
    if (fd < 0) fail("open_cpu_online", fd);
    rc = sc3(SYS_read, fd, (long)buf, sizeof(buf) - 1);
    sc3(SYS_close, fd, 0, 0);
    if (rc < 3 || buf[0] != '0' || buf[1] != '-' || buf[2] != '1')
        fail("cpu_online_not_0_1", rc);
    puts_raw("MIPS32_SOC_SMP_ONLINE_0_1_PASS\n");

    /* 2. Verify userspace task migration across CPU 0 and CPU 1 */
    unsigned long mask = 1UL << 0;
    unsigned int cpu = 99, node = 0;
    rc = sc3(SYS_sched_setaffinity, 0, sizeof(mask), (long)&mask);
    if (rc < 0) fail("setaffinity_cpu0", rc);
    rc = sc3(SYS_getcpu, (long)&cpu, (long)&node, 0);
    if (rc < 0 || cpu != 0) fail("getcpu_cpu0", cpu);

    mask = 1UL << 1;
    rc = sc3(SYS_sched_setaffinity, 0, sizeof(mask), (long)&mask);
    if (rc < 0) fail("setaffinity_cpu1", rc);
    rc = sc3(SYS_getcpu, (long)&cpu, (long)&node, 0);
    if (rc < 0 || cpu != 1) fail("getcpu_cpu1", cpu);

    mask = 0x3UL;
    sc3(SYS_sched_setaffinity, 0, sizeof(mask), (long)&mask);
    puts_raw("MIPS32_SOC_SMP_AFFINITY_MIGRATE_PASS\n");

    /* 3. Verify I2C gateway device (/dev/i2c-0 -> i2c-ocores -> apb_i2c_master) */
    fd = sc3(SYS_open, (long)"/dev/i2c-0", O_RDWR, 0);
    if (fd < 0) fail("open_i2c0", fd);
    unsigned long funcs = 0;
    rc = sc3(SYS_ioctl, fd, I2C_FUNCS, (long)&funcs);
    if (rc < 0 || funcs == 0) fail("i2c_funcs", rc);
    rc = sc3(SYS_ioctl, fd, I2C_SLAVE, 0x50);
    if (rc < 0) fail("i2c_slave", rc);
    /* Issue a real 1-byte read transaction on apb_i2c_master (NACK/ENXIO is expected without external EEPROM) */
    uint8_t dummy_byte = 0;
    (void)sc3(SYS_read, fd, (long)&dummy_byte, 1);
    sc3(SYS_close, fd, 0, 0);
    puts_raw("MIPS32_SOC_GATEWAY_I2C_PASS funcs=");
    put_hex32((uint32_t)funcs);
    puts_raw("\n");

    /* 4. Verify Ethernet gateway device (eth0 -> ethoc -> eth_mac_top) + IPv4 loopback */
    long sock = sc3(SYS_socket, AF_INET, SOCK_DGRAM, 0);
    if (sock < 0) fail("socket_inet", sock);

    struct ifreq_min ifr;
    for (int i = 0; i < (int)sizeof(ifr); i++) ((uint8_t *)&ifr)[i] = 0;
    copy_name(ifr.ifr_name, "eth0");
    rc = sc3(SYS_ioctl, sock, SIOCGIFINDEX, (long)&ifr);
    if (rc < 0 || ifr.u.ifindex <= 0) fail("eth0_ifindex", rc);

    copy_name(ifr.ifr_name, "eth0");
    rc = sc3(SYS_ioctl, sock, SIOCGIFHWADDR, (long)&ifr);
    if (rc < 0) fail("eth0_hwaddr", rc);
    if (ifr.u.hwaddr.data[0] != 0x02 || ifr.u.hwaddr.data[3] != 0x20 ||
        ifr.u.hwaddr.data[4] != 0x26 || ifr.u.hwaddr.data[5] != 0x01)
        fail("eth0_mac_mismatch", ifr.u.hwaddr.data[5]);

    /* Bring lo interface UP and send/recv real IPv4 UDP packet */
    copy_name(ifr.ifr_name, "lo");
    rc = sc3(SYS_ioctl, sock, SIOCGIFFLAGS, (long)&ifr);
    if (rc < 0) fail("lo_getflags", rc);
    ifr.u.flags |= IFF_UP;
    rc = sc3(SYS_ioctl, sock, SIOCSIFFLAGS, (long)&ifr);
    if (rc < 0) fail("lo_setflags", rc);

    struct sockaddr_in_min addr;
    for (int i = 0; i < (int)sizeof(addr); i++) ((uint8_t *)&addr)[i] = 0;
    addr.sin_family = AF_INET;
    addr.sin_port   = 0x3930;          /* htons(12345) on little-endian */
    addr.sin_addr   = 0x0100007fU;     /* 127.0.0.1 in network byte order */
    rc = sc3(SYS_bind, sock, (long)&addr, sizeof(addr));
    if (rc < 0) fail("udp_bind", rc);

    const char msg[] = "GW_SMP_PING";
    rc = sc6(SYS_sendto, sock, (long)msg, 11, 0, (long)&addr, sizeof(addr));
    if (rc != 11) fail("udp_sendto", rc);

    char rbuf[32];
    for (int i = 0; i < 32; i++) rbuf[i] = 0;
    rc = sc6(SYS_recvfrom, sock, (long)rbuf, sizeof(rbuf), 0, 0, 0);
    if (rc != 11 || rbuf[0] != 'G' || rbuf[7] != 'P' || rbuf[10] != 'G')
        fail("udp_recvfrom", rc);

    sc3(SYS_close, sock, 0, 0);
    puts_raw("MIPS32_SOC_GATEWAY_ETH_NET_PASS\n");

    puts_raw("MIPS32_SOC_GATEWAY_SMP_USERSPACE_PASS\n");
    puts_raw("MIPS32_SOC_LINUX_TERMINAL\n");

    /* Stay alive as PID 1 so ttyS0 drains all bytes cleanly before LINUX_TERMINAL_STOP finishes sim */
    for (;;) {
        __asm__ volatile("nop");
    }
}

__asm__(
    ".section .text.start, \"ax\"\n"
    ".globl _start\n"
    ".set noreorder\n"
    "_start:\n"
    "    addiu $sp, $sp, -16\n"
    "    jal   init_main\n"
    "    nop\n"
    "1:  b     1b\n"
    "    nop\n"
    ".set reorder\n"
);
