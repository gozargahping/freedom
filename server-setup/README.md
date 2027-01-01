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
NEEDRESTART_MODE=a apt-get install -y software-properties-common ufw wget curl git socat cron busybox bash-completion locales nano apt-utils
```

---

## تنظیمات فایروال

دستورات زیر را به ترتیب وارد کنید و به جای `sshPort` پورتی را که در مرحله قبل به ssh اختصاص دادید قرار دهید.

```bash
ufw default deny incoming
```

```bash
ufw default allow outgoing
```

```bash
ufw limit sshPort
```

```bash
echo y | ufw enable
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

اسکریپت [fix-server.sh](fix-server.sh) این کارها را خودکار انجام میدهد:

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

## نصب docker و docker-compose

برای نصب آسان و سریع سرویس‌های مورد نیاز و همچنین نصب چندین سرویس بدون اینکه تداخلی با هم داشته باشند ما در این آموزش از داکر استفاده میکنیم. فقط **یکی** از دو روش زیر را انجام دهید.

| سرور شما | روش |
|---|---|
| خارج از ایران | روش اول |
| داخل ایران | روش دوم |
| سروری که داکر دارد | هیچ کدام؛ به [بعد از هر دو روش](#بعد-از-هر-دو-روش) بروید |

### روش اول: سرور خارج

```bash
wget --quiet get.docker.com -O docker-setup.sh && sh docker-setup.sh
```

### روش دوم: سرور ایران

سایت داکر و مخزن ایمیج های آن (Docker Hub) معمولا روی آیپی ایران بسته است. در این روش داکر از مخزن خود اوبونتو نصب میشود و ایمیج ها از آینه ها دانلود میشوند. کل متن زیر را یک جا کپی و اجرا کنید:

```bash
if command -v docker >/dev/null; then echo "Docker is already installed"; docker --version; else
rm -f /etc/apt/sources.list.d/docker.list /etc/apt/sources.list.d/docker.sources
apt-get update && apt-get install -y docker.io docker-compose-v2
mkdir -p /etc/docker
cat > /etc/docker/daemon.json <<'EOF'
{
  "registry-mirrors": [
    "https://docker.arvancloud.ir",
    "https://docker.iranserver.com",
    "https://mirror.gcr.io"
  ],
  "log-driver": "json-file",
  "log-opts": { "max-size": "50m", "max-file": "3" }
}
EOF
systemctl enable docker && systemctl restart docker
fi
```

این دستورات به ترتیب این کارها را انجام میدهند:

1. اگر داکر از قبل نصب باشد، فقط نسخه آن را نشان میدهد و چیزی را تغییر نمیدهد.
2. آدرس مخزن سایت داکر را که از نصب ناموفق قبلی مانده، پاک میکند تا `apt-get update` خطا ندهد.
3. بسته های `docker.io` و `docker-compose-v2` را از مخزن اوبونتو نصب میکند. این بسته ها برای اوبونتو 20.04 و 22.04 و 24.04 موجود هستند.
4. آینه های دانلود ایمیج را در `/etc/docker/daemon.json` مینویسد.
5. لاگ هر کانتینر را به حداکثر 150 مگابایت (3 فایل 50 مگابایتی) محدود میکند تا دیسک پر نشود.
6. داکر را روشن میکند و بعد از ریبوت هم روشن نگه میدارد.

دانلود ایمیج را امتحان کنید:

```bash
docker pull nginx:latest
```

* اگر `403 Forbidden` یا خطای اتصال دیدید، آینه ها را تک تک امتحان کنید:

```bash
for m in docker.arvancloud.ir docker.iranserver.com mirror.gcr.io docker.kernel.ir focker.ir; do echo -n "$m -> "; curl -s -o /dev/null -w "%{http_code}\n" -m 10 https://$m/v2/; done
```

* آینه ای که عدد `200` یا `401` میدهد در دسترس است. آدرس آن را در `/etc/docker/daemon.json` اول لیست بگذارید و `systemctl restart docker` را بزنید.
* آینه ها گاهی از کار می افتند و آدرسشان عوض میشود. اگر هیچ کدام جواب نداد، چند ساعت بعد دوباره امتحان کنید یا آینه دیگری پیدا کنید.
* روی سروری که مشتری دارد، `systemctl restart docker` اتصال ها را چند ثانیه قطع میکند.

#### خطاهای رایج

| خطا | علت و راه حل |
|---|---|
| `Could not get lock /var/lib/dpkg/lock-frontend` | اوبونتو در حال آپدیت خودکار است. صبر کنید و دوباره اجرا کنید. |
| `Unable to locate package docker-compose-v2` | اول `apt-get update` را بزنید. اگر خطا داد، مخزن اوبونتوی سرور در دسترس نیست. |
| `403 Forbidden` از `registry-1.docker.io` | آینه ها جواب نداده اند. دستور تست آینه ها در بالا را اجرا کنید. |
| `toomanyrequests` | سقف دانلود پر شده است. یک آینه دیگر را اول لیست بگذارید یا بعدا امتحان کنید. |
| `Cannot connect to the Docker daemon` | داکر روشن نیست. `systemctl status docker` و `journalctl -u docker -n 20` علت را نشان میدهد. |

### بعد از هر دو روش

افزونه `docker compose` هم همراه داکر نصب شده است. برای اینکه دستور `docker-compose` که در تمام این آموزش استفاده شده کار کند، دستور زیر را اجرا کنید:

```bash
printf '#!/bin/sh\nexec docker compose "$@"\n' > /usr/local/bin/docker-compose && chmod +x /usr/local/bin/docker-compose
```

با دستور زیر نصب را بررسی کنید. باید شماره نسخه نمایش داده شود.

```bash
docker-compose version
```

---

## نصب اسکریپت acme.sh

برای دریافت گواهی ssl از اسکریپت acme.sh استفاده میکنیم. در دستورات زیر به جای `my@email.com` ایمیل خود را جایگزین کرده و دستورات را به ترتیب اجرا کنید:

```bash
curl https://get.acme.sh | sh -s email=my@email.com
```

```bash
source  ~/.bashrc
```

```bash
acme.sh --set-default-ca --server letsencrypt
```

```bash
acme.sh --register-account -m my@email.com
```

```bash
acme.sh --upgrade --auto-upgrade
```

---

در نهایت با دستور زیر سرور را ریبوت میکنیم:

```bash
shutdown -r now
```
