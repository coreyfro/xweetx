/* SPDX-License-Identifier: GPL-2.0-or-later
 * The real xo-buttons, from the lid to what X hears, on a computer without lid: this makes up a lid, a power button, a
 * built-in keyboard and a touch screen, starts xo-buttons and plays a child. Needs root and /dev/uinput; the screen light is
 * a file. scripts/test-xo-buttons.sh starts it as the only program of a tiny virtual computer. */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <linux/input.h>
#include <linux/uinput.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>

#define LIGHT "/sys/class/backlight/made-up/bl_power"

static int failed;

static int made_up(const char *name, int bus, int ev, const int *codes, int n)
{
	struct uinput_setup setup = { .id = { .bustype = bus } };
	int fd = open("/dev/uinput", O_WRONLY | O_CLOEXEC);

	strcpy(setup.name, name);
	ioctl(fd, UI_SET_EVBIT, ev);
	for (int i = 0; i < n; i++)
		ioctl(fd, ev == EV_SW ? UI_SET_SWBIT : UI_SET_KEYBIT, codes[i]);
	if (fd < 0 || ioctl(fd, UI_DEV_SETUP, &setup) || ioctl(fd, UI_DEV_CREATE)) {
		printf("FAIL no made-up %s: %s\n", name, strerror(errno));
		failed = 1;
	}
	return fd;
}

static void send(int fd, int type, int code, int value)
{
	struct input_event e[2] = { { .type = type, .code = code, .value = value }, { .type = EV_SYN } };

	if (write(fd, e, sizeof e) != sizeof e)
		failed = 1;
	usleep(50000);
}

static void press(int fd, int code) { send(fd, EV_KEY, code, 1); send(fd, EV_KEY, code, 0); }

/* What X would do: listen to the device with this name. */
static int listen_to(const char *name)
{
	char path[64], found[80];

	for (int i = 0; i < 32; i++) {
		snprintf(path, sizeof path, "/dev/input/event%d", i);
		int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
		if (fd < 0)
			continue;
		if (ioctl(fd, EVIOCGNAME(sizeof found), found) > 0 && !strcmp(found, name))
			return fd;
		close(fd);
	}
	printf("FAIL no device called %s\n", name);
	failed = 1;
	return -1;
}

static int ups;

/* How many keys went down since the last look; "ups": how many went up. A key that went up without going down (the one that
 * brought the light back) does nothing in X. */
static int heard(int fd)
{
	struct input_event e;
	int downs = 0;

	ups = 0;
	while (read(fd, &e, sizeof e) == sizeof e) {
		downs += e.type == EV_KEY && e.value == 1;
		ups += e.type == EV_KEY && e.value == 0;
	}
	return downs;
}

static int light(void)
{
	char c = '?';
	int fd = open(LIGHT, O_RDONLY);

	if (read(fd, &c, 1) != 1)
		c = '?';
	close(fd);
	return c == '0';
}

static void expect(const char *what, int got, int want)
{
	printf("%s %s (%d, expected %d)\n", got == want ? "ok  " : "FAIL", what, got, want);
	failed |= got != want;
}

