// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * x87cross.c -- does this machine put half of an x87 store into somebody
 * else's memory? (N74) Takes a second; needs about 50 MB.
 *
 * QEMU 9.1 to 11.2 (TCG, i386): an fstpt with 4 bytes left in the page writes bytes 4
 * to 7 into the next PHYSICAL page. Here every such neighbour is a page of a
 * file, and each number stored is 1.0, whose bytes 4 to 7 are 0x80000000.
 *
 *   gcc -m32 -O1 -static -o x87cross x87cross.c;  ./x87cross /tmp/FILE
 *
 * FILE must not exist; it is removed again. /tmp should be memory (tmpfs).
 * Exit 0 = healthy, 1 = the fault is there, 2 = could not run.
 */
#define _GNU_SOURCE
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <sys/mman.h>
#include <unistd.h>

enum { N = 4000, PG = 4096 };
#define AT(i) (*(char (*)[10])(m + (2 * (i) + 1) * PG - 4))

int main(int argc, char **argv)
{
	static char page[PG];
	static const long double one = 1.0L;
	long double back;
	int hit = 0, other = 0, right = 0, f;

	if (argc != 2 || (f = open(argv[1], O_RDWR | O_CREAT | O_EXCL, 0600)) < 0)
		return perror("usage: x87cross NEWFILE"), 2;
	unlink(argv[1]);
	memset(page, 0x41, PG);
	char *m = mmap(0, 2 * N * PG, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANONYMOUS, -1, 0);
	if (m == MAP_FAILED)
		return perror("mmap"), 2;
	for (int i = 0; i < N; i++)             /* the second page of each pair, far away */
		m[(2 * i + 1) * PG + 100] = 1;
	for (int i = 0; i < N; i++) {           /* the first page, then a file page beside it */
		m[2 * i * PG] = 1;
		if (write(f, page, PG) != PG)
			return perror("write"), 2;
	}
	for (int i = 0; i < N; i++)
		__asm__ volatile("fldt %1\n\tfstpt %0" : "=m"(AT(i)) : "m"(one));
	for (int i = 0; i < N; i++) {
		__asm__ volatile("fldt %1\n\tfstpt %0" : "=m"(back) : "m"(AT(i)));
		right += back == 1.0L;
	}
	uint32_t *c = mmap(0, N * PG, PROT_READ, MAP_SHARED, f, 0);
	if (c == MAP_FAILED)
		return perror("mmap file"), 2;
	for (int i = 0; i < N * PG / 4; i++)
		if (c[i] != 0x41414141u) {
			if (i % (PG / 4) == 0 && c[i] == 0x80000000u) hit++;
			else other++;
		}
	printf("%d stores, %d read back right by the program itself; file pages that now start with 80000000: %d; other damage: %d\n",
	       N, right, hit, other);
	puts(hit || other || right != N ? "FAIL" : "PASS");
	return hit || other || right != N;
}
