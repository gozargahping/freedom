<div dir="auto">

# تنظیمات اولیه سرور

در ابتدا بعد از خریداری سرور باید یک سری کارهای اولیه انجام بگیرد. تمامی آموزش‌ها بر اساس `ubuntu 20.04` و `ubuntu 22.04` و `ubuntu 24.04` است. همچنین در تمام آموزش از یوزر `root` استفاده میکنیم. اگر یوزر شما غیر از این بود به ابتدای تمامی دستورات عبارت `sudo` را اضافه کنید!

---

## تغییر پورت پیشفرض SSH

به دلیل مشکلات اخیر و همچنین برای افزایش امنیت سرور و جلوگیری از کرک شدن آن توصیه می‌شود پورت پیشفرض سرور را تغییر بدهید. برای این منظور دستور زیر را در ترمینال سرور وارد کنید:

```bash
nano /etc/ssh/sshd_config
```

به وسیله دکمه‌های بالا و پایین کیبورد به خط زیر بیاید:

```conf
#Port 22
```

علامت # اول خط را حذف کرده و عدد 22 را به پورت دلخواه خود تغییر دهید. پیشنهاد میکنم یک عدد چهار رقمی انتخاب کنید. به عنوان مثال:

```conf
Port 4256
```

بعد از انجام تغییرات دکمه‌های `ctrl + x` و `y` و `enter` را بزنید تا تغییرات ذخیره شده و فایل بسته شود. سپس دستور زیر را در ترمینال وارد کنید:

```bash
systemctl daemon-reload
if systemctl is-active --quiet ssh.socket; then systemctl restart ssh.socket; else systemctl restart ssh; fi
```

* در `ubuntu 24.04` پورت SSH را `ssh.socket` باز میکند و دستور قدیمی `systemctl reload sshd` پورت را تغییر نمیدهد. دستور بالا روی هر سه نسخه `20.04` و `22.04` و `24.04` کار میکند.

با دستور زیر مطمئن شوید سرور روی پورت جدید گوش میدهد. به جای `4256` پورت خود را بنویسید. اگر خروجی خالی بود، ترمینال فعلی را نبندید.

```bash
ss -tln | grep 4256
```

حالا یک ترمینال با پورت تغییر یافته باز کنید، اگر ترمینال باز شد ترمینال قبلی را ببندید و مرحله بعدی را انجام بدهید اما اگر ترمینال جدید باز نشد در ترمینال قبلی بار دیگر مرال بالا را چک کنید.

---

## آپدیت سرور و نصب برنامه‌های مورد نیاز

سرور تازه معمولا چند دقیقه اول خودش در حال آپدیت خودکار است. با دستور زیر، دستورات بعدی به جای خطا دادن تا 15 دقیقه منتظر تمام شدن آن میمانند:

```bash
echo 'DPkg::Lock::Timeout "900";' > /etc/apt/apt.conf.d/99-lock-timeout
```

* اگر خطای `Could not get lock /var/lib/dpkg/lock-frontend` و اسم `unattended-upgr` را دیدید، یعنی همین آپدیت خودکار در حال اجراست و سرور خراب نیست. دستور بالا را بزنید و دستور آپدیت را دوباره اجرا کنید.
* فایل lock را پاک نکنید، برنامه آپدیت را نبندید و وسط کار سرور را ریبوت نکنید، چون ممکن است سیستم عامل خراب شود.

با دستور زیر سرور را آپدیت کنید.

```bash
NEEDRESTART_MODE=a sh -c 'apt-get update; apt-get upgrade -y; apt-get dist-upgrade -y; apt-get autoremove -y; apt-get autoclean -y'
```

در طول آپدیت هر سوالی شد با زدن دکمه `enter` حالت پیشفرض را انتخاب کنید.

با زدن دستور زیر در ترمینال برنامه‌های مورد نیاز را نصب کنید:

```bash
NEEDRESTART_MODE=a apt-get install -y software-properties-common wget curl git socat cron busybox bash-completion locales nano apt-utils iptables
```

---

## تنظیمات فایروال

در سرور داخلی با توجه به اینکه ما از `iptables` به عنوان یکی از روش های فوروارد ترافیک استفاده میکنیم، تنظیمات فایروال را توسط `iptables` انجام میدهیم.

ابتدا با دستور زیر یک فایل را برای ذخیره تنظیمات مربوطه باز کنید.

```bash
nano /opt/iptable.sh
```

محتوای کادر زیر را به درون ویرایشگر نانو کپی کنید

