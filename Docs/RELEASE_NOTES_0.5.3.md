# BidiFix RTL 0.5.3

This diagnostic test build makes font activation deterministic and observable.

- Uses the exact `Vazirmatn` family name.
- Loads the bundled font through both binary FontFace registration and a CSS fallback.
- Queries font status from the controller after rendering instead of waiting inside the page.
- Shows success or failure in the BidiFix menu and records the computed font family in local system logs.
