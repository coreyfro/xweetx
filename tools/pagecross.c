// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * pagecross.c -- does a store across a page boundary reach the right
 * memory? (N74)
 *
 * In N74 three library pages in a test VM each had their first word replaced
 * by 0x80000000. That is the upper half of the double -0.0, stored 4 bytes
 * before the end of a page (i386 aligns doubles to 4 bytes). This program does
 * such stores while the second page is in every state the kernel can give it,
 * and looks for the upper half in places nobody wrote to.
 *
 * Kinds of store: fstpl, movq, fistpll (8 bytes) and fstpt (10 bytes, x87
 * extended). The last was added on 2026-12-26: QEMU 9.1 to 11.2 has a fault in
 * target/i386/tcg/access.c (access_ptr) that puts bytes 4 to 7 of an fstpt at
 * a page's end into the next PHYSICAL page. 1.0, 2.0 and 0.5 all have
 * 0x80000000 there. An fldt of the same address has the same fault and hides it,
 * so this program reads back with plain loads.
 *
 *   gcc -m32 -O1 -mmmx -static -o pagecross pagecross.c
 *   ./pagecross FILE [ROUNDS] [CANARY_MB]   FILE: a scratch file it may create
 *
 * Exit 0 = all right, 1 = a store went astray or was lost, 2 = could not run.
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/wait.h>
#include <unistd.h>

#define PG 4096u
#define PAIRS 64
#define NMARK 3
static const uint32_t mark[NMARK] = {0x80000000u, 0x5EADBEEFu, 0xC0DE1234u};
#define KINDS 4
static const char *const kind[KINDS] = {"fstpl", "movq", "fistpll", "fstpt"};
static unsigned long badkind[KINDS];
static int now;
static unsigned long stores, bad;

static void die(const char *what) { perror(what); exit(2); }

static uint32_t pattern(uint32_t n) { return (n * 2654435761u) & 0x3FFFFFFFu; }

static void store(int how, void *at, uint32_t high)
{
	uint64_t v = (uint64_t)high << 32;
	struct { uint64_t m; uint16_t e; } __attribute__((packed)) x = {v | 1ull << 63, 0x3FFF};
	switch (how) {
	case 0: __asm__ volatile("fldl %1\n\tfstpl %0" : "=m"(*(uint64_t *)at) : "m"(v)); break;
	case 1: __asm__ volatile("movq %1, %%mm0\n\tmovq %%mm0, %0\n\temms"
				 : "=m"(*(uint64_t *)at) : "m"(v) : "mm0"); break;
	case 2: __asm__ volatile("fildll %1\n\tfistpll %0" : "=m"(*(uint64_t *)at) : "m"(v)); break;
	default: __asm__ volatile("fldt %1\n\tfstpt %0" : "=m"(*(char (*)[10])at) : "m"(x)); break;
	}
	stores++;
}

static void check(uint32_t got, uint32_t want, const char *where, long n)
{
	if (got == want)
		return;
	badkind[now]++;
	if (bad++ < 40)
		printf("BAD %s: %s %ld: %08x, expected %08x\n", kind[now], where, n, got, want);
}

static uint32_t *canary(int fd, size_t words)
{
	uint32_t buf[PG / 4];
	for (size_t p = 0; p < words / (PG / 4); p++) {
		for (size_t i = 0; i < PG / 4; i++)
			buf[i] = pattern(p * (PG / 4) + i);
		if (write(fd, buf, PG) != PG)
			die("write");
	}
	uint32_t *c = mmap(0, words * 4, PROT_READ, MAP_SHARED, fd, 0);
	if (c == MAP_FAILED)
		die("mmap canary");
	return c;
}

