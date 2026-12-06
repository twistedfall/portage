# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop xdg

DESCRIPTION="UltiMaker Cura 3D printing slicer"
HOMEPAGE="https://github.com/Ultimaker/Cura"
SRC_URI="https://github.com/Ultimaker/Cura/releases/download/${PV}/UltiMaker-Cura-${PV}-linux-X64.AppImage -> ${P}.AppImage"

S="${WORKDIR}/squashfs-root"
LICENSE="AGPL-3+ LGPL-3"
SLOT="0"
KEYWORDS="-* ~amd64"
RESTRICT="bindist mirror strip"

BDEPEND="dev-util/patchelf"
RDEPEND="
	media-libs/libglvnd[X]
	media-libs/mesa[opengl]
	>=sys-devel/gcc-13.2.0
	>=sys-libs/glibc-2.38
	sys-libs/libxcrypt[compat]
	virtual/zlib
	x11-libs/libdrm
"

QA_PREBUILT="opt/${PN}/*"

src_unpack() {
	cp "${DISTDIR}/${P}.AppImage" "${WORKDIR}/" || die
	chmod +x "${WORKDIR}/${P}.AppImage" || die
	"${WORKDIR}/${P}.AppImage" --appimage-extract >/dev/null || die "AppImage extraction failed"
}

src_prepare() {
	default

	# Use the host glibc with the system graphics drivers.
	rm -rf runtime/compat || die

	# Cura does not use these modules, whose required libraries are absent.
	rm -r PyQt6/Qt6/qml/QtQml/StateMachine || die
	rm lib/x86_64-linux-gnu/security/pam_{extrausers,unix}.so || die

	# Replace the upstream build paths, including empty RUNPATH entries.
	local elf
	for elf in CuraEngine lib{Arcus,Savitar,cura-formulae-engine,nest2d}.so libnlopt.so.1.0.0 \
		libtbbmalloc_proxy.so.2.17 py{Arcus,Savitar,nest2d}.so \
		py{Dulcificum,Uvula}.cpython-312-x86_64-linux-gnu.so; do
		patchelf --set-rpath '$ORIGIN' "${elf}" || die
	done

	# Cura launches the slicing engine as a separate process.
	patchelf --set-interpreter /lib64/ld-linux-x86-64.so.2 CuraEngine || die
}

src_install() {
	dodir "/opt/${PN}"
	cp -a --no-preserve=ownership . "${ED}/opt/${PN}/" || die
	chmod -R u=rwX,go=rX "${ED}/opt/${PN}" || die
	dosym -r "/opt/${PN}/AppRun" "/usr/bin/${PN}"

	doicon -s scalable cura-icon.svg
	doicon -s 128 usr/share/icons/hicolor/128x128/apps/cura-icon.png
	make_desktop_entry "${PN} %F" "UltiMaker Cura" cura-icon "Graphics;3DGraphics;"
}
