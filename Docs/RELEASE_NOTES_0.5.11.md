# BidiFix RTL 0.5.11

This release candidate fixes repeated ChatGPT close/reopen loops caused by multiple BidiFix versions running at the same time.

- Only one BidiFix process may control ChatGPT.
- A newly opened build asks stale older BidiFix processes to exit and then acquires a private file lock.
- A closed DevTools pipe no longer triggers another automatic ChatGPT restart.
- ChatGPT is never force-terminated; a failed graceful shutdown is reported and the relaunch is cancelled.
- The primary-renderer, loader, Vazirmatn, approval-card, RTL-menu, version, and diagnostic-log fixes remain included.

Before testing, quit ChatGPT. Opening this BidiFix build will close any stale BidiFix process automatically.
