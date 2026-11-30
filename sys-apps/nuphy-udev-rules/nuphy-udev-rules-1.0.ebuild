# SPDX-License-Identifier: MIT

EAPI=8

inherit udev

DESCRIPTION="udev rules for NuPhy keyboards and WebHID access"
HOMEPAGE="https://nuphy.com/"
SRC_URI=""

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64 arm64 x86"
IUSE=""

RDEPEND="virtual/udev"
DEPEND="${RDEPEND}"

S="${WORKDIR}"

src_install() {
	cat > "${T}/70-nuphy.rules" <<-EOF || die
		SUBSYSTEM=="hidraw", ATTRS{idVendor}=="19f5", TAG+="uaccess"
	EOF

	udev_dorules "${T}/70-nuphy.rules"
}

pkg_postinst() {
	udev_reload

	elog "Disconnect and reconnect your NuPhy keyboard."
	elog "WebHID access requires an active local desktop session"
	elog "with systemd-logind or elogind and ACL support."
}

pkg_postrm() {
	udev_reload
}
