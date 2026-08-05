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

1. Download the latest ZIP from GitHub Releases.
2. Extract `BidiFix RTL.app` and move it to `/Applications`.
3. Quit ChatGPT completely.
4. Open BidiFix RTL. On an unnotarized test build, use **Right click → Open**.
5. Approve the one-time safe restart of ChatGPT.
6. On first launch, optionally enable **Launch at Login**. BidiFix will wait in the background and will not open ChatGPT by itself.

BidiFix RTL is a menu-bar utility and does not open a main window.

## Build and test

```sh
./test.sh
./build-release.sh
```

Local builds use an ad-hoc signature and are intended for testing. A public binary should be signed with an Apple Developer ID and notarized by Apple.

## فارسی

BidiFix RTL مشکل به‌هم‌ریختگی متن‌های ترکیبی فارسی و انگلیسی را فقط داخل برنامهٔ دسکتاپ ChatGPT در macOS اصلاح می‌کند. ورودی کاربر، پاسخ‌ها و کارت‌های درخواست اجازه به‌صورت بلوکی جهت‌دهی می‌شوند و کدها چپ‌به‌راست باقی می‌مانند.

این ابزار رایگان، متن‌باز و کاملاً محلی است؛ محتوای گفتگو را جمع‌آوری، ذخیره یا ارسال نمی‌کند و هیچ تغییری در فایل‌های برنامهٔ ChatGPT ایجاد نمی‌کند. اجرای خودکار فقط با اجازهٔ یک‌بارهٔ کاربر از طریق Login Items رسمی macOS فعال می‌شود و هر زمان از منوی BidiFix یا تنظیمات سیستم قابل خاموش‌کردن است.

## Contributing

Bug reports and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before contributing.

## License and independence

Released under the [MIT License](LICENSE).

BidiFix RTL is an independent community project. It is not created, endorsed, certified, or supported by OpenAI. ChatGPT and OpenAI are trademarks of their respective owner. The project does not use the OpenAI logo.
