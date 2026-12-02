#!/usr/bin/env bash
# pacotes_void — pacotes essenciais para Void Linux (equivalente ao pacotes_arch.sh)
# Uso (clone do sh):  bash scripts/pacotes_void.sh
# Uso (sem clone):    bash <(curl -fsSL https://raw.githubusercontent.com/amonetlol/sh/main/scripts/pacotes_void.sh)
set -euo pipefail

log()  { printf '[*] %s\n' "$*"; }
ok()   { printf '[OK] %s\n' "$*"; }
warn() { printf '[AVISO] %s\n' "$*" >&2; }
die()  { printf '[ERRO] %s\n' "$*" >&2; exit 1; }

command -v xbps-install >/dev/null 2>&1 || die "Não é Void (xbps-install ausente) — script ignorado."
[ "${EUID:-$(id -u)}" -ne 0 ] || die "Rode como usuário normal (o script usa sudo)."

install_group() {
  local label="$1"; shift
  local missing=() p
  for p in "$@"; do xbps-query "$p" >/dev/null 2>&1 || missing+=("$p"); done
  [ ${#missing[@]} -eq 0 ] && { ok "$label: já instalado"; return 0; }
  log "$label: ${missing[*]}"
  sudo xbps-install -y "${missing[@]}" || warn "Falha em algum pacote do grupo '$label' — verifique manualmente."
}

# repositório nonfree (intel-ucode, NVIDIA) e índice atualizado
xbps-query void-repo-nonfree >/dev/null 2>&1 || sudo xbps-install -Sy void-repo-nonfree
sudo xbps-install -Syu xbps
sudo xbps-install -S

install_group "base" \
  base-devel git wget curl unzip zip 7zip tar rsync nano vim neovim bash-completion \
  procs less wl-clipboard xclip xtools

install_group "shell/cli" \
  starship zoxide eza fd ripgrep fzf duf fastfetch btop htop tree tealdeer lazygit bat

install_group "build/dev" \
  gcc make cmake pkg-config jq bc findutils coreutils intel-ucode

install_group "nvim/dev stack" \
  nodejs tree-sitter-cli

install_group "fontes/sistema" \
  fontconfig noto-fonts-ttf noto-fonts-emoji inetutils mesa-dri nerd-fonts-ttf

install_group "desktop apps" \
  loupe papers xed

ok "pacotes_void concluído. Fontes Geist/0xProto/Terminus Nerd: nerd-fonts-ttf + scripts/fonts.sh (repo fonts)."
