# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit linux-mod-r1

DESCRIPTION="Extensible Virtual Display Interface"
HOMEPAGE="https://github.com/DisplayLink/evdi"
SRC_URI="https://github.com/DisplayLink/evdi/archive/refs/tags/v${PV}.zip -> ${P}.zip"

LICENSE="GPL-2 LGPL-2.1+"
SLOT="0"
KEYWORDS="~x86 ~amd64"

RDEPEND="x11-libs/libdrm"
DEPEND="${RDEPEND}
	sys-kernel/linux-headers"
BDEPEND="
	app-arch/unzip
	virtual/pkgconfig"

CONFIG_CHECK="~FB_VIRTUAL ~DRM ~I2C ~USB_SUPPORT ~USB_ARCH_HAS_HCD"

src_compile() {
	local modlist=( evdi=video:module::module )
	local modargs=( CONFIG_DRM_EVDI=m KVER="${KV_FULL}" KDIR="${KV_OUT_DIR}" CFLAGS= )
	linux-mod-r1_src_compile

	emake -C library
}

src_install() {
	linux-mod-r1_src_install
	emake -C library DESTDIR="${ED}" LIBDIR="/usr/$(get_libdir)" install
}