```bash
#!/usr/bin/env bash
# Reset
iptables -t filter -F
iptables -t filter -X
# Incoming and redirected traffic is blocked
iptables -t filter -P INPUT DROP
#iptables -t filter -P FORWARD DROP
# Outgoing traffic is allowed
iptables -t filter -P OUTPUT ACCEPT
# We don't break the established connections
iptables -A INPUT -m state --state RELATED,ESTABLISHED -j ACCEPT
iptables -A OUTPUT -m state --state RELATED,ESTABLISHED -j ACCEPT
# Authorizes the incoming and outgoing traffic on the loopback network interface (IP : 127.0.0.1)
iptables -t filter -A INPUT -i lo -j ACCEPT
iptables -t filter -A OUTPUT -o lo -j ACCEPT
# ICMP (ping)
iptables -t filter -A INPUT -p icmp -j ACCEPT
iptables -t filter -A OUTPUT -p icmp -j ACCEPT
# SSH incoming / outgoing
iptables -t filter -A INPUT -p tcp --dport 22 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 22 -j ACCEPT
# DNS incoming / outgoing
# DNS queries to the server (TCP and UDP)
iptables -t filter -A OUTPUT -p tcp --sport 53 -j ACCEPT
iptables -t filter -A OUTPUT -p udp --sport 53 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --dport 53 -j ACCEPT
iptables -t filter -A OUTPUT -p udp --dport 53 -j ACCEPT
# DNS requests sent by clients and therefore received by the server (TCP and UDP)
iptables -t filter -A INPUT -p tcp --dport 53 -j ACCEPT
iptables -t filter -A INPUT -p udp --dport 53 -j ACCEPT
# NTP outgoing (time server)
iptables -t filter -A OUTPUT -p udp --sport 123 -j ACCEPT
# Mail SMTP : 25 (Protocol for sending e-mails)
iptables -t filter -A INPUT -p tcp --dport 25 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 25 -j ACCEPT
# Mail POP3 : 110 (Protocol to access to e-mails)
iptables -t filter -A INPUT -p tcp --dport 110 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 110 -j ACCEPT
# Mail POP3S : 995 (Protocol to access to e-mails)
# POP3S is a secure POP3 over SSL
iptables -t filter -A INPUT -p tcp --dport 995 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 995 -j ACCEPT
# Mail IMAP : 143 (Protocol to read emails by a system of remote folders)
iptables -t filter -A INPUT -p tcp --dport 143 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 143 -j ACCEPT
# FTP outgoing
iptables -t filter -A OUTPUT -p tcp --sport 21 -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport 20 -j ACCEPT
# FTP incoming
iptables -t filter -A INPUT -p tcp --dport 20 -j ACCEPT
iptables -t filter -A INPUT -p tcp --dport 21 -j ACCEPT
# FTP Passive
iptables -t filter -A OUTPUT -p tcp --sport 50000:50100 -j ACCEPT
iptables -t filter -A INPUT -p tcp --dport 50000:50100 -j ACCEPT
```

**توجه** داشته باشید در صورتی که در مرحله قبل پورت پیشفرض ssh را تغییر داده اید، حتما در متن بالا پورت 22 را با پورت جدید جایگزین کنید. در غیراینصورت دیگر نمیتوانید وارد سرور بشوید.

بعد از انجام تغییرات دکمه‌های `ctrl + x` و `y` و `enter` را بزنید تا تغییرات ذخیره شده و فایل بسته شود.

برای اینکه دستورات فوق بعد از هر بار ریبوت شدن سرور اجرا شود، دستورات زیر را **یک بار** به ترتیب وارد کنید.

**توجه** داشته باشید که اجرای دستورات زیر، خروجی ندارد. در صورتی که بیش از یک بار وارد کنید دچار مشکل خواهد شد.

```bash
chmod +x /opt/iptable.sh
```

```bash
crontab -l | { cat; echo "@reboot /opt/iptable.sh"; } | crontab -
```

### باز و بسته کردن پورت های مورد نیاز

در صورتی که بخواهید در سرور پورتی را باز کنید، باید طبق فرمت زیر، دستور لازم را به فایل `iaptable.sh` که در مرحله قبل ایجاد کردیم، اضافه کنید. و در صورتی که بخواهید پورت اضافه شده را ببندید، باید دستورات اضافه شده مربوط به آن پورت را از فایل فوق حذف کنید.

ابتدا با دستور زیر فایل مورد نظر را باز کنید.

```bash
nano /opt/iptable.sh
```

طبق فرمت زیر، برای هر پورت خطوط زیر را به انتهای فایل اضافه کنید. در عبارات زیر `YOURPORT` را با پورت مورد نظر خود جایگزین کنید.

- برای tcp
  
