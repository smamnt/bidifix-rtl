# BidiFix RTL 0.5.8

This release candidate fixes ChatGPT remaining on its initial loader while BidiFix is running.

- BidiFix no longer modifies bootstrap or loading documents.
- Injection starts only after the main ChatGPT interface is recognizable and fully loaded.
- Internal pages that are not the main interface remain untouched.
- Font loading remains fully local and is still verified inside the renderer.

Quit both applications before replacing the previous test build.
