# Changelog

All notable changes to BidiFix RTL are documented here.

## 0.5.24 — 2026-12-13

- Place the first column of Persian assistant-response tables on the right, without reordering or removing cells in the document.
- Leave English tables, individual cell formatting, and the app's scroll wrapper unchanged.

## 0.5.23 — 2026-11-30

- Explicitly render Persian paragraphs inside Codex assistant Markdown as RTL even when their first word is English.
- Scope the override to reply paragraphs without replacing the renderer's direction attribute or changing the composer, font, or launcher.
- Add a regression case for the mixed Persian and English Zonos reply.

## 0.5.22 — 2026-11-04

- Apply the RTL runtime and bundled Vazirmatn font independently to every visible ChatGPT window.
- Remove the single-primary-renderer lock that left chats opened with **Open New Window** without the custom font.
- Preserve the existing readiness, loader, trusted-surface, and bounded-renderer safeguards for each window.
- Extend the private-pipe integration test to require successful activation in two trusted page targets while continuing to ignore untrusted pages.

## 0.5.21 — 2026-09-19

- Fixed macOS silently denying ChatGPT Voice before displaying a microphone permission prompt.
- Sign BidiFix with the `com.apple.security.device.audio-input` entitlement required by TCC when ChatGPT inherits BidiFix as its responsible process.
- Include the matching camera entitlement for ChatGPT's optional video-input feature.
- Verify the entitlements in both the release script and the final signed application.

## 0.5.20 — 2026-09-19

- Restored ChatGPT voice-mode compatibility when ChatGPT is relaunched through BidiFix's private pipe.
- Declared microphone and audio-capture purpose strings required when macOS attributes ChatGPT's protected-resource request to its BidiFix launcher.
- Added matching camera and screen-sharing purpose strings so optional ChatGPT media features fail safely instead of being silently denied.
- Added a release regression test that prevents protected-resource declarations from disappearing.

## 0.5.19 — 2026-09-19

- Fixed a renderer freeze triggered when a URL is pasted into ChatGPT's updated composer.
- Stopped writing direction attributes into ChatGPT-owned editor DOM and its generated link nodes.
- Apply composer direction through BidiFix's private stylesheet instead of React-managed attributes.
- Coalesce bursts of editor mutations into one direction calculation per event-loop turn.
- Added diagnostics for editor mutation coalescing, skipped editor descendants, and stylesheet updates.

## 0.5.18 — 2026-08-21

- Fixed unbounded ChatGPT renderer memory growth caused by processed DOM nodes remaining in an active traversal queue.
- Compacted long-running traversal queues and released processed node references immediately.
- Prevented redundant direction-attribute writes from feeding back into ChatGPT's editor renderer.
- Added live queue and memory-safety counters to privacy-safe diagnostics.

## 0.5.17 — 2026-08-11

- Remove the remaining synchronous `querySelectorAll(BLOCKS)` initial scan proven by heartbeat logs to freeze the renderer.
- Replace initial and mutation subtree scans with an incremental breadth-first traversal queue.
- Process at most 64 DOM nodes per batch and yield for 16 ms before continuing.
- Never run descendant block/editor queries on newly added React subtrees.
- Detect approval controls during the same bounded traversal instead of rescanning every mutation subtree.
- Preserve targeted character-data and live-editor direction updates.

## 0.5.16 — 2026-08-11

- Remove the nested document-preview scan introduced with broad `prose`, `markdown`, `artifact`, and `file-preview` class-substring selectors.
- Collect direction candidates with one document-wide block query, then perform scope checks inside cancellable batches.
- Keep file-preview support through bounded structural selectors such as `article`, `role=document`, and relevant `data-testid` values.
- Stop font completion and RTL startup from triggering the initial scan before renderer health is proven.
- Require one successful renderer heartbeat before scheduling the initial direction pass.
- Log the initial-scan command separately so startup, observer installation, and scanning have distinct diagnostic boundaries.

## 0.5.15 — 2026-08-11

- Split renderer activation into independently logged bootstrap, font, and RTL stages.
- Do not install observers or scan content until the bootstrap and font-transfer commands have returned.
- Remove the large Base64 `@font-face` stylesheet and the universal `body *` font selector.
- Keep local FontFace binary loading while applying the family through inherited CSS variables and the body root.
- Log every font chunk with command latency and success/failure state.
- Add a two-second privacy-safe renderer heartbeat with counters for mutations, candidates, batches, applies, and execution timings.

## 0.5.14 — 2026-08-11

- Replace the last synchronous whole-page direction pass with cancellable 32-element batches.
- Stop reading `innerText` during scans because it forces repeated Chromium layout calculations.
- Deduplicate overlapping message, main-view, and document-preview candidates before processing.
- Return control to the ChatGPT renderer between every small direction batch.
- Add explicit diagnostic milestones for the start and completion of the Vazirmatn transfer.

## 0.5.13 — 2026-08-11

- Remove the renderer-wide 750 ms scan that could freeze ChatGPT after activation.
- Stop rescanning the entire document after every DOM mutation, class change, and click.
- Process only newly added or directly changed message and editor nodes.
- Keep short bounded refreshes only for initial activation, focus, navigation, and manual repair.
- Apply approval-card direction to complete text regions while leaving Allow/Deny controls independent.

## 0.5.12 — 2026-08-11

- Give ChatGPT's normal launch eighteen seconds to finish account and sidebar initialization before the private-pipe relaunch.
- Add a twelve-second no-touch grace period inside the renderer before installing RTL or Vazirmatn.
- Detect ChatGPT's current role-status skeletons and visible geometric sidebar placeholders.
- Require the complete interface to remain loader-free and stable before injection.
- Record loader and placeholder counts in the private diagnostic log while waiting.

## 0.5.11 — 2026-08-10

- Enforce a single running BidiFix instance and terminate stale older instances before activation.
- Add a cross-process file lock to prevent two versions from controlling ChatGPT simultaneously.
- Stop automatic recovery after a private-pipe closure; require an explicit manual restart instead of entering a restart loop.
- Remove force-termination of ChatGPT and abort safely if graceful shutdown does not complete.

## 0.5.10 — 2026-08-10

- Warm-launch ChatGPT normally before the first pipe-managed restart so account services can initialize.
- Debounce detected ChatGPT launches for six seconds instead of terminating the bootstrap process immediately.
- Allow helper services two seconds to release profile resources after ChatGPT exits.
- Select exactly one visible, full-size primary renderer and ignore auxiliary internal surfaces.
- Wait until the composer is present and visible loading indicators are gone before applying RTL or Vazirmatn.

## 0.5.9 — 2026-08-10

- Add a periodic connection monitor so a ChatGPT launch cannot be missed by a one-shot macOS notification.
- Recover a closed private pipe automatically with a bounded restart policy.
- Refuse to launch a second uninstrumented ChatGPT instance if the previous process did not close.
- Display the actual installed BidiFix version in Persian digits inside the menu.
- Detect current approval cards from their Allow/Deny actions and apply direction to Persian leaf text.

## 0.5.8 — 2026-08-09

- Leave ChatGPT's bootstrap and loading screens untouched.
- Wait for a complete document and recognizable main ChatGPT surface before injecting direction or font code.
- Ignore internal page targets that never expose the main interface.
- Record readiness decisions in the private diagnostic log.

## 0.5.7 — 2026-08-09

- Mark renderer installation complete only after every direction and font API is available.
- Recover automatically from a partially installed renderer script.
- Add a private rotating local diagnostic log with menu actions to view or clear it.
- Use right-to-left layout for the BidiFix status menu.

## 0.5.6 — 2026-08-09

- Treat a missing renderer font runtime as an error instead of a silent success.
- Aggregate font results across ChatGPT's internal page targets without allowing an unavailable target to report "default font" while the preference is enabled.
- Show the renderer's actual font failure directly in the menu item.

## 0.5.5 — 2026-08-09

- Wait for the renderer document before running the direction script at page startup.
- Retry transient renderer initialization failures without closing the private pipe.
- Keep activation errors separate from transport failures so ChatGPT remains connected.

## 0.5.4 — 2026-08-09

- Transfer the bundled font to ChatGPT in small ordered chunks instead of one oversized command.
- Detect JavaScript exceptions returned by the renderer instead of reporting a false success.
- Reapply the font after a renderer page load and show an actionable font error in the menu.

## 0.5.3 — 2026-08-09

- Use the font's exact internal family name for both FontFace and CSS matching.
- Keep a CSS font-face fallback alongside direct binary FontFace loading.
- Move renderer font verification to a delayed controller query instead of an in-page promise.
- Log and display the real loaded/computed font state rather than failing silently.

## 0.5.2 — 2026-08-09

- Apply direction to ordered and unordered list containers so Persian list markers stay on the right.
- Replace the variable font with the more broadly compatible static Vazirmatn webfont.
- Override ChatGPT font variables in addition to element-level font styles.
- Verify the loaded face and computed font inside the renderer, and expose a visible menu status when font activation fails.

## 0.5.1 — 2026-08-07

- Load the bundled Vazirmatn file through the CSS Font Loading API as binary data.
- Avoid the ChatGPT renderer's font URL policy while keeping the font fully local and scoped to ChatGPT.
- Prevent a delayed font load from overriding a newer off/on menu choice.

## 0.5.0 — 2026-08-07

- Reapply direction immediately after React render and hydration phases without requiring a click or focus change.
- Observe relevant layout-state changes and add a bounded post-render refresh plus a low-frequency safety refresh.
- Make the menu's manual refresh act on already attached ChatGPT renderer sessions.
- Bundle the Vazirmatn variable font locally under the SIL Open Font License.
- Enable Vazirmatn by default and add a persistent menu toggle for returning to ChatGPT's default font.

## 0.4.1 — 2026-08-05

- Add an independent BidiFix RTL app icon combining an astronaut visor with left-pointing RTL flow lines.
- Package the icon in the macOS application bundle and display it in Finder, Launchpad, and system prompts.
- Add a regression check so release builds cannot silently omit the icon.

## 0.4.0 — 2026-08-05

- Add an optional, user-approved macOS Login Item using `SMAppService.mainApp`.
- Wait quietly after login instead of opening ChatGPT automatically.
- Detect a user-launched ChatGPT instance and activate BidiFix through the existing private-pipe workflow.
- Add a menu toggle and System Settings approval path for automatic startup.

## 0.3.4 — 2026-08-05

- Apply RTL automatically after application hydration without requiring the user to type first.
- Add a bounded startup refresh sequence and refresh triggers for chat navigation, window focus, and visibility changes.
- Safely replace observers and event listeners when a newer BidiFix script is installed in an existing renderer.

## 0.3.3 — 2026-08-05

- Apply RTL/LTR direction to rendered Markdown files in document, artifact, and file-preview panels.
- Cover headings, paragraphs, lists, blockquotes, captions, and table cells without changing the file tree or toolbar layout.
- Keep source-code views and technical blocks LTR.

## 0.3.2 — 2026-08-01

- Apply direction changes immediately while assistant responses are streaming.
- Replace the trailing debounce that delayed RTL until generation stopped with incremental mutation handling and a bounded periodic refresh.

## 0.3.1 — 2026-08-01

- Applied direction detection to every text block in the main conversation area.
- Fixed assistant paragraphs that begin with an English word but are rendered outside legacy conversation-turn selectors.
- Added a regression case based on a real English-first Persian assistant response.

## 0.3.0 — 2026-08-01

- Renamed the project to BidiFix RTL with independent branding.
- Added reliable direction detection for live `textarea` values.
- Added support for current ChatGPT composer implementations, including ProseMirror and Lexical.
- Fixed Persian input that begins with an English word.
- Added RTL handling for approval and permission cards.
- Replaced `unicode-bidi: plaintext` with isolated bidirectional layout.
- Added direction, editor, JavaScript syntax, and private-pipe regression tests.
- Added bilingual public-release, privacy, security, and contribution documentation.

## 0.2.0 — 2026-07-31

- Replaced TCP remote debugging with Chromium's private inherited pipe transport.
- Restricted script injection to ChatGPT's trusted internal application surface.
- Added universal Apple Silicon and Intel builds.
