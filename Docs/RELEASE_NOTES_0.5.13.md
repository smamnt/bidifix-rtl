# BidiFix RTL 0.5.13

This release candidate removes the renderer hot loop that could freeze ChatGPT shortly after BidiFix activated.

- No periodic whole-page direction scan runs in the background.
- DOM updates are handled locally at the message or editor node that actually changed.
- Ordinary clicks no longer trigger a full conversation and sidebar scan.
- Initial and recovery refreshes are short and bounded.
- Approval prompts apply RTL to the complete Persian text region without changing the order of Allow and Deny controls.
- Vazirmatn setup now gets a responsive renderer and its verified computed-font result is written to the diagnostic log.
- The loader-safe startup gate and single-instance protection remain enabled.

Quit both ChatGPT and BidiFix before replacing the previous build. Because an injected script remains in the current ChatGPT process, restarting ChatGPT is required when moving from 0.5.12 to 0.5.13.
