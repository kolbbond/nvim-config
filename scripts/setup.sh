#!/usr/bin/env bash
# Bring nvim + its external deps up to date on a Linux/WSL box. Idempotent.
# Installs nvim to ~/.local/opt (previous kept as .old), tree-sitter to ~/.local/bin.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
bin="$HOME/.local/bin"
opt="$HOME/.local/opt"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$bin" "$opt"

latest_tag() { # owner/repo -> vX.Y.Z
    curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest" | sed 's#.*/##'
}

step() { printf '\n==> %s\n' "$*"; }

step "neovim"
want="$(latest_tag neovim/neovim)"
have="$(command -v nvim >/dev/null && nvim --version | awk 'NR==1{print $2}' || echo none)"
if [[ "$have" == "$want" ]]; then
    echo "up to date ($have)"
else
    echo "$have -> $want"
    curl -fsSL "https://github.com/neovim/neovim/releases/download/$want/nvim-linux-x86_64.tar.gz" | tar -xz -C "$tmp"
    rm -rf "$opt/nvim-linux-x86_64.old"
    [[ -d "$opt/nvim-linux-x86_64" ]] && mv "$opt/nvim-linux-x86_64" "$opt/nvim-linux-x86_64.old"
    mv "$tmp/nvim-linux-x86_64" "$opt/"
    ln -sfn "$opt/nvim-linux-x86_64/bin/nvim" "$bin/nvim"
    echo "installed $("$bin/nvim" --version | head -1); rollback: $opt/nvim-linux-x86_64.old"
fi

step "tree-sitter CLI"
want="$(latest_tag tree-sitter/tree-sitter)"
have="$(command -v tree-sitter >/dev/null && echo "v$(tree-sitter --version | awk '{print $2}')" || echo none)"
if [[ "$have" == "$want" ]]; then
    echo "up to date ($have)"
else
    echo "$have -> $want"
    curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/download/$want/tree-sitter-linux-x64.gz" | gunzip > "$tmp/tree-sitter"
    install -m755 "$tmp/tree-sitter" "$bin/tree-sitter"
fi

# pynvim only serves nvim-matlab's python rplugin, which is useless without MATLAB
have_matlab=false
if [[ -x "${MATLAB_PATH:-}/bin/matlab" ]] || type -P matlab >/dev/null; then have_matlab=true; fi

step "pynvim (python3 provider, needed by nvim-matlab)"
if ! $have_matlab; then
    echo "skipped: no MATLAB (\$MATLAB_PATH/bin/matlab or matlab on PATH)"
elif python3 -c 'import pynvim' 2>/dev/null; then
    echo "present"
else
    sudo apt-get install -y python3-pynvim
fi

export PATH="$bin:$PATH"
cd "$here/.."

step "plugins (lazy restore to lazy-lock.json)"
nvim --headless '+Lazy! restore' +qa

step "mason tools"
need=()
for p in clang-format codelldb; do
    [[ -d "$HOME/.local/share/nvim/mason/packages/$p" ]] || need+=("$p")
done
if ((${#need[@]})); then
    # MasonInstall blocks when headless
    nvim --headless -c "MasonInstall ${need[*]}" -c qa
else
    echo "present (update via :Mason)"
fi

step "treesitter parsers"
nvim --headless -c 'luafile scripts/ts-sync.lua'

step "remote plugins"
if $have_matlab; then
    nvim --headless -c 'UpdateRemotePlugins' -c qa
else
    echo "skipped: no MATLAB"
fi

step "done: $(nvim --version | head -1). Restart open nvim sessions; run :checkhealth to confirm."
