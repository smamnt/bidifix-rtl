# BidiFix RTL 0.5.18

This release fixes an unbounded renderer-memory growth issue discovered in 0.5.17.

- Processed DOM nodes are cleared from the traversal queue immediately, allowing detached React subtrees to be garbage-collected.
- Long-running queues are compacted while ChatGPT continues streaming or animating.
- The queue now tracks only nodes that are still pending instead of remembering every node until the entire page becomes idle.
- Direction attributes are written only when their value actually changes, preventing feedback loops with ChatGPT's editor renderer.
- Detached nodes are discarded before traversal.
- Diagnostics now report live and maximum queue depth, retained queue slots, compactions, skipped detached nodes, and actual direction writes.

Quit both ChatGPT and BidiFix before installing this build so the 0.5.17 injected runtime is removed from memory.
