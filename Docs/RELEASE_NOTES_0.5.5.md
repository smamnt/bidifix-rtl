# BidiFix RTL 0.5.5

This release candidate fixes a startup regression in 0.5.4.

- Waits until the ChatGPT renderer document exists before installing the direction script.
- Retries transient initialization errors instead of treating them as a closed private pipe.
- Preserves the chunked local Vazirmatn transfer and renderer-side error reporting from 0.5.4.

Quit both applications before replacing the previous test build.
