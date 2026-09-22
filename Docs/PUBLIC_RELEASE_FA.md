# راهنمای انتشار عمومی BidiFix RTL

## وضعیت نسخه

نسخهٔ `0.5.21` از نظر معماری برنامه هیچ درگاه شبکه‌ای باز نمی‌کند و فقط از Pipe خصوصی میان BidiFix RTL و پردازش ChatGPT استفاده می‌کند. فونت وزیرمتن همراه خود برنامه و تحت مجوز SIL OFL بسته‌بندی شده و در زمان اجرا از اینترنت دریافت نمی‌شود. گزارش تشخیصی فقط شامل وضعیت فنی، شمارنده‌ها و زمان اجرای مراحل است؛ متن گفتگو را ثبت نمی‌کند و در `~/Library/Logs/BidiFix RTL` نگه‌داری می‌شود. اجرای خودکار اختیاری از Login Items رسمی macOS استفاده می‌کند و هیچ LaunchAgent سفارشی یا سرویس دارای دسترسی بالا نصب نمی‌شود. بستهٔ ساخته‌شده با امضای ad-hoc یک Release Candidate عمومی برای آزمایش جامعه است و هنوز notarize نشده است.

## ۱. حساب توسعه‌دهنده Apple

در Xcode با حساب Apple Developer وارد شوید و یک گواهی از نوع **Developer ID Application** ایجاد کنید. رمز حساب یا گواهی را برای هیچ‌کس ارسال نکنید.

برای دیدن نام دقیق گواهی:

```sh
security find-identity -v -p codesigning
```

## ۲. ساخت با Developer ID

```sh
export BIDIFIX_SIGN_IDENTITY="Developer ID Application: YOUR NAME (TEAMID)"
./build-release.sh
```

بررسی امضا:

```sh
codesign --verify --strict --verbose=2 "BidiFix RTL.app"
codesign -dv --verbose=4 "BidiFix RTL.app"
```

## ۳. ثبت امن اطلاعات Notary در Keychain

این مرحله را یک بار و مستقیماً در Terminal خودتان اجرا کنید:

```sh
xcrun notarytool store-credentials "BidiFixNotary"
```

اطلاعات Apple ID، Team ID و app-specific password در Keychain ذخیره می‌شود و نباید در سورس یا فایل ZIP قرار گیرد.

## ۴. ارسال به Apple

ابتدا ZIP امضاشده را بسازید و سپس ارسال کنید:

```sh
ditto -c -k --keepParent "BidiFix RTL.app" "BidiFix-RTL.zip"
xcrun notarytool submit "BidiFix-RTL.zip" --keychain-profile "BidiFixNotary" --wait
xcrun stapler staple "BidiFix RTL.app"
xcrun stapler validate "BidiFix RTL.app"
spctl --assess --type execute --verbose=4 "BidiFix RTL.app"
```

بعد از Staple، ZIP نهایی را دوباره از App بسازید؛ ZIP قبلی شامل Ticket چسبانده‌شده نیست.

## ۵. تست قبل از انتشار

- روی یک حساب استاندارد و تمیز macOS تست شود.
- ورودی فارسی، پاسخ فارسی، متن انگلیسی و بلوک‌های کد بررسی شوند.
- مرورگر داخلی ChatGPT باز شود و تأیید شود BidiFix روی صفحات وب خارجی اثری ندارد.
- هنگام اجرا بررسی شود هیچ پورت Listening جدیدی ایجاد نشده است.
- برنامه با اتصال اینترنت قطع نیز اجرا شود؛ BidiFix متعلق به خودش هیچ شبکه‌ای نیاز ندارد.

## ۶. فایل‌های انتشار

- App امضاشده و Notarized
- `README.md`
- `PRIVACY.md`
- `SECURITY.md` با مسیر واقعی گزارش آسیب‌پذیری
- `LICENSE`
- SHA-256 بستهٔ نهایی
- سورس همان نسخه یا لینک Commit/Tag متناظر

## ۷. توضیح عمومی ضروری

در صفحهٔ دانلود بنویسید که BidiFix مستقل است و توسط OpenAI ساخته یا تأیید نشده است. همچنین توضیح دهید که برنامه برای اعمال اصلاح، ChatGPT را یک بار راه‌اندازی مجدد می‌کند و هیچ داده‌ای را جمع‌آوری نمی‌کند.
