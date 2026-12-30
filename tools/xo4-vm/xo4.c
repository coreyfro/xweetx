/*
 * OLPC XO-4 (Marvell MMP3), enough of it to run Open Firmware and Linux.
 * Addresses and interrupts: the device tree recorded on a real XO-4 (2026-11-09), Open Firmware sources, Linux mmp3.dtsi.
 * Private test tool of the XWEETX project. Written with AI help: not for submission to QEMU.
 *
 * SPDX-License-Identifier: GPL-2.0-or-later
 */
#include "qemu/osdep.h"
#include "qemu/units.h"
#include "qemu/log.h"
#include "qemu/timer.h"
#include "qapi/error.h"
#include "hw/core/boards.h"
#include "hw/core/irq.h"
#include "hw/core/qdev-properties.h"
#include "hw/core/qdev-clock.h"
#include "hw/core/sysbus.h"
#include "hw/char/serial-mm.h"
#include "hw/cpu/a9mpcore.h"
#include "hw/i2c/i2c.h"
#include "hw/i2c/bitbang_i2c.h"
#include "hw/sd/sd.h"
#include "hw/sd/sdhci.h"
#include "hw/ssi/ssi.h"
#include "hw/usb/chipidea.h"
#include "hw/usb/hcd-ehci.h"
#include "system/address-spaces.h"
#include "system/block-backend.h"
#include "system/blockdev.h"
#include "system/system.h"
#include "system/reset.h"
#include "system/rtc.h"
#include "system/runstate.h"
#include "ui/console.h"
#include "ui/surface.h"
#include "target/arm/cpu.h"
#include "target/arm/cpu-qom.h"
#include "target/arm/arm-powerctl.h"
#include "target/arm/cpregs.h"

#define TYPE_XO4_SOC "xo4-soc"
OBJECT_DECLARE_SIMPLE_TYPE(XO4, XO4_SOC)

#define IO_BASE 0xd4000000u
#define IO_SIZE 0x00300000u

typedef struct { XO4 *s; int n; QEMUTimer *t; qemu_irq irq; int64_t start; uint32_t base; uint32_t mm[3], sr, ier, plvr, plcr; bool on; } XTimer;

struct XO4 {
    SysBusDevice parent_obj;
    MemoryRegion io;
    uint64_t lvl; bool gicl[2]; qemu_irq cpuirq[2], *gicspi;   /* the older interrupt controller (ICU) works beside the GIC */
    uint32_t *reg;              /* everything not modelled: remembers what was written */
    uint8_t *seen;
    XTimer tm[3];
    uint32_t ccr, cmr, cer;
    uint32_t gpio_out[6], gpio_in[6], gpio_dir[6], gedr[6]; qemu_irq gpio_irq; QEMUTimer *dcont; bool frozen;
    SSIBus *spi; qemu_irq cs; uint8_t fifo[64]; unsigned fhead, fcount;
    QemuConsole *con;
    qemu_irq twsi_irq, ec_irq, mux17;
    I2CBus *i2c[5], *dcon_bus; bitbang_i2c_interface dcon; bool rx[5];
    uint8_t er[64], et[64], eq[64][2]; unsigned erh, erc, eth, etc, eqh, eqc; int ephase; bool eready; int edbg; int estuck;
};

static void ec_go(XO4 *s);
static void ec_ack(XO4 *s);
static void uart3_clock(bool on);
static uint32_t *R(XO4 *s, uint32_t off);
/* the lowest pending source that is enabled for the first core, or -1 */
static int icu_pend(XO4 *s)
{
    if (*R(s, 0x282110) & 1) return -1;
    for (int i = 0; i < 64; i++) if ((s->lvl >> i & 1) && (*R(s, 0x282000 + i * 4) & 0x20)) return i;
    return -1;
}
static void icu_upd(XO4 *s) { for (int c = 0; c < 2; c++) if (s->cpuirq[c]) qemu_set_irq(s->cpuirq[c], s->gicl[c] || (c == 0 && icu_pend(s) >= 0)); }
static void dev_irq(void *o, int n, int l) { XO4 *s = o; s->lvl = deposit64(s->lvl, n, 1, !!l); qemu_set_irq(s->gicspi[n], l); icu_upd(s); }
static void gic_out(void *o, int n, int l) { XO4 *s = o; s->gicl[n] = l; icu_upd(s); }
static uint32_t *R(XO4 *s, uint32_t off) { return &s->reg[off >> 2]; }

