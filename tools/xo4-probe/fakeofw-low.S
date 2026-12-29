@ Variant of fakeofw.S for QEMU board "midway": memory at address 0 as on the XO-4, so the exact XO-4 file can run.
@ Test only: leaves an emulated machine the way Open Firmware leaves the XO-4 (cpu/arm/olpc/initmmu.fth): MMU and caches on,
@ memory at its own addresses, the screen seen at 0xfdc00000.
	.syntax unified
	.arm
_start:	mov	r1, #0				@ the firmware's exception table
	ldr	r2, =0xe59ff038
9:	str	r2, [r1], #4
	cmp	r1, #0x20
	blo	9b
	ldr	r8, =0x0bff0000
	ldr	r0, =0x7fa00000			@ page table
	mov	r1, #0
1:	str	r1, [r0, r1, lsl #2]		@ clear all, value fixed below
	mov	r2, #0
	str	r2, [r0, r1, lsl #2]
	add	r1, r1, #1
	cmp	r1, #4096
	blo	1b
	mov	r1, #0			@ RAM 0x40000000.. 1 GiB less the top 16 MiB, cached
	ldr	r4, =0x7f0
2:	mov	r2, r1, lsl #20
	orr	r2, r2, #0xc00
	orr	r2, r2, #0x0e
	str	r2, [r0, r1, lsl #2]
	add	r1, r1, #1
	cmp	r1, r4
	blo	2b
	ldr	r1, =0xfdc
	ldr	r2, =0x7fc00c06
	mov	r3, #4
3:	str	r2, [r0, r1, lsl #2]
	add	r1, r1, #1
	add	r2, r2, #0x100000
	subs	r3, r3, #1
	bne	3b
	mcr	p15, 0, r0, c2, c0, 0
	mov	r1, #0
	mcr	p15, 0, r1, c2, c0, 2
	mvn	r1, #0
	mcr	p15, 0, r1, c3, c0, 0
	mov	r1, #0
	mcr	p15, 0, r1, c8, c7, 0
	dsb
	mrc	p15, 0, r1, c1, c0, 0
	orr	r1, r1, #0x1000
	orr	r1, r1, #0x5
	mcr	p15, 0, r1, c1, c0, 0
	isb
	ldr	r4, =0x100000
	mov	r0, #0
	ldr	r1, =10001
	mov	r2, r8
	ldr	sp, =0x100000
	bx	r4
	.ltorg
