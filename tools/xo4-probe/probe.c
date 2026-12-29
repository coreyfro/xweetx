// SPDX-License-Identifier: GPL-2.0-or-later
/* xo4probe: what did the firmware leave behind? Writes to the screen only; touches no storage. */
#pragma GCC visibility push(hidden)
typedef unsigned int u32; typedef unsigned char u8; typedef unsigned short u16;
extern u32 info[]; extern u8 _start[], _end[], exc1[], exc3[], exc4[], exc_vectors[];
extern const u8 font[];
#define HIGH	(RAMBASE + 0x30000000u)
#define FBPHYS	0x7fc00000u
#define W 1200
#define TOP 452			/* the kernel's own early text uses the lines above */
static u32 fb, col, row, colour = 0xffff;
#define rd(name, spec) static inline u32 name(void) { u32 v; asm volatile("mrc " spec : "=r"(v)); return v; }
rd(sctlr, "p15,0,%0,c1,c0,0") rd(actlr, "p15,0,%0,c1,c0,1") rd(midr, "p15,0,%0,c0,c0,0") rd(mpidr, "p15,0,%0,c0,c0,5")
rd(clidr, "p15,1,%0,c0,c0,1") rd(ttbr0, "p15,0,%0,c2,c0,0") rd(ttbcr, "p15,0,%0,c2,c0,2") rd(dacr, "p15,0,%0,c3,c0,0")
rd(pfr1, "p15,0,%0,c0,c1,1") rd(dfsr, "p15,0,%0,c5,c0,0") rd(ifsr, "p15,0,%0,c5,c0,1") rd(dfar, "p15,0,%0,c6,c0,0")
rd(ifar, "p15,0,%0,c6,c0,2") rd(par, "p15,0,%0,c7,c4,0")
static u32 peek(u32 a) { return *(volatile u32 *)a; }
static void poke(u32 a, u32 v) { *(volatile u32 *)a = v; }
/* physical address behind a, or 1 if a isn't mapped */
static u32 v2p(u32 a)
{
	if (!(sctlr() & 1)) return a;
	asm volatile("mcr p15,0,%0,c7,c8,0\n isb" :: "r"(a));
	u32 p = par();
	return (p & 1) ? 1 : (p & 0xfffff000) | (a & 0xfff);
}
static void rect(u32 x, u32 y, u32 w, u32 h, u16 c)
{
	for (u32 j = 0; j < h; j++) for (u32 i = 0; i < w; i++) *(volatile u16 *)(fb + ((y + j) * W + x + i) * 2) = c;
}
static void nl(void) { col = 0; if (++row > 27) row = 27; }
static void pc_(int ch)
{
	if (ch == '\n') { nl(); return; }
	if (col >= 149) nl();
	for (u32 j = 0; j < 16; j++) {
		u8 b = font[(ch & 255) * 16 + j];
		for (u32 i = 0; i < 8; i++)
			*(volatile u16 *)(fb + ((TOP + row * 16 + j) * W + col * 8 + i) * 2) = (b & (0x80 >> i)) ? colour : 0;
	}
	col++;
}
static void ps(const char *s) { while (*s) pc_(*s++); }
static void hx(const char *l, u32 v)
{
	ps(l);
	for (int i = 28; i >= 0; i -= 4) { u32 d = (v >> i) & 15; pc_(d < 10 ? '0' + d : 'a' + d - 10); }
	pc_(' ');
}
static void reg(const char *l, u32 a) { ps(l); if (v2p(a) == 1) ps("unmapped "); else hx("", peek(a)); }
static void sum(u32 a, u32 n, u32 *s, u32 *x) { u32 S = 0, X = 0; for (u32 i = 0; i < n; i += 4) { u32 v = peek(a + i); S += v; X = ((X << 1) | (X >> 31)) ^ v; } *s = S; *x = X; }
static void soc(void)
{
#ifndef QEMU
	reg("screen at ", 0xd420b0f4); reg("pitch ", 0xd420b0fc); reg("dma ", 0xd420b190); reg("clocks uart1 ", 0xd401502c); reg("uart2 ", 0xd4015030);
	reg("uart3 ", 0xd4015034); ps("\n");
	reg("periphbase ", 0xd4282c94); reg("size ", 0xd4282c9c); reg("cc2 ", 0xd4282950); reg("cpu2 branch ", 0xd4282c24); reg("mem map0 ", 0xd0000100); reg("map1 ", 0xd0000110); ps("\n");
#endif
}
static void check(const char *when, u32 k)
{
	u32 s, x; sum(k, info[1], &s, &x);
	ps(when); hx(" kernel at ", k); hx("bytes ", info[1]); 
	int good = s == info[2] && x == info[3]; colour = good ? 0x07e0 : 0xf800;
	ps(good ? "INTACT" : "DAMAGED"); if (!good) { hx(" sum ", s); hx("want ", info[2]); } colour = 0xffff; ps("\n");
}
u32 stage1(u32 *r)
{
	u32 on = sctlr() & 1;
	fb = FBPHYS;
	if (on && v2p(0xfdc00000) != 1) fb = 0xfdc00000;	/* where Open Firmware maps the screen */
	if (on && v2p(fb) == 1) for (u32 a = 0x80000000; a; a += 0x100000) if (v2p(a) == FBPHYS) { fb = a; break; }
	rect(0, 0, W, 900, 0);
	rect(0, TOP - 4, W, 2, 0xffe0);
	ps("XO-4 PROBE 1   please take a photo of the whole screen\n");
	hx("running at ", r[14]); hx("cpsr ", r[11]); hx("r0 ", r[0]); hx("r1 ", r[1]); hx("r2 ", r[2]); hx("sp ", r[12]); ps("\n");
	hx("cpu ", midr()); hx("mpidr ", mpidr()); hx("sctlr ", sctlr()); hx("actlr ", actlr()); hx("clidr ", clidr()); hx("pfr1 ", pfr1()); ps("\n");
	hx("ttbr0 ", ttbr0()); hx("ttbcr ", ttbcr()); hx("dacr ", dacr()); hx("screen seen at ", fb); hx("really ", v2p(fb)); ps(on ? "MMU ON" : "mmu off"); ps(sctlr() & 4 ? " CACHE ON\n" : " cache off\n");
	soc();
	if (r[2] && !(r[2] & 3) && v2p(r[2]) != 1) { hx("r2 points to ", peek(r[2])); hx("", peek(r[2] + 4)); hx("", peek(r[2] + 8)); ps(peek(r[2]) == 0xedfe0dd0 ? "= firmware's device tree\n" : "\n"); }
	u32 k = (u32)_start + info[0];
	hx("behind the kernel: ", peek(k + peek(k + 0x2c) - peek(k + 0x28)));
	ps("\n");
	check("before:", k);
	r[15] = k;
	u32 n = (u32)(_end - _start);
	ps("copy to high memory");
	volatile u32 *d = (volatile u32 *)HIGH; const u32 *s = (const u32 *)_start;
	for (u32 i = 0; i < n; i += 4) *d++ = *s++;
	ps(" ok, switching MMU and caches off ...");
	/* the copy starts with its own variables: hand over where we are */
	u32 off = HIGH - (u32)_start;
	*(volatile u32 *)((u32)&fb + off) = FBPHYS; *(volatile u32 *)((u32)&col + off) = col; *(volatile u32 *)((u32)&row + off) = row;
	return HIGH;
}
u32 stage3(u32 *r)
{
	ps(" off\n");
	hx("sctlr now ", sctlr());
#ifdef QEMU
	asm volatile("mcr p15,0,%0,c12,c0,0\n isb" :: "r"(exc_vectors));
#else
	/* Open Firmware's vectors at 0 jump through a table at 0x40 (cpu/arm/traps.fth); entry 0 is the second core's: keep */
	hx("vectors ", peek(4)); hx("table ", peek(0x44)); hx("", peek(0x4c)); hx("", peek(0x50));
	if (!(sctlr() & 0x2000) && peek(4) == 0xe59ff038) { poke(0x44, (u32)exc1); poke(0x4c, (u32)exc3); poke(0x50, (u32)exc4); ps("ours now"); }
#endif
	ps("\n");
	check("after: ", r[15]);
	u32 k = r[15];
	ps("starting the kernel. Its text appears above; the coloured blocks are its steps.\n");
	for (volatile u32 i = 0; i < SLOW; i++) ;
	asm volatile("dsb");
	asm volatile("mcr p15,0,%0,c7,c5,0\n isb" :: "r"(0));
	return k;
}
void exception(u32 n, u32 pc)
{
	colour = 0xf800;
	ps(n == 1 ? "\nUNDEFINED INSTRUCTION " : n == 3 ? "\nINSTRUCTION FETCH FAILED " : "\nMEMORY ACCESS FAILED ");
	hx("at ", pc); hx("dfsr ", dfsr()); hx("dfar ", dfar()); hx("ifsr ", ifsr()); hx("ifar ", ifar()); hx("sctlr ", sctlr()); hx("code ", (pc & 3) ? 0 : peek(pc));
	for (;;) ;
}
