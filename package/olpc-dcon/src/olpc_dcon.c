// SPDX-License-Identifier: GPL-2.0
/*
 * OLPC DCON (Display CONtroller) driver -- port for Linux 6.18+.
 *
 * Based on drivers/staging/olpc_dcon, removed from mainline in 6.13:
 *   Copyright (C) 2006-2007 Red Hat, Inc.  (David Woodhouse)
 *   Copyright (C) 2006-2007 Advanced Micro Devices, Inc.  (Jordan Crouse)
 *   Copyright (C) 2009 VIA Technology, Inc.
 *   Copyright (C) 2010-2011 Andres Salomon <dilinger@queued.net>
 * Port: OLPC Modern project, 2026.
 *
 * Scope (v1):
 *   - backlight class device "dcon-bl" (0..15; 0 switches the backlight off)
 *   - /sys/devices/platform/dcon/{mode,monochrome,sleep,resumeline,freeze}
 *     (same paths as the old driver, so OLPC userspace keeps working)
 *   - DCON power-down via the EC (sleep)
 *   - freeze: EXPERIMENTAL, behind enable_freeze=1.  It only toggles DCONLOAD;
 *     the old fbdev blanking integration (registered_fb) no longer exists.
 *
 * Platforms:
 *   - XO-1:        CS5536 GPIOs, DCON auto-detected on the SMBus at 0x0d
 *   - XO-1.75/XO-4: device tree, compatible "olpc,xo1.75-dcon", "load-gpios"
 */

#define pr_fmt(fmt) KBUILD_MODNAME ": " fmt

#include <linux/module.h>
#include <linux/i2c.h>
#include <linux/platform_device.h>
#include <linux/backlight.h>
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/gpio/machine.h>
#include <linux/olpc-ec.h>
#include <linux/of.h>
#include <linux/mutex.h>
#include <linux/reboot.h>
#include <linux/panic_notifier.h>
#include <linux/ktime.h>
#include <linux/slab.h>

#ifdef CONFIG_X86
#include <linux/cs5535.h>
#include <asm/olpc.h>
#endif

/* ---- registers (unchanged from the original driver) ---------------- */
#define DCON_REG_ID		0x00
#define DCON_REG_MODE		0x01
#define  MODE_PASSTHRU		BIT(0)
#define  MODE_SLEEP		BIT(1)
#define  MODE_SLEEP_AUTO	BIT(2)
#define  MODE_BL_ENABLE		BIT(3)
#define  MODE_BLANK		BIT(4)
#define  MODE_CSWIZZLE		BIT(5)
#define  MODE_COL_AA		BIT(6)
#define  MODE_MONO_LUMA		BIT(7)
#define  MODE_SCAN_INT		BIT(8)
#define  MODE_CLOCKDIV		BIT(9)
#define DCON_REG_SCAN_INT	0x09
#define DCON_REG_BRIGHT		0x0a
#define DCON_REG_MEM_OPT_A	0x41
#define DCON_REG_MEM_OPT_B	0x42
#define  MEM_DLL_CLOCK_DELAY	BIT(0)
#define  MEM_POWER_DOWN		BIT(8)
#define  MEM_SOFT_RESET		BIT(0)

#define DCON_I2C_ADDR		0x0d
#define DCON_STABILIZE_TRIES	3

static ushort resumeline = 898;
module_param(resumeline, ushort, 0444);
MODULE_PARM_DESC(resumeline, "Scanline to interrupt on during resume");

static bool enable_freeze;
module_param(enable_freeze, bool, 0444);
MODULE_PARM_DESC(enable_freeze,
		 "Experimental: allow 'freeze' (DCONLOAD only, no fb blanking)");

struct dcon_priv {
	struct i2c_client *client;
	struct platform_device *pdev;	/* /sys/devices/platform/dcon */
	struct backlight_device *bl_dev;
	struct gpio_desc *load;		/* DCONLOAD: 1 = CPU drives the panel */
	struct gpiod_lookup_table *lookup;	/* XO-1 only */
	struct notifier_block reboot_nb;
	struct notifier_block panic_nb;
	struct mutex lock;		/* serialises register shadow updates */
	ktime_t load_time;
	u16 disp_mode;			/* shadow of DCON_REG_MODE */
	u8 bl_val;
	bool xo1;
	bool mono;
	bool asleep;
	bool frozen;
};

