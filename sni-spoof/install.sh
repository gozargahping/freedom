#!/usr/bin/env bash
# نصب SNI-Spoofing در /opt/sni. فایروال، nginx، پنل و تانل ها را تغییر نمیدهد.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
die() { echo "خطا: $*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "با کاربر root اجرا کنید."
[ "$(uname -m)" = x86_64 ] || die "این فایل فقط برای سرور x86_64 (amd64) ساخته شده است."
command -v iptables >/dev/null || die "iptables نصب نیست: apt-get install -y iptables"
sha256sum -c --quiet SHA256SUMS || die "فایل sni-spoofing ناقص یا خراب دانلود شده است."
if systemctl is-active --quiet sni-spoofing; then
    die "sni-spoofing همین الان روی این سرور فعال است؛ چیزی تغییر نکرد."
fi
if ss -tln | grep -q ':40443 '; then
    die "پورت 40443 را برنامه دیگری گرفته است."
fi
modprobe nfnetlink_queue || die "ماژول nfnetlink_queue در کرنل این سرور نیست."
modprobe xt_connbytes || die "ماژول xt_connbytes در کرنل این سرور نیست."

mkdir -p /opt/sni
install -m 755 sni-spoofing /opt/sni/sni-spoofing
[ -e /opt/sni/config.json ] || install -m 644 config-sample.json /opt/sni/config.json
install -m 644 sni-spoofing.service /etc/systemd/system/sni-spoofing.service
printf 'nfnetlink_queue\nxt_connbytes\n' > /etc/modules-load.d/nfqueue.conf
systemctl daemon-reload
systemctl enable --now sni-spoofing
sleep 5
if systemctl is-active --quiet sni-spoofing; then
    echo "نصب شد و فعال است:"
    ss -tln | grep ':40443 ' || true
else
    journalctl -u sni-spoofing -n 20 --no-pager
    die "سرویس بالا نیامد."
fi
