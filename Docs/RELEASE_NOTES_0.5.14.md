# BidiFix RTL 0.5.14

This release candidate removes the final synchronous layout-heavy pass from renderer activation.

- Existing content is processed in cancellable batches of at most 32 elements.
- ChatGPT receives control between every batch so clicks, painting, and IPC remain responsive.
- Direction detection reads `textContent` instead of layout-forcing `innerText`.
- Overlapping content candidates are deduplicated before processing.
- The diagnostic log records when Vazirmatn transfer starts, completes, and is verified.
- Targeted streaming updates, approval-card region handling, loader-safe startup, and single-instance protection remain enabled.

Quit both ChatGPT and BidiFix before replacing the previous build. A full ChatGPT restart is required to remove the already injected 0.5.13 runtime.
