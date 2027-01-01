<div dir=auto>

# SNI-Spoofing روی سرور ایران

این ابزار وقتی به کار می آید که **اسم دامنه شما (SNI) روی سرور ایران فیلتر شده** ولی خود آیپی کلاودفلر باز است. سر راه اتصال به کلاودفلر، یک اسم دیگر به فیلترینگ نشان میدهد.

- فقط مسیری از آن رد میشود که خودتان در پنل به `127.0.0.1:40443` وصل کنید.
- سرعت را بیشتر نمیکند و روی تانل ها اثری ندارد.
- اگر خود آیپی بسته باشد، کمکی نمیکند.

---

## قدم 1: اول ببینید لازم است یا نه

روی سرور ایران اجرا کنید. در خط اول دامنه خودتان را که پشت کلاودفلر است بنویسید.

```bash
D=cdn.test.com
IP=172.64.149.54
timeout 4 bash -c "echo > /dev/tcp/$IP/443" && echo "TCP OK" || echo "TCP BLOCKED"
for s in $D auth.vercel.com; do echo -n "$s -> "; curl -sk -o /dev/null -w "%{http_code}\n" -m 10 --resolve $s:443:$IP https://$s/; done
```

| نتیجه | معنی |
|---|---|
| `TCP BLOCKED` | این آیپی بسته است. یک آیپی دیگر کلاودفلر را امتحان کنید. |
| دامنه شما `000` و دومی عددی دیگر | دامنه فیلتر است و این ابزار به کار می آید. |
| هر دو عددی غیر از `000` | دامنه فیلتر نیست و نیازی به نصب نیست. |

## قدم 2: نصب

پوشه `sni-spoof` را روی سرور در مسیر `/root/sni-spoof` بگذارید (مثلا با بخش SFTP برنامه Termius) و اجرا کنید:

```bash
bash /root/sni-spoof/install.sh
```

اگر کل این مخزن روی سرور هست:

```bash
bash /opt/freedom/sni-spoof/install.sh
```

اگر برنامه از قبل روی سرور فعال باشد، اسکریپت چیزی را تغییر نمیدهد. فایل تنظیمات موجود هم دست نمیخورد.

## قدم 3: تنظیمات

فایل تنظیمات `/opt/sni/config.json` است:

| گزینه | معنی |
|---|---|
| `CONNECT_IP` | آیپی کلاودفلر که از سرور ایران باز است |
| `FAKE_SNI` | اسمی که به فیلترینگ نشان داده میشود و باید خودش فیلتر نباشد |
| `LISTEN_HOST` | روی `127.0.0.1` بماند تا از بیرون کسی وصل نشود |

بعد از هر تغییر:

```bash
systemctl restart sni-spoofing
```

## قدم 4: تست

```bash
D=cdn.test.com
for i in 1 2 3 4 5; do curl -sk -o /dev/null -w "code=%{http_code} time=%{time_total}\n" -m 15 --resolve $D:40443:127.0.0.1 https://$D:40443/; done
iptables -S | grep NFQUEUE
```

باید پنج بار عددی غیر از `000` و دو خط `NFQUEUE` ببینید.

## قدم 5: وصل کردن در پنل

در پنل سرور ایران، در اوتباندی که به دامنه پشت کلاودفلر وصل میشود فقط این دو مورد را عوض کنید:

- آدرس: `127.0.0.1`
- پورت: `40443`

مقدار `SNI` و `Host` همان دامنه واقعی خودتان بماند. اول فقط با یک کاربر آزمایشی امتحان کنید.

## خاموش کردن و حذف

اول اوتباند را در پنل به حالت قبل برگردانید. بعد:

```bash
systemctl disable --now sni-spoofing
```

این دستور قانون های شبکه برنامه را هم برمیدارد. برای حذف کامل:

```bash
rm -f /etc/systemd/system/sni-spoofing.service /etc/modules-load.d/nfqueue.conf /opt/sni/sni-spoofing /opt/sni/config.json
systemctl daemon-reload
```

## روی سروری که مشتری دارد

دستور `iptables -t mangle -F` را که در بعضی راهنماها هست اجرا نکنید. قانون های این برنامه آنجا نیست و ممکن است قانون برنامه های دیگر پاک شود. نصب این ابزار به ریبوت یا `ufw enable` هم نیازی ندارد.

---

## منبع و مجوز

- کد اصلی: [SNI-Spoofing-Go](https://github.com/shahin-saeidpour/SNI-Spoofing-Go) کامیت `58f99f7`، بر اساس [SNI-Spoofing](https://github.com/patterniha/SNI-Spoofing)
- مجوز: [GPL-3.0](src/LICENSE). کد کامل در پوشه [src](src) است.
- تغییرات ما (ژانویه 2027) در [gozargah-changes.patch](gozargah-changes.patch): فقط 12 بسته اول هر اتصال از برنامه رد میشود، صف بزرگتر شده، و اگر برنامه خاموش شود قانون های شبکه جلوی اتصال را نمیگیرند.
- ساخت دوباره از روی کد: `cd src && CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags "-s -w" -o ../sni-spoofing .`

</div>
