# BidiFix RTL 0.5.20

This release restores ChatGPT voice and media permission compatibility on macOS.

Because BidiFix launches ChatGPT with a private local debugging pipe, macOS can attribute ChatGPT's microphone, audio, camera, and screen-sharing requests to BidiFix. Previous builds did not contain the required protected-resource purpose strings, so Voice could be denied even when ChatGPT itself already had microphone permission.

- Adds the required microphone purpose string for ChatGPT Voice.
- Adds system-audio, screen-sharing, and camera purpose strings for optional ChatGPT media features.
- Clearly states that BidiFix does not record or retain audio, video, or screen content.
- Adds a regression test for all protected-resource declarations.

After replacing the app, quit both ChatGPT and BidiFix. On first Voice use, allow microphone access for BidiFix RTL in the macOS prompt. Existing denied permission may need to be re-enabled in System Settings → Privacy & Security → Microphone.
