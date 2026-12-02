#!/usr/bin/env bash
# tlogs — logs de instalação ao vivo (/tmp/ff-install*.log) do PC e local num tmux (tmux-logs, alias tlogs)
# Uso (clone do sh):  bash scripts/tmux/tlogs.sh
# Uso (sem clone):    bash <(curl -fsSL https://raw.githubusercontent.com/amonetlol/sh/main/scripts/tmux/tlogs.sh)
# Arquivos: files/tmux/tlogs do repo amonetlol/sh. Distros: Arch (e derivados, como CachyOS) e Void.
set -euo pipefail

log()  { printf '[*] %s\n' "$*"; }
ok()   { printf '[OK] %s\n' "$*"; }
warn() { printf '[AVISO] %s\n' "$*" >&2; }
fail() { printf '[ERRO] %s\n' "$*" >&2; exit 1; }

SH_REPO_URL="${SH_REPO_URL:-https://github.com/amonetlol/sh.git}"
SH_CACHE="${SH_CACHE:-$HOME/.cache/sh-repo}"
TS="$(date +%Y%m%d-%H%M%S)"

distro() {
  if command -v pacman >/dev/null 2>&1; then echo arch
  elif command -v xbps-install >/dev/null 2>&1; then echo void
  else echo outra; fi
}

# pkgs "<pacotes Arch>" "<pacotes Void>": instala só o que falta
pkgs() {
  local falta=() p
  case "$(distro)" in
    arch) for p in $1; do pacman -Q "$p" >/dev/null 2>&1 || falta+=("$p"); done
          [ ${#falta[@]} -eq 0 ] || sudo pacman -S --needed --noconfirm "${falta[@]}" ;;
    void) for p in $2; do xbps-query "$p" >/dev/null 2>&1 || falta+=("$p"); done
          [ ${#falta[@]} -eq 0 ] || sudo xbps-install -Sy "${falta[@]}" ;;
    *) warn "distro não suportada: instale à mão: $1" ;;
  esac
}

# sh_files <subpasta>: caminho de files/<subpasta> (do clone onde o script está, ou do cache esparso)
sh_files() {
  local aqui=""
  case "${BASH_SOURCE[0]:-}" in /dev/fd/*|/proc/*|"") ;; *) aqui="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)";; esac
  local r
  for r in "$aqui/.." "$aqui/../.."; do
    [ -n "$aqui" ] && [ -d "$r/files/$1" ] && { (cd "$r/files/$1" && pwd); return; }
  done
  command -v git >/dev/null 2>&1 || pkgs git git
  if [ -d "$SH_CACHE/.git" ]; then
    git -C "$SH_CACHE" sparse-checkout add "files/$1" >&2
    git -C "$SH_CACHE" pull -q --ff-only >&2 || warn "não deu para atualizar $SH_CACHE"
  else
    git clone -q --depth 1 --filter=blob:none --sparse "$SH_REPO_URL" "$SH_CACHE" >&2
    git -C "$SH_CACHE" sparse-checkout set "files/$1" >&2
  fi
  [ -d "$SH_CACHE/files/$1" ] || fail "files/$1 não existe no repo sh"
  echo "$SH_CACHE/files/$1"
}

# instala <origem> <destino>: copia (arquivo ou pasta); o destino existente vira <destino>.bak-<data>
instala() {
  local o="$1" d="$2"
  [ -e "$o" ] || fail "origem ausente: $o"
  mkdir -p "$(dirname "$d")"
  if [ -e "$d" ] || [ -L "$d" ]; then
    if [ -d "$o" ] && [ -d "$d" ] && diff -rq "$o" "$d" >/dev/null 2>&1; then ok "já atualizado: $d"; return; fi
    if [ -f "$o" ] && [ -f "$d" ] && cmp -s "$o" "$d"; then ok "já atualizado: $d"; return; fi
    mv "$d" "$d.bak-$TS"; log "backup: $d.bak-$TS"
  fi
  cp -a "$o" "$d"; ok "$d"
}

pkgs "tmux openssh python" "tmux openssh python3"
F="$(sh_files tmux/tlogs)"
mkdir -p "$HOME/.local/bin"
for f in tmux-logs tmux-logs.ajuda tlogs-log-state tlogs-pc-main; do instala "$F/$f" "$HOME/.local/bin/$f"; done
chmod +x "$HOME/.local/bin/tmux-logs" "$HOME/.local/bin/tlogs-log-state" "$HOME/.local/bin/tlogs-pc-main"
grep -q "alias tlogs=" "$HOME/.aliases" 2>/dev/null || warn "alias tlogs ausente: instale scripts/bash.sh (ou alias tlogs='tmux-logs')"
log "o tlogs-log-state roda com sudo -n: libere-o no sudoers se quiser o vigia por escritor ativo"