static s32 dcon_write(struct dcon_priv *dcon, u8 reg, u16 val)
{
	return i2c_smbus_write_word_data(dcon->client, reg, val);
}

static s32 dcon_read(struct dcon_priv *dcon, u8 reg)
{
	return i2c_smbus_read_word_data(dcon->client, reg);
}

/* ---- hardware init / power ------------------------------------------ */

static int dcon_hw_init(struct dcon_priv *dcon, bool is_init)
{
	s32 ver = dcon_read(dcon, DCON_REG_ID);

	if (ver < 0)
		return ver;
	if ((ver >> 8) != 0xdc) {
		dev_err(&dcon->client->dev, "DCON ID not 0xDCxx: 0x%04x\n", ver);
		return -ENXIO;
	}
	if (ver < 0xdc02) {
		dev_err(&dcon->client->dev, "DCON v1 is unsupported\n");
		return -ENODEV;
	}
	if (is_init)
		dev_info(&dcon->client->dev, "DCON version %x\n", ver & 0xff);

	/* SDRAM setup/hold time, memory controller options */
	dcon_write(dcon, 0x3a, 0xc040);
	dcon_write(dcon, DCON_REG_MEM_OPT_A, 0x0000);
	dcon_write(dcon, DCON_REG_MEM_OPT_A, MEM_DLL_CLOCK_DELAY | MEM_POWER_DOWN);
	dcon_write(dcon, DCON_REG_MEM_OPT_B, MEM_SOFT_RESET);

	/* Colour swizzle, anti-aliasing, passthrough, backlight on */
	if (is_init)
		dcon->disp_mode = MODE_PASSTHRU | MODE_BL_ENABLE |
				  MODE_CSWIZZLE | MODE_COL_AA;
	dcon_write(dcon, DCON_REG_MODE, dcon->disp_mode);
	dcon_write(dcon, DCON_REG_SCAN_INT, resumeline);
	return 0;
}

#ifdef CONFIG_X86
/*
 * XO-1: after powering the DCON up, hold SMB_DATA high for 16 SMB_CLK
 * cycles to reset its SMBus state machine (HiMax / Mitch Bradley).
 */
static void dcon_wiggle_xo1(void)
{
	int x;

	cs5535_gpio_set(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_VAL);
	cs5535_gpio_set(OLPC_GPIO_SMB_DATA, GPIO_OUTPUT_VAL);
	cs5535_gpio_set(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_ENABLE);
	cs5535_gpio_set(OLPC_GPIO_SMB_DATA, GPIO_OUTPUT_ENABLE);
	cs5535_gpio_clear(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_AUX1);
	cs5535_gpio_clear(OLPC_GPIO_SMB_DATA, GPIO_OUTPUT_AUX1);
	cs5535_gpio_clear(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_AUX2);
	cs5535_gpio_clear(OLPC_GPIO_SMB_DATA, GPIO_OUTPUT_AUX2);
	cs5535_gpio_clear(OLPC_GPIO_SMB_CLK, GPIO_INPUT_AUX1);
	cs5535_gpio_clear(OLPC_GPIO_SMB_DATA, GPIO_INPUT_AUX1);

	for (x = 0; x < 16; x++) {
		udelay(5);
		cs5535_gpio_clear(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_VAL);
		udelay(5);
		cs5535_gpio_set(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_VAL);
	}
	udelay(5);
	cs5535_gpio_set(OLPC_GPIO_SMB_CLK, GPIO_OUTPUT_AUX1);
	cs5535_gpio_set(OLPC_GPIO_SMB_DATA, GPIO_OUTPUT_AUX1);
	cs5535_gpio_set(OLPC_GPIO_SMB_CLK, GPIO_INPUT_AUX1);
	cs5535_gpio_set(OLPC_GPIO_SMB_DATA, GPIO_INPUT_AUX1);
}
#endif

static int dcon_ec_power(bool on)
{
	u8 pm = on ? 1 : 0;

	return olpc_ec_cmd(EC_DCON_POWER_MODE, &pm, 1, NULL, 0);
}