/* ---- timers: three counters with three matches each ---- */
static uint32_t tm_freq(XO4 *s, int n)
{
    static const uint32_t apb[8] = { 32768, 6500000, 3250000, 1625000, 26000000, 6500000, 6500000, 6500000 };
    uint32_t cfg = apb[(*R(s, 0x15024) >> 4) & 7];
    int cs = n == 0 ? s->ccr & 3 : n == 1 ? (s->ccr >> 2) & 7 : (s->ccr >> 5) & 3;
    if (cs == 0) return cfg;
    if (n == 2) return cs == 1 ? 1000 : 32768;
    return cs == 1 ? 32768 : cs == 2 ? 1000 : cfg;
}
static uint32_t tm_count(XTimer *t)
{
    if (!t->on) return t->base;
    return t->base + (uint32_t)muldiv64(qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL) - t->start, tm_freq(t->s, t->n), NANOSECONDS_PER_SECOND);
}
static void tm_arm(XTimer *t)
{
    uint32_t c = tm_count(t); uint64_t best = UINT64_MAX;
    qemu_set_irq(t->irq, (t->sr & t->ier) != 0);
    if (!t->on || !(t->ier & 7)) { timer_del(t->t); return; }
    for (int m = 0; m < 3; m++) {
        if (t->ier & (1 << m)) { uint32_t d = t->mm[m] - c; if (d == 0) d = 1; if (d < best) best = d; }
    }
    timer_mod(t->t, qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL) + muldiv64(best, NANOSECONDS_PER_SECOND, tm_freq(t->s, t->n)) + 1000);
}
static void tm_fire(void *o)
{
    XTimer *t = o; uint32_t c = tm_count(t); bool reload = false;
    for (int m = 0; m < 3; m++) {
        if ((t->ier & (1 << m)) && (int32_t)(c - t->mm[m]) >= 0 && c - t->mm[m] < 0x10000000) {
            t->sr |= 1 << m;
            if (!(t->s->cmr & (1 << t->n)) && t->plcr == m + 1) reload = true;
        }
    }
    if (reload) { t->start = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL); t->base = t->plvr; }
    tm_arm(t);
}
static uint32_t tm_read(XO4 *s, uint32_t a)
{
    XTimer *t;
    if (a >= 0x04 && a < 0x28) return s->tm[(a - 4) / 12].mm[((a - 4) % 12) / 4];
    if (a >= 0x28 && a < 0x34) return tm_count(&s->tm[(a - 0x28) / 4]);
    if (a >= 0x34 && a < 0x40) return s->tm[(a - 0x34) / 4].sr;
    if (a >= 0x40 && a < 0x4c) return s->tm[(a - 0x40) / 4].ier;
    if (a >= 0x4c && a < 0x58) return s->tm[(a - 0x4c) / 4].plvr;
    if (a >= 0x58 && a < 0x64) return s->tm[(a - 0x58) / 4].plcr;
    if (a >= 0xa4 && a < 0xb0) { t = &s->tm[(a - 0xa4) / 4]; return tm_count(t); }
    switch (a) { case 0: return s->ccr; case 0x84: return s->cer; case 0x88: return s->cmr; }
    return *R(s, 0x14000 + a);
}
static void tm_write(XO4 *s, uint32_t a, uint32_t v)
{
    if (a >= 0x04 && a < 0x28) { XTimer *t = &s->tm[(a - 4) / 12]; t->mm[((a - 4) % 12) / 4] = v; tm_arm(t); return; }
    if (a >= 0x40 && a < 0x4c) { XTimer *t = &s->tm[(a - 0x40) / 4]; t->ier = v & 7; tm_arm(t); return; }
    if (a >= 0x4c && a < 0x58) { s->tm[(a - 0x4c) / 4].plvr = v; return; }
    if (a >= 0x58 && a < 0x64) { s->tm[(a - 0x58) / 4].plcr = v & 3; return; }
    if (a >= 0x74 && a < 0x80) { XTimer *t = &s->tm[(a - 0x74) / 4]; t->sr &= ~v; tm_arm(t); return; }
    if (a >= 0xa4 && a < 0xb0) return;
    if (a == 0 || a == 0x84) {
        uint32_t cer = a ? v & 7 : s->cer, ccr = a ? s->ccr : v, oldccr = s->ccr;
        for (int n = 0; n < 3; n++) {                       /* touch only the counters that change: the others keep their exact time */
            XTimer *t = &s->tm[n]; bool on = cer & (1 << n); uint32_t c, f0, f1;
            s->ccr = oldccr; f0 = tm_freq(s, n); c = tm_count(t); s->ccr = ccr; f1 = tm_freq(s, n);
            if (on == t->on && f0 == f1) continue;
            t->base = on && !t->on ? t->plvr : c;           /* switching on restarts the count */
            t->start = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL); t->on = on; tm_arm(t);
        }
        s->ccr = ccr; s->cer = cer;
        return;
    }
    if (a == 0x88) { s->cmr = v; return; }
    *R(s, 0x14000 + a) = v;
}

