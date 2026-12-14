# BidiFix RTL

Free and open-source Persian RTL support for the ChatGPT desktop app on macOS.

<img src="Assets/bidifix-rtl-app-icon-1024.png" alt="BidiFix RTL app icon" width="160">

![BidiFix RTL — an astronaut holding a bidirectional text panel](Assets/bidifix-rtl-social.png)

**فارسی:** توضیحات کامل فارسی در ادامه آمده است.

## What it fixes

- Applies RTL alignment to Persian user input and assistant responses.
- Keeps Persian paragraphs RTL even when they begin with an English word.
- Handles approval and permission cards.
- Keeps code, keyboard input, and technical blocks LTR.
- Applies the bundled Vazirmatn font by default, with a menu option to restore ChatGPT's default font.
- Avoids renderer freezes when links are pasted into mixed Persian/English input.
- Preserves ChatGPT Voice microphone access when ChatGPT is launched through BidiFix.
- Limits all visual changes to the ChatGPT desktop app.
- Can start quietly at macOS login and activate automatically when the user opens ChatGPT.

## Privacy and security

- No analytics, telemetry, accounts, database, or update service.
- No chat text, cookies, passwords, or tokens are collected or stored.
- No TCP, HTTP, or WebSocket listener is opened.
- Communication with the local ChatGPT process uses inherited OS pipes.
- The installed ChatGPT application bundle is never modified.
- Injection is restricted to the trusted internal `app://-` surface; browser tabs and external pages are rejected.

See [PRIVACY.md](PRIVACY.md) and [SECURITY.md](SECURITY.md) for details.

## Requirements

- macOS 14 or newer
- ChatGPT installed at `/Applications/ChatGPT.app`
- Apple Silicon or Intel Mac

## Install

### Current public build: 0.5.24 RC

