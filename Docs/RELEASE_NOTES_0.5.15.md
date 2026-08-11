# BidiFix RTL 0.5.15

This diagnostic release candidate isolates every renderer stage and removes the remaining high-risk font CSS path.

- Bootstrap, font transfer, and RTL startup run as three separate stages.
- The observer and initial direction pass do not start until font commands have returned.
- The bundled font is loaded only through Chromium's local binary FontFace API.
- No Base64 `@font-face` stylesheet and no universal `body *` selector are created.
- Every font-transfer command records its name, response time, and result.
- A privacy-safe heartbeat records renderer health every two seconds: stage, mutation counts, candidate counts, batch counts, apply counts, collection time, and maximum batch time.
- No prompt, response, filename, account detail, or conversation text is included in diagnostics.

Quit both ChatGPT and BidiFix before replacing the previous build. A full ChatGPT restart is required to remove the previously injected runtime.
