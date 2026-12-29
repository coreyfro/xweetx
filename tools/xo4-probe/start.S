@ SPDX-License-Identifier: GPL-2.0-or-later
@ xo4probe: runs where the firmware expects a zImage, reports on the screen, then starts the real kernel behind it.
	.syntax unified
	.arm
	.section .head,"ax"
	.global _start
_start:
	.rept 8
	nop
	.endr
	b	1f
	.word	0x016f2818		@ zImage magic
	.word	0			@ start
	.word	0			@ end: filled in by mkprobe.py (whole file)
	.word	0x04030201
	.global info
info:	.word	0,0,0,0			@ [0] kernel offset [1] kernel bytes [2] sum [3] xor: filled in by mkprobe.py
1:	mrs	r12, cpsr
	cpsid	if
	adrl	r11, regs
	stmia	r11!, {r0-r10}
	str	r12, [r11], #4		@ 11: cpsr
	str	sp, [r11], #4		@ 12
	str	lr, [r11], #4		@ 13
	adr	r0, _start
	str	r0, [r11], #4		@ 14: where we run
	adrl	sp, stack_top
	adrl	r0, regs
	bl	stage1			@ report as found; returns the address of our copy in high memory
	mov	r4, r0
	adr	r1, _start
	adr	r2, stage2
	sub	r2, r2, r1
	add	r2, r2, r4
	bx	r2			@ go on in the copy
stage2:	adrl	sp, stack_top
	bl	flush_all
	mrc	p15, 0, r0, c1, c0, 0
	bic	r0, r0, #0x5		@ MMU and data cache off
	bic	r0, r0, #0x1800		@ instruction cache and branch prediction off
	mcr	p15, 0, r0, c1, c0, 0
	isb
	bl	flush_all
	mov	r0, #0
	mcr	p15, 0, r0, c8, c7, 0	@ TLBs
	mcr	p15, 0, r0, c7, c5, 0	@ I-cache
	mcr	p15, 0, r0, c7, c5, 6
	dsb
	isb
	mrc	p15, 0, r0, c1, c0, 0
	orr	r0, r0, #0x1000		@ instruction cache back on (allowed by the boot rules)
	mcr	p15, 0, r0, c1, c0, 0
	isb
	adrl	r0, regs
	bl	stage3			@ returns the kernel's address
	mov	r4, r0
	adrl	r3, regs
	ldr	r1, [r3, #4]
	ldr	r2, [r3, #8]
	mov	r0, #0
	bx	r4

@ clean and invalidate every data cache level by set/way (as arch/arm/mm/cache-v7.S does)
	.global flush_all
flush_all:
	push	{r4-r11, lr}
	dmb
	mrc	p15, 1, r0, c0, c0, 1	@ CLIDR
	ands	r3, r0, #0x7000000
	mov	r3, r3, lsr #23
	beq	5f
	mov	r10, #0
1:	add	r2, r10, r10, lsr #1
	mov	r1, r0, lsr r2
	and	r1, r1, #7
	cmp	r1, #2
	blt	4f
	mcr	p15, 2, r10, c0, c0, 0
	isb
	mrc	p15, 1, r1, c0, c0, 0
	and	r2, r1, #7
	add	r2, r2, #4
	movw	r4, #0x3ff
	ands	r4, r4, r1, lsr #3
	clz	r5, r4
	movw	r7, #0x7fff
	ands	r7, r7, r1, lsr #13
2:	mov	r9, r4
3:	orr	r11, r10, r9, lsl r5
	orr	r11, r11, r7, lsl r2
	mcr	p15, 0, r11, c7, c14, 2
	subs	r9, r9, #1
	bge	3b
	subs	r7, r7, #1
	bge	2b
4:	add	r10, r10, #2
	cmp	r3, r10
	bgt	1b
5:	mov	r10, #0
	mcr	p15, 2, r10, c0, c0, 0
	dsb
	isb
	pop	{r4-r11, pc}

@ exceptions, once the firmware's own handlers are gone
	.macro	exc n, off
	.global	exc\n
exc\n:	adrl	sp, stack_top
	mov	r1, lr
	sub	r1, r1, #\off
	mov	r0, #\n
	b	exception
	.endm
	exc 1, 4
	exc 3, 4
	exc 4, 8
	.global	exc_vectors
	.balign	32
exc_vectors:
	b	.
	b	exc1
	b	.
	b	exc3
	b	exc4
	b	.
	b	.
	b	.
	.balign 8
regs:	.space	64
	.space	4096
stack_top:
