#!/bin/bash
# Package the vim config + all plugins into a tarball for a machine with no
# internet access. Run this on a machine where install.sh has already been run.
#
#   ./bundle-vim.sh [--vim VIM_BUILD.tar.gz] [output.tar.gz]
#
# Default output: ./vim-offline.tar.gz. --vim adds a Vim build (e.g. from
# build-vim-rhel8.sh) that the installer extracts into /usr/local with sudo.
#
# Then copy the tarball over and on the offline machine run:
#   tar xzf vim-offline.tar.gz && ./vim-offline/install.sh
set -euo pipefail

VIM_BUILD=
if [ "${1:-}" = "--vim" ]; then
    VIM_BUILD=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
    [ -f "$VIM_BUILD" ] || { echo "No such file: $2" >&2; exit 1; }
    shift 2
fi
OUT=${1:-$PWD/vim-offline.tar.gz}
SRC=$(cd ~/.vim && pwd -P)          # resolve the ~/.vim symlink
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
PKG=$WORK/vim-offline

# Make sure every plugin in vimrc is installed (needs internet here)
vim -N -es -u ~/.vim/vimrc -i NONE -c 'PlugInstall --sync' -c 'qa!' </dev/null || true

[ -f "$SRC/autoload/plug.vim" ] || { echo "vim-plug missing in $SRC/autoload" >&2; exit 1; }

# Config + plugins, without git metadata, local state, or this Mac's fzf binary
mkdir -p "$PKG"
rsync -a \
    --exclude '.git' --exclude 'undo/' --exclude '.netrwhist' --exclude 'local.vim' \
    --exclude 'plugged/fzf/bin/fzf' \
    "$SRC/" "$PKG/vim/"

# fzf is a compiled binary: include one per platform, the installer picks one
# Use the version the plugin checkout expects; if that release isn't published
# (fzf master can be ahead of the latest release), fall back to the latest one.
FZF_URL=https://github.com/junegunn/fzf/releases/download
FZF_VERSION=$(sed -n 's/^version=//p' "$SRC/plugged/fzf/install")
if [ -z "$FZF_VERSION" ] || ! curl -fsIL -o /dev/null \
        "$FZF_URL/v$FZF_VERSION/fzf-$FZF_VERSION-linux_amd64.tar.gz"; then
    LATEST=$(curl -fsIL -o /dev/null -w '%{url_effective}' \
        https://github.com/junegunn/fzf/releases/latest | sed 's|.*/tag/v||')
    echo "fzf release '${FZF_VERSION:-?}' not found; using latest ($LATEST)" >&2
    FZF_VERSION=$LATEST
fi
for plat in linux_amd64 linux_arm64 darwin_arm64 darwin_amd64; do
    url="$FZF_URL/v$FZF_VERSION/fzf-$FZF_VERSION-$plat.tar.gz"
    echo "Fetching $url"
    curl -fsSL "$url" -o "$WORK/fzf.tgz" || { echo "Download failed: $url" >&2; exit 1; }
    tar xzf "$WORK/fzf.tgz" -C "$WORK" fzf
    mv "$WORK/fzf" "$PKG/vim/plugged/fzf/bin/fzf-$plat"
done

if [ -n "$VIM_BUILD" ]; then
    cp "$VIM_BUILD" "$PKG/vim-build.tar.gz"
fi

cat > "$PKG/install.sh" <<'INSTALL'
#!/bin/sh
# Offline installer: puts this vim config in ~/.vim (backing up what's there).
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
STAMP=$(date +%Y%m%d%H%M%S)

# Optional Vim build -> /usr/local (ahead of /usr/bin on the default PATH)
if [ -f "$HERE/vim-build.tar.gz" ]; then
    echo "Installing bundled Vim into /usr/local"
    SUDO=; [ "$(id -u)" -eq 0 ] || SUDO=sudo
    $SUDO tar xzf "$HERE/vim-build.tar.gz" -C / --no-same-owner --no-overwrite-dir
    hash -r 2>/dev/null || true
fi

for f in "$HOME/.vim" "$HOME/.vimrc"; do
    if [ -e "$f" ] || [ -L "$f" ]; then
        echo "Backing up $f -> $f.bak.$STAMP"
        mv "$f" "$f.bak.$STAMP"
    fi
done
cp -R "$HERE/vim" "$HOME/.vim"

# Pick the fzf binary for this platform
os=$(uname -s | tr '[:upper:]' '[:lower:]')
case $(uname -m) in
    x86_64|amd64)  arch=amd64 ;;
    aarch64|arm64) arch=arm64 ;;
    *)             arch=unknown ;;
esac
bin="$HOME/.vim/plugged/fzf/bin"
if [ -f "$bin/fzf-${os}_$arch" ]; then
    mv "$bin/fzf-${os}_$arch" "$bin/fzf"
else
    echo "WARNING: no bundled fzf for ${os}_$arch; Ctrl-P needs fzf on PATH" >&2
fi
rm -f "$bin"/fzf-*_*

# No internet here: don't nag about installing language servers
cat > "$HOME/.vim/local.vim" <<'EOF'
let g:lsp_settings_enable_suggestions = 0
EOF

if command -v vim >/dev/null 2>&1; then
    vim --version | head -1
    vim --version | grep -q '+job' || echo "WARNING: this vim lacks +job; LSP/ALE/fzf need it" >&2
else
    echo "WARNING: vim not found on PATH" >&2
fi
echo "Installed to ~/.vim. Don't run :PlugUpdate/:PlugClean here (no internet)."
INSTALL
chmod +x "$PKG/install.sh"

# Plain tar: no macOS xattrs/AppleDouble files (GNU tar warns about them)
TAR_FLAGS=--no-xattrs
[ "$(uname -s)" != Darwin ] || TAR_FLAGS="$TAR_FLAGS --no-mac-metadata"   # bsdtar only
COPYFILE_DISABLE=1 tar $TAR_FLAGS -czf "$OUT" -C "$WORK" vim-offline
echo "Wrote $OUT ($(du -h "$OUT" | cut -f1))"
