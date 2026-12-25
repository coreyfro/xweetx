################################################################################
#
# xweetx-fonts -- fonts for Sugar's languages (v0.1.1, A-271)
#
# Single files from two pinned upstream trees; there is no archive to unpack.
#
################################################################################

XWEETX_FONTS_VERSION = 1409e184a48efb0d93ce4513f9ae5b4e07716afd
XWEETX_FONTS_SITE = https://raw.githubusercontent.com/notofonts/notofonts.github.io/$(XWEETX_FONTS_VERSION)/fonts
XWEETX_FONTS_SOURCE = LICENSE
XWEETX_FONTS_DROID_SITE = https://raw.githubusercontent.com/aosp-mirror/platform_frameworks_base/android-6.0.1_r1/data/fonts
XWEETX_FONTS_NOTO = Arabic Bengali Devanagari Ethiopic Georgian Kannada Khmer \
	Sinhala Tamil Telugu Thai
XWEETX_FONTS_EXTRA_DOWNLOADS = \
	$(foreach s,$(XWEETX_FONTS_NOTO),$(XWEETX_FONTS_SITE)/NotoSans$(s)/hinted/ttf/NotoSans$(s)-Regular.ttf) \
	$(XWEETX_FONTS_DROID_SITE)/DroidSansFallbackFull.ttf \
	$(XWEETX_FONTS_DROID_SITE)/NOTICE
XWEETX_FONTS_LICENSE = OFL-1.1 (Noto), Apache-2.0 (Droid Sans Fallback)
XWEETX_FONTS_LICENSE_FILES = LICENSE NOTICE

define XWEETX_FONTS_EXTRACT_CMDS
	cp $(XWEETX_FONTS_DL_DIR)/LICENSE $(XWEETX_FONTS_DL_DIR)/NOTICE \
		$(XWEETX_FONTS_DL_DIR)/*.ttf $(@D)/
endef

define XWEETX_FONTS_INSTALL_TARGET_CMDS
	mkdir -p $(TARGET_DIR)/usr/share/fonts/xweetx
	$(INSTALL) -m 0644 $(@D)/*.ttf $(TARGET_DIR)/usr/share/fonts/xweetx/
endef

$(eval $(generic-package))