- [Download BidiFix RTL 0.5.24 for macOS](https://github.com/smamnt/bidifix-rtl/releases/download/v0.5.24/BidiFix-RTL-0.5.24-RC-UNNOTARIZED.zip)
- [SHA-256 checksum](Downloads/SHA256.txt)

> This preview build is locally signed but not yet notarized by Apple. Use **Right click → Open** on first launch.

1. Download the latest ZIP from GitHub Releases.
2. Extract `BidiFix RTL.app` and move it to `/Applications`.
3. Quit ChatGPT completely.
4. Open BidiFix RTL. On an unnotarized test build, use **Right click → Open**.
5. Approve the one-time safe restart of ChatGPT.
6. On first launch, optionally enable **Launch at Login**. BidiFix will wait in the background and will not open ChatGPT by itself.

When ChatGPT Voice is used for the first time, macOS may request microphone access for **BidiFix RTL** because BidiFix is the local launcher of the ChatGPT process. BidiFix does not record or retain audio.

BidiFix RTL is a menu-bar utility and does not open a main window.

Use **استفاده از فونت وزیرمتن** in the BidiFix menu to enable or disable the bundled font. The preference is saved locally.

## Build and test

```sh
./test.sh
./build-release.sh
```

Local builds use an ad-hoc signature and are intended for testing. A public binary should be signed with an Apple Developer ID and notarized by Apple.

## فارسی

BidiFix RTL مشکل به‌هم‌ریختگی متن‌های ترکیبی فارسی و انگلیسی را فقط داخل برنامهٔ دسکتاپ ChatGPT در macOS اصلاح می‌کند. ورودی کاربر، پاسخ‌ها و کارت‌های درخواست اجازه به‌صورت بلوکی جهت‌دهی می‌شوند و کدها چپ‌به‌راست باقی می‌مانند.

این ابزار رایگان، متن‌باز و کاملاً محلی است؛ محتوای گفتگو را جمع‌آوری، ذخیره یا ارسال نمی‌کند و هیچ تغییری در فایل‌های برنامهٔ ChatGPT ایجاد نمی‌کند. اجرای خودکار فقط با اجازهٔ یک‌بارهٔ کاربر از طریق Login Items رسمی macOS فعال می‌شود و هر زمان از منوی BidiFix یا تنظیمات سیستم قابل خاموش‌کردن است.

فونت وزیرمتن به‌صورت محلی همراه BidiFix ارائه می‌شود و به‌طور پیش‌فرض روی محتوای ChatGPT فعال است. برای بازگشت به فونت اصلی برنامه، از منوی BidiFix تیک گزینهٔ **استفاده از فونت وزیرمتن** را بردارید. انتخاب شما روی همین مک ذخیره می‌شود و فقط داخل برنامهٔ ChatGPT اثر دارد.

### پیش‌نیازها

- macOS 14 یا جدیدتر
- نصب بودن برنامهٔ ChatGPT در مسیر `/Applications/ChatGPT.app`
- مک مجهز به Apple Silicon یا پردازندهٔ Intel

### نصب و راه‌اندازی

**نسخهٔ عمومی فعلی: ۰.۵.۲۴ RC**

- [دانلود مستقیم BidiFix RTL 0.5.24 برای macOS](https://github.com/smamnt/bidifix-rtl/releases/download/v0.5.24/BidiFix-RTL-0.5.24-RC-UNNOTARIZED.zip)
- [مشاهدهٔ کد SHA-256](Downloads/SHA256.txt)

> این نسخه به‌صورت محلی امضا شده، اما هنوز توسط Apple notarize نشده است. در اجرای اول از **Right click → Open** استفاده کنید.

1. از بخش [Releases](https://github.com/smamnt/bidifix-rtl/releases) جدیدترین فایل ZIP برنامه را دانلود کنید.
2. فایل ZIP را باز کنید و `BidiFix RTL.app` را به پوشهٔ `Applications` انتقال دهید.
3. اگر ChatGPT باز است، با زدن `Command + Q` آن را کاملاً ببندید.
4. فقط برای اجرای اول، روی `BidiFix RTL.app` راست‌کلیک کنید و **Open** را بزنید. در پیام امنیتی macOS دوباره **Open** را انتخاب کنید.
5. برنامه در صورت نیاز برای یک بار اجازه می‌گیرد ChatGPT را به‌شکل امن بازراه‌اندازی کند؛ این درخواست را تأیید کنید.
6. پس از فعال‌شدن BidiFix، ChatGPT را باز کنید و یک متن ترکیبی فارسی و انگلیسی برای آزمایش بنویسید.
7. در اجرای اول می‌توانید گزینهٔ **Launch at Login** را فعال کنید تا BidiFix بعد از ورود به macOS در پس‌زمینه آماده بماند و هنگام بازکردن ChatGPT به‌صورت خودکار فعال شود.

هنگام اولین استفاده از Voice ممکن است macOS دسترسی میکروفون را برای **BidiFix RTL** درخواست کند، چون BidiFix پردازش ChatGPT را به‌صورت محلی راه‌اندازی می‌کند. BidiFix صدا را ضبط یا ذخیره نمی‌کند.

BidiFix RTL پنجرهٔ اصلی ندارد و به‌صورت ابزار نوار منوی macOS اجرا می‌شود. برای مشاهدهٔ وضعیت، فعال یا غیرفعال‌کردن اجرای خودکار، یا خروج از برنامه، از آیکن آن در نوار منو استفاده کنید.

> **توجه:** نسخهٔ قابل دانلود فعلی هنوز توسط Apple notarize نشده است؛ به همین دلیل اجرای اول باید از مسیر **Right click → Open** انجام شود. برای امنیت بیشتر می‌توانید مقدار فایل دانلودشده را با فایل `SHA256.txt` موجود در همان Release مقایسه کنید.

## Contributing

Bug reports and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before contributing.

## License and independence

Released under the [MIT License](LICENSE).

The bundled Vazirmatn font is distributed separately under the [SIL Open Font License 1.1](Assets/Fonts/Vazirmatn-OFL.txt).

BidiFix RTL is an independent community project. It is not created, endorsed, certified, or supported by OpenAI. ChatGPT and OpenAI are trademarks of their respective owner. The project does not use the OpenAI logo.