/* ---- pins ---- */
static int bank(uint32_t a, int *b) { int hi = a >= 0x100; uint32_t x = a & 0xff; *b = (x % 12) / 4 + (hi ? 3 : 0); return x / 12; }
static uint32_t gpio_level(XO4 *s, int b) { return (s->gpio_out[b] & s->gpio_dir[b]) | (s->gpio_in[b] & ~s->gpio_dir[b]); }
static bool scr_update(void *o);
static void gpio_irq_upd(XO4 *s) { bool l = false; for (int b = 0; b < 6; b++) l |= s->gedr[b] != 0; qemu_set_irq(s->gpio_irq, l); }
static uint32_t gpio_en[2][6];                                  /* [0] rising, [1] falling edges wanted */
static void gpio_setin(XO4 *s, int pin, int v)
{
    int b = pin / 32; uint32_t m = 1u << (pin % 32), old = s->gpio_in[b] & m;
    s->gpio_in[b] = v ? s->gpio_in[b] | m : s->gpio_in[b] & ~m;
    if ((old && !v && (gpio_en[1][b] & m)) || (!old && v && (gpio_en[0][b] & m))) { s->gedr[b] |= m; gpio_irq_upd(s); }
}
/* the display controller chip finished loading (or unloading) a picture: state on pins 100/101, a low pulse on 126 */
static void dcon_done(void *o)
{
    XO4 *s = o; bool load = s->gpio_out[4] & (1u << (142 - 128));
    if (!load && !s->frozen) { scr_update(s); s->frozen = true; }
    gpio_setin(s, 100, 0); gpio_setin(s, 101, load ? 0 : 1); gpio_setin(s, 126, 0); gpio_setin(s, 126, 1);
    qemu_log_mask(LOG_UNIMP, "xo4: display %s at %" PRId64 " ms\n", load ? "live (shows what the computer draws)" : "FROZEN (keeps the last picture)", qemu_clock_get_ms(QEMU_CLOCK_VIRTUAL));
}
static uint32_t gpio_read(XO4 *s, uint32_t a)
{
    int b, r = bank(a, &b);
    if (r == 4 || r == 5) return gpio_en[r - 4][b];
    if (r == 6) return s->gedr[b];
    if (r == 0) return gpio_level(s, b);
    if (r == 1) return s->gpio_dir[b];
    return *R(s, 0x19000 + a);
}
static void gpio_write(XO4 *s, uint32_t a, uint32_t v)
{
    int b, r = bank(a, &b); uint32_t old1 = gpio_level(s, 1), o3 = s->gpio_out[3], o4 = s->gpio_out[4];
    switch (r) {
    case 1: s->gpio_dir[b] = v; break;
    case 2: s->gpio_out[b] |= v; break;
    case 3: s->gpio_out[b] &= ~v; break;
    case 7: s->gpio_dir[b] |= v; break;
    case 8: s->gpio_dir[b] &= ~v; break;
    case 4: case 5: gpio_en[r - 4][b] = v; break;
    case 6: s->gedr[b] &= ~v; gpio_irq_upd(s); break;
    case 9: gpio_en[0][b] |= v; break; case 10: gpio_en[0][b] &= ~v; break; case 11: gpio_en[1][b] |= v; break; case 12: gpio_en[1][b] &= ~v; break;
    default: *R(s, 0x19000 + a) = v;
    }
    if ((s->gpio_out[3] & ~o3) & (1u << (113 - 96))) ec_ack(s);
    if ((s->gpio_out[4] & ~o4) & (1u << (155 - 128))) ec_go(s);
    if ((s->gpio_out[4] ^ o4) & (1u << (142 - 128))) { if (s->gpio_out[4] & (1u << (142 - 128))) s->frozen = false; timer_mod(s->dcont, qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL) + 30 * SCALE_MS); }
    if (b == 5 && r != 6) {                                     /* 167 data, 168 clock: the display controller chip */
        uint32_t l = s->gpio_dir[5], o = s->gpio_out[5]; int sda = (l >> 7) & 1 ? (o >> 7) & 1 : 1, scl = (l >> 8) & 1 ? (o >> 8) & 1 : 1;
        bitbang_i2c_set(&s->dcon, 0, sda); bitbang_i2c_set(&s->dcon, 1, scl);
        s->gpio_in[5] = (s->gpio_in[5] & ~0x80u) | (bitbang_i2c_set(&s->dcon, 0, sda) ? 0x80 : 0);
    }
    if ((old1 ^ gpio_level(s, 1)) & (1 << (46 - 32))) qemu_set_irq(s->cs, !!(gpio_level(s, 1) & (1 << (46 - 32))));
}

/* ---- the port of the flash chip ---- */
static uint32_t ssp_read(XO4 *s, uint32_t a)
{
    if (a == 0x08) return 0x4 | (s->fcount ? 8 : 0) | (((s->fcount ? s->fcount - 1 : 15) & 15) << 12);
    if (a == 0x10) { uint8_t v; if (!s->fcount) return 0; v = s->fifo[s->fhead]; s->fhead = (s->fhead + 1) % 64; s->fcount--; return v; }
    return *R(s, 0x35000 + a);
}
static void ssp_write(XO4 *s, uint32_t a, uint32_t v)
{
    if (a == 0x10) { uint8_t r = ssi_transfer(s->spi, v & 0xff); if (s->fcount < 64) { s->fifo[(s->fhead + s->fcount) % 64] = r; s->fcount++; } return; }
    *R(s, 0x35000 + a) = v;
}

/* ---- interrupts 17 (five I2C controllers) shared through a small multiplexer: status 158, mask 170 ---- */
static void mux_upd(XO4 *s) { qemu_set_irq(s->mux17, (*R(s, 0x282158) & ~*R(s, 0x282170) & 0x1f) != 0); }
/* ---- I2C controllers ---- */
static int twsi_n(uint32_t a) { switch (a & ~0xfffu) { case 0x11000: return 0; case 0x31000: return 1; case 0x32000: return 2; case 0x33000: return 3; case 0x34000: return 4; } return -1; }
static void twsi_irqs(XO4 *s, int n, uint32_t b)
{
    uint32_t v = *R(s, b + 0x10), i = *R(s, b + 0x18); bool l = (v & 0x100 && i & 0x40) || (v & 0x200 && i & 0x80) || (v & 0x400 && i & 0x400);
    if (n == 0) { qemu_set_irq(s->twsi_irq, l); return; }
    *R(s, 0x282158) = deposit32(*R(s, 0x282158), n == 4 ? 4 : n - 1, 1, l); mux_upd(s);
}
static void twsi_go(XO4 *s, int n, uint32_t b, uint32_t v)
{
    uint32_t *isr = R(s, b + 0x18), *dbr = R(s, b + 8); bool nak = false;
    if (v & 1) {
        s->rx[n] = *dbr & 1;
        nak = i2c_start_transfer(s->i2c[n], (*dbr >> 1) & 0x7f, *dbr & 1) != 0;
        *isr |= 0x40;
    } else if (s->rx[n]) { *dbr = i2c_recv(s->i2c[n]); *isr |= 0x80; }
    else { nak = i2c_send(s->i2c[n], *dbr) != 0; *isr |= 0x40; }
    if (nak) *isr |= 0x402; else *isr &= ~2u;
    if (v & 2) i2c_end_transfer(s->i2c[n]);
    twsi_irqs(s, n, b);
}

