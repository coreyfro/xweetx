/* ogclick: a mouse without a hand, for filming a system that we don't log in to.
 *
 *   ogclick PLAN
 *
 * Runs from the initramfs, makes one uinput device (a pointer with one button, no keys: it can click and it can't
 * type), goes to the background and carries out PLAN, one step a line:
 *
 *   wait MS          move X Y         click
 *   restart          ask init for a normal restart; if that takes over 90 s, sync and reset
 *   end              stop here without a restart: only for our own system, never for the original
 *   # comment
 *
 * PLAN is read whole before anything else: the initramfs is deleted when the real system starts. A plan that ends
 * without "restart" gets one, and so does a plan with a mistake in it: the machine must always come back by itself.
 * No C library, so it builds with any 32-bit x86 compiler and runs on any kernel:
 *   cc -m32 -march=i586 -mno-sse -Os -static -nostdlib -ffreestanding -fno-pic -fno-stack-protector -o ogclick ogclick.c
 */
#define SCREEN_W 1200
#define SCREEN_H 900

typedef unsigned short u16;
typedef unsigned int u32;

static int sys(int n, int a, int b, int c, int d)
{
	int r;
	__asm__ volatile("int $0x80" : "=a"(r) : "a"(n), "b"(a), "c"(b), "d"(c), "S"(d) : "memory", "cc");
	return r;
}
enum { EXIT = 1, FORK = 2, READ = 3, WRITE = 4, OPEN = 5, CLOSE = 6, SYNC = 36, KILL = 37, IOCTL = 54, SETSID = 66,
       REBOOT = 88, NANOSLEEP = 162 };

struct event { u32 sec, usec; u16 type, code; int value; };
struct uinput_user_dev {
	char name[80];
	u16 bustype, vendor, product, version;
	u32 ff_effects_max;
	int absmax[64], absmin[64], absfuzz[64], absflat[64];
};

enum { EV_SYN = 0, EV_KEY = 1, EV_ABS = 3 };
enum { BTN_LEFT = 0x110 };
#define UI_DEV_CREATE 0x5501
#define UI_SET_EVBIT  0x40045564
#define UI_SET_KEYBIT 0x40045565
#define UI_SET_ABSBIT 0x40045567

static int fd;
static char plan[16384];
static struct uinput_user_dev dev;

static void ms(int n)
{
	int ts[2] = { n / 1000, (n % 1000) * 1000000 };
	sys(NANOSLEEP, (int)ts, 0, 0, 0);
}

static void emit(int type, int code, int value)
{
	struct event e = { 0, 0, (u16)type, (u16)code, value };
	sys(WRITE, fd, (int)&e, sizeof e, 0);
}

static void button(int down)
{
	emit(EV_KEY, BTN_LEFT, down);
	emit(EV_SYN, 0, 0);
	ms(60);
}

static void move(int x, int y)
{
	emit(EV_ABS, 0, x);
	emit(EV_ABS, 1, y);
	emit(EV_SYN, 0, 0);
	ms(60);
}

static __attribute__((noreturn)) void restart(void)
{
	sys(SYNC, 0, 0, 0, 0);
	sys(KILL, 1, 2, 0, 0);			/* SIGINT to init = Ctrl-Alt-Del */
	ms(90000);
	sys(SYNC, 0, 0, 0, 0);
	ms(2000);
	for (;;) {
		sys(REBOOT, 0xfee1dead, 672274793, 0x01234567, 0);
		ms(1000);
	}
}

static char *p = plan;

static int is(const char *w)			/* the next word is w: step over it */
{
	char *q = p;
	while (*w && *q == *w)
		q++, w++;
	if (*w || (*q && *q != ' ' && *q != '\n'))
		return 0;
	while (*q == ' ')
		q++;
	p = q;
	return 1;
}

static int num(void)				/* -1: no number here */
{
	int n = 0;
	if (*p < '0' || *p > '9')
		return -1;
	while (*p >= '0' && *p <= '9')
		n = n * 10 + *p++ - '0';
	while (*p == ' ')
		p++;
	return n;
}

static void run(void)
{
	int a, b;

	while (*p) {
		if (*p == '\n' || *p == ' ') {
			p++;
			continue;
		}
		if (*p == '#') {
			while (*p && *p != '\n')
				p++;
			continue;
		}
		if (is("wait")) {
			if ((a = num()) < 0)
				return;
			ms(a);
		} else if (is("move")) {
			a = num();
			b = num();
			if (a < 0 || b < 0)
				return;
			move(a, b);
		} else if (is("click")) {
			button(1);
			button(0);
		} else if (is("end")) {
			sys(EXIT, 0, 0, 0, 0);
		} else			/* "restart", or a mistake */
			return;
	}
}

static int setup(const char *path)
{
	static const char name[] = "ogclick";
	int i, f, n, len = 0;

	f = sys(OPEN, (int)path, 0, 0, 0);
	if (f < 0)
		return 2;
	while ((n = sys(READ, f, (int)plan + len, sizeof plan - 1 - len, 0)) > 0)
		len += n;
	sys(CLOSE, f, 0, 0, 0);

	fd = sys(OPEN, (int)"/dev/uinput", 1, 0, 0);
	if (fd < 0)
		return 3;
	for (i = 0; name[i]; i++)
		dev.name[i] = name[i];
	dev.bustype = 3;			/* USB */
	dev.vendor = dev.product = 0x4f47;
	dev.version = 1;
	dev.absmax[0] = SCREEN_W - 1;
	dev.absmax[1] = SCREEN_H - 1;
	sys(IOCTL, fd, UI_SET_EVBIT, EV_KEY, 0);
	sys(IOCTL, fd, UI_SET_EVBIT, EV_ABS, 0);
	sys(IOCTL, fd, UI_SET_ABSBIT, 0, 0);
	sys(IOCTL, fd, UI_SET_ABSBIT, 1, 0);
	sys(IOCTL, fd, UI_SET_KEYBIT, BTN_LEFT, 0);
	if (sys(WRITE, fd, (int)&dev, sizeof dev, 0) != sizeof dev)
		return 4;
	return sys(IOCTL, fd, UI_DEV_CREATE, 0, 0) < 0 ? 5 : 0;
}

__attribute__((used, noreturn)) void start_c(int *sp)
{
	int r = sp[0] < 2 ? 1 : setup((char *)sp[2]);

	if (r)					/* nothing was started: the caller decides */
		sys(EXIT, r, 0, 0, 0);
	if (sys(FORK, 0, 0, 0, 0))
		sys(EXIT, 0, 0, 0, 0);
	sys(SETSID, 0, 0, 0, 0);
	run();
	restart();
}
__asm__(".globl _start\n_start: mov %esp, %eax\n and $-16, %esp\n sub $12, %esp\n push %eax\n call start_c\n");
