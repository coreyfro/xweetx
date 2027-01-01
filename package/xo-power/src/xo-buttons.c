/* SPDX-License-Identifier: GPL-2.0-or-later
 * xo-buttons -- what the XO's own buttons and switches do.
 *
 *   lid closed            screen light off; keyboard, touchpad and touch screen are not listened to
 *   lid opened            everything back
 *   power button, short   screen light off; any key, a touch or the same button brings it back
 *   folded flat (e-book)  keyboard and touchpad are not listened to, except the eight game buttons
 *
 * The laptop keeps running: this isn't sleep. Holding the power button switches it off, as always; the firmware does that.
 *
 * How: every input device says what happens to it in /dev/input/event*. "Not listened to" means that we take the built-in
 * keyboard and touchpad for ourselves (EVIOCGRAB), so that X hears nothing. In e-book mode the game buttons are passed on
 * through a made-up keyboard (/dev/uinput). They are the keys of the number pad: 90-olpc-xo1-own-keys.rules sees to it. If this program ends, for whatever reason, Linux gives the keyboard back.
 *
 * Only a *change* of a switch counts, never its state at the start: a switch that reports nonsense while the laptop starts
 * must not leave anybody with a dark screen. The power button always brings light and keyboard back.
 */
#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <sys/inotify.h>
#include <sys/ioctl.h>
#include <syslog.h>
#include <unistd.h>
#include <linux/input.h>
#include <linux/uinput.h>

#define INPUT_DIR "/dev/input"
#define LIGHT_DIR "/sys/class/backlight"
#define MAX_DEVICES 24

/* ---- What to do. No system calls up here, so the test can try every case. ---- */

struct state {
	int lid_closed, folded, dark;   /* dark: switched off with the power button */
};

enum { PASS_ON = 1 };                   /* what handle() may ask for besides the new state */

static int light_wanted(const struct state *s)  { return !s->lid_closed && !s->dark; }
static int deaf_wanted(const struct state *s)   { return !light_wanted(s) || s->folded; }

static int is_game_button(int code)
{
	return code >= KEY_KP7 && code <= KEY_KP3 && code != KEY_KP5 &&
	       code != KEY_KPMINUS && code != KEY_KPPLUS;
}

static int handle(struct state *s, int type, int code, int value)
{
	if (type == EV_SW && code == SW_LID) {
		s->lid_closed = value != 0;
		s->dark = 0;
	} else if (type == EV_SW && code == SW_TABLET_MODE) {
		s->folded = value != 0;
	} else if (type == EV_KEY && code == KEY_POWER) {
		if (value == 1) {
			s->dark = light_wanted(s);
			s->lid_closed = 0;
		}
	} else if (type == EV_KEY && s->dark) {
		if (value == 1)
			s->dark = 0;            /* this key only switches the light on */
	} else if (type == EV_KEY && s->folded && !s->lid_closed && is_game_button(code) && value != 2) {
		return PASS_ON;
	}
	return 0;
}

#ifndef TEST
/* ---- Doing it. ---- */

enum kind { OTHER, KEYS, TOUCHSCREEN };  /* KEYS: the built-in keyboard and touchpad */

static struct { int fd, taken; enum kind kind; } devices[MAX_DEVICES];
static int count, game_fd = -1, lit = 1;
static volatile sig_atomic_t stop;

static void on_signal(int signal) { (void)signal; stop = 1; }

static int has_bit(const unsigned long *bits, int n)
{
	return bits[n / (8 * sizeof(long))] >> (n % (8 * sizeof(long))) & 1;
}

static void set_light(int on)
{
	DIR *dir = opendir(LIGHT_DIR);
	struct dirent *e;
	char path[300];

	while (dir && (e = readdir(dir))) {
		if (e->d_name[0] == '.')
			continue;
		snprintf(path, sizeof path, LIGHT_DIR "/%s/bl_power", e->d_name);
		int fd = open(path, O_WRONLY | O_CLOEXEC);
		if (fd < 0 || write(fd, on ? "0" : "4", 1) != 1)
			syslog(LOG_WARNING, "%s: %s", path, strerror(errno));
		if (fd >= 0)
			close(fd);
	}
	if (dir)
		closedir(dir);
	lit = on;
}

static int key_is_down(int fd)
{
	unsigned long keys[KEY_MAX / (8 * sizeof(long)) + 1] = {0};

	ioctl(fd, EVIOCGKEY(sizeof keys), keys);
	for (unsigned i = 0; i < sizeof keys / sizeof *keys; i++)
		if (keys[i])
			return 1;
	return 0;
}

/* Take the devices that nobody should hear now, and give back the others. Returns 1 if a key was still down: X must hear it
 * go up, or it would repeat that key for ever. So the caller comes back soon; "force" doesn't wait any longer. */
static int take_and_give(const struct state *s, int force)
{
	int waiting = 0;

	for (int i = 0; i < count; i++) {
		int wanted = (devices[i].kind == KEYS && deaf_wanted(s)) ||
		             (devices[i].kind == TOUCHSCREEN && !light_wanted(s));

		if (wanted == devices[i].taken)
			continue;
		if (wanted && !force && key_is_down(devices[i].fd)) {
			waiting = 1;
			continue;
		}
		if (ioctl(devices[i].fd, EVIOCGRAB, wanted))
			syslog(LOG_WARNING, "cannot %s a device: %s", wanted ? "take" : "give back", strerror(errno));
		devices[i].taken = wanted;
	}
	return waiting;
}