/* One round: PAIRS page pairs, the second page of each in state `state`. */
static void round_(int state, int how, uint32_t high, int fd)
{
	size_t len = PAIRS * 2 * PG;
	int file = state == 2 || state == 5;
	char *m = mmap(0, len, PROT_READ | PROT_WRITE,
		       MAP_PRIVATE | (file ? 0 : MAP_ANONYMOUS), file ? fd : -1, 0);
	volatile uint32_t sum = 0;
	pid_t child = 0;
	int gate[2] = {-1, -1};

	if (m == MAP_FAILED)
		die("mmap");
	for (int i = 0; i < PAIRS; i++) {
		char *b = m + (2 * i + 1) * PG;
		b[-8] = 1;                                   /* first page: ours */
		if (state == 1 || state == 2)
			sum += *(uint32_t *)b;               /* zero page, page cache */
		if (state == 3 || state == 4)
			*(uint32_t *)(b + 8) = 7;            /* ours, then fork / read-only */
		if (state == 6) {
			*(uint32_t *)(b + 8) = 7;            /* ours, then given back */
			madvise(b, PG, MADV_DONTNEED);
		}
	}
	if (state == 3) {
		if (pipe(gate) || (child = fork()) < 0)
			die("fork");
		if (!child) {                                /* must not see our stores */
			char x; long wrong = 0;
			close(gate[1]);
			if (read(gate[0], &x, 1) < 0) _exit(99);
			for (int i = 0; i < PAIRS; i++)
				wrong += *(uint32_t *)(m + (2 * i + 1) * PG) != 0;
			_exit(wrong > 98 ? 98 : wrong);
		}
		close(gate[0]);
	}
	if (state == 4)
		for (int i = 0; i < PAIRS; i++) {
			char *b = m + (2 * i + 1) * PG;
			mprotect(b, PG, PROT_READ);
			sum += *(uint32_t *)b;
			mprotect(b, PG, PROT_READ | PROT_WRITE);
		}
	for (int i = 0; i < PAIRS; i++)
		store(how, m + (2 * i + 1) * PG - 4, high);
	for (int i = 0; i < PAIRS; i++) {
		char *b = m + (2 * i + 1) * PG;
		check(*(uint32_t *)(b - 4), 0, "low half, state", state);
		check(*(uint32_t *)b, how == 3 ? high | 1u << 31 : high, "high half, state", state);
		if (how == 3)
			check(*(uint16_t *)(b + 4), 0x3FFF, "exponent, state", state);
		else if (file)
			check(*(uint32_t *)(b + 4), pattern((b + 4 - m) / 4), "next word, state", state);
	}
	if (state == 3) {
		int st;
		close(gate[1]);
		waitpid(child, &st, 0);
		check(WIFEXITED(st) ? WEXITSTATUS(st) : 97, 0, "child saw stores, state", state);
	}
	munmap(m, len);
}

int main(int argc, char **argv)
{
	if (argc < 2)
		return fprintf(stderr, "usage: %s FILE [ROUNDS] [CANARY_MB]\n", argv[0]), 2;
	long rounds = argc > 2 ? atol(argv[2]) : 200;
	size_t words = (argc > 3 ? atol(argv[3]) : 32) * 262144ul;
	int fd = open(argv[1], O_RDWR | O_CREAT | O_TRUNC, 0600);
	if (fd < 0)
		die(argv[1]);
	uint32_t *c = canary(fd, words);
	uint32_t *zero = mmap(0, 256 * PG, PROT_READ, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	uint32_t *own = mmap(0, words, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (zero == MAP_FAILED || own == MAP_FAILED)
		die("mmap");
	for (size_t i = 0; i < words / 4; i++)
		own[i] = pattern(i);
	for (long r = 0; r < rounds; r++) {
		for (int state = 0; state < 7; state++)
			for (now = 0; now < KINDS; now++)
				round_(state, now, mark[(r + now) % NMARK], fd);
		now = KINDS - 1;                             /* what a scan finds is put down to the last kind */
		if (r % 20 == 19 || r == rounds - 1 || bad) {
			for (size_t i = 0; i < words; i++)
				check(c[i], pattern(i), "file page word", i);
			for (size_t i = 0; i < words / 4; i++)
				check(own[i], pattern(i), "own memory word", i);
			for (size_t i = 0; i < 256 * PG / 4; i++)
				check(zero[i], 0, "zero page word", i);
			printf("round %ld: %lu stores, %lu bad\n", r + 1, stores, bad);
			fflush(stdout);
			if (bad)
				break;
		}
	}
	unlink(argv[1]);
	for (int k = 0; k < KINDS; k++)
		printf("%s: %lu bad\n", kind[k], badkind[k]);
	puts(bad ? "FAIL" : "PASS");
	return bad != 0;
}
