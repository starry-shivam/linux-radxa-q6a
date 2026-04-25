#!/bin/zsh
#
# Kernel + package build script for Radxa Q6A
#

red='\033[0;31m'
green='\033[0;32m'
yellow='\033[0;33m'
blue='\033[0;34m'
clear='\033[0m'

KERNEL_PATH=$PWD
ARCH=arm64
DEFCONFIG="radxa-q6a_defconfig"
OUT_DIR="out"
PKGREL="${PKGREL:-$(date -u +%Y%m%d%H%M)}"

BUILD_CC="LLVM=1"

DO_PACKAGE=false
CLEAN_BUILD=false

build_kernel() {
    cd "$KERNEL_PATH"
    start=$(date +%s)

    local image_name
    local image_target

    echo -e "${blue}Generating defconfig...${clear}"
    make O=$OUT_DIR ARCH=$ARCH CC=clang $BUILD_CC $DEFCONFIG

    image_name=$(make -s O=$OUT_DIR ARCH=$ARCH image_name)
    image_target=$(basename "$image_name")

    cp "$OUT_DIR/.config" "$OUT_DIR/.config.defconfig.ref"
    make O=$OUT_DIR ARCH=$ARCH CC=clang $BUILD_CC $DEFCONFIG savedefconfig

    if ! diff -q "$OUT_DIR/.config" "$OUT_DIR/.config.defconfig.ref" >/dev/null; then
        echo -e "${yellow}WARNING: .config differs from defconfig!${clear}"
    else
        echo -e "${green}.config matches defconfig.${clear}"
    fi

    echo -e "${blue}Building kernel...${clear}"

    make ARCH=$ARCH CC='ccache clang' CXX='ccache clang++' \
        LLVM=1 O=$OUT_DIR -j$(nproc) \
        "$image_target" dtbs modules || exit 1

    echo -e "${green}Kernel build successful!${clear}"

    echo -e "${blue}Installing modules...${clear}"
    make ARCH=$ARCH CC='ccache clang' CXX='ccache clang++' \
        LLVM=1 O=$OUT_DIR \
        INSTALL_MOD_PATH="$KERNEL_PATH/$OUT_DIR/modinst" \
        INSTALL_MOD_STRIP=1 DEPMOD=true modules_install

    echo -e "${blue}Installing DTBs...${clear}"
    make ARCH=$ARCH CC='ccache clang' CXX='ccache clang++' \
        LLVM=1 O=$OUT_DIR \
        INSTALL_DTBS_PATH="$KERNEL_PATH/$OUT_DIR/dtbinst" dtbs_install

    echo -e "${blue}Preparing headers payload...${clear}"
    rm -rf "$OUT_DIR/build-pkg"
    (
        cd "$OUT_DIR"
        srctree="$KERNEL_PATH" \
        SRCARCH="$ARCH" \
        CC=clang \
        HOSTCC=clang \
        MAKE=make \
        "$KERNEL_PATH/scripts/package/install-extmod-build" \
        "$KERNEL_PATH/$OUT_DIR/build-pkg"
    )

    echo -e "${blue}Writing metadata...${clear}"
    BUILD_TS=$(date -u +%Y%m%d%H%M)
    cat > "$OUT_DIR/metadata.env" <<EOF
KERNELRELEASE=$(make -s O=$OUT_DIR ARCH=$ARCH kernelrelease)
PKGREL=1
PKGVER=$BUILD_TS
EOF

    echo -e "${green}Build done in $(($(date +%s) - start))s${clear}"
}

package_kernel() {
    echo -e "${blue}Running makepkg...${clear}"

    export CARCH=aarch64

    makepkg -f || {
        echo -e "${red}Packaging failed!${clear}"
        exit 1
    }

    echo -e "${green}Package build complete${clear}"
}

# ---------------- ARG PARSE ----------------

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clean)
            CLEAN_BUILD=true
            ;;
        --pkg)
            DO_PACKAGE=true
            ;;
        *)
            echo "$1: unknown arg"
            exit 1
            ;;
    esac
    shift
done

# ---------------- EXECUTION ----------------

if [ "$CLEAN_BUILD" = true ]; then
    echo -e "${yellow}Cleaning output...${clear}"
    rm -rf "$OUT_DIR"
fi

build_kernel

if [ "$DO_PACKAGE" = true ]; then
    package_kernel
fi
