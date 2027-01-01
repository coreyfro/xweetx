/* SPDX-License-Identifier: GPL-2.0-or-later
 * Tries every rule of xo-buttons.c without hardware:  cc -o /tmp/t test-xo-buttons.c && /tmp/t */
#define TEST
#include "xo-buttons.c"

static struct state s;
static int failed;

static void expect(const char *what, int type, int code, int value, int light, int deaf, int passed_on)
{
	int got = handle(&s, type, code, value);
	int ok = light_wanted(&s) == light && deaf_wanted(&s) == deaf && (got == PASS_ON) == passed_on;

	printf("%s %s\n", ok ? "ok  " : "FAIL", what);
	failed |= !ok;
}

int main(void)
{
	/*                                                                       light deaf passed on */
	expect("a letter changes nothing",                EV_KEY, KEY_A, 1,            1, 0, 0);
	expect("lid closed: dark and deaf",               EV_SW, SW_LID, 1,            0, 1, 0);
	expect("a key pressed by the lid: still dark",    EV_KEY, KEY_A, 1,            0, 1, 0);
	expect("lid opened: all back",                    EV_SW, SW_LID, 0,            1, 0, 0);
	expect("power button: dark",                      EV_KEY, KEY_POWER, 1,        0, 1, 0);
	expect("letting it go: still dark",               EV_KEY, KEY_POWER, 0,        0, 1, 0);
	expect("any key: light",                          EV_KEY, KEY_A, 1,            1, 0, 0);
	expect("power button again",                      EV_KEY, KEY_POWER, 1,        0, 1, 0);
	expect("... and once more: light",                EV_KEY, KEY_POWER, 1,        1, 0, 0);
	expect("game button, not folded: X hears it itself", EV_KEY, KEY_KP8, 1,       1, 0, 0);
	expect("folded: deaf, but light",                 EV_SW, SW_TABLET_MODE, 1,    1, 1, 0);
	expect("folded: a letter is dropped",             EV_KEY, KEY_A, 1,            1, 1, 0);
	expect("folded: game button passed on",           EV_KEY, KEY_KP8, 1,          1, 1, 1);
	expect("folded: and its release",                 EV_KEY, KEY_KP8, 0,          1, 1, 1);
	expect("folded: no repeats",                      EV_KEY, KEY_KP8, 2,          1, 1, 0);
	expect("folded: 5 is no game button",             EV_KEY, KEY_KP5, 1,          1, 1, 0);
	expect("folded and dark",                         EV_KEY, KEY_POWER, 1,        0, 1, 0);
	expect("a game button brings the light, no more", EV_KEY, KEY_KP1, 1,          1, 1, 0);
	expect("unfolded",                                EV_SW, SW_TABLET_MODE, 0,    1, 0, 0);
	expect("a lid that wrongly says closed",          EV_SW, SW_LID, 1,            0, 1, 0);
	expect("... the power button helps",              EV_KEY, KEY_POWER, 1,        1, 0, 0);
	puts(failed ? "FAIL" : "PASS");
	return failed;
}