int main(int argc, char **argv)
{
	const char *program = argc > 1 && getpid() != 1 ? argv[1] : "/xo-buttons";

	if (getpid() == 1) {
		mkdir("/dev", 0755); mkdir("/sys", 0755); mkdir("/proc", 0755);
		mount("dev", "/dev", "devtmpfs", 0, NULL);
		mount("proc", "/proc", "proc", 0, NULL);
		mkdir("/sys/class", 0755); mkdir("/sys/class/backlight", 0755);
		mkdir("/sys/class/backlight/made-up", 0755);
	}
	close(open(LIGHT, O_CREAT | O_WRONLY, 0644));

	int lid = made_up("lid", BUS_HOST, EV_SW, (int[]){ SW_LID }, 1);
	int fold = made_up("fold", BUS_HOST, EV_SW, (int[]){ SW_TABLET_MODE }, 1);
	int power = made_up("power", BUS_HOST, EV_KEY, (int[]){ KEY_POWER }, 1);
	int keyboard = made_up("keyboard", BUS_I8042, EV_KEY, (int[]){ KEY_A, KEY_B, KEY_KP8 }, 3);
	int touch = made_up("touch", BUS_I2C, EV_KEY, (int[]){ BTN_TOUCH }, 1);
	int usb = made_up("usb keyboard", BUS_USB, EV_KEY, (int[]){ KEY_A }, 1);

	pid_t child = fork();
	if (!child) {
		execl(program, program, NULL);
		_exit(127);
	}
	usleep(2500000);                        /* it looks twice: its own made-up keyboard appears, too */

	int x_keyboard = listen_to("keyboard"), x_touch = listen_to("touch"), x_usb = listen_to("usb keyboard");
	int x_games = listen_to("XO game buttons");

	expect("light at the start", light(), 1);
	press(keyboard, KEY_A);
	expect("X hears the keyboard", heard(x_keyboard), 1);

	send(lid, EV_SW, SW_LID, 1);
	expect("lid closed: no light", light(), 0);
	press(keyboard, KEY_A); press(touch, BTN_TOUCH); press(usb, KEY_A);
	expect("lid closed: X hears no key", heard(x_keyboard), 0);
	expect("lid closed: X hears no touch", heard(x_touch), 0);
	expect("lid closed: a USB keyboard still works", heard(x_usb), 1);
	expect("lid closed: and keys bring no light", light(), 0);
	send(lid, EV_SW, SW_LID, 0);
	expect("lid opened: light", light(), 1);
	press(keyboard, KEY_A); press(touch, BTN_TOUCH);
	expect("lid opened: keys", heard(x_keyboard), 1);
	expect("lid opened: touch", heard(x_touch), 1);

	press(power, KEY_POWER);
	expect("power button: no light", light(), 0);
	press(keyboard, KEY_A);
	expect("a key: light", light(), 1);
	expect("... and X doesn't hear that key", heard(x_keyboard), 0);
	press(keyboard, KEY_A);
	expect("... but the next", heard(x_keyboard), 1);
	press(power, KEY_POWER); press(touch, BTN_TOUCH);
	expect("power button, then a touch: light", light(), 1);
	expect("... and X doesn't hear that touch", heard(x_touch), 0);

	send(fold, EV_SW, SW_TABLET_MODE, 1);
	expect("folded: still light", light(), 1);
	press(keyboard, KEY_A); press(touch, BTN_TOUCH); press(keyboard, KEY_KP8);
	expect("folded: X hears no key", heard(x_keyboard), 0);
	expect("folded: touch works (XO-4)", heard(x_touch), 1);
	expect("folded: one game button", heard(x_games), 1);
	send(fold, EV_SW, SW_TABLET_MODE, 0);
	press(keyboard, KEY_A);
	expect("unfolded: keys", heard(x_keyboard), 1);

	send(keyboard, EV_KEY, KEY_B, 1);
	send(lid, EV_SW, SW_LID, 1);
	send(keyboard, EV_KEY, KEY_B, 0);
	usleep(300000);
	heard(x_keyboard);
	expect("lid closed on a pressed key: X hears it go up", ups, 1);
	press(keyboard, KEY_A);
	expect("... and then nothing more", heard(x_keyboard), 0);

	kill(child, 15);
	waitpid(child, NULL, 0);
	press(keyboard, KEY_A);
	expect("xo-buttons stopped with the lid closed: light", light(), 1);
	expect("... and keys", heard(x_keyboard), 1);

	puts(failed ? "xo-buttons: FAIL" : "xo-buttons: PASS");
	fflush(stdout);
	if (getpid() == 1) {
		sync();
		reboot(RB_AUTOBOOT);            /* ends QEMU (-no-reboot) */
	}
	return failed;
}
