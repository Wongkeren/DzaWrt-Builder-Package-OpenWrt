# mihomo-meta — Mihomo core built by DzaWrt from official MetaCubeX
# source, signed with the DzaWrt key at publish time. This replaces
# the third-party mihomo feed: DzaTunnel no longer needs another
# project's certificate or repository.
include $(TOPDIR)/rules.mk

PKG_NAME:=mihomo-meta
PKG_VERSION:=1.19.35
PKG_RELEASE:=3

# Tarball resmi per tag dari codeload.github.com: hash-nya bisa
# dihitung ulang dari unduhan asli, jadi scripts/update-mihomo.py
# dapat menaikkan versi + hash otomatis saat rilis stable baru.
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/MetaCubeX/mihomo/tar.gz/v$(PKG_VERSION)?
PKG_HASH:=e12ba99db5c0d551c32d1701e86e06827942c2e87e675570cdcffacc08fa5647

PKG_LICENSE:=GPL-3.0-or-later
PKG_MAINTAINER:=Farid

PKG_BUILD_DEPENDS:=golang/host
PKG_BUILD_PARALLEL:=1
PKG_BUILD_FLAGS:=no-mips16
PKG_BUILD_DIR:=$(BUILD_DIR)/mihomo-$(PKG_VERSION)
PKG_BUILD_TIME:=$(shell date -u -Iseconds)

GO_PKG:=github.com/metacubex/mihomo
GO_PKG_BUILD_PKG:=github.com/metacubex/mihomo
GO_PKG_LDFLAGS_X:=$(GO_PKG)/constant.Version=v$(PKG_VERSION) $(GO_PKG)/constant.BuildTime=$(PKG_BUILD_TIME)
GO_PKG_TAGS:=with_gvisor
GO_PKG_INSTALL_BIN_PATH:=/usr/libexec

include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/golang/golang-package.mk

define Package/mihomo-meta
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Mihomo core (MetaCubeX) built and signed by DzaWrt
  URL:=https://wiki.metacubex.one
  DEPENDS:=$(GO_ARCH_DEPENDS) +ca-bundle +ip-full +kmod-inet-diag +kmod-tun
  PROVIDES:=mihomo
  CONFLICTS:=mihomo-alpha
  ALTERNATIVES:=300:/usr/bin/mihomo:/usr/libexec/mihomo
endef

define Package/mihomo-meta/description
  Mihomo (Clash.Meta) core built from the official MetaCubeX source
  by the DzaWrt package builder and signed with the DzaWrt key.
  Provides the virtual mihomo package used by DzaTunnel.
endef

define Package/mihomo-meta/install
	$(call GoPackage/Package/Install/Bin,$(1))
endef

define Build/Prepare
	$(Build/Prepare/Default)
	$(RM) -r $(PKG_BUILD_DIR)/rules/logic_test
endef

$(eval $(call GoBinPackage,mihomo-meta))
$(eval $(call BuildPackage,mihomo-meta))