/* the display controller chip: 16-bit registers */
#define TYPE_DCON "xo-dcon"
OBJECT_DECLARE_SIMPLE_TYPE(XoDcon, DCON)
struct XoDcon { I2CSlave parent_obj; uint16_t r[256]; uint8_t p, n, lo; };
static int dcon_event(I2CSlave *i, enum i2c_event e) { XoDcon *d = DCON(i); if (e == I2C_START_SEND) d->n = 0; if (e == I2C_START_RECV) d->n = 0; return 0; }
static int dcon_send(I2CSlave *i, uint8_t v) { XoDcon *d = DCON(i); if (d->n == 0) d->p = v; else if (d->n == 1) d->lo = v; else if (d->n == 2 && d->p) d->r[d->p] = d->lo | v << 8; d->n++; return 0; }
static uint8_t dcon_recv(I2CSlave *i) { XoDcon *d = DCON(i); return d->n++ & 1 ? d->r[d->p] >> 8 : d->r[d->p]; }
static void dcon_ci(ObjectClass *k, const void *x) { I2CSlaveClass *c = I2C_SLAVE_CLASS(k); c->event = dcon_event; c->send = dcon_send; c->recv = dcon_recv; }
static void dcon_init(Object *o) { XoDcon *d = DCON(o); d->r[0] = 0xdc02; d->r[1] = 0x69; d->r[10] = 15; }
static const TypeInfo dcon_info = { .name = TYPE_DCON, .parent = TYPE_I2C_SLAVE, .instance_size = sizeof(XoDcon), .instance_init = dcon_init, .class_init = dcon_ci };

/* ---- the EC, master of the third serial port: commands of 8 bytes, answers in pairs (channel, byte) ---- */
static void ec_irq(XO4 *s)
{
    uint32_t cr1 = *R(s, 0x37004); unsigned th = ((cr1 >> 10) & 15) + 1;
    qemu_set_irq(s->ec_irq, (*R(s, 0x37000) & 0x80) && (((cr1 & 1) && s->erc >= th) || ((cr1 & 2) && s->etc <= ((cr1 >> 6) & 15))));
}
static void ec_rx(XO4 *s, uint8_t b) { if (s->etc) { s->eth = (s->eth + 1) % 64; s->etc--; } if (s->erc < 16) { s->er[(s->erh + s->erc) % 64] = b; s->erc++; } }
static void ec_ans(XO4 *s, uint8_t c, uint8_t b) { if (s->eqc < 64) { s->eq[(s->eqh + s->eqc) % 64][0] = c; s->eq[(s->eqh + s->eqc) % 64][1] = b; s->eqc++; } }
static bool ec_cmdpin(XO4 *s) { return s->gpio_out[4] & (1u << (155 - 128)); }
static void ec_go(XO4 *s)
{
    if (!s->eready || s->ephase) return;
    if (s->eqc) { ec_rx(s, s->eq[s->eqh][0]); ec_rx(s, s->eq[s->eqh][1]); s->eqh = (s->eqh + 1) % 64; s->eqc--; s->eready = false; }
    else if (ec_cmdpin(s)) { ec_rx(s, 1); ec_rx(s, 0); s->ephase = 1; s->eready = false; }
    ec_irq(s);
}
static void ec_command(XO4 *s, const uint8_t *c)
{
    int n = 0; uint8_t r[16] = { 0 };
    switch (c[0]) {
    case 0x08: n = 1; r[0] = 0x05; break;                                      /* protocol version */
    case 0x10: n = 2; r[0] = 0x00; r[1] = 0x68; break; case 0x11: case 0x12: n = 2; break; case 0x13: case 0x14: n = 2; r[1] = 0x19; break;
    case 0x15: n = 1; r[0] = 0x11; break;                                      /* battery present, mains connected */
    case 0x16: n = 1; r[0] = 97; break; case 0x17: n = 8; break;
    case 0x19: n = 2; r[0] = 0xc2; r[1] = 0x04; break;                         /* board */
    case 0x18: case 0x60: n = 1; break;                                        /* one byte of the battery's memory, of the EC's */
    case 0x37: case 0x5c: case 0x6c: n = 2; break; case 0x6a: n = 4; break; case 0x52: n = 5; memcpy(r, c + 3, 5); break;
    case 0x1f: case 0x2a: case 0x2c: case 0x3d: case 0x3e: case 0x84: n = 1; if (c[0] == 0x2c) r[0] = 0x22; break;
    case 0x42: case 0x4e: case 0x56: case 0x5d: case 0x5e: case 0x6d: case 0x70: case 0x85: n = 2; break;
    case 0x4a: n = 16; memcpy(r, "7.0.4.01VIRTUAL", 16); break; case 0x53: case 0x54: case 0x64: n = 16; memcpy(r, "virtual", 8); break;
    }
    qemu_log_mask(LOG_UNIMP, "xo4: EC command %02x (%02x %02x %02x %02x %02x) -> %d bytes\n", c[0], c[1], c[2], c[3], c[4], c[5], n);
    if (c[0] == 0x4c || c[0] == 0x4b || c[0] == 0x28) qemu_system_shutdown_request(SHUTDOWN_CAUSE_GUEST_SHUTDOWN);
    for (int i = 0; i < n; i++) ec_ans(s, 2, r[i]);
}
static void ec_ack(XO4 *s)
{
    s->eready = true;
    if (s->ephase) {                                            /* it drives the clock: 8 bytes, whatever the port holds */
        uint8_t c[8]; for (int i = 0; i < 8; i++) { c[i] = i < s->etc ? s->et[(s->eth + i) % 64] : 0; }
        for (int i = 0; i < 8; i++) ec_rx(s, 0);
        s->ephase = 0; s->eready = false; ec_command(s, c); ec_irq(s); return;
    }
    ec_go(s);
}
static uint32_t ec_read(XO4 *s, uint32_t a)
{
    uint32_t cr1 = *R(s, 0x37004);
    /* On the real XO-4 (2026-12-29) the port says busy for ever once it is on and SSCR1 no longer says that the EC drives the clock (bit 25). */
    if (a == 8) return (s->estuck == 1 || ((*R(s, 0x37000) & 0x80) && !(cr1 & 0x2000000)) ? 0x10 : 0) | (s->etc < 16 ? 4 : 0) | (s->erc ? 8 : 0) | (s->etc <= ((cr1 >> 6) & 15) ? 0x20 : 0) | (s->erc >= ((cr1 >> 10) & 15) + 1 ? 0x40 : 0) | (((s->erc ? s->erc - 1 : 15) & 15) << 12) | ((s->etc & 15) << 8);
    if (a == 0x10) { uint8_t v = 0; if (s->erc) { v = s->er[s->erh]; s->erh = (s->erh + 1) % 64; s->erc--; } ec_irq(s); return v; }
    return *R(s, 0x37000 + a);
}
static void ec_write(XO4 *s, uint32_t a, uint32_t v)
{
    if (a == 0x10) { if (s->etc < 16) { s->et[(s->eth + s->etc) % 64] = v; s->etc++; } ec_irq(s); return; }
    *R(s, 0x37000 + a) = v;
    /* Switching the port off keeps the FIFOs (Linux: "on MMP, flipping SSE doesn't empty the Tx FIFO"); the reset bit empties them. */
    if (a == 0x2c && !s->estuck && getenv("XO4_EC_STUCK")) s->estuck = 1;    /* test fault: busy for ever, until a reset */
    ec_irq(s);
}

