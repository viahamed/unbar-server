<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/unbar-logo-dark.png">
    <img src="assets/unbar-logo-light.png" alt="Unbar" width="320">
  </picture>
</p>

<div dir="rtl" lang="fa">

# unbar-server — راه‌اندازی سرور Soar برای Unbar

یک اسکریپت bash تکی و تعاملی که یک سرور Soar کامل راه می‌اندازد:
تانل DNS روی پورت 53 + سرتیفیکیت خودکار + فایل سابسکریپشن روی HTTPS.

فقط Soar. بدون روتر، بدون تانل دیگر، بدون مدیریت کاربر.

ریپو: https://github.com/viahamed/unbar-server

## فهرست

- [قبل از نصب — رکوردهای DNS](#dns-fa)
- [نصب](#install-fa)
- [آموزش گام‌به‌گام](#tutorial-fa)
- [دو حالت سرو فایل sub](#modes-fa)
- [تداخل نداشتن با بقیهٔ سرویس‌ها](#no-interference-fa)
- [خروجی‌ها](#outputs-fa)
- [به‌روز شدن خودکار فایل sub](#auto-regen-fa)
- [به‌روزرسانی](#update-fa)
- [دستورها](#commands-fa)
- [نکته‌ها](#notes-fa)
- [برای نگه‌دارندگان: انتشار نسخهٔ تازه (انگلیسی)](#maintainers)
- [لایسنس / License](#license)

## <a name="dns-fa"></a>قبل از نصب — رکوردهای DNS

فرض: زون تانل `r.example.com` و ساب‌دامنهٔ فایل sub `k7x2q.example.com` است
(اسکریپت هر دو را از تو می‌پرسد؛ این‌ها فقط مثال‌اند):

```
NS  r.example.com    -> ns.example.com
A   ns.example.com   -> <IP سرور>
A   k7x2q.example.com  -> <IP سرور>
```

رکورد A برای ساب‌دامنه فقط وقتی لازم است که فایل sub همین سرور سرو شود
(حالت Caddy)؛ در حالت file فقط دو رکورد اول لازم‌اند. رکورد NS معمولاً
چند دقیقه تا چند ساعت طول می‌کشد تا دیده شود — setup فقط هشدار می‌دهد
و متوقف نمی‌شود.

## <a name="install-fa"></a>نصب

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

نصب یک‌خطی بالا اسکریپت را می‌گیرد و منوی تعاملی را باز می‌کند؛ بعد از نصب، با تایپ `unbar` هم منو باز می‌شود. این لینک هیچ‌وقت عوض نمی‌شود و همیشه آخرین نسخه را نصب می‌کند: نصب‌کننده تگ آخرین نسخه را از فایل `LATEST` (شاخهٔ `latest`) می‌خواند، اسکریپت را از همان تگ می‌گیرد و پیش از نصب، هش SHA-256 آن را با فایل `SHA256SUMS` منتشرشده در همان تگ چک می‌کند؛ اگر هش نخواند نصب متوقف می‌شود و نسخهٔ قبلی دست نمی‌خورد. اسکریپت نصب‌شده هم هر بار که اجرا می‌شود خودش را به آخرین نسخه به‌روز می‌کند (جزئیات در [به‌روزرسانی](#update-fa)). یا با git clone:

```bash
git clone https://github.com/viahamed/unbar-server.git
cd unbar-server
sudo bash unbar-server setup
```

`setup` خودش اسکریپت را در `/usr/local/bin/unbar-server` نصب می‌کند و
میان‌بر `unbar` را می‌سازد، پس بعد از آن دستورهای `unbar-server` و
`unbar` همه‌جا در دسترس‌اند — همهٔ دستورهای این راهنما با هر دو کار
می‌کنند. اگر با git clone گرفته‌ای، پیش از `setup` هش را چک کن:
`sha256sum -c SHA256SUMS`. صفحهٔ اول ستاپ بنر «Unbar by Break The Barriers» را نشان
می‌دهد و بعد به‌ترتیب می‌پرسد: زون تانل، **آیا فایل sub همین سرور سرو
شود یا فقط ذخیره شود**، (در حالت Caddy:) ساب‌دامنهٔ فایل sub و **پورت
HTTPS** (پیش‌فرض 443، اگر اشغال باشد 8443 پیشنهاد می‌شود)، نام فایل
سابسکریپشن (به‌طور پیش‌فرض یک نام تصادفی ۳۲نویسه‌ای — روی
`https://<ساب‌دامنه>[:پورت]/<نام>` سرو می‌شود)، نام نمایشی سرور و ایمیل
Let's Encrypt (اختیاری، فقط در حالت Caddy).

اسکریپت خودش انجام می‌دهد:

1. خودش را در `/usr/local/bin/unbar-server` نصب می‌کند و میان‌بر `unbar`
   را می‌سازد
2. بررسی root و systemd و آزاد بودن پورت 53؛ اگر فقط stub مربوط به
   systemd-resolved (روی 127.0.0.53) آن را گرفته باشد، soar-server فقط روی
   آدرس خود سرور (آدرس مسیر پیش‌فرض، روی ابرهای NAT همان IP خصوصی) گوش
   می‌دهد و به stub دست نمی‌زند. اگر این آدرس پیدا نشود، با تأیید تو stub را خاموش می‌کند
   (فایل `/etc/systemd/resolved.conf.d/unbar-dns.conf` با DNSهای عمومی 8.8.8.8 و 1.1.1.1، و
   `/etc/resolv.conf` یک بار پشتیبان‌گیری می‌شود و به `/run/systemd/resolve/resolv.conf` اشاره می‌کند
   تا DNS خود سرور کار کند؛ `uninstall` همه را برمی‌گرداند).
   هر DNS دیگری که 53 را گرفته باشد دست نمی‌خورد — setup همان‌جا
   می‌ایستد و اسمش را می‌گوید
3. نصب ابزارهای لازم (curl ،tar) و نصب Go نسخهٔ دقیق `go1.25.0` از go.dev یا میرورها با چک SHA-256 (اگر نسخهٔ 1.25+
   نباشد)
4. گرفتن Soar نسخهٔ دقیق `v0.2.7` از گیت‌هاب رسمی getlantern/soar و ساخت
   `soar-server` از سورس (ریلیز رسمی باینری آماده ندارد)
5. ساخت کلید Ed25519 سرور (خصوصی 600 در `/etc/unbar-server/key`) —
   فقط اگر نباشد؛ اجرای دوبارهٔ setup کلید قبلی را نگه می‌دارد
6. سرویس systemd برای `soar-server` روی `:53` (کاربر جدا، فقط `CAP_NET_BIND_SERVICE`)
7. در حالت Caddy: نصب Caddy نسخهٔ دقیق `v2.11.9` از گیت‌هاب رسمی caddyserver/caddy و HTTPS
   خودکار (Let's Encrypt) که فقط فایل سابسکریپشن را سرو می‌کند
8. باز کردن پورت‌های لازم (فقط 53 در حالت file؛ در حالت Caddy: 53، پورت HTTPS
   و برای سرتیفیکیت 80 و 443 — هر کدام که دست برنامهٔ دیگری نباشد) در ufw/firewalld اگر فعال باشند؛ وگرنه هشدار می‌دهد که
   خودت بازشان کنی
9. ساخت فایل sub، چاپ لینک‌ها و بررسی DNS (فقط هشدار می‌دهد)

## <a name="tutorial-fa"></a>آموزش گام‌به‌گام

این آموزش از صفر تا اتصال اپ را قدم‌به‌قدم می‌گوید. همهٔ مثال‌ها با
`example.com` هستند؛ آن‌ها را با دامنهٔ خودت عوض کن.

### ۱) پیش‌نیازها

- یک VPS با لینوکس و **systemd** (تقریباً همهٔ VPSها) و دسترسی **root**
  (یا sudo)؛ معماری amd64 ،arm64 یا armv7؛ و **bash 4+**.
- یک دامنه که به DNS آن دسترسی داری.
- این پورت‌ها در security group ابر (AWS و...) باز باشند: `53/udp` و
  `53/tcp`، و در حالت Caddy `80/tcp` و پورت HTTPS (پیش‌فرض 443).
  برای سرتیفیکیت `80/tcp` یا `443/tcp` کافی است؛ اگر 80 بسته است، 443
  باید باز باشد (بخش [پورت 80 بسته یا اشغال](#port80-fa)).
  اسکریپت اگر ufw یا firewalld فعال باشد خودش بازشان می‌کند؛ وگرنه
  هشدار می‌دهد و خودت باید بازشان کنی.
- از نسخهٔ 1.0.10 سرور Soar با `-allow-ports any` اجرا می‌شود.
- از نسخهٔ 1.0.11 سرور جواب‌های آزمایش اندازه را padding می‌کند: وقتی اپ Unbar
  (1.0.6 به بعد) اندازهٔ بزرگ‌تری برای جواب DNS امتحان می‌کند، سرور جواب را تا همان
  اندازه پر می‌کند تا اپ در حالت بیکار هم بفهمد شبکه جواب بزرگ را رد می‌کند یا نه.
  این تغییر کوچک روی سورس رسمی Soar (اکنون v0.2.7) اعمال و با SHA-256 بررسی می‌شود.
  خاموش کردن: `sudo unbar-server set padding off`.
- از نسخهٔ 1.0.11 تنظیمات Soar از اسکریپت قابل تغییرند: `stream-window`،
  `max-streams`، `send-buffer`، `idle-timeout` و `max-bytes-per-prefix`
  (خالی یا `default` = پیش‌فرض خود Soar).
- از نسخهٔ 1.0.13 سرور DNS را روی TCP هم جواب می‌دهد (ریزالوری که جواب
  بریده‌شده می‌گیرد یا فقط TCP می‌پرسد، دیگر مسیرش قطع نمی‌شود) و وقتی روی یک
  آی‌پی IPv4 گوش می‌دهد و سرور IPv6 عمومی دارد، روی IPv6 هم گوش می‌دهد. همهٔ این
  مسیرها به یک سرور Soar می‌رسند. qdisc نوع fq هم همان لحظهٔ نصب اعمال می‌شود.
- باز هم در 1.0.13: نصب‌های تازه `stream-window` و `send-buffer` برابر 524288
  (512 کیلوبایت)، `max-streams` 256، `idle-timeout` 180 ثانیه و
  `max-bytes-per-prefix` 16777216 می‌گیرند (سرورهای قبلی مقدارهای خودشان را
  نگه می‌دارند). حافظهٔ soar به نسبت RAM محدود می‌شود (`GOMEMLIMIT` حدود 60٪،
  `MemoryHigh` حدود 75٪، `MemoryMax` حدود 90٪؛ با `set go-memlimit|memory-high|memory-max`
  قابل تغییر، `auto` یا `off`). سروری که swap ندارد یک `/swapfile` (۲ گیگ یا کمتر
  روی دیسک کوچک) می‌گیرد که `uninstall` فقط اگر خود اسکریپت ساخته باشد پاکش می‌کند.
  روی systemd 253 به بالا لاگ‌های تکراری soar فیلتر می‌شوند و `serving`، پایان سشن،
  خطای dial و هشدار/خطاها می‌مانند (`set verbose-logs on` همه را نگه می‌دارد)؛
  ژورنال سیستم ۲ روز لاگ نگه می‌دارد. drop-inهای شما در
  `/etc/systemd/system/unbar-soar.service.d/` دست نمی‌خورند.
- دسترسی فقط از ایران (`set geo iran`، پیش‌فرض خاموش): پورت 53 فقط برای
  ریزالورهای داخل ایران باز می‌ماند و لیست آی‌پی‌ها هر روز به‌روز می‌شود.
  وقتی روشن است، ریزالورهای عمومی خارج از ایران (مثل 8.8.8.8 و 1.1.1.1) کار نمی‌کنند.
- از نسخهٔ 1.0.12 حالت سوم `set geo iran+public`: ریزالورهای ایران به‌اضافهٔ
  ریزالورهای عمومی داخل اپ Unbar (گوگل، کلادفلر، Quad9، AdGuard، DNS.SB،
  Control D، OpenDNS). چون این ریزالورها از آی‌پی‌های خروجی خودشان کوئری
  می‌فرستند، رنج‌های رسمی خروجی هر سرویس مجاز می‌شود (هر روز به‌روز). این
  ریزالورها برای همهٔ دنیا بازند، پس این حالت فیلتر خیلی کمتری انجام می‌دهد.
- از نسخهٔ 1.0.14 فیلتر geo روی پورت 53 برای IPv4 و IPv6 «پیش‌فرض بسته» است:
  فقط ایران و ریزالورهای عمومی جواب می‌گیرند و بقیه drop می‌شوند (حتی اگر
  دانلود لیست IPv6 ایران شکست بخورد). لیست ایران از ipdeny به‌اضافهٔ لیست کشوری
  RIPE و شبکه‌های ایرانی ثبت‌شده در خارج (مثل رسپینا) ساخته می‌شود. لیست عمومی
  حالا 16 سرویس را پوشش می‌دهد (به‌اضافهٔ Quad9 و NextDNS، CleanBrowsing، Comodo،
  Yandex، UltraDNS، SafeDNS، UncensoredDNS، Mullvad، Quad101، Level3، HE و
  DNS.WATCH)؛ ریزالورهای چینی عمداً بیرون‌اند.
- از نسخهٔ 1.0.16 سرور با Soar نسخهٔ `v0.2.7` ساخته می‌شود (همان padding آنبار،
  `v0.2.7+unbar-pad5`). وقتی جدول سشن‌ها پر است، hello دیگر کل جدول را نمی‌گردد و
  نسخه‌های تکراری یک hello که در صف مانده‌اند جواب ذخیره‌شده می‌گیرند؛ پس سیل hello
  کمتر CPU می‌برد. پروتکل و اپ‌ها تغییری نمی‌کنند. `unbar-server update` یک بار
  soar-server را دوباره می‌سازد (Go لازم است) و باینری قبلی برای `rollback` می‌ماند.
  Soar 0.2.7 گزینهٔ `-max-sessions` (1 تا 32768، پیش‌فرض 8192) هم دارد، ولی
  اسکریپت عمداً آن را در سرویس نمی‌گذارد: نسخه‌های قبلی Soar با این گزینه بالا
  نمی‌آیند و `rollback` باید امن بماند. پیش‌فرض 8192 استفاده می‌شود.

### ۲) ساخت رکوردهای DNS

پیش از setup این رکوردها را در DNS دامنه بساز (زون `r.example.com` و
ساب‌دامنهٔ `k7x2q.example.com` فقط مثال‌اند):

```
NS  r.example.com    -> ns.example.com
A   ns.example.com   -> <IP سرور>
A   k7x2q.example.com  -> <IP سرور>
```

رکورد A برای ساب‌دامنه فقط در حالت Caddy لازم است. هاست `ns` از روی
زون ساخته می‌شود (`r.example.com` ← `ns.example.com`).

### ۳) نصب با یک خط

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

نصب‌کننده اسکریپت را در `/usr/local/bin/unbar-server` می‌گذارد، میان‌بر
`unbar` را می‌سازد و منوی تعاملی را باز می‌کند.

### ۴) باز کردن منو

```bash
sudo unbar
```

(`sudo unbar-server` یا `sudo unbar-server menu` هم همان منوست.)

```
  1) Setup wizard
  2) Service status
  3) Show links
  4) Regenerate sub file
  5) Settings
  6) New key
  7) Update (script + server)
  8) Logs
  9) Restart services
  10) Uninstall
  0) Quit
```

بعد از هر دستور، با Enter به منو برمی‌گردی؛ با `0` یا Ctrl-C خارج
می‌شوی. اگر setup هنوز اجرا نشده باشد، گزینهٔ Settings هشدار می‌دهد
که اول گزینهٔ 1 را بزن.

### ۵) راه‌اندازی با Setup wizard

گزینهٔ `1` را بزن. ستاپ به‌ترتیب این‌ها را می‌پرسد (مقادیر داخل
`[...]` پیش‌فرض‌اند؛ Enter همان پیش‌فرض را می‌گیرد):

1. **Tunnel zone** — زون تانل، بدون پیش‌فرض: `r.example.com`
   (زون کوتاه‌تر مثل `t.ab.io` جای بیشتری برای داده در هر کوئری می‌گذارد
   و کمی سریع‌تر است.)
2. **Serve the sub file on this server with Caddy? [y]** — با `y`
   (Enter) فایل sub همین سرور با Caddy سرو می‌شود؛ با `n` فقط ذخیره
   می‌شود (حالت file).
3. **Subdomain for the sub file and certificate** (فقط Caddy) — بدون
   پیش‌فرض: `k7x2q.example.com` (نباید با زون یکی باشد یا زیر زون باشد).
4. **HTTPS port for serving the sub file [443]** (فقط Caddy) —
   Enter برای 443؛ اگر 443 اشغال باشد 8443 پیشنهاد می‌شود.
5. **Subscription file name [نام تصادفی ۳۲نویسه‌ای]** — نام فایل سابسکریپشن:
   Enter برای همان نام تصادفی پیش‌فرض (نام را مخفی نگه دار — لینک
   سابسکریپشن اعتبار ورود به سرور است).
6. **Server display name in the app [Break The Barriers]** — نامی که
   در اپ دیده می‌شود.
7. **Email for Let's Encrypt (optional)** (فقط Caddy) — برای اطلاع
   انقضا؛ Enter برای رد شدن.
8. ستاپ رکوردهای لازم را نشان می‌دهد؛ **I have created the records,
   continue? [y]** — اگر رکوردها را ساخته‌ای `y` بزن.

بعد از آن ستاپ خودش همه‌چیز را انجام می‌دهد و در پایان وضعیت سرویس‌ها
و لینک‌ها را چاپ می‌کند. اجرای دوبارهٔ setup مقادیر قبلی را به‌عنوان
پیش‌فرض نشان می‌دهد و کلید قبلی را نگه می‌دارد.

دو نکتهٔ مهم در همین مرحله:

- سرتیفیکیت اول از پورت 80 گرفته می‌شود؛ اگر 80 بسته یا دست برنامهٔ
  دیگری باشد، از پورت 443. پورت فایل sub به این ربطی ندارد و هر پورت
  آزادی را می‌توانی انتخاب کنی. فقط اگر 80 و 443 هر دو دست برنامه‌های
  دیگر باشند، ستاپ به حالت file می‌رود (جزئیات: [پورت 80 بسته یا
  اشغال](#port80-fa)).
- اگر پورت 53 دست یک DNS دیگر باشد، ستاپ همان‌جا می‌ایستد و اسمش را
  می‌گوید؛ خودت باید آن سرویس را خاموش کنی یا سرور دیگری بگیری.

### ۶) وارد کردن لینک در اپ Unbar

در پایان setup دو لینک و محتوای JSON چاپ می‌شود:

- **Subscription link:** مثل `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — آن را در
  اپ، در قسمت Subscription وارد کن.
- **Direct import link (`unbar://...`)** — برای ایمپورت مستقیم در اپ. ایمپورت لینک در اپ یک پنجرهٔ تأیید با نام سرور، zone و اثر انگشت کلید نشان می‌دهد و سرور واردشده هرگز خودکار فعال نمی‌شود.
- **محتوای JSON سابسکریپشن** — همان JSON که از لینک خوانده می‌شود.

همان محتوا با پسوند `.txt` هم سرو می‌شود
(`https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-.txt`) ولی چاپ نمی‌شود — لینک بدون پسوند
کافی است. اگر سرتیفیکیت هنوز صادر نشده (DNS تازه ساخته شده)، چند دقیقه
صبر کن و با `status` دوباره چک کن. در حالت file لینکی روی این سرور
نیست؛ فایل را خودت روی یک هاست HTTPS می‌گذاری و همان لینک را در اپ
وارد می‌کنی.

### ۷) کارهای روزمره

همهٔ این‌ها هم از منو و هم با دستور مستقیم انجام می‌شوند:

| کار | منو | دستور مستقیم |
| --- | --- | --- |
| وضعیت سرویس‌ها و در دسترس بودن sub | 2 | `sudo unbar-server status` |
| نمایش دوبارهٔ لینک‌ها | 3 | `sudo unbar-server show` |
| بازسازی فایل sub | 4 | `sudo unbar-server regen` |
| تغییر یک تنظیم | 5 | `sudo unbar-server set <key> <value>` |
| کلید جدید | 6 | `sudo unbar-server rotate-key` |
| به‌روزرسانی کامل (اسکریپت + سرور) | 7 | `sudo unbar-server update` |
| لاگ | 8 | `sudo unbar-server logs [soar\|caddy]` |
| ری‌استارت سرویس‌ها | 9 | `sudo unbar-server restart` |
| حذف کامل | 10 | `sudo unbar-server uninstall` |

چند نکته:

- `set` این کلیدها را می‌گیرد: `name` (نام نمایشی)، `zone` (زون)،
  `sub` (ساب‌دامنه)، `email` (ایمیل Let's Encrypt)، `file` (نام فایل
  سابسکریپشن)، `https-port` (پورت HTTPS، فقط حالت Caddy)، `listen`
  (آدرس گوش دادن روی 53: `all` همهٔ آدرس‌ها، `auto` آدرس خود سرور، یا یک IPv4). مثال:
  `sudo unbar-server set name "My Server"`.
- هر تغییری در پایان فایل sub را از نو می‌سازد؛ اپ با یک رفرش
  سابسکریپشن نسخهٔ جدید را می‌گیرد.
- تغییر `zone` رکورد NS جدید و تغییر `sub` رکورد A جدید می‌خواهد؛
  اسکریپت خودش هشدار می‌دهد.
- `rotate-key` همهٔ کانفیگ‌های قبلی را باطل می‌کند و نام فایل سابسکریپشن را
  هم به یک نام تصادفی تازه عوض می‌کند (پس لینک قدیمی از کار می‌افتد) و اول
  تأیید می‌خواهد؛ فقط وقتی لازم است بزن.
- `logs` پیش‌فرض `soar` است و آخرین ۱۰۰ خط را نشان می‌دهد.

### ۸) عیب‌یابی

- **«If the certificate has not been issued yet (DNS just created)...»**
  — چند دقیقه صبر کن و `status` را دوباره بزن.
- **«NS record ... is not visible yet» / «A record ... is not visible
  yet»** — انتشار DNS طول می‌کشد؛ صبر کن و `status` را دوباره بزن.
  تانل تا وقتی NS دیده نشود کار نمی‌کند.
- **«No active firewall found; open these ports yourself»** — پورت‌ها
  را در کنسول ابر (security group) باز کن؛ فایروال داخل سرور کافی نیست.
- **«File ... is not served even on this server»** — لاگ Caddy را
  ببین: `sudo unbar-server logs caddy`.
- **«File ... did not open from the internet»** — اگر روی خود سرور
  سالم سرو می‌شود، DNS هنوز منتشر نشده؛ از گوشی یا مرورگر چک کن.
- **پورت 53 اشغال است** — اگر دست stub مربوط به systemd-resolved باشد ستاپ
  soar را روی آدرس خود سرور می‌گذارد (یا اگر آدرسی پیدا نشود، با تأیید تو
  stub را خاموش می‌کند)؛ اگر دست DNS دیگری باشد، ستاپ می‌ایستد و
  اسمش را می‌گوید.
- **«Link not built yet; run 'unbar-server regen'»** — با
  `sudo unbar-server regen` فایل را بساز.
- **<a name="port80-fa"></a>پورت 80 بسته یا اشغال** — سرتیفیکیت یا از
  راه پورت 80 گرفته می‌شود یا از راه پورت 443؛ یکی کافی است. اسکریپت
  اول 80 را چک می‌کند:
  - 80 آزاد است: سرتیفیکیت از 80. اگر 80 در فایروال ارائه‌دهنده بسته
    باشد (از داخل سرور دیده نمی‌شود)، Caddy خودش سراغ 443 می‌رود؛ کافی
    است 443 روی سرور آزاد و از اینترنت باز باشد.
  - 80 دست برنامهٔ دیگری است (مثلاً nginx): به آن دست نمی‌زند و
    سرتیفیکیت از 443 گرفته می‌شود.
  - پورت فایل sub مستقل است: اگر روی 443 نیست (مثلاً 8443)، Caddy فقط
    برای چند ثانیهٔ بررسی (و تمدیدها) از 443 استفاده می‌کند.
  - اگر 80 و 443 هر دو دست برنامه‌های دیگر باشند، سرتیفیکیت خودکار ممکن
    نیست: ستاپ به حالت file می‌رود و `status` همین را می‌گوید؛ یکی از
    این دو پورت را آزاد کن.
- **<a name="go-download-fa"></a>دانلود Go شکست خورد (مثلاً
  `curl: (22) ... error: 404` یا 403)** — گوگل دانلود Go را از بعضی
  کشورها (از جمله سرورهای ایران) نمی‌دهد. از نسخهٔ 1.0.6 اسکریپت به‌ترتیب
  go.dev، dl.google.com، golang.google.cn و میرورهای aliyun، ustc و nju را
  امتحان می‌کند و فقط فایلی را نصب می‌کند که SHA-256 آن با هش رسمی ثبت‌شده
  یکی باشد. اگر همه شکست بخورند، فایل گفته‌شده را روی سیستم دیگری دانلود کن،
  در `/tmp/` همان سرور بگذار و دستور را دوباره بزن. ماژول‌های Go هم هنگام
  ساخت soar-server از proxy.golang.org، بعد goproxy.cn و goproxy.io گرفته
  می‌شوند و چک‌سام‌ها همچنان با sum.golang.org (یا میرور رسمی‌اش
  sum.golang.google.cn) بررسی می‌شوند.

### ۹) حذف کامل

منوی `10` یا:

```bash
sudo unbar-server uninstall
```

با تأیید تو همه‌چیز حذف می‌شود (سرویس‌ها، تنظیمات، کلید سرور، فایل
sub و میان‌بر `unbar`)؛ تنظیمات و کلید اول در
`/root/unbar-server-backup-<زمان>.tar.gz` پشتیبان گرفته می‌شوند.
باینری‌های Caddy و Go دست نمی‌خورند؛ اگر نمی‌خواهی‌شان خودت حذفشان کن.

## <a name="modes-fa"></a>دو حالت سرو فایل sub

لینک سابسکریپشن فقط یک فراخوان سادهٔ HTTPS است — یک فایل JSON ثابت که
اپ با یک GET می‌گیرد. پس سرو کردنش روی همین سرور اختیاری است:

- **Caddy (پیش‌فرض):** همین سرور با Caddy فایل را روی HTTPS سرو
  می‌کند. پورت HTTPS را خودت انتخاب می‌کنی (پیش‌فرض 443؛ اگر 443 اشغال
  باشد — مثلاً اینباند VLESS یک پنل دیگر — 8443 پیشنهاد می‌شود و لینک
  می‌شود `https://k7x2q.example.com:8443/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-`). سرتیفیکیت با پورت 80
  گرفته می‌شود؛ اگر 80 اشغال یا بسته باشد، با پورت 443 (مستقل از پورت
  فایل sub). فقط اگر 80 و 443 هر دو اشغال باشند، setup خودکار به حالت file می‌رود
  ([پورت 80 بسته یا اشغال](#port80-fa)).
- **file:** هیچ وب‌سروری نصب نمی‌شود و هیچ پورتی جز 53 لازم نیست.
  فایل در `/var/www/unbar-sub/<نام>` ذخیره می‌شود؛ خودت آن را روی هر
  هاست HTTPS دیگری می‌گذاری (مثلاً همان‌جایی که سایتت هست) و همان لینک
  را داخل اپ وارد می‌کنی. تغییر حالت فقط با اجرای دوبارهٔ `setup`
  انجام می‌شود.

## <a name="no-interference-fa"></a>تداخل نداشتن با بقیهٔ سرویس‌ها

اسکریپت طوری طراحی شده که کنار بقیهٔ سرویس‌های سرور بنشیند بدون اینکه
به آن‌ها دست بزند — **هیچ سرویسی را متوقف یا غیرفعال نمی‌کند:**

- **تانل فقط پورت 53 می‌خواهد** (`53/udp` و `53/tcp`). پورت 80 فقط
  برای گرفتن سرتیفیکیت لازم است (اگر دست برنامهٔ دیگری باشد، به آن دست
  نمی‌زند و سرتیفیکیت از راه 443 گرفته می‌شود) و پورت HTTPS (پیش‌فرض 443) فقط برای
  سرو فایل sub — و هر دو فقط در حالت Caddy. در حالت file هیچ‌کدام
  لازم نیستند. اگر پورتی اشغال باشد (مثلاً 443 دست اینباند VLESS یک
  پنل دیگر باشد)، اسکریپت همان‌جا اسمش را می‌گوید و تو پورت دیگری
  انتخاب می‌کنی یا حالت file را می‌گیری؛ به سرویسِ مزاحم دست نمی‌زند.
- **کاربر و دایرکتوری جدا:** سرویس‌ها با کاربرهای سیستمی جدا (`unbar` و
  `caddy`) اجرا می‌شوند و فایل‌هایشان در `/etc/unbar-server`،
  `/var/www/unbar-sub` و `/var/lib/unbar-caddy` است — نه در مسیرهای
  سیستمی Caddy (`/etc/caddy`)، پس با یک Caddy یا وب‌سرور دیگر تداخل
  نمی‌کند.
- **Go و Caddy موجود دست نمی‌خورند:** اگر Go قدیمی در `/usr/local/go`
  باشد، نسخهٔ تازه در `/usr/local/unbar-go` نصب می‌شود؛ اگر Caddy نسخهٔ
  1 باشد، نسخهٔ 2 جدا با نام `unbar-caddy` نصب می‌شود؛ اگر Caddy نسخهٔ
  2 موجود باشد، از همان استفاده می‌شود.

## <a name="outputs-fa"></a>خروجی‌ها

- **سابسکریپشن:** `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — یک آرایهٔ JSON با یک آبجکت
  `{"v":1,"name":...,"zone":"r.example.com","pubkey":"...","resolverMode":"DISCOVERY","resolvers":[],"country":"IR"}`
  که دقیقاً همان فرمتی است که Unbar (اندروید و iOS) می‌خواند. داخل اپ در
  قسمت Subscription وارد می‌شود. همان محتوا با پسوند txt هم سرو می‌شود:
  `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-.txt` (برای مرورگرها/کلاینت‌هایی که با فایل
  بدون پسوند راحت نیستند) ولی چاپ نمی‌شود. اگر پورت HTTPS غیر از 443 باشد، پورت در لینک
  می‌آید (`https://k7x2q.example.com:8443/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — اپ پورت را قبول می‌کند).
  در حالت file لینکی روی این سرور نیست؛ فایل را خودت هاست می‌کنی. نام
  فایل در `setup` انتخاب می‌شود (به‌طور پیش‌فرض یک نام تصادفی ۳۲نویسه‌ای) و
  بعداً با `unbar-server set file <نام>` عوض می‌شود؛ فایل‌های قدیمی خودکار
  پاک می‌شوند. نام فایل در `/etc/unbar-server/settings` ذخیره می‌شود و با
  `unbar-server show` دوباره دیده می‌شود.
- **لینک مستقیم:** `unbar://<base64url-json>` — برای ایمپورت مستقیم در اپ
  (همان JSON، به‌صورت base64url بدون padding).

**لینک سابسکریپشن اعتبار حامل است:** هر کس این لینک را داشته باشد
می‌تواند ترافیکش را از سرور تو عبور دهد — آن را هرگز منتشر نکن (نه در
کانال عمومی، نه در اسکرین‌شات). ساب‌دامین هم در لاگ شفافیت گواهی
(Certificate Transparency) گواهی Let's Encrypt دیده می‌شود، پس یک
ساب‌دامین غیربدیهی انتخاب کن. اگر لینک لو رفت، با
`sudo unbar-server rotate-key` هم کلید را بچرخان و هم نام فایل به یک نام
تصادفی تازه عوض می‌شود، پس لینک قدیمی از کار می‌افتد؛ لینک تازه را از
`unbar-server show` بگیر.

## <a name="auto-regen-fa"></a>به‌روز شدن خودکار فایل sub

تنظیمات فقط در `/etc/unbar-server/settings` زندگی می‌کنند. هر دستوری که
تنظیمی را عوض کند (`set` ،`rotate-key` ،`update` ،`setup`) در پایان
`regen` را صدا می‌زند و فایل سابسکریپشن را از نو می‌سازد؛ Caddy هم همان فایل
را سرو می‌کند (بدون کش، `Cache-Control: no-store`)، پس اپ با یک رفرش
سابسکریپشن نسخهٔ جدید را می‌گیرد. اگر تنظیمات را دستی عوض کردی:

```bash
sudo unbar-server regen
```

## <a name="update-fa"></a>به‌روزرسانی

**به‌روزرسانی خودکار اسکریپت (از نسخهٔ 1.0.7):** هر بار که `unbar-server`
یا `unbar` اجرا می‌شود (منو و همهٔ دستورها، جز `version`، `help`،
`update` و `uninstall`)، اسکریپت اول فایل `LATEST` را از شاخهٔ `latest`
می‌خواند (یک بار، حداکثر ۵ ثانیه). اگر نسخهٔ تازه‌تری منتشر شده باشد، همان
تگ را دانلود می‌کند، هش SHA-256 آن را با `SHA256SUMS` همان تگ چک می‌کند،
جای اسکریپت نصب‌شده می‌گذارد (قبلی در `unbar-server.prev` می‌ماند) و همان
دستور را با همان ورودی‌ها با نسخهٔ تازه اجرا می‌کند. اگر اینترنت نباشد یا
هش نخواند، فقط یک هشدار می‌دهد و با نسخهٔ فعلی ادامه می‌دهد. پیام‌های این
مرحله فقط روی stderr می‌روند، پس خروجی `status --json` و `links` تمیز
می‌ماند. برای خاموش کردنش: `UNBAR_NO_SELF_UPDATE=1` در محیط، یا
`--no-self-update` در دستور (مثلاً `sudo unbar-server status --no-self-update`).
این مرحله فقط خود اسکریپت را عوض می‌کند؛ برای اعمال تغییرات روی سرور
(soar-server، سرویس‌ها و ...) همچنان گزینهٔ 7 لازم است.

از نسخهٔ 2 اسکریپت، فقط با گزینهٔ **7** منو (یا `sudo unbar-server update`)
همهٔ تغییرات جدید روی سرور اعمال می‌شود:

1. آخرین نسخهٔ اسکریپت (تگی که `LATEST` نام می‌برد) از GitHub گرفته می‌شود
   و پیش از جایگزینی، هش SHA-256 آن با فایل `SHA256SUMS` منتشرشده در همان
   تگ چک می‌شود؛ اگر
   هش نخواند به‌روزرسانی انجام نمی‌شود و اسکریپت قبلی می‌ماند. اسکریپت
   قبلی در `/usr/local/bin/unbar-server.prev` نگه داشته می‌شود تا اگر
   نسخهٔ تازه خراب بود برگردانی‌اش.
2. نسخهٔ جدید همه‌چیز را با تعریف خودش هماهنگ می‌کند: soar-server نسخهٔ
   دقیق `v0.2.7`، Go نسخهٔ دقیق `go1.25.0`، Caddy نسخهٔ دقیق `v2.11.9`
   (فقط وقتی نصب نیست)، تیونینگ سیستم، سرویس‌های systemd و فایل sub.
   فقط سرویسی که واقعاً عوض شده ری‌استارت می‌شود. باینری قبلی soar-server
   در `/usr/local/bin/soar-server.prev` نگه داشته می‌شود.
3. بعد از ری‌استارت soar چک می‌شود: همان پروسه باید در لاگ `msg=serving` بنویسد،
   باینری نصب‌شده را اجرا کند و ۱۵ ثانیه بعد هنوز بالا باشد. اگر نه، باینری و
   سرویس قبلی خودکار برمی‌گردند و `update` با کد غیرصفر تمام می‌شود. برگشت دستی:
   `sudo unbar-server rollback`.

سرویس soar با کاربر جدا اجرا می‌شود و تنها مجوزش باز کردن پورت 53 است
(`CapabilityBoundingSet`)، فایل‌سیستم فقط‌خواندنی است (`ProtectSystem=strict`،
`ProtectHome`) و روی systemd 248 به بعد کلید با `LoadCredential` داده می‌شود. از نسخهٔ 1.0.15 مسیر کلید با `${CREDENTIALS_DIRECTORY}/key` نوشته می‌شود تا روی systemd 248 تا 250، از جمله Ubuntu 22.04، هم سرویس بالا بیاید؛ systemd قدیمی‌تر از 248 فایل کلید را مستقیم می‌خواند.

تنظیمات و کلید سرور دست نمی‌خورند و لینک‌ها عوض نمی‌شوند.

**سرورهایی که با نسخهٔ 1 یا با 1.0.4 تا 1.0.6 نصب شده‌اند** (آن نسخه‌ها به تگ خودشان پین بودند و خودکار به‌روز نمی‌شوند) یک بار باید خط نصب را دوباره بزنند
(تنظیمات و کلید حفظ می‌شوند)، بعد از منو گزینهٔ 7 را بزنند:

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

از آن به بعد اسکریپت خودش به‌روز می‌ماند و برای سرور همان گزینهٔ 7 کافی است.

**تیونینگ سیستم (از نسخهٔ 2):** بافرهای UDP کرنل بزرگ‌تر می‌شوند تا
وقتی کوئری‌های زیادی هم‌زمان از ریزالورها می‌رسند، کرنل بی‌صدا دورشان
نریزد (کاربر این را به‌شکل افت سرعت می‌بیند). تنظیمات در فایل جداگانهٔ
`/etc/sysctl.d/99-unbar-server.conf` نوشته می‌شوند و بعد از ری‌بوت هم
می‌مانند؛ اگر کرنل BBR داشته باشد، BBR هم برای مسیر سرور تا سایت‌ها فعال
می‌شود. سقف فایل‌های باز سرویس soar هم بالا می‌رود. روی بعضی VPSهای
کانتینری (OpenVZ/LXC) بعضی از این کلیدها مجاز نیستند؛ اسکریپت فقط هشدار
می‌دهد و ادامه می‌دهد. با `uninstall` این فایل هم حذف می‌شود.

## <a name="commands-fa"></a>دستورها

همهٔ دستورها با `unbar` و `unbar-server` هر دو کار می‌کنند:

```
sudo unbar-server                              # منوی تعاملی (بدون آرگومان؛ یا: sudo unbar-server menu)
sudo unbar-server setup                        # نصب تعاملی (بار اول)
sudo unbar-server status                       # وضعیت سرویس‌ها + در دسترس بودن sub
sudo unbar-server show                         # لینک sub، لینک unbar:// و JSON سابسکریپشن
sudo unbar-server regen                        # بازسازی فایل sub
sudo unbar-server set name "نام جدید"          # تغییر نام نمایشی
sudo unbar-server set zone r2.example.com      # تغییر زون (رکورد NS جدید هم لازم است)
sudo unbar-server set sub sub2.example.com     # تغییر ساب‌دامنه (رکورد A جدید هم لازم است)
sudo unbar-server set email admin@example.com  # تغییر ایمیل Let's Encrypt
sudo unbar-server set file subscription        # تغییر نام فایل سابسکریپشن
sudo unbar-server set https-port 8443         # تغییر پورت HTTPS سرو فایل sub (فقط حالت Caddy)
sudo unbar-server set listen auto              # گوش دادن soar فقط روی آدرس خود سرور (all = همهٔ آدرس‌ها)
sudo unbar-server set padding off              # خاموش کردن padding جواب‌های آزمایش اندازه (on = روشن، پیش‌فرض)
sudo unbar-server set stream-window 1048576    # پنجرهٔ دریافت هر استریم (بایت؛ default = 64KB)
sudo unbar-server set max-streams 256          # حداکثر استریم هر سشن (1 تا 256؛ default = 128)
sudo unbar-server set send-buffer 1048576      # بافر ارسال (دانلود) هر استریم (بایت؛ default = 256KB)
sudo unbar-server set idle-timeout 300         # بستن سشن بی‌صدا بعد از این چند ثانیه (default = 120)
sudo unbar-server set max-bytes-per-prefix 16777216  # سقف بایت در ثانیه به هر رنج /24 ریزالور (default = 8MB)
sudo unbar-server set memory-max 1800M         # سقف سخت حافظهٔ soar (auto = حدود 90٪ RAM؛ off؛ 1.0.13)
sudo unbar-server set memory-high 1500M        # بالای این مقدار حافظهٔ soar فشرده/کند می‌شود (auto = حدود 75٪ RAM؛ off)
sudo unbar-server set go-memlimit 1200MiB      # سقف نرم حافظهٔ Go (auto = حدود 60٪ RAM؛ off)
sudo unbar-server set verbose-logs on          # نگه داشتن همهٔ لاگ‌های soar (off = فیلتر لاگ‌های تکراری؛ systemd 253+)
sudo unbar-server set geo iran                 # فقط ریزالورهای ایران (off = همه؛ پیش‌فرض off)
sudo unbar-server set geo iran+public          # ایران + ریزالورهای عمومی اپ (1.0.12)
sudo unbar-server resolvers [S] [N]            # پرکارترین ریزالورها (S ثانیه گوش، پیش‌فرض 15؛ N ردیف، پیش‌فرض 10)
sudo unbar-server rotate-key                   # کلید جدید + نام فایل تازه (کانفیگ‌های قبلی باطل می‌شوند!)
sudo unbar-server update                       # به‌روزرسانی کامل: اسکریپت، soar-server، تیونینگ و سرویس‌ها
sudo unbar-server logs [N]                     # N خط آخر لاگ هر دو سرویس (پیش‌فرض 20)
sudo unbar-server logs [soar|caddy] [N]        # لاگ یک سرویس (پیش‌فرض 100 خط)
sudo unbar-server restart
sudo unbar-server rollback                     # برگرداندن soar-server قبلی (با چک سلامت)
sudo unbar-server uninstall                    # حذف کامل (پشتیبان در /root ذخیره می‌شود)
sudo unbar-server help                         # راهنما
```

### <a name="subcommands-fa"></a>دستورهای غیرتعاملی (برای اتوماسیون و بات)

این دستورها هیچ سؤالی نمی‌پرسند و اگر کاری انجام نشود با کد خروج غیرصفر
تمام می‌شوند. منوی تعاملی و رفتار بدون آرگومان دست نخورده است.
[بات تلگرام Unbar-Server](https://t.me/UnbarServerBot) هم برای «مدیریت سرور» از همین‌ها استفاده می‌کند.

```
sudo unbar-server status --json        # یک JSON: فعال بودن سرویس‌ها، نسخهٔ اسکریپت و soar-server، زون، ساب‌دامنه، پورت HTTPS، حالت سرو، نام فایل sub، نام، padding
sudo unbar-server links                # فقط لینک sub و لینک unbar:// (همان قالب show)
sudo unbar-server regen-sub            # همان regen
sudo unbar-server set https-port 8443  # بررسی آزاد بودن پورت (53 و 80 ممنوع)، باز کردن فایروال، بازسازی sub
sudo unbar-server set name "نام جدید"  # یک خط، حداکثر 64 نویسه
sudo unbar-server set zone t2.example.com  # ساب‌دامنهٔ sub نباید با زون یکی یا زیر آن باشد؛ ns.<والد> هم به‌روز می‌شود و رکوردهای NS/A لازم چاپ می‌شوند
sudo unbar-server set sub sub2.example.com # نباید با زون یکی یا زیر آن باشد؛ Caddy گواهی دامنهٔ تازه را خودکار می‌گیرد
sudo unbar-server set file feed        # در حالت فایل به Caddy دست نمی‌زند؛ فایل‌های قدیمی پاک می‌شوند
sudo unbar-server update               # همان گزینهٔ 7 منو؛ اگر بعدش سرویسی فعال نباشد کد خروج غیرصفر
sudo unbar-server restart
sudo unbar-server logs 20              # 20 خط آخر لاگ unbar-soar و unbar-caddy
sudo unbar-server uninstall --yes      # حذف کامل بدون پرسیدن تأیید
unbar-server version                   # «unbar-server <نسخه> (api <n>)»
```

## <a name="notes-fa"></a>نکته‌ها

- نیازمند لینوکس با **systemd** است (تقریباً همهٔ VPSها) و **bash 4+**.
  روی لینوکس‌های قدیمی و جدید با systemd کار می‌کند (Debian 7+،
  Ubuntu 14.04+، RHEL/CentOS 7+، Fedora، Arch، openSUSE). روی systemd
  قدیمی‌تر از 229 سرویس‌ها با کاربر root اجرا می‌شوند (چون
  AmbientCapabilities ندارد). اگر `ss` نباشد از `netstat` استفاده
  می‌کند و اگر `curl` قدیمی باشد (`--resolve` ندارد) تست محلی سرو فایل
  رد می‌شود.
- بقیهٔ ابزارها (Go و Caddy) به‌صورت باینری رسمی دانلود می‌شوند، پس وابسته به نسخهٔ
  توزیع نیست.
- معماری‌های پشتیبانی‌شده: amd64 ،arm64 ،armv7.
- سرور Soar به‌صورت پیش‌فرض فقط به آدرس‌های عمومی و پورت‌های 80 و 443
  وصل می‌شود (همان پیش‌فرض خود Soar).
- `rotate-key` همهٔ کانفیگ‌های قبلی را باطل می‌کند و نام فایل سابسکریپشن را هم به یک نام تصادفی تازه عوض می‌کند؛ فقط وقتی لازم است بزن.
- فایل سابسکریپشن فقط یک سرور دارد؛ اگر روزی خواستی چند سرور در یک فایل باشد،
  همان JSON را می‌شود به آرایه‌ای با چند آبجکت تبدیل کرد.

</div>

# unbar-server — Set up a Soar server for Unbar

A single interactive bash script that sets up a complete Soar server:
a DNS tunnel on port 53 + automatic certificates + a subscription file over HTTPS.

Only Soar. No router, no other tunnel, no user management.

Repo: https://github.com/viahamed/unbar-server

## Contents

- [Before installing — DNS records](#dns)
- [Installation](#install)
- [Step-by-step tutorial](#tutorial)
- [The two sub-file serving modes](#modes)
- [No interference with other services](#no-interference)
- [Outputs](#outputs)
- [Automatic sub-file regeneration](#auto-regen)
- [Updating](#update)
- [Commands](#commands)
- [Notes](#notes)
- [Maintainers: releasing a new version](#maintainers)
- [License](#license)

## <a name="dns"></a>Before installing — DNS records

Assume the tunnel zone is `r.example.com` and the sub-file subdomain is
`k7x2q.example.com` (the script asks you for both; these are just examples):

```
NS  r.example.com    -> ns.example.com
A   ns.example.com   -> <server IP>
A   k7x2q.example.com  -> <server IP>
```

The A record for the subdomain is only needed when this same server serves
the sub file (Caddy mode); in file mode only the first two records are needed.
The NS record usually takes a few minutes to a few hours to become visible —
setup only warns and does not stop.

## <a name="install"></a>Installation

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

The one-liner above downloads the script and opens the interactive menu; after install, typing `unbar` opens the menu too. This link never changes and always installs the latest release: the installer reads the latest release tag from the `LATEST` file (on the `latest` branch), downloads the script from that tag and checks its SHA-256 against the `SHA256SUMS` file published at that same tag before installing; on a mismatch it aborts and leaves any previous version untouched. The installed script then updates itself to the latest release every time it runs (details under [Updating](#update)). Or with git clone:

```bash
git clone https://github.com/viahamed/unbar-server.git
cd unbar-server
sudo bash unbar-server setup
```

`setup` installs the script itself at `/usr/local/bin/unbar-server` and
creates the `unbar` shortcut, so afterwards the `unbar-server` and `unbar`
commands are available everywhere — every command in this guide works with
either one. If you cloned with git, check the hash before running setup:
`sha256sum -c SHA256SUMS`. The first setup screen shows the "Unbar by Break The Barriers"
banner, then asks in order: the tunnel zone, **whether the sub file should
be served by this server or only saved**, (in Caddy mode:) the sub-file
subdomain and the **HTTPS port** (default 443, 8443 suggested if occupied),
the subscription file name (a random 32-character name by default — served at
`https://<subdomain>[:port]/<name>`), the server display name and the Let's
Encrypt email (optional, Caddy mode only).

What the script does itself:

1. Installs itself at `/usr/local/bin/unbar-server` and creates the `unbar`
   shortcut
2. Checks root and systemd and that port 53 is free; if only the
   systemd-resolved stub (on 127.0.0.53) holds it, soar-server listens only on
   this server's own address (the default route's address; the private IP on
   NAT clouds) and the stub is left alone. If no such address is found, it
   disables the stub with your confirmation (it writes
   `/etc/systemd/resolved.conf.d/unbar-dns.conf` with public DNS 8.8.8.8 and 1.1.1.1, backs up
   `/etc/resolv.conf` once and points it to `/run/systemd/resolve/resolv.conf` so the server itself
   keeps resolving; `uninstall` restores all of it). Any other DNS
   holding port 53 is left untouched — setup stops there and tells you its name
3. Installs the required tools (curl, tar) and Go, exactly `go1.25.0`, from go.dev or a mirror, SHA-256 checked (if version
   1.25+ is not present)
4. Fetches Soar, exactly `v0.2.7`, from the official getlantern/soar GitHub and builds
   `soar-server` from source (the official release has no ready-made binary)
5. Creates the server Ed25519 key (private, 600, at `/etc/unbar-server/key`) —
   only if there is none; running setup again keeps the previous key
6. A systemd service for `soar-server` on `:53` (separate user, only `CAP_NET_BIND_SERVICE`)
7. In Caddy mode: installs Caddy, exactly `v2.11.9`, from the official caddyserver/caddy GitHub
   and automatic HTTPS (Let's Encrypt) that serves only the subscription
   file
8. Opens the required ports (only 53 in file mode; in Caddy mode 53, the HTTPS
   port, and for the certificate 80 and 443 — each unless another program holds it) in ufw/firewalld if active; otherwise it warns you to open
   them yourself
9. Creates the sub file, prints the links and checks DNS (warns only)

## <a name="tutorial"></a>Step-by-step tutorial

This tutorial takes you from zero to a connected app, step by step. All
examples use `example.com`; replace them with your own domain.

### 1) Prerequisites

- A VPS with Linux and **systemd** (almost all VPSs) and **root** access
  (or sudo); architecture amd64, arm64 or armv7; and **bash 4+**.
- A domain whose DNS you control.
- These ports open in the cloud security group (AWS etc.): `53/udp` and
  `53/tcp`, and in Caddy mode `80/tcp` and the HTTPS port (default 443).
  For the certificate `80/tcp` or `443/tcp` is enough; if 80 is closed,
  443 must be open (see [Port 80 closed or occupied](#port80)).
  The script opens them in ufw or firewalld if active; otherwise it warns
  and you open them yourself.
- Since 1.0.10 the Soar server runs with `-allow-ports any`.
- Since 1.0.11 the server pads answer-size trial answers: when the Unbar app
  (1.0.6 or later) tries a larger DNS answer size, the server fills the answer
  up to that size, so the app learns even while idle whether the network
  carries large answers. This small change is applied to the official Soar
  source (now v0.2.7) and checked with SHA-256. Turn it off with
  `sudo unbar-server set padding off`.
- Since 1.0.11 Soar's tuning is set from the script: `stream-window`,
  `max-streams`, `send-buffer`, `idle-timeout` and `max-bytes-per-prefix`
  (empty or `default` = Soar's own default).
- Since 1.0.13 the server answers DNS over TCP too (a resolver that got a
  truncated answer, or asks over TCP only, keeps its path), and when it listens
  on one IPv4 address on a server with public IPv6 it listens on IPv6 as well.
  All of these feed one Soar server. The fq qdisc is applied at install time.
- Also in 1.0.13:
  - New installs get `stream-window` and `send-buffer` 524288 (512 KiB),
    `max-streams` 256, `idle-timeout` 180 s and `max-bytes-per-prefix`
    16777216. Existing servers keep their own values.
  - soar's memory is capped by RAM: `GOMEMLIMIT` ~60%, `MemoryHigh` ~75%,
    `MemoryMax` ~90% (override with `set go-memlimit|memory-high|memory-max`,
    `auto` or `off`).
  - A server with no swap gets a swap file (`/swapfile`, 2 GiB or less on a
    small disk, swappiness 10); `uninstall` removes it only if the script made it.
  - On systemd 253+ routine soar log lines (session counters, stream end/reset,
    session closing) are filtered; `serving`, session end, dial failures and
    warnings/errors stay (`set verbose-logs on` keeps everything). The system
    journal keeps 2 days of logs.
  - Drop-ins you put in `/etc/systemd/system/unbar-soar.service.d/` are never
    touched and still override the unit.
- Iran-only access (`set geo iran`, off by default): port 53 stays open only
  to resolvers in Iran, with the address list refreshed daily. While it is on,
  public resolvers outside Iran (such as 8.8.8.8 and 1.1.1.1) do not work.
- Since 1.0.12 a third mode, `set geo iran+public`: resolvers in Iran plus the
  public resolvers in the Unbar app (Google, Cloudflare, Quad9, AdGuard, DNS.SB,
  Control D, OpenDNS). These query from their own egress addresses, so each
  provider's published egress ranges are allowed (refreshed daily). Anyone in
  the world can use those resolvers, so this mode filters far less.
- Since 1.0.14 the geo filter on port 53 is default-deny for IPv4 and IPv6:
  only Iran and the public resolvers get answers, everything else is dropped
  (even when the Iran IPv6 list fails to download). The Iran set is ipdeny plus
  RIPE's country list plus Iranian networks registered abroad (e.g. Respina).
  The public set now covers 16 providers (adding NextDNS, CleanBrowsing, Comodo,
  Yandex, UltraDNS, SafeDNS, UncensoredDNS, Mullvad, Quad101, Level3, HE and
  DNS.WATCH); Chinese resolvers are left out on purpose.
- Since 1.0.16 the server is built from Soar `v0.2.7`, with the same Unbar
  padding (`v0.2.7+unbar-pad5`). With a full session table a hello no longer
  scans the whole table, and queued copies of one hello get the cached reply,
  so a hello flood costs far less CPU. Wire protocol and apps are unchanged.
  `unbar-server update` rebuilds soar-server once (needs Go) and keeps the
  previous binary for `rollback`. Soar 0.2.7 also has `-max-sessions`
  (1 to 32768, default 8192), but the script deliberately does not put it in
  the service: older Soar refuses to start with it, and `rollback` must stay
  safe. The default of 8192 applies.

### 2) Create the DNS records

Before setup, create these records in your domain's DNS (zone
`r.example.com` and subdomain `k7x2q.example.com` are just examples):

```
NS  r.example.com    -> ns.example.com
A   ns.example.com   -> <server IP>
A   k7x2q.example.com  -> <server IP>
```

The A record for the subdomain is only needed in Caddy mode. The `ns`
host is derived from the zone (`r.example.com` → `ns.example.com`).

### 3) Install with one line

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

The installer puts the script at `/usr/local/bin/unbar-server`, creates
the `unbar` shortcut and opens the interactive menu.

### 4) Open the menu

```bash
sudo unbar
```

(`sudo unbar-server` or `sudo unbar-server menu` opens the same menu.)

```
  1) Setup wizard
  2) Service status
  3) Show links
  4) Regenerate sub file
  5) Settings
  6) New key
  7) Update (script + server)
  8) Logs
  9) Restart services
  10) Uninstall
  0) Quit
```

After each command, press Enter to return to the menu; `0` or Ctrl-C
quits. If setup has not run yet, the Settings option warns you to pick
option 1 first.

### 5) Run the Setup wizard

Press `1`. Setup asks, in order (values in `[...]` are defaults; Enter
takes the default):

1. **Tunnel zone** — the tunnel zone, no default: `r.example.com`
   (A shorter zone such as `t.ab.io` leaves more room for data in each
   query and is slightly faster.)
2. **Serve the sub file on this server with Caddy? [y]** — `y` (Enter)
   serves the sub file from this server with Caddy; `n` only saves it
   (file mode).
3. **Subdomain for the sub file and certificate** (Caddy only) — no
   default: `k7x2q.example.com` (it must not equal the zone or be under it).
4. **HTTPS port for serving the sub file [443]** (Caddy only) — Enter
   for 443; if 443 is occupied, 8443 is suggested.
5. **Subscription file name [random 32-character name]** — the subscription
   file name: Enter takes the random default (keep the name secret — the
   subscription link is the credential for using the server).
6. **Server display name in the app [Break The Barriers]** — the name
   shown in the app.
7. **Email for Let's Encrypt (optional)** (Caddy only) — for expiry
   notices; Enter to skip.
8. Setup shows the required records; **I have created the records,
   continue? [y]** — press `y` if you created them.

After that setup does everything itself and prints the service status and
the links at the end. Running setup again shows the previous values as
defaults and keeps the previous key.

Two things to know at this step:

- The certificate is obtained over port 80 first; if 80 is closed or held
  by another program, over port 443. The sub file's port has nothing to do
  with this — pick any free port. Only if 80 and 443 are both held by
  other programs does setup fall back to file mode (details: [Port 80
  closed or occupied](#port80)).
- If port 53 is held by another DNS service, setup stops right there and
  tells you its name; you stop that service yourself or use another server.

### 6) Enter the link in the Unbar app

Setup prints two links and the subscription JSON at the end:

- **Subscription link:** e.g. `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — enter it in
  the app, under Subscription.
- **Direct import link (`unbar://...`)** — for direct import into the app. Importing the link in the app shows a confirmation with the server's name, zone, and key fingerprint, and the imported server is never activated automatically.
- **Subscription JSON** — the JSON served at the link (what the app reads).

The same content is also served with a `.txt` suffix
(`https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-.txt`) but is not printed — the
extensionless link is enough. If the certificate has not been issued yet
(DNS just created), wait a few minutes and check status again. In file
mode there is no link on this server; you put the file on an HTTPS host
yourself and enter that link in the app.

### 7) Day-to-day use

All of these work from the menu and as direct commands:

| Task | Menu | Direct command |
| --- | --- | --- |
| Service status and sub availability | 2 | `sudo unbar-server status` |
| Show the links again | 3 | `sudo unbar-server show` |
| Rebuild the sub file | 4 | `sudo unbar-server regen` |
| Change a setting | 5 | `sudo unbar-server set <key> <value>` |
| New key | 6 | `sudo unbar-server rotate-key` |
| Full update (script + server) | 7 | `sudo unbar-server update` |
| Logs | 8 | `sudo unbar-server logs [soar\|caddy]` |
| Restart services | 9 | `sudo unbar-server restart` |
| Complete removal | 10 | `sudo unbar-server uninstall` |

A few notes:

- `set` takes these keys: `name` (display name), `zone` (zone), `sub`
  (subdomain), `email` (Let's Encrypt email), `file` (subscription file
  name), `https-port` (HTTPS port, Caddy mode only), `listen` (address
  soar listens on for 53: `all`, `auto` for this server's own address, or an IPv4). Example:
  `sudo unbar-server set name "My Server"`.
- Every change rebuilds the sub file at the end; the app picks up the new
  version with a subscription refresh.
- Changing `zone` needs a new NS record and changing `sub` needs a new A
  record; the script warns you itself.
- `rotate-key` invalidates all previous configs and renames the subscription
  file to a fresh random name (so the old link stops working), and asks for
  confirmation first; use it only when needed.
- `logs` defaults to `soar` and shows the last 100 lines.

### 8) Troubleshooting

- **"If the certificate has not been issued yet (DNS just created)..."**
  — wait a few minutes and run `status` again.
- **"NS record ... is not visible yet" / "A record ... is not visible
  yet"** — DNS propagation takes time; wait and run `status` again.
  The tunnel does not work until the NS record is visible.
- **"No active firewall found; open these ports yourself"** — open the
  ports in the cloud console (security group); the in-server firewall is
  not enough.
- **"File ... is not served even on this server"** — see the Caddy log:
  `sudo unbar-server logs caddy`.
- **"File ... did not open from the internet"** — if it is served fine on
  the server itself, public DNS has not propagated yet; check from a phone
  or browser.
- **Port 53 is occupied** — if it is the systemd-resolved stub, setup puts
  soar on this server's own address (or, if none is found, disables the
  stub with your confirmation); if it is another DNS service, setup stops
  and tells you its name.
- **"Link not built yet; run 'unbar-server regen'"** — rebuild the file
  with `sudo unbar-server regen`.
- **<a name="port80"></a>Port 80 closed or occupied** — the certificate is
  obtained either over port 80 or over port 443; one is enough. The script
  checks port 80 first:
  - 80 is free: the certificate comes over 80. If 80 is closed in the
    provider's firewall (not visible from the server), Caddy falls back to
    443 by itself; 443 only has to be free on the server and open to the
    internet.
  - 80 is held by another program (e.g. nginx): it is left alone and the
    certificate comes over 443.
  - The sub file's port is independent: if it is not 443 (e.g. 8443), Caddy
    uses 443 only for the few seconds of the check (and renewals).
  - If 80 and 443 are both held by other programs, no automatic
    certificate is possible: setup falls back to file mode and `status`
    says so; free one of the two ports.
- **<a name="go-download"></a>Go download failed (e.g.
  `curl: (22) ... error: 404` or 403)** — Google refuses Go downloads from
  some regions (servers in Iran among them). Since 1.0.6 the script tries
  go.dev, dl.google.com, golang.google.cn and the aliyun, ustc and nju
  mirrors in turn, and installs only a tarball whose SHA-256 matches the
  pinned official hash. If all fail, download the named file on another
  machine, copy it to `/tmp/` on the server and run the command again. Go
  modules for the soar-server build come from proxy.golang.org, then
  goproxy.cn and goproxy.io; checksums are still verified against
  sum.golang.org (or its official mirror sum.golang.google.cn).

### 9) Complete removal

Menu `10`, or:

```bash
sudo unbar-server uninstall
```

With your confirmation everything is removed (services, settings, server
key, sub file and the `unbar` shortcut); settings and key are first backed
up to `/root/unbar-server-backup-<time>.tar.gz`. The Caddy and Go binaries
are untouched; remove them by hand if you do not want them.

## <a name="modes"></a>The two sub-file serving modes

The subscription link is just a simple HTTPS call — a static JSON file the
app fetches with one GET. So serving it on this same server is optional:

- **Caddy (default):** this server serves the file over HTTPS with Caddy.
  You choose the HTTPS port yourself (default 443; if 443 is occupied —
  e.g. by another panel's VLESS inbound — 8443 is suggested and the link
  becomes `https://k7x2q.example.com:8443/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-`). The certificate is obtained
  over port 80, or over port 443 when 80 is occupied or closed (whatever
  port the sub file is on). Only if 80 and 443 are both occupied does setup
  automatically fall back to file mode ([Port 80 closed or occupied](#port80)).
- **file:** no web server is installed and no port other than 53 is needed.
  The file is saved at `/var/www/unbar-sub/<name>`; you put it on any other
  HTTPS host yourself (e.g. where your site is) and enter that link in the
  app. The mode can only be changed by running `setup` again.

## <a name="no-interference"></a>No interference with other services

The script is designed to sit alongside the server's other services without
touching them — **it stops or disables no service:**

- **The tunnel only needs port 53** (`53/udp` and `53/tcp`). Port 80 is
  only needed to obtain the certificate (if another program holds it, it is
  left alone and the certificate is obtained over 443 instead), and the HTTPS port (default 443)
  only to serve the sub file — and both only in Caddy mode. In file mode
  neither is needed. If a port is occupied (e.g. 443 is held by another
  panel's VLESS inbound), the script tells you its name right there and you
  choose another port or take file mode; it does not touch the offending
  service.
- **Separate user and directories:** the services run as separate system
  users (`unbar` and `caddy`) and their files are in `/etc/unbar-server`,
  `/var/www/unbar-sub` and `/var/lib/unbar-caddy` — not in Caddy's system
  paths (`/etc/caddy`), so they do not conflict with another Caddy or web
  server.
- **Existing Go and Caddy are left untouched:** if an old Go is in
  `/usr/local/go`, the fresh one is installed in `/usr/local/unbar-go`;
  if Caddy version 1 exists, version 2 is installed separately as
  `unbar-caddy`; if Caddy version 2 already exists, that one is used.

## <a name="outputs"></a>Outputs

- **Subscription:** `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — a JSON array with one object
  `{"v":1,"name":...,"zone":"r.example.com","pubkey":"...","resolverMode":"DISCOVERY","resolvers":[],"country":"IR"}`
  in exactly the format Unbar (Android and iOS) reads. It is entered in the
  app under Subscription. The same content is also served with a txt suffix:
  `https://k7x2q.example.com/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-.txt` (for browsers/clients that are
  uncomfortable with extensionless files) but is not printed. If the HTTPS port is not 443, the
  port appears in the link (`https://k7x2q.example.com:8443/aBR75el5kYwTxjJgzoHhXyOSEjy-KGf-` — the app
  accepts the port). In file mode there is no link on this server; you host
  the file yourself. The file name is chosen in `setup` (a random
  32-character name by default) and later changed with
  `unbar-server set file <name>`; old files are deleted automatically. The
  name is stored in `/etc/unbar-server/settings` and shown again with
  `unbar-server show`.
- **Direct link:** `unbar://<base64url-json>` — for direct import in the app
  (the same JSON, base64url without padding).

**The subscription link is a bearer credential:** anyone who has it can
route their traffic through your server — never publish it (not in a public
channel, not in a screenshot). The subdomain also appears in the
Certificate Transparency logs for the Let's Encrypt certificate, so pick a
non-obvious subdomain. If the link leaks, run `sudo unbar-server rotate-key`:
it rotates the key and renames the file to a fresh random name, so the old
link stops working; get the new link from `unbar-server show`.

## <a name="auto-regen"></a>Automatic sub-file regeneration

Settings live only in `/etc/unbar-server/settings`. Every command that
changes a setting (`set`, `rotate-key`, `update`, `setup`) calls `regen` at
the end and rebuilds the subscription file; Caddy serves that same file (no cache,
`Cache-Control: no-store`), so the app picks up the new version with a
subscription refresh. If you changed the settings by hand:

```bash
sudo unbar-server regen
```

## <a name="update"></a>Updating

**Automatic script update (from 1.0.7):** every time `unbar-server` or
`unbar` runs (the menu and every command except `version`, `help`, `update`
and `uninstall`), the script first reads the `LATEST` file on the `latest`
branch (one try, at most 5 seconds). If a newer release is published, it
downloads that tag, checks its SHA-256 against that tag's `SHA256SUMS`,
replaces the installed script (the old one is kept as `unbar-server.prev`)
and runs the same command with the same arguments on the new version. When
offline or on a hash mismatch it prints one warning and carries on with the
current version. These messages go to stderr only, so the output of
`status --json` and `links` stays clean. To turn it off: set
`UNBAR_NO_SELF_UPDATE=1` in the environment, or add `--no-self-update` to
the command (e.g. `sudo unbar-server status --no-self-update`). This step
only replaces the script itself; to apply changes to the server (soar-server,
services, ...) option 7 is still what you run.

From script version 2, option **7** in the menu (or `sudo unbar-server update`)
applies every new change to the server:

1. The latest release of this script (the tag `LATEST` names) is fetched
   from GitHub and its SHA-256 is checked against the `SHA256SUMS` file
   published at that same tag before it replaces the old one; on a mismatch the update does not happen
   and the old script stays. The previous script is kept at
   `/usr/local/bin/unbar-server.prev` so a bad new version can be rolled back.
2. The new version brings everything in line with what it defines: soar-server
   at exactly `v0.2.7`, Go at exactly `go1.25.0`, Caddy at exactly `v2.11.9`
   (only installed when missing), system tuning, the systemd services and
   the sub file. Only a service that actually changed is restarted. The
   previous soar-server binary is kept at `/usr/local/bin/soar-server.prev`.
3. After a restart soar is checked: the same process must log `msg=serving`,
   run the installed binary and still be up 15 s later. If not, the previous
   binary and unit are put back by themselves and `update` exits non-zero.
   Manual rollback: `sudo unbar-server rollback`.

The soar service runs as its own user whose only capability is binding port 53
(`CapabilityBoundingSet`), with a read-only file system (`ProtectSystem=strict`,
`ProtectHome`); on systemd 248+ the key is passed with `LoadCredential`. Since 1.0.15 the key path is written as `${CREDENTIALS_DIRECTORY}/key`, so the service also starts on systemd 248-250, including Ubuntu 22.04; older systemd reads the key file directly.

Settings and the server key are not touched, and the links stay the same.

**Servers installed with version 1, or with 1.0.4–1.0.6** (those were pinned to their own tag and do not update themselves), need to run the install line once more
(settings and key are kept), then option 7 from the menu:

```bash
curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/install.sh | sudo bash
```

After that the script keeps itself up to date, and option 7 is all the server needs.

**System tuning (from version 2):** the kernel's UDP buffers are enlarged so
that bursts of queries arriving from many resolvers at once are not silently
dropped by the kernel (users would see that as lower speed). The settings go
in their own file, `/etc/sysctl.d/99-unbar-server.conf`, and survive reboots;
if the kernel has BBR, BBR is also enabled for the server-to-website leg. The
soar service's open-file limit is raised too. Some container VPSes
(OpenVZ/LXC) do not allow some of these keys; the script only warns and
carries on. `uninstall` removes this file as well.

## <a name="commands"></a>Commands

All commands work with both `unbar` and `unbar-server`:

```
sudo unbar-server                              # interactive menu (no arguments; or: sudo unbar-server menu)
sudo unbar-server setup                        # interactive install (first time)
sudo unbar-server status                       # service status + sub availability
sudo unbar-server show                         # sub link, unbar:// link, and subscription JSON
sudo unbar-server regen                        # rebuild the sub file
sudo unbar-server set name "new name"          # change the display name
sudo unbar-server set zone r2.example.com      # change the zone (a new NS record is needed too)
sudo unbar-server set sub sub2.example.com     # change the subdomain (a new A record is needed too)
sudo unbar-server set email admin@example.com  # change the Let's Encrypt email
sudo unbar-server set file subscription        # change the subscription file name
sudo unbar-server set https-port 8443         # change the HTTPS port serving the sub file (Caddy mode only)
sudo unbar-server set listen auto              # soar listens only on this server's own address (all = every address)
sudo unbar-server set padding off              # turn off padding of answer-size trial answers (on = default)
sudo unbar-server set stream-window 1048576    # per-stream receive window (bytes; default = 64KB)
sudo unbar-server set max-streams 256          # streams per session (1-256; default = 128)
sudo unbar-server set send-buffer 1048576      # per-stream send (download) buffer (bytes; default = 256KB)
sudo unbar-server set idle-timeout 300         # end silent sessions after this many seconds (default = 120)
sudo unbar-server set max-bytes-per-prefix 16777216  # answer bytes/s to one resolver /24 (default = 8MB)
sudo unbar-server set memory-max 1800M         # soar's hard memory cap (auto = ~90% of RAM; off; 1.0.13)
sudo unbar-server set memory-high 1500M        # soar is reclaimed/throttled above this (auto = ~75% of RAM; off)
sudo unbar-server set go-memlimit 1200MiB      # Go soft memory limit (auto = ~60% of RAM; off)
sudo unbar-server set verbose-logs on          # keep every soar log line (off = filter routine lines; systemd 253+)
sudo unbar-server set geo iran                 # only resolvers in Iran (off = everyone; default off)
sudo unbar-server set geo iran+public          # Iran + the app's public resolvers (1.0.12)
sudo unbar-server resolvers [S] [N]            # busiest resolvers (listen S s, default 15; top N, default 10)
sudo unbar-server rotate-key                   # new key + fresh file name (previous configs are invalidated!)
sudo unbar-server update                       # full update: script, soar-server, tuning and services
sudo unbar-server logs [N]                     # last N log lines of both services (default 20)
sudo unbar-server logs [soar|caddy] [N]        # one service's logs (default 100 lines)
sudo unbar-server restart
sudo unbar-server rollback                     # put back the previous soar-server (health-checked)
sudo unbar-server uninstall                    # complete removal (backup saved in /root)
sudo unbar-server help                         # help
```

### <a name="subcommands"></a>Non-interactive subcommands (for automation and the bot)

These never prompt and exit non-zero when they fail. The interactive menu
and the no-argument behaviour are unchanged. The
[Unbar-Server Telegram bot](https://t.me/UnbarServerBot) uses them for "Manage server".

```
sudo unbar-server status --json        # one JSON object: services active?, script and soar-server versions, zone, subdomain, HTTPS port, serve mode, sub file name, name, padding
sudo unbar-server links                # only the sub link and the unbar:// link (same layout as show)
sudo unbar-server regen-sub            # same as regen
sudo unbar-server set https-port 8443  # checks the port is free (53 and 80 refused), opens the firewall, rebuilds the sub
sudo unbar-server set name "new name"  # one line, at most 64 characters
sudo unbar-server set zone t2.example.com  # the sub subdomain must not equal or be under it; also updates ns.<parent> and prints the NS/A records needed
sudo unbar-server set sub sub2.example.com # must not equal or be under the zone; Caddy fetches the new domain's certificate itself
sudo unbar-server set file feed        # leaves Caddy alone in file mode; old files are removed
sudo unbar-server update               # same as menu 7; non-zero exit if a service is down afterwards
sudo unbar-server restart
sudo unbar-server logs 20              # last 20 lines of unbar-soar and unbar-caddy
sudo unbar-server uninstall --yes      # complete removal without the confirmation prompt
unbar-server version                   # "unbar-server <version> (api <n>)"
```

## <a name="notes"></a>Notes

- Requires Linux with **systemd** (almost all VPSs) and **bash 4+**.
  Works on old and new Linuxes with systemd (Debian 7+, Ubuntu 14.04+,
  RHEL/CentOS 7+, Fedora, Arch, openSUSE). On systemd older than 229 the
  services run as the root user (because it has no AmbientCapabilities).
  If `ss` is missing it uses `netstat`, and if `curl` is old (no `--resolve`)
  the local file-serving test is skipped.
- The other tools (Go and Caddy) are downloaded as official binaries, so they
  don't depend on the distro version.
- Supported architectures: amd64, arm64, armv7.
- The Soar server by default only connects to public addresses and ports 80
  and 443 (Soar's own default).
- `rotate-key` invalidates all previous configs and renames the subscription file to a fresh random name; use it only when needed.
- The subscription file holds only one server; if one day you want several servers
  in one file, the same JSON can be turned into an array with several objects.

## <a name="maintainers"></a>Maintainers: releasing a new version

This repo keeps **only the latest version**: one commit on `main`, the
`latest` branch and the `latest` tag on that same commit, and one GitHub
release named `latest`. Every update rewrites that single commit instead of
adding history. The one exception is the current version tag (for example
`v1.0.16`, named by the `LATEST` file): installed scripts read `LATEST`,
download `unbar-server` and `SHA256SUMS` from that tag and verify the
SHA-256 before updating, so exactly one version tag must exist at a time.
On the next update it is replaced by the new version tag and the old tag
and release are deleted. There is no old version to roll back to in this
repo; a fix is published as the next version (installed scripts never
downgrade), and each server keeps its previous script at
`/usr/local/bin/unbar-server.prev`.

The install link (`…/latest/install.sh`) never changes. Because every
installed script follows `LATEST`, whatever the `latest` branch points at
reaches every server on its next run: only move it to a tested,
release-quality commit.

For release `vX.Y.Z`:

1. In `unbar-server`: bump `VERSION` and set `SELF_PIN="vX.Y.Z"`. Anything
   the server needs goes into `reconcile()` idempotently.
2. In `install.sh`: set `PINNED_REF="vX.Y.Z"`.
3. Write the tag into `LATEST`: `echo vX.Y.Z > LATEST`.
4. Regenerate the checksums (keep the comment header at the top):
   `sha256sum unbar-server install.sh` → replace the two hash lines in `SHA256SUMS`.
5. Check: `bash -n unbar-server install.sh`, `shellcheck unbar-server install.sh`.
6. Amend the single commit (no new commit) and force-update `main` and
   `latest` to it; move the `latest` tag and create the `vX.Y.Z` tag on it.
7. Delete the previous version tag and release; publish the one release
   named `latest` (tag `latest`) with bilingual notes for `vX.Y.Z`.
8. Verify: `curl -fsSL https://raw.githubusercontent.com/viahamed/unbar-server/latest/LATEST`
   prints `vX.Y.Z` (the raw CDN can lag up to ~5 minutes after a push).

## <a name="license"></a>لایسنس / License

unbar-server نرم‌افزار آزاد است و تحت لایسنس GNU General Public License نسخه ۳
(GPL-3.0) منتشر می‌شود، مثل مخزن اصلی آنبار؛ می‌توانید طبق شرایط این لایسنس از آن
استفاده کنید، آن را تغییر دهید و منتشر کنید. نام‌ها و لوگوی «آنبار» و «Break The Barriers»
علامت تجاری‌اند. متن کامل در فایل [LICENSE](LICENSE). Soar لایسنس خودش (Apache-2.0) را دارد.

unbar-server is free software, licensed under the GNU General Public License v3.0
(GPL-3.0), same as the main Unbar repository. You may use, study, share, and modify it
under the terms of that license. "Unbar" and "Break The Barriers" names and logos are
trademarks of Break The Barriers. Full text in [LICENSE](LICENSE). Soar keeps its own
license (Apache-2.0).

## Contributing and security / مشارکت و امنیت

Contributing: [CONTRIBUTING.md](CONTRIBUTING.md) · Security reports: [SECURITY.md](SECURITY.md) ·
Related repositories: [Android app](https://github.com/viahamed/unbar), [iOS app](https://github.com/viahamed/unbar-ios),
[Windows app](https://github.com/viahamed/unbar-windows), [Linux dashboard](https://github.com/viahamed/Unbar-dashboard).

Maintainer / نگه‌دارنده: **viahamed** ([github.com/viahamed](https://github.com/viahamed)).