/*
 * Bring the DCON's bus back after a power-up.  The original driver looped
 * forever (and BUG()ed on newer boards); here we give up after a few tries.
 */
static int dcon_bus_stabilize(struct dcon_priv *dcon, bool powered_down)
{
	int tries, t, rc;
	s32 x = -1;

	for (tries = 0; tries < DCON_STABILIZE_TRIES; tries++) {
		if (powered_down) {
			rc = dcon_ec_power(true);
			if (rc) {
				dev_warn(&dcon->client->dev,
					 "EC refused DCON power-up: %d\n", rc);
				return rc;
			}
			usleep_range(10000, 11000);
		}
#ifdef CONFIG_X86
		if (dcon->xo1)
			dcon_wiggle_xo1();
#endif
		for (t = 0; t < 50 && x < 0; t++) {
			usleep_range(1000, 1100);
			x = dcon_read(dcon, DCON_REG_ID);
		}
		if (x >= 0)
			return powered_down ? dcon_hw_init(dcon, false) : 0;

		dev_err(&dcon->client->dev,
			"DCON bus did not come back, power-cycling (try %d)\n",
			tries + 1);
		dcon_ec_power(false);
		msleep(100);
		powered_down = true;
	}
	return -EIO;
}

/* ---- features --------------------------------------------------------- */

static void dcon_set_backlight(struct dcon_priv *dcon, u8 level)
{
	dcon->bl_val = level;
	dcon_write(dcon, DCON_REG_BRIGHT, level);

	/* level 0 switches the backlight off entirely (sunlight / power) */
	if (level == 0 && (dcon->disp_mode & MODE_BL_ENABLE)) {
		dcon->disp_mode &= ~MODE_BL_ENABLE;
		dcon_write(dcon, DCON_REG_MODE, dcon->disp_mode);
	} else if (level && !(dcon->disp_mode & MODE_BL_ENABLE)) {
		dcon->disp_mode |= MODE_BL_ENABLE;
		dcon_write(dcon, DCON_REG_MODE, dcon->disp_mode);
	}
}

static void dcon_set_mono(struct dcon_priv *dcon, bool mono)
{
	if (dcon->mono == mono)
		return;
	dcon->mono = mono;
	if (mono) {
		dcon->disp_mode &= ~(MODE_CSWIZZLE | MODE_COL_AA);
		dcon->disp_mode |= MODE_MONO_LUMA;
	} else {
		dcon->disp_mode &= ~MODE_MONO_LUMA;
		dcon->disp_mode |= MODE_CSWIZZLE | MODE_COL_AA;
	}
	dcon_write(dcon, DCON_REG_MODE, dcon->disp_mode);
}

static bool dcon_can_sleep(void)
{
#ifdef CONFIG_X86
	/* pre-C2 XO-1 boards cannot power the DCON down safely */
	if (machine_is_olpc() && !olpc_board_at_least(olpc_board(0xc2)))
		return false;
#endif
	return true;
}

static void dcon_sleep(struct dcon_priv *dcon, bool sleep)
{
	int rc;

	if (dcon->asleep == sleep || !dcon_can_sleep())
		return;

	if (sleep) {
		rc = dcon_ec_power(false);
		if (rc)
			dev_warn(&dcon->client->dev,
				 "unable to power DCON down: %d\n", rc);
		else
			dcon->asleep = true;
		return;
	}

	if (dcon->bl_val)
		dcon->disp_mode |= MODE_BL_ENABLE;
	rc = dcon_bus_stabilize(dcon, true);
	if (rc)
		dev_warn(&dcon->client->dev, "unable to re-init DCON: %d\n", rc);
	else
		dcon->asleep = false;
	dcon_set_backlight(dcon, dcon->bl_val);
}

/* DCON gets confused if DCONLOAD changes faster than about a frame time */
static void dcon_load_holdoff(struct dcon_priv *dcon)
{
	while (ktime_ms_delta(ktime_get(), dcon->load_time) <= 20)
		usleep_range(4000, 5000);
}

