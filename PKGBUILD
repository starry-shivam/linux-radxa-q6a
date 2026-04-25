# SPDX-License-Identifier: GPL-2.0-only

pkgbase=linux-qcom
pkgname=("${pkgbase}" "${pkgbase}-headers")

pkgdesc="Linux kernel for Radxa Q6A"
url='https://github.com/inferno0230/linux-radxa-q6a'
arch=(aarch64)
license=(GPL-2.0-only)

KERNEL_PWD=${KERNEL_PWD:-$PWD}
OUT_DIR="${KERNEL_PWD}/out"

# Load metadata from build.sh
if [ ! -f "${OUT_DIR}/metadata.env" ]; then
    echo "Missing metadata.env — run ./build.sh first"
    exit 1
fi

source "${OUT_DIR}/metadata.env"

pkgver="${PKGVER}"
pkgrel="${PKGREL}"

build() {
    echo "Skipping build() — using prebuilts"
}

_package() {
    pkgdesc="Kernel and modules"

    local modulesdir="${pkgdir}/usr/lib/modules/${KERNELRELEASE}"

    echo "Installing kernel image..."

    local image_path
    if [ -f "${OUT_DIR}/arch/arm64/boot/Image.gz" ]; then
        image_path="${OUT_DIR}/arch/arm64/boot/Image.gz"
    else
        image_path="${OUT_DIR}/arch/arm64/boot/Image"
    fi

    install -Dm644 "${image_path}" "${modulesdir}/vmlinuz"
    echo "${pkgbase}" > "${modulesdir}/pkgbase"

    echo "Installing modules..."
    cp -a "${OUT_DIR}/modinst/lib/modules/${KERNELRELEASE}/." "${modulesdir}/"

    echo "Installing DTBs..."
    if [ -d "${OUT_DIR}/dtbinst" ]; then
        mkdir -p "${modulesdir}/dtb"
        cp -a "${OUT_DIR}/dtbinst/"* "${modulesdir}/dtb/"

        mkdir -p "${pkgdir}/boot/dtb"
        cp -a "${OUT_DIR}/dtbinst/"* "${pkgdir}/boot/dtb/"
    fi

    rm -f "${modulesdir}/build"
}

_package-headers() {
    pkgdesc="Kernel headers"

    local builddir="${pkgdir}/usr/lib/modules/${KERNELRELEASE}/build"

    mkdir -p "${builddir}"
    cp -r "${OUT_DIR}/build-pkg/"* "${builddir}/"

    [ -f "${OUT_DIR}/System.map" ] && cp "${OUT_DIR}/System.map" "${builddir}/"
    [ -f "${OUT_DIR}/.config" ] && cp "${OUT_DIR}/.config" "${builddir}/.config"

    mkdir -p "${pkgdir}/usr/src"
    ln -sr "${builddir}" "${pkgdir}/usr/src/${pkgbase}"
}

for _p in "${pkgname[@]}"; do
    eval "package_$_p() {
        $(declare -f "_package${_p#$pkgbase}")
        _package${_p#$pkgbase}
    }"
done
