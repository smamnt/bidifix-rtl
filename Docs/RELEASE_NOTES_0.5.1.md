# BidiFix RTL 0.5.1

This test build fixes Vazirmatn not appearing in the ChatGPT renderer.

- Loads the bundled WOFF2 font directly as binary data through `FontFace`.
- Does not use a network request or install a font on macOS.
- Keeps the font limited to ChatGPT and preserves the menu toggle.
- Retains the post-render RTL fix from 0.5.0.
