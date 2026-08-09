# BidiFix RTL 0.5.7

This release candidate fixes the confirmed partial-installation failure shown as `BidiFix font runtime is unavailable`.

- Renderer installation is marked complete only after all font APIs exist.
- A partial installation is repaired automatically on the next attempt.
- The BidiFix menu uses right-to-left layout.
- A new **نمایش گزارش خطاها…** action opens a rotating local diagnostic log.
- The log contains technical status only, never conversation or prompt text, and can be cleared from the menu.

Quit both applications before replacing the previous test build.