static void ec_reset(XO4 *s) { s->erc = s->etc = 0; s->ephase = 0; s->eready = true; if (s->estuck) s->estuck = 2; ec_irq(s); }
static uint64_t io_read(void *o, hwaddr a, unsigned size)
{
    XO4 *s = o; uint32_t w = a & ~3u, v;
    if (w >= 0x14000 && w < 0x14100) v = tm_read(s, w - 0x14000);
    else if (w >= 0x19000 && w < 0x19200) v = gpio_read(s, w - 0x19000);
    else if (w >= 0x35000 && w < 0x35100) v = ssp_read(s, w - 0x35000);
    else if (w >= 0x37000 && w < 0x37100) v = ec_read(s, w - 0x37000);
    else switch (w) {
        case 0x10000: v = qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL) / NANOSECONDS_PER_SECOND + 1577836800; break;   /* clock, 2020-01-01 */
        case 0x282c00: v = 0x00a02128; break;                                            /* chip: MMP3 B0 */
        case 0x207000: case 0x207004: case 0x207008: v = *R(s, w) | 0x00800000 | 0x8000; break;                        /* USB PHY: PLL locked */
        case 0x28290c: v = *R(s, w) & ~4u; break;                                        /* sound memory self-repair: done */
        case 0x282104: { int i = icu_pend(s); v = i < 0 ? 0 : 0x40 | i; break; }
        case 0x28210c: v = 0; break;                                      /* no interrupt pending */
        default: v = *R(s, w);
            if (!s->seen[w >> 2]) { s->seen[w >> 2] = 1; qemu_log_mask(LOG_UNIMP, "xo4: first read  %08x = %08x pc %08x\n", (uint32_t)(IO_BASE + w), v, current_cpu ? ARM_CPU(current_cpu)->env.regs[15] : 0); }
    }
    return extract32(v, (a & 3) * 8, size * 8);
}
static void io_write(void *o, hwaddr a, uint64_t val, unsigned size)
{
    XO4 *s = o; uint32_t w = a & ~3u, v = val, old = *R(s, w);
    if (size != 4) v = deposit32(old, (a & 3) * 8, size * 8, val);
    if (w >= 0x14000 && w < 0x14100) { tm_write(s, w - 0x14000, v); return; }
    if (w >= 0x19000 && w < 0x19200) { gpio_write(s, w - 0x19000, v); return; }
    if (w >= 0x35000 && w < 0x35100) { ssp_write(s, w - 0x35000, v); return; }
    if (w == 0x15058 && (v & 4)) ec_reset(s);
    if (w >= 0x37000 && w < 0x37100) { ec_write(s, w - 0x37000, v); return; }
    if (!(s->seen[w >> 2] & 2)) { s->seen[w >> 2] |= 2; qemu_log_mask(LOG_UNIMP, "xo4: first write %08x = %08x\n", (uint32_t)(IO_BASE + w), v); }
    *R(s, w) = v;
    if (w == 0x282158) { *R(s, w) = old; return; }
    if (twsi_n(w) >= 0) {
        uint32_t b = w & ~0xfffu; int n = twsi_n(w);
        if ((w & 0xfff) == 0x10 && (v & 8)) { *R(s, w) = v & ~8u; twsi_go(s, n, b, v); } else if ((w & 0xfff) == 0x10) twsi_irqs(s, n, b);
        if ((w & 0xfff) == 0x18) { *R(s, w) = old & ~(v & 0x7f0); twsi_irqs(s, n, b); }
    }
    if (w == 0x282128) {                                       /* a kernel sets up its interrupts: XO4_POKE=addr=value,... changes it in memory, once */
        static bool done; const char *e = getenv("XO4_POKE"); unsigned pa, pv; int n;
        while (!done && e && sscanf(e, "%x=%x%n", &pa, &pv, &n) == 2) { address_space_stl(&address_space_memory, pa, pv, MEMTXATTRS_UNSPECIFIED, NULL); qemu_log_mask(LOG_UNIMP, "xo4: poke %x = %x\n", pa, pv); e += n; if (*e == ',') e++; }
        done = true;
    }
    if (w == 0x282170) mux_upd(s);
    if (w == 0x15034) uart3_clock((v & 3) == 3);
    if (w >= 0x282000 && w <= 0x282110) icu_upd(s);
    if (w == 0x282950 && (v & 0x02000000) && !(old & 0x02000000)) {
        qemu_log_mask(LOG_UNIMP, "xo4: second core released\n");
        if (qemu_get_cpu(1)) {          /* only with -smp 2 */
            arm_set_cpu_on(ARM_CPU(qemu_get_cpu(1))->mp_affinity, 0, 0, 1, false);
        }
    }
    if (w == 0x14064 && 0) qemu_system_reset_request(SHUTDOWN_CAUSE_GUEST_RESET);
}
static const MemoryRegionOps io_ops = { .read = io_read, .write = io_write, .endianness = DEVICE_LITTLE_ENDIAN, .valid = { .min_access_size = 1, .max_access_size = 4 }, .impl = { .min_access_size = 1, .max_access_size = 4 } };

