# BidiFix RTL 0.5.21

This release fixes the remaining ChatGPT Voice permission failure on macOS.

The macOS TCC log showed that ChatGPT's microphone request was correctly attributed to BidiFix, but the operating system refused to show a permission prompt because BidiFix's hardened-runtime signature was missing `com.apple.security.device.audio-input`. Version 0.5.20 had the purpose string but not this required signing entitlement.

- Adds the required microphone-input entitlement to BidiFix's signed application.
- Adds the matching camera entitlement for optional ChatGPT video input.
- Keeps explicit privacy purpose strings in the final bundle.
- Adds release tests for both the entitlement file and the signing command.

After installation, quit both apps, run `tccutil reset Microphone app.bidifix.rtl`, reopen BidiFix and ChatGPT, then start Voice. macOS should now display a microphone prompt for BidiFix RTL.
