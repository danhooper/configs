#!/bin/bash
# Build the offline vim bundle entirely in containers, then test-install it.
# The host only needs podman or docker, git and internet access; its own
# ~/.vim is neither used nor changed.
#
#   ./bundle-in-container.sh [outdir]      (default: current directory)
#
# Output: vim-offline.tar.gz, including a current Vim for RHEL 8 (x86_64).
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
OUTDIR=$(cd "${1:-$PWD}" && pwd)
ENGINE=$(command -v podman || command -v docker || true)
[ -n "$ENGINE" ] || { echo "Need podman or docker" >&2; exit 1; }

# Pin the version so both steps agree on the file name
VIM_VERSION=${VIM_VERSION:-$(git ls-remote --tags --refs https://github.com/vim/vim.git 'v9.*' \
    | awk -F/ '{print $3}' | sort -V | tail -1)}
export VIM_VERSION
"$REPO/build-vim-rhel8.sh" "$OUTDIR"

"$ENGINE" run --rm -i --platform linux/amd64 \
    -e VIM_BUILD="/out/vim-${VIM_VERSION#v}-rhel8-x86_64.tar.gz" \
    -v "$REPO":/repo:ro -v "$OUTDIR":/out \
    docker.io/rockylinux/rockylinux:8 bash -eu <<'CONTAINER'
dnf install -y -q git rsync tar gzip findutils ncurses >/dev/null
tar xzf "$VIM_BUILD" -C / --no-same-owner --no-overwrite-dir

# Fresh config: plugins are downloaded here, not taken from the host
mkdir -p ~/.vim
cp /repo/vim/vimrc ~/.vim/vimrc
/repo/bundle-vim.sh --vim "$VIM_BUILD" /tmp/vim-offline.tar.gz </dev/null

echo "Testing the bundle with a clean home directory..."
mkdir /tmp/test && cd /tmp/test
tar xzf /tmp/vim-offline.tar.gz
export HOME=/tmp/test/home; mkdir "$HOME"
./vim-offline/install.sh </dev/null
/usr/local/bin/vim -N -es -i NONE -u "$HOME/.vim/vimrc" \
    -c 'if exists(":LspStatus") != 2 | cquit | endif' -c 'qa!' </dev/null \
    || { echo "FAILED: vim-lsp did not load from the bundle" >&2; exit 1; }
cp /tmp/vim-offline.tar.gz /out/vim-offline.tar.gz
echo "Test passed: vim-lsp loads"
CONTAINER
echo "Wrote $OUTDIR/vim-offline.tar.gz"