/* Open what can matter: the switches, the power button, the built-in keyboard and touchpad (they sit on the old PC keyboard
 * controller, BUS_I8042) and the XO-4's touch screen (BUS_I2C). A USB keyboard is never taken away from anybody. */
static void open_devices(void)
{
	DIR *dir = opendir(INPUT_DIR);
	struct dirent *e;

	while (count)
		close(devices[--count].fd);
	while (dir && (e = readdir(dir)) && count < MAX_DEVICES) {
		unsigned long keys[KEY_MAX / (8 * sizeof(long)) + 1] = {0}, switches[1] = {0};
		struct input_id id = {0};
		char path[300];

		if (strncmp(e->d_name, "event", 5))
			continue;
		snprintf(path, sizeof path, INPUT_DIR "/%s", e->d_name);
		int fd = open(path, O_RDONLY | O_NONBLOCK | O_CLOEXEC);
		if (fd < 0)
			continue;
		ioctl(fd, EVIOCGID, &id);
		ioctl(fd, EVIOCGBIT(EV_KEY, sizeof keys), keys);
		ioctl(fd, EVIOCGBIT(EV_SW, sizeof switches), switches);
		enum kind kind = id.bustype == BUS_I8042 ? KEYS :
		                 id.bustype == BUS_I2C && has_bit(keys, BTN_TOUCH) ? TOUCHSCREEN : OTHER;
		if (kind == OTHER && !has_bit(keys, KEY_POWER) && !has_bit(switches, SW_LID) && !has_bit(switches, SW_TABLET_MODE)) {
			close(fd);
			continue;
		}
		devices[count].fd = fd;
		devices[count].taken = 0;
		devices[count++].kind = kind;
	}
	if (dir)
		closedir(dir);
}

static void open_game_buttons(void)
{
	struct uinput_setup setup = { .id = { .bustype = BUS_VIRTUAL }, .name = "XO game buttons" };

	game_fd = open("/dev/uinput", O_WRONLY | O_NONBLOCK | O_CLOEXEC);
	if (game_fd < 0) {
		syslog(LOG_WARNING, "no /dev/uinput: no game buttons in e-book mode");
		return;
	}
	ioctl(game_fd, UI_SET_EVBIT, EV_KEY);
	for (int key = KEY_ESC; key <= KEY_KP3; key++)  /* udev calls it a keyboard only if it has the letters too */
		ioctl(game_fd, UI_SET_KEYBIT, key);
	if (ioctl(game_fd, UI_DEV_SETUP, &setup) || ioctl(game_fd, UI_DEV_CREATE)) {
		syslog(LOG_WARNING, "uinput: %s", strerror(errno));
		close(game_fd);
		game_fd = -1;
	}
}

static void pass_on(int code, int value)
{
	struct input_event events[2] = {
		{ .type = EV_KEY, .code = code, .value = value },
		{ .type = EV_SYN, .code = SYN_REPORT },
	};

	if (game_fd >= 0 && write(game_fd, events, sizeof events) != sizeof events)
		syslog(LOG_WARNING, "uinput: %s", strerror(errno));
}

int main(void)
{
	struct sigaction action = { .sa_handler = on_signal };
	struct state state = {0};
	char names[1024];
	int waiting = 0;                        /* how often we have waited for a key to go up */

	openlog("xo-buttons", LOG_PID, LOG_DAEMON);
	sigaction(SIGTERM, &action, NULL);
	sigaction(SIGINT, &action, NULL);
	int watch = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
	inotify_add_watch(watch, INPUT_DIR, IN_CREATE | IN_DELETE | IN_ATTRIB);
	set_light(1);                           /* in case an earlier one ended in the dark */
	open_game_buttons();
	open_devices();

	while (!stop) {
		struct pollfd fds[MAX_DEVICES + 1];
		int reopen = 0;

		for (int i = 0; i < count; i++)
			fds[i] = (struct pollfd){ .fd = devices[i].fd, .events = POLLIN };
		fds[count] = (struct pollfd){ .fd = watch, .events = POLLIN };
		if (poll(fds, count + 1, waiting ? 100 : -1) < 0)
			continue;                       /* a signal */
		for (int i = 0; i < count; i++) {
			struct input_event event;
			ssize_t n;

			while ((n = read(devices[i].fd, &event, sizeof event)) == sizeof event)
				if (handle(&state, event.type, event.code, event.value) == PASS_ON)
					pass_on(event.code, event.value);
			if (n < 0 && errno == ENODEV)
				reopen = 1;
		}
		if (light_wanted(&state) != lit) {
			set_light(!lit);
			syslog(LOG_INFO, "screen light %s", lit ? "on" : "off");
		}
		if (fds[count].revents || reopen) {     /* a device came or went: let udev finish, then look again */
			sleep(1);
			while (read(watch, names, sizeof names) > 0)
				;
			open_devices();
		}
		waiting = take_and_give(&state, waiting >= 20) ? waiting + 1 : 0;
	}
	set_light(1);
	return 0;
}
#endif
