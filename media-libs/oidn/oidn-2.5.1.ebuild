# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..13} )
ROCM_VERSION=6.4.3

inherit cmake cuda python-any-r1 rocm

DESCRIPTION="Intel Open Image Denoise library"
HOMEPAGE="https://www.openimagedenoise.org https://github.com/RenderKit/oidn"

SRC_URI="https://github.com/RenderKit/${PN}/releases/download/v${PV}/${P}.src.tar.gz -> ${P}.tar.gz"

# CUDA builds use the CUTLASS headers shipped with this release.
LICENSE="Apache-2.0 cuda? ( BSD )"
SLOT="0/${PV}"
KEYWORDS="~amd64 ~arm64"
IUSE="apps cuda hip openimageio test"
REQUIRED_USE="
	test? ( apps )
"
RESTRICT="!test? ( test )"

RDEPEND="
	dev-cpp/tbb:=
	cuda? ( >=dev-util/nvidia-cuda-toolkit-12.8:= )
	hip? ( >=dev-util/hip-6.4.2:= )
	openimageio? ( media-libs/openimageio:= )
"
DEPEND="${RDEPEND}"
BDEPEND="
	${PYTHON_DEPS}
	>=dev-lang/ispc-1.30.0
"

PATCHES=(
	"${FILESDIR}/${P}-amdgpu-targets.patch"
)

src_prepare() {
	if use cuda; then
		cuda_src_prepare
	fi

	if use hip; then
		# https://bugs.gentoo.org/930391
		sed "/-Wno-unused-result/s:): --rocm-path=${EPREFIX}/usr):" \
			-i devices/hip/CMakeLists.txt || die
	fi

	# do not fortify source -- bug 895018
	sed -e "s/-D_FORTIFY_SOURCE=2//g" -i cmake/oidn_platform.cmake || die

	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DOIDN_APPS="$(usex apps)"

		-DOIDN_LIBRARY_VERSIONED="yes"
		-DOIDN_DEVICE_CPU="yes"
		-DOIDN_DEVICE_CUDA="$(usex cuda)"
		-DOIDN_DEVICE_HIP="$(usex hip)"
		# -DOIDN_DEVICE_SYCL="$(usex sycl)"
	)

	if use apps; then
		mycmakeargs+=( -DOIDN_APPS_OPENIMAGEIO="$(usex openimageio)" )
	fi

	if use cuda; then
		mycmakeargs+=( -DCUDAToolkit_ROOT="${ESYSROOT}/opt/cuda" )
		# CMake needs the compiler executable, not nvcc's --compiler-bindir.
		export CUDAHOSTCXX="$(cuda_gccdir)/g++"
	fi

	if use hip; then
		local amdgpu_targets
		amdgpu_targets=$(get_amdgpu_flags)
		mycmakeargs+=(
			-DROCM_PATH="${EPREFIX}/usr"
			-DOIDN_DEVICE_HIP_COMPILER="${ESYSROOT}/usr/bin/hipcc" # use HIPHOSTCOMPILER
			-DAMDGPU_TARGETS="${amdgpu_targets%;}"
		)
	fi

	cmake_src_configure
}

src_compile() {
	if use cuda; then
		addpredict /dev/char/
		cuda_add_sandbox
	fi

	cmake_src_compile
}

src_test() {
	if use cuda; then
		addpredict /dev/char/
		cuda_add_sandbox
	fi

	"${BUILD_DIR}"/oidnTest || die "There were test failures!"
}

src_install() {
	cmake_src_install

	if use cuda; then
		newdoc external/cutlass/LICENSE.txt CUTLASS-LICENSE.txt
	fi

	if use hip || use cuda; then
		# Subprojects also preinstall under DESTDIR when the install target is
		# rebuilt. Remove that staging tree, including its empty parent dirs.
		rm -r "${D}${BUILD_DIR}" || die
		rmdir -p --ignore-fail-on-non-empty "${D}${BUILD_DIR%/*}" || die
	fi
}