/* ---- screen ---- */
static bool scr_update(void *o)
{
    XO4 *s = o;
    if (s->frozen && !getenv("XO4_SEE")) return true;          /* the display chip keeps its picture; XO4_SEE=1 looks behind it */
    uint32_t fb = *R(s, 0x20b0f4), pitch = *R(s, 0x20b0fc) & 0xffff, sz = *R(s, 0x20b118), ctl = *R(s, 0x20b190);
    int w = sz & 0xffff, h = sz >> 16, fmt = (ctl >> 16) & 15; g_autofree uint8_t *line = g_malloc0(16384);
    if (!w || !h || w > 2048 || h > 2048) { w = 1200; h = 900; }
    if (!pitch || pitch > 16384) pitch = w * 2;
    if (surface_width(qemu_console_surface(s->con)) != w || surface_height(qemu_console_surface(s->con)) != h) qemu_console_resize(s->con, w, h);
    DisplaySurface *ds = qemu_console_surface(s->con);
    if (surface_bits_per_pixel(ds) != 32) return true;
    for (int y = 0; y < h; y++) {
        uint32_t *d = (uint32_t *)((uint8_t *)surface_data(ds) + y * surface_stride(ds));
        if (fb) address_space_read(&address_space_memory, fb + (hwaddr)y * pitch, MEMTXATTRS_UNSPECIFIED, line, MIN(pitch, 16384));
        for (int x = 0; x < w; x++) {
            if (fmt >= 3) { int bpp = pitch / w >= 4 ? 4 : 3; uint8_t *p = line + x * bpp; d[x] = p[2] << 16 | p[1] << 8 | p[0]; }
            else { uint16_t p = lduw_le_p(line + x * 2); d[x] = ((p >> 11) * 255 / 31) << 16 | (((p >> 5) & 63) * 255 / 63) << 8 | (p & 31) * 255 / 31; }
        }
    }
    qemu_console_update(s->con, 0, 0, w, h);
    return true;
}
static const GraphicHwOps scr_ops = { .gfx_update = scr_update };

static void xo4_realize(DeviceState *dev, Error **errp)
{
    XO4 *s = XO4_SOC(dev);
    s->reg = g_malloc0(IO_SIZE); s->seen = g_malloc0(IO_SIZE / 4);
    memory_region_init_io(&s->io, OBJECT(s), &io_ops, s, "xo4-io", IO_SIZE);
    sysbus_init_mmio(SYS_BUS_DEVICE(dev), &s->io);
    for (int n = 0; n < 3; n++) { s->tm[n].s = s; s->tm[n].n = n; s->tm[n].t = timer_new_ns(QEMU_CLOCK_VIRTUAL, tm_fire, &s->tm[n]); }
    /* levels and directions of the pins, recorded on the real XO-4 where known; card detect (31) low = card present */
    s->gpio_in[0] = 0x7fffffff & ~((1u << 13)); s->gpio_in[1] = 0xffffffff; s->gpio_in[2] = 0xffffffff; s->gpio_in[3] = 0xffffffff; s->gpio_in[4] = 0xffffffff & ~(1u << (154 - 128)); s->gpio_in[5] = 0xffffffff;
    s->spi = ssi_create_bus(dev, "spi");
    for (int n = 0; n < 5; n++) { g_autofree char *nm = g_strdup_printf("twsi%d", n); s->i2c[n] = i2c_init_bus(dev, nm); }
    s->dcon_bus = i2c_init_bus(dev, "dcon"); bitbang_i2c_init(&s->dcon, s->dcon_bus);
    i2c_slave_create_simple(s->dcon_bus, TYPE_DCON, 0x0d);
    i2c_slave_create_simple(s->i2c[1], "ds1338", 0x68);
    *R(s, 0x28286c) = 3; *R(s, 0x15024) = 0x13; s->eready = true; s->gpio_dir[1] = 1u << (46 - 32); s->gpio_out[1] = 1u << (46 - 32); s->gpio_dir[3] = 1u << (113 - 96); s->gpio_dir[4] = (1u << (155 - 128)) | (1u << (142 - 128)); s->gpio_out[4] = 1u << (142 - 128);
    s->con = qemu_graphic_console_create(dev, 0, &scr_ops, s);
    qemu_console_resize(s->con, 1200, 900);
}
static void xo4_class_init(ObjectClass *k, const void *d) { DEVICE_CLASS(k)->realize = xo4_realize; DEVICE_CLASS(k)->user_creatable = false; }
static const TypeInfo xo4_info = { .name = TYPE_XO4_SOC, .parent = TYPE_SYS_BUS_DEVICE, .instance_size = sizeof(XO4), .class_init = xo4_class_init };
static void xo4_types(void) { type_register_static(&xo4_info); type_register_static(&dcon_info); }
type_init(xo4_types)

