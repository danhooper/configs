configs
=======
## Cloning

`git clone git@github.com:danhooper/configs.git` OR
`git clone https://github.com/danhooper/configs.git`

## Installing (macOS)
Install [Homebrew](https://brew.sh/) first, then:

```
~/git/configs/install.sh
```

This symlinks the dotfiles below (backing up anything already there), installs
`vim fzf ripgrep node` via brew, and installs vim plugins.

```
~/.vim           -> ~/git/configs/vim      (vim config lives in vim/vimrc)
~/.bashrc        -> ~/git/configs/bashrc
~/.bash_profile  -> ~/git/configs/bash_profile
~/.gitconfig     -> ~/git/configs/gitconfig
~/.git-prompt.sh -> ~/git/configs/git-prompt.sh
```

## Vim
Vim 9 config in `vim/vimrc`. Plugins are managed by
[vim-plug](https://github.com/junegunn/vim-plug), which downloads itself on
first launch. `:PlugUpdate` updates plugins.

Plugins: zenburn, rainbow parens, delimitMate (auto-close pairs), fzf.vim,
fugitive, vim-lsp + vim-lsp-settings + asyncomplete. Vim's bundled
editorconfig and matchit packages are enabled too.

### Language servers
Open a file of the language you want and run `:LspInstallServer [name]`.
Servers are installed under `~/.local/share/vim-lsp-settings/`.

- **Rust:** `rustup component add rust-analyzer` (picked up from PATH)
- **JS/TS:** `:LspInstallServer typescript-language-server` and
  `:LspInstallServer vscode-eslint-language-server` (both run together;
  ESLint errors show inline)

### Prettier / ESLint
In projects with a local `node_modules/.bin/prettier`, saving runs
`eslint --fix` then `prettier` (via ALE), and `,f` does the same on demand.
Elsewhere, `,f` uses the language server's formatter and nothing runs on save.

### Offline machines
`./bundle-vim.sh` packages the config and every plugin (plus fzf binaries for
Linux and macOS, amd64 and arm64) into `vim-offline.tar.gz`. Copy it over, then:

```
tar xzf vim-offline.tar.gz && ./vim-offline/install.sh
```

It installs to `~/.vim` (backing up any existing `~/.vim`/`~/.vimrc`) and
writes `~/.vim/local.vim` for per-machine settings. Works on Vim 8.0+;
language servers are not included.

To include a current Vim for RHEL 8 (x86_64), build it first (needs podman
or docker; ~10 min emulated on Apple Silicon), then bundle it. The installer
extracts it into `/usr/local` with sudo, ahead of the stock `/usr/bin/vim`:

```
./build-vim-rhel8.sh
./bundle-vim.sh --vim vim-9.2.*-rhel8-x86_64.tar.gz
```

Or do both in containers, which also test-installs the bundle on Rocky Linux 8
and leaves the host's `~/.vim` alone (needs only podman or docker, and git):

```
./bundle-in-container.sh
```

### Cheat sheet
| Keys | Action |
| --- | --- |
| `Ctrl-P` or `,,` | Fuzzy find files (fzf) |
| `,b` | Fuzzy find open buffers |
| `,/` | Ripgrep search in project |
| `,e` / `,v` / `,s` | Edit file in current file's dir (here / vsplit / split) |
| `,n` | New vertical split |
| `,cd` | cd to current file's dir |
| `,<space>` | Clear search highlight |
| `Ctrl-H` / `Ctrl-L` | Move to left / right window |
| `gd` or `,jd` | Go to definition |
| `,vd` | Go to definition in vertical split |
| `gr` / `gi` / `gy` | References / implementation / type definition |
| `K` | Hover docs |
| `[g` / `]g` | Previous / next diagnostic |
| `,rn` | Rename symbol |
| `,ca` | Code action |
| `,f` | Format file (or selection in visual mode) |
| `Tab` / `S-Tab` | Cycle completion menu |
| `Ctrl-O` / `Ctrl-I` | Jump backward / forward |
| `:Git` | Fugitive |

Trailing whitespace is stripped on save. Undo history persists across sessions.

## Mac Tools
https://iterm2.com/

https://www.spectacleapp.com/

https://pilotmoon.com/scrollreverser/

https://brew.sh/
