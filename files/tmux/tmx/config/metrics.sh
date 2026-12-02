#!/bin/sh
# Executado no host do painel. O prefixo separa as métricas de banners SSH.
export LC_ALL=C
host=$(hostname -s 2>/dev/null || hostname 2>/dev/null)
monitor=$(command -v term-hub 2>/dev/null || :)
if [ -z "$monitor" ] && [ -x "$HOME/.local/bin/term-hub" ]; then
    monitor="$HOME/.local/bin/term-hub"
fi
if [ -n "$monitor" ]; then
    metrics=$("$monitor" status 2>/dev/null) || metrics=""
fi

if [ -z "${metrics:-}" ] && [ -r /proc/stat ] && [ -r /proc/meminfo ]; then
    sample() {
        awk '
            /^cpu / { for (i = 2; i <= 9; i++) total += $i; idle = $5 + $6 }
            $1 ~ /:$/ && $1 !~ /^(lo:|veth|docker|br-|virbr)/ && NF >= 17 { rx += $2; tx += $10 }
            END { printf "%.0f %.0f %.0f %.0f\n", total, idle, rx, tx }
        ' /proc/stat /proc/net/dev
    }
    cpu_net=$({ sample; sleep 0.2; sample; } | awk '
        function rate(value, i) {
            i = 0
            while (value >= 1024 && i < 3) { value /= 1024; i++ }
            return sprintf("%.1f%s/s", value, substr("BKMGT", i+1, 1))
        }
        NR == 1 { total=$1; idle=$2; rx=$3; tx=$4 }
        NR == 2 {
            delta=$1-total
            printf "CPU %.0f%%\t↓%s ↑%s", (delta>0 ? 100*(delta-$2+idle)/delta : 0),
                rate($3>rx ? 5*($3-rx) : 0), rate($4>tx ? 5*($4-tx) : 0)
        }
    ')
    memory=$(awk '
        /^MemTotal:/ { total=$2 } /^MemAvailable:/ { available=$2 }
        /^SwapTotal:/ { swap=$2 } /^SwapFree:/ { free=$2 }
        END { printf "RAM %.0f%% | SWP %.0f%%", total ? 100*(total-available)/total : 0, swap ? 100*(swap-free)/swap : 0 }
    ' /proc/meminfo)
    disk=$(df -P / | awk 'NR == 2 { print $5 }')
    load=$(awk '{print $1}' /proc/loadavg)
    up=$(awk '{m=int($1/60); printf "%dd %02d:%02d", m/1440, (m%1440)/60, m%60}' /proc/uptime)
    tab=$(printf '\t')
    metrics="${cpu_net%%"$tab"*} | $memory | / $disk | ${cpu_net#*"$tab"} | load $load | up $up"
fi

if [ -n "${metrics:-}" ]; then
    printf 'tmx-status\t%s\t%s\n' "$host" "$metrics"
fi
