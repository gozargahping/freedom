#!/bin/bash
# fix-server.sh v7 (auto-cleans old ufw lines) - same file for every server: tcp_mem from RAM, file-max = kernel max - persistent Hybla + network tuning + guard
CONF="/etc/sysctl.d/99-zz-vpn-tuning.conf"
GUARD="/etc/cron.d/hybla-guard"
CHANGED=0

echo "=================================================="
echo "server: $(hostname) | IP: $(hostname -I | awk '{print $1}')"
echo "time: $(date '+%Y-%m-%d %H:%M:%S')"
echo "=================================================="
echo "--- before ---"
B_CC=$(sysctl -n net.ipv4.tcp_congestion_control)
B_TW=$(sysctl -n net.ipv4.tcp_max_tw_buckets)
B_MEM=$(sysctl -n net.ipv4.tcp_mem | tr '\t' ' ')
B_FM=$(sysctl -n fs.file-max)
echo "CC: $B_CC"
echo "tw_buckets: $B_TW"
echo "tcp_mem: $B_MEM"
echo "file-max: $B_FM"
OVERFLOW=$(nstat -az 2>/dev/null | awk '/TimeWaitOverflow/{print $2}')
echo "TimeWaitOverflow: ${OVERFLOW:-0}"

echo "--- hybla module ---"
if lsmod | grep -q '^tcp_hybla'; then
  echo "  hybla already loaded"
else
  if modprobe tcp_hybla 2>/dev/null; then
    echo "  hybla module loaded"; CHANGED=1
  else
    echo "  ERROR: modprobe failed (module not in kernel?)"
  fi
fi
if [ "$(cat /etc/modules-load.d/tcp_hybla.conf 2>/dev/null)" != "tcp_hybla" ]; then
  echo tcp_hybla > /etc/modules-load.d/tcp_hybla.conf
  echo "  load on boot: set"; CHANGED=1
else
  echo "  load on boot: ok"
fi
HYBLA_OK=0
if sysctl -n net.ipv4.tcp_available_congestion_control | grep -qw hybla; then
  HYBLA_OK=1
else
  echo "  WARN: hybla not available - CC will not be changed"
fi

echo "--- persistent config ($CONF) ---"
WANT=""
[ "$HYBLA_OK" -eq 1 ] && WANT="net.ipv4.tcp_congestion_control = hybla"$'\n'
# tcp_mem from RAM: 25% / 35% / 50% of RAM (in 4K pages)
MEM_KB=$(awk '/MemTotal/{print $2}' /proc/meminfo)
PAGES=$((MEM_KB / 4))
TCPMEM="$((PAGES * 25 / 100)) $((PAGES * 35 / 100)) $((PAGES * 50 / 100))"
echo "  RAM: $((MEM_KB / 1024)) MB -> tcp_mem: $TCPMEM"
WANT+="net.ipv4.tcp_max_tw_buckets = 1000000"$'\n'
WANT+="net.ipv4.tcp_mem = $TCPMEM"
# file-max: kernel maximum (same as modern Ubuntu default = unlimited)
WANT+=$'\n'"fs.file-max = 9223372036854775807"
if [ "$(cat "$CONF" 2>/dev/null)" != "$WANT" ]; then
  printf '%s\n' "$WANT" > "$CONF"
  echo "  written"; CHANGED=1
else
  echo "  already ok"
fi

echo "--- old lines from previous script (/etc/ufw/sysctl.conf) ---"
UFWS="/etc/ufw/sysctl.conf"
if grep -qE "^(net\.ipv4\.tcp_congestion_control|net\.ipv4\.tcp_max_tw_buckets|net\.ipv4\.tcp_mem|fs\.file-max)\s*=" "$UFWS" 2>/dev/null; then
  cp "$UFWS" "$UFWS.bak-$(date +%Y%m%d%H%M)"
  sed -i -E 's/^(net\.ipv4\.tcp_congestion_control|net\.ipv4\.tcp_max_tw_buckets|net\.ipv4\.tcp_mem|fs\.file-max)/#\1/' "$UFWS"
  echo "  disabled old lines (backup saved)"; CHANGED=1
else
  echo "  clean"
fi

echo "--- conflicts in other files ---"
CONFLICTS=$(grep -rnE "^\s*(net\.ipv4\.tcp_congestion_control|net\.ipv4\.tcp_max_tw_buckets|net\.ipv4\.tcp_mem|fs\.file-max)\s*=" \
  /etc/sysctl.conf /etc/sysctl.d/ /usr/lib/sysctl.d/ /run/sysctl.d/ /etc/ufw/sysctl.conf 2>/dev/null \
  | grep -v "$CONF")
if [ -n "$CONFLICTS" ]; then
  echo "  WARN: other files also set these (they may override after reboot):"
  echo "$CONFLICTS" | sed 's/^/    /'
  echo "  fix: put # at the start of those lines"
else
  echo "  none"
fi

echo "--- apply live ---"
sysctl -p "$CONF" >/dev/null 2>&1
A_CC=$(sysctl -n net.ipv4.tcp_congestion_control)
A_TW=$(sysctl -n net.ipv4.tcp_max_tw_buckets)
A_MEM=$(sysctl -n net.ipv4.tcp_mem | tr '\t' ' ')
A_FM=$(sysctl -n fs.file-max)
[ "$B_CC"  != "$A_CC"  ] && { echo "  CC: $B_CC -> $A_CC"; CHANGED=1; }
[ "$B_TW"  != "$A_TW"  ] && { echo "  tw_buckets: $B_TW -> $A_TW"; CHANGED=1; }
[ "$B_MEM" != "$A_MEM" ] && { echo "  tcp_mem: $B_MEM -> $A_MEM"; CHANGED=1; }
[ "$B_FM"  != "$A_FM"  ] && { echo "  file-max: $B_FM -> $A_FM"; CHANGED=1; }
echo "  done"

echo "--- guard (every 5 min) ---"
GUARD_LINE='*/5 * * * * root if [ "$(sysctl -n net.ipv4.tcp_congestion_control)" != "hybla" ]; then modprobe tcp_hybla; sysctl -w net.ipv4.tcp_congestion_control=hybla >/dev/null; logger -t hybla-guard "restored hybla"; fi'
if [ "$HYBLA_OK" -eq 1 ]; then
  if [ "$(cat "$GUARD" 2>/dev/null)" != "$GUARD_LINE" ]; then
    printf '%s\n' "$GUARD_LINE" > "$GUARD"
    chmod 644 "$GUARD"
    echo "  installed"; CHANGED=1
  else
    echo "  already installed"
  fi
else
  echo "  skipped (hybla not available)"
fi
echo "  last restores:"
LOGS=$(journalctl -t hybla-guard --no-pager 2>/dev/null | grep -v '^-- ' | tail -5)
if [ -n "$LOGS" ]; then echo "$LOGS" | sed 's/^/    /'; else echo "    none (hybla never dropped)"; fi

echo "=================================================="
if [ "$CHANGED" -eq 1 ]; then echo "RESULT: changes applied"; else echo "RESULT: nothing to change"; fi
echo "--- final ---"
echo "CC: $A_CC"
echo "tw_buckets: $A_TW"
echo "tcp_mem: $A_MEM"
echo "file-max: $A_FM"
if lsmod | grep -q '^tcp_hybla'; then echo "hybla: loaded"; else echo "hybla: NOT loaded"; fi
echo "=================================================="
