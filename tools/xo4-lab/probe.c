/*
 * How fast is this machine? Prints one "name=value" line per measurement.
 *
 *   arm-...-gcc -O2 -static -o probe probe.c
 *   ./probe [/dev/fb0]
 *
 * cpu_mhz       from a chain of additions, one per clock tick
 * latency_*     time for one read that has to wait for the one before
 * copy, fill    memory speed
 * screen_*      the same for the screen's memory; the picture stays as it is
 */
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <time.h>
#include <unistd.h>

#define MB (1024 * 1024)

static double now(void)
{
	struct timespec t;

	clock_gettime(CLOCK_MONOTONIC, &t);
	return t.tv_sec + t.tv_nsec / 1e9;
}

#define ADD	__asm__ volatile("add %0, %0, #1" : "+r" (x));
#define ADD10	ADD ADD ADD ADD ADD ADD ADD ADD ADD ADD
#define ADD100	ADD10 ADD10 ADD10 ADD10 ADD10 ADD10 ADD10 ADD10 ADD10 ADD10

static void cpu_speed(void)
{
#ifdef __arm__
	unsigned long x = 0;
	double start = now();
	int i;

	for (i = 0; i < 5000000; i++) {
		ADD100
	}
	printf("cpu_mhz=%.0f\n", 5000000 * 100.0 / (now() - start) / 1e6);
#endif
}

/* Walk through SIZE bytes in random order, one read per 64-byte line. */
static void latency(const char *name, size_t size)
{
	size_t lines = size / 64, i, steps = 4000000;
	char *memory = malloc(size);
	size_t *order = malloc(lines * sizeof(*order));
	void **p;
	double start;

	for (i = 0; i < lines; i++)
		order[i] = i;
	for (i = lines - 1; i > 0; i--) {
		size_t j = rand() % (i + 1), swap = order[i];

		order[i] = order[j];
		order[j] = swap;
	}
	for (i = 0; i < lines; i++)
		*(void **)(memory + order[i] * 64) =
			memory + order[(i + 1) % lines] * 64;

	p = (void **)memory;
	start = now();
	for (i = 0; i < steps; i++)
		p = *p;
	printf("latency_%s_ns=%.1f\n", name, (now() - start) / steps * 1e9);
	if (!p)
		puts("");	/* keeps the compiler from dropping the loop */
	free(order);
	free(memory);
}

static double copy_speed(void *to, const void *from, size_t size, int times)
{
	double start = now();
	int i;

	for (i = 0; i < times; i++) {
		memcpy(to, from, size);
		__asm__ volatile("" : : : "memory");
	}
	return (double)size * times / MB / (now() - start);
}

static void memory_speed(void)
{
	size_t size = 32 * MB;
	char *a = malloc(size), *b = malloc(size);
	double start;
	int i;

	memset(a, 1, size);
	memset(b, 2, size);
	printf("copy_mb_s=%.0f\n", copy_speed(b, a, size, 10));
	start = now();
	for (i = 0; i < 10; i++) {
		memset(b, i, size);
		__asm__ volatile("" : : : "memory");
	}
	printf("fill_mb_s=%.0f\n", 320 / (now() - start));
	free(a);
	free(b);
}

static void screen_speed(const char *path)
{
	size_t size = 1200 * 900 * 2;
	int fd = open(path, O_RDWR);
	char *ram = malloc(size);
	void *screen;

	if (fd < 0) {
		perror(path);
		return;
	}
	screen = mmap(NULL, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0);
	if (screen == MAP_FAILED) {
		perror("mmap");
		return;
	}
	printf("screen_read_mb_s=%.0f\n", copy_speed(ram, screen, size, 5));
	printf("screen_write_mb_s=%.0f\n", copy_speed(screen, ram, size, 50));
}

int main(int argc, char **argv)
{
	cpu_speed();
	latency("16k", 16 * 1024);
	latency("256k", 256 * 1024);
	latency("32m", 32 * MB);
	memory_speed();
	if (argc > 1)
		screen_speed(argv[1]);
	return 0;
}