static int dcon_set_frozen(struct dcon_priv *dcon, bool frozen)
{
	if (!enable_freeze || !dcon->load)
		return -EOPNOTSUPP;
	if (dcon->frozen == frozen)
		return 0;
	dcon_load_holdoff(dcon);
	/* DCONLOAD low: the DCON holds the last frame; high: CPU drives */
	gpiod_set_value_cansleep(dcon->load, frozen ? 0 : 1);
	dcon->load_time = ktime_get();
	msleep(45);	/* >= 2 frames at 50 Hz; no IRQ handshake in v1 */
	dcon->frozen = frozen;
	return 0;
}

/* ---- sysfs: /sys/devices/platform/dcon/ ------------------------------ */

static ssize_t mode_show(struct device *dev, struct device_attribute *attr,
			 char *buf)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%4.4X\n", dcon->disp_mode);
}
static DEVICE_ATTR_RO(mode);

static ssize_t monochrome_show(struct device *dev,
			       struct device_attribute *attr, char *buf)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%d\n", dcon->mono);
}

static ssize_t monochrome_store(struct device *dev,
				struct device_attribute *attr,
				const char *buf, size_t count)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);
	bool v;
	int rc = kstrtobool(buf, &v);

	if (rc)
		return rc;
	mutex_lock(&dcon->lock);
	dcon_set_mono(dcon, v);
	mutex_unlock(&dcon->lock);
	return count;
}
static DEVICE_ATTR_RW(monochrome);

static ssize_t sleep_show(struct device *dev, struct device_attribute *attr,
			  char *buf)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%d\n", dcon->asleep);
}

static ssize_t sleep_store(struct device *dev, struct device_attribute *attr,
			   const char *buf, size_t count)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);
	bool v;
	int rc = kstrtobool(buf, &v);

	if (rc)
		return rc;
	mutex_lock(&dcon->lock);
	dcon_sleep(dcon, v);
	mutex_unlock(&dcon->lock);
	return count;
}
static DEVICE_ATTR_RW(sleep);

static ssize_t freeze_show(struct device *dev, struct device_attribute *attr,
			   char *buf)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);

	return sysfs_emit(buf, "%d\n", dcon->frozen);
}

static ssize_t freeze_store(struct device *dev, struct device_attribute *attr,
			    const char *buf, size_t count)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);
	unsigned long v;
	int rc = kstrtoul(buf, 10, &v);

	if (rc)
		return rc;
	if (v > 2)
		return -EINVAL;
	mutex_lock(&dcon->lock);
	rc = dcon_set_frozen(dcon, v != 0);	/* 1 and 2 both mean "freeze" */
	mutex_unlock(&dcon->lock);
	return rc ? rc : count;
}
static DEVICE_ATTR_RW(freeze);

static ssize_t resumeline_show(struct device *dev,
			       struct device_attribute *attr, char *buf)
{
	return sysfs_emit(buf, "%u\n", resumeline);
}

static ssize_t resumeline_store(struct device *dev,
				struct device_attribute *attr,
				const char *buf, size_t count)
{
	struct dcon_priv *dcon = dev_get_drvdata(dev);
	u16 rl;
	int rc = kstrtou16(buf, 10, &rl);

	if (rc)
		return rc;
	mutex_lock(&dcon->lock);
	resumeline = rl;
	dcon_write(dcon, DCON_REG_SCAN_INT, rl);
	mutex_unlock(&dcon->lock);
	return count;
}
static DEVICE_ATTR_RW(resumeline);

static struct attribute *dcon_attrs[] = {
	&dev_attr_mode.attr,
	&dev_attr_monochrome.attr,
	&dev_attr_sleep.attr,
	&dev_attr_freeze.attr,
	&dev_attr_resumeline.attr,
	NULL
};
ATTRIBUTE_GROUPS(dcon);

/* ---- backlight ------------------------------------------------------- */

static int dcon_bl_update(struct backlight_device *bd)
{
	struct dcon_priv *dcon = bl_get_data(bd);
	u8 level = backlight_get_brightness(bd) & 0x0f;

	mutex_lock(&dcon->lock);
	if (level != dcon->bl_val)
		dcon_set_backlight(dcon, level);
	/* power the DCON down while the framebuffer is blanked */
	dcon_sleep(dcon, !!(bd->props.state & BL_CORE_FBBLANK));
	mutex_unlock(&dcon->lock);
	return 0;
}

static int dcon_bl_get(struct backlight_device *bd)
{
	struct dcon_priv *dcon = bl_get_data(bd);

	return dcon->bl_val;
}

