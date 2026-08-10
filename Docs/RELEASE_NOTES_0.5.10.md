# BidiFix RTL 0.5.10

This release candidate fixes ChatGPT showing its main shell while account data remains on skeleton loaders.

- The first launch is performed normally so ChatGPT can initialize account and helper services.
- BidiFix waits six seconds before the controlled restart and two seconds after shutdown.
- Exactly one visible full-size renderer is selected as the primary ChatGPT page.
- RTL and Vazirmatn are applied only after the composer exists and visible startup loaders are gone.
- Auxiliary internal pages remain untouched.

Quit both applications before replacing the previous test build.
