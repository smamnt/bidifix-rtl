# BidiFix RTL 0.5.17

Heartbeat logs from 0.5.16 proved that the renderer stayed responsive through bootstrap, font loading, and observer startup, then froze immediately after the initial block query. This release removes that query entirely.

- Initial content and new React subtrees are traversed incrementally without descendant block queries.
- At most 64 DOM nodes are inspected in one batch.
- Every batch yields for 16 ms before more work is performed.
- Streaming character changes and editor input remain immediate and targeted.
- Approval controls are detected inside the bounded traversal.
- Font loading remains independent and optional.
- Privacy-safe heartbeat metrics remain enabled.

Quit both ChatGPT and BidiFix before replacing the previous build. A full ChatGPT restart is required to remove the previously injected runtime.
