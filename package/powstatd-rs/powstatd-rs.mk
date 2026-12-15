################################################################################
#
# powstatd-rs -- Rust reference implementation of the WP-16 power-state
# daemon (Instruction 43 B9 / Instruction 44 N7; the C/libdbus twin is
# powstatd). std only, zero crates: the D-Bus wire protocol is hand-rolled,
# so the build needs nothing but host rustc and the target's cross gcc.
#
################################################################################

# No download: source lives in this repo (external tree); SITE_METHOD=local
# builds in place (see powstatd.mk for the same pattern). Binary lands in
# src/build/ (gitignored), installed stripped.
POWSTATD_RS_VERSION = 1.0
POWSTATD_RS_SITE = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/powstatd-rs/src
POWSTATD_RS_SITE_METHOD = local
POWSTATD_RS_LICENSE = GPL-2.0+
# host-rustc provides the compiler; dbus guarantees the system bus is in the
# image (the daemon hand-rolls the wire protocol, so it does NOT link libdbus).
POWSTATD_RS_DEPENDENCIES = host-rustc dbus

# i586-unknown-linux-musl: the triple Buildroot derives for this board
# (configs/xo1_defconfig: BR2_i586 + musl). host-rust-bin installs the
# prebuilt target std for it (tarball exists upstream; verified HTTP 200
# 2026-12-15). The target baseline carries no SSE -- check-elf.sh (run by
# tools/build.sh) is the arbiter; the N7 postcheck re-scans the two binaries.
POWSTATD_RS_RUST_TARGET = i586-unknown-linux-musl

define POWSTATD_RS_BUILD_CMDS
	mkdir -p $(@D)/build
	$(HOST_DIR)/bin/rustc \
		--edition=2021 \
		--crate-type bin \
		--target=$(POWSTATD_RS_RUST_TARGET) \
		-O \
		-C linker=$(TARGET_CROSS)gcc \
		-C link-arg=--sysroot=$(STAGING_DIR) \
		-o $(@D)/build/powstatd-rs \
		$(@D)/main.rs
endef

define POWSTATD_RS_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 755 -s $(@D)/build/powstatd-rs $(TARGET_DIR)/usr/bin/powstatd-rs
endef

$(eval $(generic-package))