```bash
iptables -t filter -A INPUT -p tcp --dport YOURPORT -j ACCEPT
iptables -t filter -A OUTPUT -p tcp --sport YOURPORT -j ACCEPT
```

- برای udp

```bash
iptables -t filter -A INPUT -p udp --dport YOURPORT -j ACCEPT
iptables -t filter -A OUTPUT -p udp --sport YOURPORT -j ACCEPT
```

بعد از انجام تغییرات دکمه‌های `ctrl + x` و `y` و `enter` را بزنید تا تغییرات ذخیره شده و فایل بسته شود.

برای اعمال تغییرات باید یک بار سرور خود را با دستور زیر ریبوت کنید.

```bash
shutdown -r now
```

---

## بهینه‌سازی سرور

دستور زیر را اجرا کنید:

```bash
nano /etc/security/limits.conf
```

دو خط زیر را به انتهای فایل باز شده اضافه کنید.

```conf
* soft nofile 51200
* hard nofile 51200
```

به ترتیب با زدن دکمه‌های `ctrl + x` و `y` و `enter` تغییرات را ذخیره کرده و فایل را ببندید.

دستور زیر را اجرا کنید:

```bash
ulimit -n 51200
```

به جای BBR از Hybla استفاده میکنیم که بازدهی به مراتب بیشتری از BBR دارد.

<p align="center">
    <img
        style=
            "display: block;
            margin-left: auto;
            margin-right: auto;
            width: 50%;"
        src="../src/hybla001.png"
        alt="BBR vs Cubic vs Hybla vs PCC">
    </img>
    <img
        style=
            "display: block;
            margin-left: auto;
            margin-right: auto;
            width: 50%;"
        src="../src/hybla002.png"
        alt="BBR vs Cubic vs Hybla vs PCC">
    </img>
    <img
        style=
            "display: block;
            margin-left: auto;
            margin-right: auto;
            width: 50%;"
        src="../src/hybla003.png"
        alt="BBR vs Cubic vs Hybla vs PCC">
    </img>
</p>
دستور زیر را اجرا کنید:

```bash
nano /etc/sysctl.d/98-vpn-network.conf
```

خطوط زیر را در فایل باز شده قرار دهید و ذخیره کنید:

```conf
net.core.rmem_max = 67108864
net.core.wmem_max = 67108864
net.core.netdev_max_backlog = 250000
net.core.somaxconn = 4096
net.ipv4.ip_forward = 1
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 30
net.ipv4.tcp_keepalive_time = 1200
net.ipv4.ip_local_port_range = 10000 65000
net.ipv4.tcp_max_syn_backlog = 8192
net.ipv4.tcp_fastopen = 3
net.ipv4.tcp_rmem = 4096 87380 67108864
net.ipv4.tcp_wmem = 4096 65536 67108864
net.ipv4.tcp_mtu_probing = 1
```

با دستور زیر این تنظیمات را اعمال کنید:

```bash
sysctl -p /etc/sysctl.d/98-vpn-network.conf
```

### فعال کردن دائمی Hybla با اسکریپت

اسکریپت [fix-server.sh](../server-setup/fix-server.sh) این کارها را خودکار انجام میدهد:

* Hybla را روشن میکند و بعد از ریبوت هم روشن نگه میدارد. هر 5 دقیقه هم بررسی میکند که خاموش نشده باشد.
* حافظه شبکه (`tcp_mem`) را متناسب با رم همان سرور تنظیم میکند.
* سقف اتصال های در حال بسته شدن و فایل های باز را بالا میبرد.
* تنظیمات قدیمی و متضاد در `/etc/ufw/sysctl.conf` را با گرفتن نسخه پشتیبان غیرفعال میکند.

با دستور زیر آن را دریافت و اجرا کنید:

```bash
curl -fsSL https://raw.githubusercontent.com/gozargahping/freedom/main/server-setup/fix-server.sh -o /root/fix-server.sh && bash /root/fix-server.sh
```

در آخر خروجی باید `CC: hybla` و `hybla: loaded` را ببینید. اجرای دوباره اسکریپت مشکلی ایجاد نمیکند.

* اگر سرور به گیتهاب دسترسی ندارد، فایل را با مرورگر دانلود کرده و با SFTP در مسیر `/root/fix-server.sh` بگذارید، سپس `bash /root/fix-server.sh` را بزنید.

---

## نصب داکر روی سرور ایران

اگر روی این سرور پنل یا nginx میخواهید، داکر را از [روش دوم این راهنما](../server-setup/README.md#روش-دوم-سرور-ایران) نصب کنید.

---

در نهایت با دستور زیر سرور را ریبوت میکنیم:

```bash
shutdown -r now
```
