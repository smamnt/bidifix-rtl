# BidiFix RTL 0.5.0

This release fixes direction after initial rendering and adds an optional bundled Persian font.

- RTL/LTR is reapplied after page render and hydration without requiring a click.
- The manual refresh command now refreshes already connected ChatGPT renderer sessions.
- Vazirmatn is bundled locally and enabled by default for ChatGPT content.
- The BidiFix menu now includes **استفاده از فونت وزیرمتن**; turn it off to restore ChatGPT's default font.
- The font choice is stored locally and affects only the ChatGPT desktop app.

Vazirmatn is distributed under the SIL Open Font License 1.1. BidiFix does not download the font at runtime.
