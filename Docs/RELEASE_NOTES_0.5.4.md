# BidiFix RTL 0.5.4

This diagnostic release candidate fixes a silent failure in Vazirmatn activation.

- Sends the bundled font in small, ordered chunks over the existing private pipe.
- Detects renderer-side JavaScript exceptions and exposes the actual failure in the menu.
- Reapplies the font automatically after a ChatGPT renderer page load.
- Keeps the font local to ChatGPT and performs no network download.

After replacing the app, quit both BidiFix RTL and ChatGPT completely, open BidiFix RTL, and allow the safe ChatGPT restart. The first menu line should then report whether Vazirmatn is active or provide the real error.
