#!/bin/sh
set -e

main() {
    if [ -z ${VERSION} ]; then
        echo "Please specify VERSION to use this script."
        exit 1
    fi

    [[ -f NVIDIA-Linux-x86_64-${VERSION}.run ]] || \
        wget -c https://developer.nvidia.com/downloads/assets/gameworks/downloads/secure/Vulkan_Beta_Drivers/NVIDIA-Linux-x86_64-${VERSION}.run -O NVIDIA-Linux-x86_64-${VERSION}.run
    [[ -f open-gpu-kernel-modules-${VERSION}.tar.gz ]] || \
        wget -c https://github.com/NVIDIA/open-gpu-kernel-modules/archive/refs/tags/${VERSION}.tar.gz -O open-gpu-kernel-modules-${VERSION}.tar.gz

    [[ -f nvidia-driver-${VERSION}-x86_64.tar.xz ]] || \
        ARCHES=x86_64 sh nvidia-driver/nvidia-generate-tarballs.sh

    git submodule foreach '\
        sed -i "s/Patch[[:digit:]]\+:         https/#Patch:         https/" $name.spec && \
        sed -i "s/Version:.*/Version:${VERSION}/" $name.spec && \
        ln -f -s ../nvidia-driver-${VERSION}-{x86_64,i386}.tar.xz ../nvidia-kmod-common-${VERSION}.tar.xz ../open-gpu-kernel-modules-${VERSION}.tar.gz .'

    mkdir -p rpmbuild/{BUILD,BUILDROOT,RPMS,SRPMS}
    build_rpm nvidia-driver i686
    build_rpm nvidia-driver x86_64
    build_rpm nvidia-kmod-common noarch
    build_rpm nvidia-kmod x86_64
    build_rpm dkms-nvidia x86_64

    git submodule foreach '\
        git checkout -- $name.spec && \
        rm nvidia-driver-${VERSION}-{x86_64,i386}.tar.xz nvidia-kmod-common-${VERSION}.tar.xz open-gpu-kernel-modules-${VERSION}.tar.gz'
}

build_rpm() {
    rpmbuild \
        --define "_topdir ${PWD}/rpmbuild" \
        --define "_sourcedir ${PWD}/${1}" \
        --define "_specdir ${PWD}/${1}" \
        --target ${2} \
        --clean \
        -bb ${1}/${1}.spec    
}

main ${@}