static const struct backlight_ops dcon_bl_ops = {
	.update_status	= dcon_bl_update,
	.get_brightness	= dcon_bl_get,
};

/* ---- notifiers --------------------------------------------------------- */

static int dcon_reboot_notify(struct notifier_block *nb, unsigned long ev,
			      void *unused)
{
	struct dcon_priv *dcon = container_of(nb, struct dcon_priv, reboot_nb);

	/* Turn the DCON off entirely */
	dcon_write(dcon, DCON_REG_MODE, 0x39);
	dcon_write(dcon, DCON_REG_MODE, 0x32);
	return NOTIFY_DONE;
}

static int dcon_panic_notify(struct notifier_block *nb, unsigned long ev,
			     void *unused)
{
	struct dcon_priv *dcon = container_of(nb, struct dcon_priv, panic_nb);

	/* make sure a panic message is actually visible */
	if (dcon->load)
		gpiod_set_value(dcon->load, 1);
	return NOTIFY_DONE;
}

/* ---- GPIO acquisition -------------------------------------------------- */

#ifdef CONFIG_X86
static int dcon_get_gpios_xo1(struct dcon_priv *dcon)
{
	struct device *dev = &dcon->client->dev;
	struct gpiod_lookup_table *t;
	bool cpu_drives;

	/* the CS5536 GPIO lines are not described anywhere; map them here */
	t = devm_kzalloc(dev, struct_size(t, table, 2), GFP_KERNEL);
	if (!t)
		return -ENOMEM;
	t->dev_id = dev_name(dev);
	t->table[0] = (struct gpiod_lookup)
		GPIO_LOOKUP("cs5535-gpio", OLPC_GPIO_DCON_LOAD, "load",
			    GPIO_ACTIVE_HIGH);
	gpiod_add_lookup_table(t);
	dcon->lookup = t;

	/*
	 * Read GPIO_OUTPUT_VAL, not the pin: OFW disables input on this pin,
	 * so read-back is invalid until the first write.
	 */
	cpu_drives = cs5535_gpio_isset(OLPC_GPIO_DCON_LOAD, GPIO_OUTPUT_VAL);
	dcon->load = devm_gpiod_get(dev, "load",
				    cpu_drives ? GPIOD_OUT_HIGH : GPIOD_OUT_LOW);
	if (IS_ERR(dcon->load)) {
		int rc = PTR_ERR(dcon->load);

		dcon->load = NULL;
		return rc;	/* -EPROBE_DEFER until gpio-cs5535 is up */
	}
	dcon->frozen = !cpu_drives;
	return 0;
}
#endif

static int dcon_get_gpios_dt(struct dcon_priv *dcon)
{
	struct device *dev = &dcon->client->dev;
	int val;

	dcon->load = devm_gpiod_get_optional(dev, "load", GPIOD_ASIS);
	if (IS_ERR(dcon->load))
		return PTR_ERR(dcon->load);
	if (!dcon->load)
		return 0;	/* no freeze support, everything else works */
	val = gpiod_get_value_cansleep(dcon->load);
	if (val < 0)
		val = 1;
	dcon->frozen = !val;
	return gpiod_direction_output(dcon->load, val);
}

/* ---- probe / remove ---------------------------------------------------- */