/* the PJ4B's own control registers: accepted, no effect */
static const ARMCPRegInfo pj4_regs[] = {
    { .name = "PJ4_C15_1", .cp = 15, .crn = 15, .crm = CP_ANY, .opc1 = 1, .opc2 = CP_ANY, .access = PL1_RW, .type = ARM_CP_CONST | ARM_CP_OVERRIDE, .resetvalue = 0 },
    { .name = "PJ4_C15_2", .cp = 15, .crn = 15, .crm = CP_ANY, .opc1 = 2, .opc2 = CP_ANY, .access = PL1_RW, .type = ARM_CP_CONST | ARM_CP_OVERRIDE, .resetvalue = 0 },
    { .name = "PJ4_C15_7", .cp = 15, .crn = 15, .crm = CP_ANY, .opc1 = 7, .opc2 = CP_ANY, .access = PL1_RW, .type = ARM_CP_CONST | ARM_CP_OVERRIDE, .resetvalue = 0 },
    { .name = "PJ4_L2",    .cp = 15, .crn = 7,  .crm = 11,     .opc1 = 1, .opc2 = CP_ANY, .access = PL1_RW, .type = ARM_CP_CONST | ARM_CP_OVERRIDE, .resetvalue = 0 },
    { .name = "PJ4_L2B",   .cp = 15, .crn = 7,  .crm = 7,      .opc1 = 1, .opc2 = CP_ANY, .access = PL1_RW, .type = ARM_CP_CONST | ARM_CP_OVERRIDE, .resetvalue = 0 },
};

/* sound registers: remember values; the clock generator is always locked */
static uint32_t audr[1024];
static uint64_t aud_read(void *o, hwaddr a, unsigned z) { return audr[a >> 2] | ((a & ~3u) == 0xc3c ? 0x10000 : 0); }   /* the audio PLL is ready at once (OLPC: sound.fth) */
static void aud_write(void *o, hwaddr a, uint64_t v, unsigned z) { audr[a >> 2] = v; }
static const MemoryRegionOps aud_ops = { .read = aud_read, .write = aud_write, .endianness = DEVICE_LITTLE_ENDIAN };
/* the third serial port (d4018000): its pins belong to the touchscreen, and nothing switches its clock on.
   Until the kernel does (d4015034), reads give 0 and writes are lost. XO4_UART3=on makes it answer always. */
static uint64_t dead_read(void *o, hwaddr a, unsigned z) { return 0; }
static void dead_write(void *o, hwaddr a, uint64_t v, unsigned z) { static int n; if (!n++) qemu_log_mask(LOG_UNIMP, "xo4: write to the switched-off UART3\n"); }
static const MemoryRegionOps dead_ops = { .read = dead_read, .write = dead_write, .endianness = DEVICE_LITTLE_ENDIAN };
static MemoryRegion dead3;
static void uart3_clock(bool on) { if (memory_region_size(&dead3)) memory_region_set_enabled(&dead3, !on); }
static ARMCPU *cpus[2];
static void cpu_rst(void *o) { cpu_reset(CPU(o)); }

