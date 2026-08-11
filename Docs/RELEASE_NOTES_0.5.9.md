# BidiFix RTL 0.5.9

This release candidate fixes BidiFix remaining in "waiting for ChatGPT" when ChatGPT is already open.

- A periodic monitor backs up the macOS launch notification.
- A closed private pipe is recovered automatically, with a three-attempt safety limit over five minutes.
- BidiFix waits for the previous ChatGPT process to close before launching the pipe-managed instance.
- The installed version is shown in the RTL menu using Persian digits.
- Current Ask permission cards are detected by their action buttons and Persian text is directed independently from English controls.

Quit both applications before replacing the previous test build.
