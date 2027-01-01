// SPDX-License-Identifier: GPL-2.0
/*
 * Are the three wires between the XO-4's sound chip and its processor alive?
 * A test, not a driver: it runs once when it is loaded, for about 20 ms.
 *
 * The processor can read the level of a pin only while the pin is an ordinary
 * input (job 0), not while it belongs to the sound port. And normally the
 * processor makes the clocks, so there would be nothing to read then. So for
 * a moment the sound chip makes the clocks itself:
 *
 *   1. bit clock, frame and data from the chip (pins 25, 26, 28) become inputs
 *   2. count how often they change: nobody drives the clocks, so hardly ever
 *   3. the sound chip makes the clocks
 *   4. count again: now they should change all the time
 *   5. everything as it was, in the opposite order
 *
 * The pins are inputs before the chip begins to drive them and until it has
 * stopped, so never do both sides drive one wire. If anything isn't as
 * expected at the start, nothing is changed.
 *
 * Use it through sound-wires.py: the chip must be recording.
 */
#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/delay.h>
#include <linux/i2c.h>
#include <linux/io.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/regmap.h>

#define PINS		0xd401e0b4	/* pin 24; one word for each pin */
#define LEVELS		0xd4019000	/* pins 0 to 31, one bit each */
#define DIRECTIONS	0x0c		/* behind it; 1 is an output */
#define JOB		0x7		/* in a pin's word; 0: ordinary pin */

#define CHIP		"0-001a"
#define FORMAT		0x34		/* a register of the sound chip */
#define CLOCKS_COME_IN	BIT(15)		/* in FORMAT */
#define POWER		0x3b
#define RECORDER_ON	0x0c00		/* in POWER */

#define LOOKS		20000

static const struct {
	int number;
	u32 normal;
	const char *name;
} wires[] = {
	{ 25, 0x141, "bit clock" },
	{ 26, 0x041, "frame" },
	{ 28, 0x0c1, "data from the chip" },
};

static void __iomem *pins, *levels;

static void __iomem *pin(int i)
{
	return pins + 4 * (wires[i].number - 24);
}

static void look(const char *who)
{
	int high[ARRAY_SIZE(wires)] = {}, changes[ARRAY_SIZE(wires)] = {};
	u32 now, before = readl(levels);
	int i, n;

	for (n = 0; n < LOOKS; n++) {
		now = readl(levels);
		for (i = 0; i < ARRAY_SIZE(wires); i++) {
			high[i] += !!(now & BIT(wires[i].number));
			changes[i] += !!((now ^ before) & BIT(wires[i].number));
		}
		before = now;
	}
	for (i = 0; i < ARRAY_SIZE(wires); i++)
		pr_info("%s: pin %d %s: high %d, changes %d, of %d\n", who,
			wires[i].number, wires[i].name, high[i], changes[i],
			LOOKS);
}

static int as_expected(struct regmap *chip)
{
	unsigned int format, power;
	u32 outputs = readl(levels + DIRECTIONS);
	int i, error;

	for (i = 0; i < ARRAY_SIZE(wires); i++) {
		if (readl(pin(i)) != wires[i].normal ||
		    outputs & BIT(wires[i].number)) {
			pr_err("pin %d is set to %x, output %d: not expected\n",
			       wires[i].number, readl(pin(i)),
			       !!(outputs & BIT(wires[i].number)));
			return -EINVAL;
		}
	}
	error = regmap_read(chip, FORMAT, &format);
	if (!error)
		error = regmap_read(chip, POWER, &power);
	if (error)
		return error;
	if (!(format & CLOCKS_COME_IN) ||
	    (power & RECORDER_ON) != RECORDER_ON) {
		pr_err("the sound chip isn't recording: %04x %04x\n",
		       format, power);
		return -EINVAL;
	}
	return 0;
}

static int test(struct regmap *chip)
{
	int i, error, back;

	error = as_expected(chip);
	if (error)
		return error;

	for (i = 0; i < ARRAY_SIZE(wires); i++)
		writel(wires[i].normal & ~JOB, pin(i));
	usleep_range(100, 200);
	look("nobody drives");

	error = regmap_update_bits(chip, FORMAT, CLOCKS_COME_IN, 0);
	usleep_range(5000, 6000);
	if (!error)
		look("the chip drives");

	back = regmap_update_bits(chip, FORMAT, CLOCKS_COME_IN, CLOCKS_COME_IN);
	if (back) {
		/* The chip may still drive: then the pins must stay inputs. */
		pr_err("the sound chip didn't answer, pins stay inputs\n");
		return back;
	}
	usleep_range(5000, 6000);
	for (i = 0; i < ARRAY_SIZE(wires); i++) {
		writel(wires[i].normal, pin(i));
		pr_info("pin %d is %x again\n", wires[i].number, readl(pin(i)));
	}
	return error;
}

static int __init sound_wires_init(void)
{
	struct device *device;
	struct regmap *chip;
	int error = -ENOMEM;

	if (!of_machine_is_compatible("olpc,xo-cl4"))
		return -ENODEV;
	device = bus_find_device_by_name(&i2c_bus_type, NULL, CHIP);
	if (!device)
		return -ENODEV;
	chip = dev_get_regmap(device, NULL);
	if (!chip) {
		put_device(device);
		return -ENODEV;
	}

	pins = ioremap(PINS, 0x20);
	levels = ioremap(LEVELS, 0x10);
	if (pins && levels)
		error = test(chip);
	if (levels)
		iounmap(levels);
	if (pins)
		iounmap(pins);
	put_device(device);
	return error;
}
module_init(sound_wires_init);

static void __exit sound_wires_exit(void)
{
}
module_exit(sound_wires_exit);

MODULE_DESCRIPTION("XO-4: are the wires of the sound chip alive?");
MODULE_LICENSE("GPL");
