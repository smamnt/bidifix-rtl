# BidiFix RTL 0.5.19

This release fixes a freeze triggered by pasting a URL after Persian text in ChatGPT's updated composer.

- BidiFix no longer writes `dir` or private direction attributes into ChatGPT-owned editor content.
- Linkification and link-preview nodes created during paste are excluded from message-direction processing.
- Composer direction is now applied through BidiFix's private stylesheet, outside React's managed editor DOM.
- Mutation bursts caused by paste are coalesced before recalculating the composer direction.
- New privacy-safe counters record coalesced editor mutations and skipped editor descendants.

Quit both ChatGPT and BidiFix before installing this build so the previous injected runtime is removed from memory.