static void xo4_init(MachineState *m)
{
    MemoryRegion *sys = get_system_memory(), *sram = g_new(MemoryRegion, 1), *asp = g_new(MemoryRegion, 1), *ax2 = g_new(MemoryRegion, 1), *mc = g_new(MemoryRegion, 1);
    DeviceState *mp, *soc, *d; qemu_irq spi[96]; DriveInfo *di;
    static const struct { hwaddr a; int irq; } uart[4] = { { 0xd4030000, 27 }, { 0xd4017000, 28 }, { 0xd4018000, 24 }, { 0xd4016000, 46 } };
    static const struct { hwaddr a; int irq; bool emmc; } sd[3] = { { 0xd4280000, 39, false }, { 0xd4281000, 53, true }, { 0xd4280800, 52, false } };

    memory_region_add_subregion(sys, 0, m->ram);
    memory_region_init_ram(sram, NULL, "xo4.sram", 0x50000, &error_fatal); memory_region_add_subregion(sys, 0xd1000000, sram);
    memory_region_init_ram(asp, NULL, "xo4.audio", 0x100000, &error_fatal); memory_region_add_subregion(sys, 0xc0f00000, asp);
    memory_region_init_ram(ax2, NULL, "xo4.axi2", 0x800000, &error_fatal); memory_region_add_subregion(sys, 0xf0000000, ax2);
    memory_region_init_ram(mc, NULL, "xo4.memctrl", 0x100000, &error_fatal); memory_region_add_subregion(sys, 0xd0000000, mc);

    if (!getenv("XO4_UART3")) { memory_region_init_io(&dead3, NULL, &dead_ops, NULL, "xo4.uart3-off", 0x100); memory_region_add_subregion_overlap(sys, 0xd4018000, &dead3, 9); }
    static MemoryRegion aud; memory_region_init_io(&aud, NULL, &aud_ops, NULL, "xo4.sspa", 0x1000); memory_region_add_subregion_overlap(sys, 0xc0ffd000, &aud, 5);
    for (int i = 0; i < m->smp.cpus; i++) {
        Object *c = object_new(m->cpu_type);
        object_property_set_bool(c, "has_el3", false, &error_fatal);
        object_property_set_int(c, "midr", 0x562f5842, &error_fatal);
        object_property_set_int(c, "reset-cbar", 0xe0000000, &error_fatal);
        if (i) object_property_set_bool(c, "start-powered-off", true, &error_fatal);
        qdev_realize(DEVICE(c), NULL, &error_fatal);
        cpus[i] = ARM_CPU(c); define_arm_cp_regs(cpus[i], pj4_regs);
        qemu_register_reset(cpu_rst, c);
    }
    mp = qdev_new(TYPE_A9MPCORE_PRIV);
    qdev_prop_set_uint32(mp, "num-cpu", m->smp.cpus); qdev_prop_set_uint32(mp, "num-irq", 128);
    sysbus_realize_and_unref(SYS_BUS_DEVICE(mp), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(mp), 0, 0xe0000000);
    for (int i = 0; i < m->smp.cpus; i++) {
        sysbus_connect_irq(SYS_BUS_DEVICE(mp), i + m->smp.cpus, qdev_get_gpio_in(DEVICE(cpus[i]), ARM_CPU_FIQ));
    }

    soc = qdev_new(TYPE_XO4_SOC); sysbus_realize_and_unref(SYS_BUS_DEVICE(soc), &error_fatal);
    memory_region_add_subregion_overlap(sys, IO_BASE, sysbus_mmio_get_region(SYS_BUS_DEVICE(soc), 0), -10);
    XO4 *s = XO4_SOC(soc);
    { DeviceState *l2 = qdev_new("l2x0"); sysbus_realize_and_unref(SYS_BUS_DEVICE(l2), &error_fatal); sysbus_mmio_map_overlap(SYS_BUS_DEVICE(l2), 0, 0xd0020000, 5); }
    s->gicspi = g_new0(qemu_irq, 96); for (int i = 0; i < 96; i++) s->gicspi[i] = qdev_get_gpio_in(mp, i);
    { qemu_irq *q = qemu_allocate_irqs(dev_irq, s, 64), *g = qemu_allocate_irqs(gic_out, s, 2);
      for (int i = 0; i < 64; i++) spi[i] = q[i];
      for (int i = 0; i < m->smp.cpus; i++) { s->cpuirq[i] = qdev_get_gpio_in(DEVICE(cpus[i]), ARM_CPU_IRQ); sysbus_connect_irq(SYS_BUS_DEVICE(mp), i, g[i]); } }
    for (int n = 0; n < 3; n++) s->tm[n].irq = spi[13 + n];
    s->gpio_irq = spi[49]; s->dcont = timer_new_ns(QEMU_CLOCK_VIRTUAL, dcon_done, s);
    s->mux17 = spi[17]; s->twsi_irq = spi[7]; s->ec_irq = spi[20];
    address_space_stl(&address_space_memory, 0xd0000010, 0x000e0001, MEMTXATTRS_UNSPECIFIED, NULL); address_space_stl(&address_space_memory, 0xd0010010, 0x400e0001, MEMTXATTRS_UNSPECIFIED, NULL);

    d = qdev_new("w25q16xo"); di = drive_get(IF_MTD, 0, 0);
    if (di) qdev_prop_set_drive(d, "drive", blk_by_legacy_dinfo(di));
    qdev_realize_and_unref(d, BUS(s->spi), &error_fatal);
    s->cs = qdev_get_gpio_in_named(d, SSI_GPIO_CS, 0); qemu_set_irq(s->cs, 1);

    for (int i = 0; i < 4; i++) serial_mm_init(sys, uart[i].a, 2, spi[uart[i].irq], 26000000 / 16, serial_hd(i == 1 ? 0 : i == 0 ? 1 : i), DEVICE_LITTLE_ENDIAN);

    for (int i = 0; i < 3; i++) {
        d = qdev_new(TYPE_SYSBUS_SDHCI);
        qdev_prop_set_uint8(d, "sd-spec-version", 3); qdev_prop_set_uint64(d, "capareg", 0x25fcc8b2);
        if (i == 0) qdev_prop_set_bit(d, "wp-inverted", true);      /* as recorded on the real XO-4 */
        sysbus_realize_and_unref(SYS_BUS_DEVICE(d), &error_fatal);
        sysbus_mmio_map(SYS_BUS_DEVICE(d), 0, sd[i].a); sysbus_connect_irq(SYS_BUS_DEVICE(d), 0, spi[sd[i].irq]);
        di = i < 2 ? drive_get(IF_SD, 0, i) : NULL;
        if (di) {
            DeviceState *card = qdev_new(sd[i].emmc ? TYPE_EMMC : TYPE_SD_CARD);
            qdev_prop_set_drive_err(card, "drive", blk_by_legacy_dinfo(di), &error_fatal);
            qdev_realize_and_unref(card, qdev_get_child_bus(d, "sd-bus"), &error_fatal);
        } else if (i == 0) {
            s->gpio_in[0] |= 1u << 31;
        }
    }

    d = qdev_new(TYPE_CHIPIDEA); sysbus_realize_and_unref(SYS_BUS_DEVICE(d), &error_fatal);
    sysbus_mmio_map(SYS_BUS_DEVICE(d), 0, 0xd4208000); sysbus_connect_irq(SYS_BUS_DEVICE(d), 0, spi[44]);
}

static const char * const xo4_cpus[] = { ARM_CPU_TYPE_NAME("cortex-a9"), NULL };
static void xo4_machine_init(MachineClass *mc)
{
    mc->desc = "OLPC XO-4 (Marvell MMP3), partial"; mc->init = xo4_init; mc->max_cpus = 2; mc->default_cpus = 2; mc->min_cpus = 1;
    mc->block_default_type = IF_SD; mc->no_cdrom = 1; mc->default_ram_size = 2 * GiB; mc->default_ram_id = "xo4.ram"; mc->valid_cpu_types = xo4_cpus;
    mc->ignore_memory_transaction_failures = true;
}
DEFINE_MACHINE("xo4", xo4_machine_init)
