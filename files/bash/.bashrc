# ~/.bashrc
# Configuração principal do Bash

# /home/share/.bin (scripts comuns a todas as distros do PC, ex.: sboot). Antes do teste de shell interativo
# para valer tambem em "ssh pc sboot <distro>".
case ":$PATH:" in *:/home/share/.bin:*) ;; *) [ -d /home/share/.bin ] && PATH="$PATH:/home/share/.bin" ;; esac

# ============================================================
# SOMENTE SHELL INTERATIVO
# ============================================================
 [[ $- != *i* ]] && return


# ============================================================
# BASH COMPLETION
# Pacote: bash-completion
# ============================================================
if [[ -f /usr/share/bash-completion/bash_completion ]]; then
    . /usr/share/bash-completion/bash_completion
fi


# ============================================================
# PATH
# ============================================================
case ":$PATH:" in
    *":$HOME/.bin:"*) ;;
    *) export PATH="$HOME/.bin:$PATH" ;;
esac

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
# ============================================================
# FUNÇÕES
# ============================================================

# Carrega funções
[[ -f "$HOME/.functions" ]] && . "$HOME/.functions"


# Detecta distro depois de carregar as funções
DISTRO="$(detect_distro)"


# ============================================================
# ALIASES
# ============================================================

# Aliases comuns
[[ -f "$HOME/.aliases" ]] && . "$HOME/.aliases"
[[ -f "$HOME/.aliases.sh" ]] && . "$HOME/.aliases.sh"

# Aliases especifícos da distro
case "$DISTRO" in
    arch)
        [[ -f "$HOME/.aliases-arch" ]] && . "$HOME/.aliases-arch"
        ;;
    void)
        [[ -f "$HOME/.aliases-void" ]] && . "$HOME/.aliases-void"
        ;;
esac

# Debug opcional
# echo "[INFO] Distro detectada: $DISTRO"

# ============================================================
# HISTÓRICO
# ============================================================
export HISTFILESIZE=10000
export HISTSIZE=10000
export HISTTIMEFORMAT="%F %T "
export HISTCONTROL=erasedups:ignoredups:ignorespace

shopt -s histappend
shopt -s checkwinsize

# Salva histórico da sessão e lê histórico da sessão novo de outros terminais
PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}"


# ============================================================
# PROMPT / FERRAMENTAS INTERATIVAS
# ============================================================

# ====================== STARSHIP CONFIG ======================

# Escolha qual configuração do Starship usar (descomente apenas uma)

export STARSHIP_CONFIG="$HOME/.config/starship-nord.toml"        # nord
#export STARSHIP_CONFIG="$HOME/.config/starship-tokyo-night.toml" # tokyo
#export STARSHIP_CONFIG="$HOME/.config/starship.toml"             # padrão
#export STARSHIP_CONFIG="$HOME/.config/starship-mono.toml"        # mono
# starship da DE (rice isolado: ex. ~/.config/awesome/starship.toml, segue o tema da DE)
[ -n "$STARSHIP_CONFIG_DE" ] && [ -f "$STARSHIP_CONFIG_DE" ] && export STARSHIP_CONFIG="$STARSHIP_CONFIG_DE"

# ============================================================

if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi
