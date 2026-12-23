#!/bin/bash
# Build a recent Vim for RHEL 8 (x86_64) inside a Rocky Linux 8 container,
# so it links against the same glibc/ncurses RHEL 8 has. Needs podman or docker.
#
#   ./build-vim-rhel8.sh [outdir]          (default: current directory)
#   VIM_VERSION=v9.2.1584 ./build-vim-rhel8.sh
#
# Output: vim-<version>-rhel8-x86_64.tar.gz holding usr/local/{bin,share}.
# Install on the target with:  sudo tar xzf <file> -C / --no-overwrite-dir
# (bundle-vim.sh --vim <file> does this for you.)
set -euo pipefail

OUTDIR=$(cd "${1:-$PWD}" && pwd)
ENGINE=$(command -v podman || command -v docker || true)
[ -n "$ENGINE" ] || { echo "Need podman or docker" >&2; exit 1; }

VERSION=${VIM_VERSION:-$(git ls-remote --tags --refs https://github.com/vim/vim.git 'v9.*' \
    | awk -F/ '{print $3}' | sort -V | tail -1)}
NAME=vim-${VERSION#v}-rhel8-x86_64.tar.gz

if [ -f "$OUTDIR/$NAME" ]; then
    echo "$OUTDIR/$NAME already exists"
    exit 0
fi

echo "Building Vim $VERSION for RHEL 8 x86_64 (emulated on non-Intel hosts, takes a while)..."
"$ENGINE" run --rm --platform linux/amd64 -v "$OUTDIR":/out \
    docker.io/rockylinux/rockylinux:8 bash -euc "
    dnf install -y -q gcc make ncurses-devel tar gzip diffutils findutils >/dev/null
    curl -fsSL https://github.com/vim/vim/archive/refs/tags/$VERSION.tar.gz | tar xz -C /tmp
    cd /tmp/vim-${VERSION#v}
    # Terminal-only build; no X/GUI/scripting languages so the only runtime
    # deps are glibc + ncurses, which every RHEL 8 install has.
    ./configure --prefix=/usr/local --with-features=huge --enable-terminal \
        --enable-gui=no --without-x --disable-netbeans --with-tlib=ncurses >/dev/null
    make -j\$(nproc) >/dev/null
    make install DESTDIR=/tmp/stage >/dev/null
    /tmp/stage/usr/local/bin/vim --version | head -2
    tar czf /out/$NAME -C /tmp/stage usr
"
echo "Wrote $OUTDIR/$NAME"
