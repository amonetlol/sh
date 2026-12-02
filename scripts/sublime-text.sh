#!/usr/bin/env bash
# sublime-text — Sublime Text 4 (repo oficial) + preferências, esquema de cor e menus em pt-BR
# Uso (clone do sh):  bash scripts/sublime-text.sh
# Uso (sem clone):    bash <(curl -fsSL https://raw.githubusercontent.com/amonetlol/sh/main/scripts/sublime-text.sh)
# Arquivos: files/sublime-text do repo amonetlol/sh. Distros: Arch (e derivados, como CachyOS) e Void.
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

case "$(distro)" in
  arch)
    if ! pacman -Q sublime-text >/dev/null 2>&1; then
      curl -fsSL https://download.sublimetext.com/sublimehq-pub.gpg | sudo pacman-key --add -
      sudo pacman-key --lsign-key 8A8F901A
      grep -q '^\[sublime-text\]' /etc/pacman.conf || printf '\n[sublime-text]\nServer = https://download.sublimetext.com/arch/stable/x86_64\n' | sudo tee -a /etc/pacman.conf >/dev/null
      sudo pacman -Sy --needed --noconfirm sublime-text
    fi ;;
  void)
    # sem pacote no Void: tarball oficial em /opt/sublime_text + link /usr/local/bin/subl
    if [ ! -x /opt/sublime_text/sublime_text ]; then
      pkgs "" "curl gtk+3"
      url="$(curl -fsSL https://www.sublimetext.com/download_thanks?target=x64-tar | grep -o 'https://download.sublimetext.com/sublime_text_build_[0-9]*_x64.tar.xz' | head -1)"
      [ -n "$url" ] || fail "não achei o tarball do Sublime em sublimetext.com"
      curl -fsSL "$url" | sudo tar xJ -C /opt
      sudo ln -sf /opt/sublime_text/sublime_text /usr/local/bin/subl
      sudo install -Dm644 /opt/sublime_text/sublime_text.desktop /usr/local/share/applications/sublime_text.desktop
      sudo sed -i 's#/opt/sublime_text/sublime_text#/usr/local/bin/subl#' /usr/local/share/applications/sublime_text.desktop
    fi ;;
esac
F="$(sh_files sublime-text)"
for d in "$F"/Packages/*; do instala "$d" "$HOME/.config/sublime-text/Packages/$(basename "$d")"; done
log "fonte do editor: Maple Mono NF CN (scripts/fonts.sh)"
