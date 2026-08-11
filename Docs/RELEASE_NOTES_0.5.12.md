# BidiFix RTL 0.5.12

This release candidate prevents BidiFix from touching ChatGPT while the account shell and sidebar are still loading.

- ChatGPT's normal startup now gets eighteen seconds to initialize account services before the private-pipe relaunch.
- The renderer receives an additional twelve-second no-touch grace period.
- Injection waits for the composer, main surface, and document to be ready, with no visible loader or sidebar placeholder.
- The ready state must remain stable before RTL and Vazirmatn are installed.
- The private diagnostic log records loader and placeholder counts every five seconds while waiting.
- Single-instance protection, approval-card direction, the RTL menu, and bundled Vazirmatn remain included.

Before testing, quit ChatGPT and BidiFix completely, replace the previous BidiFix app, and open the new build once. The first activation intentionally takes longer so ChatGPT can finish loading safely.
