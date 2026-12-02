# sh

Configs e scripts de instalação do usuário (Arch/CachyOS e Void). Tudo vem deste repo: `files/` guarda os arquivos e `scripts/` os instala.
Temas, rofis, waybars, paletas e prévias ficam no repo [goodies](https://github.com/amonetlol/goodies); fontes no [fonts](https://github.com/amonetlol/fonts).

## files/

| Pasta | Destino | Script |
|---|---|---|
| `starship/` | `~/.config/starship-*.toml` (6 prompts: circular, nord, tokyo-night, vora, rice-niri e o modelo `.in`) | `scripts/starship.sh` |
| `bin/` | `~/.bin` | `scripts/bin.sh` |
| `bash/` | `~` (`.bashrc`, `.bash_profile`, `.aliases`, `.aliases-arch`, `.aliases-void`, `.functions`, `.inputrc`, `.xprofile`) | `scripts/bash.sh` |
| `fonts/` | `~/.config/fontconfig` (+ as fontes do repo fonts em `~/.fonts`) | `scripts/fonts.sh` |
| `micro/` | `~/.config/micro` | `scripts/micro.sh` |
| `fastfetch/` | `~/.config/fastfetch` | `scripts/fastfetch.sh` |
| `tmux/ff-hub` | `~/.local/bin/tmux-attach-ff_ffd.sh` | `scripts/tmux/ff-hub.sh` |
| `tmux/ssh-hub` | `~/.local/bin/ssh-hub(.d)` | `scripts/tmux/ssh-hub.sh` |
| `tmux/term-hub` | `~/.local/bin/term-hub(.d)` | `scripts/tmux/term-hub.sh` |
| `tmux/tlogs` | `~/.local/bin/tmux-logs` (+ ajuda, tlogs-log-state, tlogs-pc-main) | `scripts/tmux/tlogs.sh` |
| `tmux/tmx` | `~/.local/bin/tmx` e `~/.config/tmx` | `scripts/tmux/tmx.sh` |
| `nvim/` | `~/.config/nvim` | `scripts/nvim.sh` |
| `btop/` | `~/.config/btop` | `scripts/btop.sh` |
| `wlogout/` | `~/.config/wlogout` e `~/.local/bin/wlogout` | `scripts/wlogout.sh` |
| `sublime-text/` | `~/.config/sublime-text/Packages` (User, menus em pt-BR) | `scripts/sublime-text.sh` |
| `kitty/` | `~/.config/kitty` | `scripts/kitty.sh` |

`scripts/tmux.sh` instala as cinco ferramentas de tmux de uma vez.

## scripts/

| Script | O que faz |
|---|---|
| `pacotes_arch.sh` / `pacotes_void.sh` | pacotes essenciais (Arch com yay; Void com nonfree) |
| `apps-cleanup.sh` | oculta/remove atalhos do menu conforme a lista padrão (Chrome, VLC, Flameshot nunca saem) |
| `Rice/sddm-astronaut-theme.sh`, `Rice/sddm-catppuccin-theme.sh` | temas do SDDM |
| `Rice/rice-base-gnome.sh`, `Rice/rice-base-kde.sh` | rice base do GNOME e do KDE |
| `snapper.sh` (+ `snapper.txt`) | limites de snapshots do snapper |
| `chaotic-aur.sh` | repositório Chaotic-AUR (Arch) |
| `random-wallpaper.sh` | wallpaper aleatório a cada 90 s (systemd, runit no Void ou autostart) |

## Uso

Com o repo clonado (usa os arquivos do próprio clone):

```bash
git clone https://github.com/amonetlol/sh.git && bash sh/scripts/kitty.sh
```

Sem clonar (o script baixa só a pasta de `files/` de que precisa, em `~/.cache/sh-repo`):

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/amonetlol/sh/main/scripts/kitty.sh)
```

Cada script instala os pacotes que faltam (pacman ou xbps) e faz backup do que já existe como `<destino>.bak-<data>`.