static int dcon_probe(struct i2c_client *client)
{
	struct dcon_priv *dcon;
	struct backlight_properties props = {
		.type = BACKLIGHT_RAW,
		.max_brightness = 15,
		.power = BACKLIGHT_POWER_ON,
	};
	int rc;

	dcon = devm_kzalloc(&client->dev, sizeof(*dcon), GFP_KERNEL);
	if (!dcon)
		return -ENOMEM;
	dcon->client = client;
	dcon->xo1 = IS_ENABLED(CONFIG_X86) && !client->dev.of_node;
	mutex_init(&dcon->lock);
	i2c_set_clientdata(client, dcon);

#ifdef CONFIG_X86
	if (dcon->xo1)
		rc = dcon_get_gpios_xo1(dcon);
	else
#endif
		rc = dcon_get_gpios_dt(dcon);
	if (rc)
		goto err_lookup;

	rc = dcon_hw_init(dcon, true);
	if (rc)
		goto err_lookup;

	/*
	 * Firmware can hand over with the display frozen (DCONLOAD low; a quiet
	 * boot shows its logo that way).  With freeze control off, nothing could
	 * ever release it again, so give the panel back to the CPU here.
	 */
	if (dcon->frozen && dcon->load && !enable_freeze) {
		gpiod_set_value_cansleep(dcon->load, 1);
		dcon->load_time = ktime_get();
		dcon->frozen = false;
		dev_info(&client->dev, "display was frozen by firmware; released\n");
	}

	/* compat device: /sys/devices/platform/dcon/... */
	dcon->pdev = platform_device_alloc("dcon", PLATFORM_DEVID_NONE);
	if (!dcon->pdev) {
		rc = -ENOMEM;
		goto err_lookup;
	}
	dcon->pdev->dev.groups = dcon_groups;
	platform_set_drvdata(dcon->pdev, dcon);
	rc = platform_device_add(dcon->pdev);
	if (rc) {
		platform_device_put(dcon->pdev);
		goto err_lookup;
	}

	dcon->bl_val = dcon_read(dcon, DCON_REG_BRIGHT) & 0x0f;
	props.brightness = dcon->bl_val;
	dcon->bl_dev = backlight_device_register("dcon-bl", &dcon->pdev->dev,
						 dcon, &dcon_bl_ops, &props);
	if (IS_ERR(dcon->bl_dev)) {
		dev_err(&client->dev, "cannot register backlight: %ld\n",
			PTR_ERR(dcon->bl_dev));
		dcon->bl_dev = NULL;
	}

	dcon->reboot_nb.notifier_call = dcon_reboot_notify;
	dcon->reboot_nb.priority = -1;
	register_reboot_notifier(&dcon->reboot_nb);
	dcon->panic_nb.notifier_call = dcon_panic_notify;
	atomic_notifier_chain_register(&panic_notifier_list, &dcon->panic_nb);

	dev_info(&client->dev, "ready (%s, freeze %s)\n",
		 dcon->xo1 ? "XO-1" : "device tree",
		 enable_freeze && dcon->load ? "enabled" : "disabled");
	return 0;

err_lookup:
	if (dcon->lookup)
		gpiod_remove_lookup_table(dcon->lookup);
	return rc;
}

static void dcon_remove(struct i2c_client *client)
{
	struct dcon_priv *dcon = i2c_get_clientdata(client);

	atomic_notifier_chain_unregister(&panic_notifier_list, &dcon->panic_nb);
	unregister_reboot_notifier(&dcon->reboot_nb);
	backlight_device_unregister(dcon->bl_dev);
	platform_device_unregister(dcon->pdev);
	if (dcon->lookup)
		gpiod_remove_lookup_table(dcon->lookup);
}

/* XO-1 has no firmware description of the DCON: probe the SMBus for it */
static int dcon_detect(struct i2c_client *client, struct i2c_board_info *info)
{
#ifdef CONFIG_X86
	if (!machine_is_olpc() || !olpc_has_dcon())
		return -ENODEV;
	strscpy(info->type, "olpc_dcon", I2C_NAME_SIZE);
	return 0;
#else
	return -ENODEV;
#endif
}

static const unsigned short dcon_addrs[] = { DCON_I2C_ADDR, I2C_CLIENT_END };

static const struct i2c_device_id dcon_ids[] = {
	{ "olpc_dcon" },
	{ }
};
MODULE_DEVICE_TABLE(i2c, dcon_ids);

static const struct of_device_id dcon_of_ids[] = {
	{ .compatible = "olpc,xo1.75-dcon" },
	{ }
};
MODULE_DEVICE_TABLE(of, dcon_of_ids);

static struct i2c_driver dcon_driver = {
	.driver = {
		.name = "olpc_dcon",
		.of_match_table = dcon_of_ids,
	},
	.class		= I2C_CLASS_HWMON,
	.id_table	= dcon_ids,
	.probe		= dcon_probe,
	.remove		= dcon_remove,
	.detect		= dcon_detect,
	.address_list	= dcon_addrs,
};
module_i2c_driver(dcon_driver);

MODULE_DESCRIPTION("OLPC DCON display controller (backlight, mono mode, sleep)");
MODULE_LICENSE("GPL");
