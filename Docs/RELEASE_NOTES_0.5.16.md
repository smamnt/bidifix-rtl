# BidiFix RTL 0.5.16

This release candidate fixes the renderer freeze by removing the nested preview scan introduced with file-preview support.

- Broad class-substring roots such as `prose`, `markdown`, `artifact`, and `file-preview` are no longer scanned recursively.
- Existing content is collected with one block query and scope-tested inside small cancellable batches.
- File previews remain supported through bounded structural selectors.
- Font loading no longer triggers a direction scan.
- Starting the RTL observer no longer triggers a direction scan.
- The first scan starts only after a successful privacy-safe renderer heartbeat.
- Diagnostic logs keep bootstrap, font, observer, heartbeat, and initial-scan boundaries separate.

Quit both ChatGPT and BidiFix before replacing the previous build. A full ChatGPT restart is required to remove the previously injected runtime.
