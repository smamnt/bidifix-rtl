import Foundation

enum DirectionScript {
    static let source = #"""
(() => {
  const VERSION = "0.5.24";
  const installationComplete =
    typeof window.__bidiFixRefreshBurst === "function" &&
    typeof window.__bidiFixSetFont === "function" &&
    typeof window.__bidiFixStartDirection === "function" &&
    typeof window.__bidiFixDiagnosticsSnapshot === "function" &&
    typeof window.__bidiFixBeginFontTransfer === "function" &&
    typeof window.__bidiFixAppendFontChunk === "function" &&
    typeof window.__bidiFixFinishFontTransfer === "function";
  if (window.__bidiFixVersion === VERSION && installationComplete) {
    return "already-installed";
  }
  window.__bidiFixObserver?.disconnect?.();
  window.__bidiFixEventController?.abort?.();
  window.clearInterval?.(window.__bidiFixRenderInterval);
  window.__bidiFixRuntimeStarted = false;
  const diagnostics = window.__bidiFixDiagnostics = {
    version: VERSION,
    stage: "bootstrap",
    installedAt: Date.now(),
    runtimeStartedAt: 0,
    refreshCount: 0,
    applyCount: 0,
    editorApplyCount: 0,
    mutationCallbacks: 0,
    mutationRecords: 0,
    batchCount: 0,
    lastCandidateCount: 0,
    lastCollectionMs: 0,
    maxBatchMs: 0,
    maxQueueDepth: 0,
    queueCompactions: 0,
    skippedDetachedNodes: 0,
    skippedEditorDescendants: 0,
    editorMutationSchedules: 0,
    editorMutationCoalesces: 0,
    editorStyleWrites: 0,
    legacyEditorAttributesRemoved: 0,
    directionWrites: 0
  };

  const STYLE_ID = "bidifix-local-style";
  const FONT_STYLE_ID = "bidifix-vazirmatn-style";
  const FONT_ATTR = "data-bidifix-font";
  const ATTR = "data-bidifix-direction";
  const RESPONSE_ATTR = "data-bidifix-response-direction";
  const RESPONSE_TABLE_ATTR = "data-bidifix-table-direction";
  const RESPONSE_MARKDOWN = "[data-markdown-text-style='assistant-message']";
  const RESPONSE_EXCLUDED = "pre,code,kbd,samp,[data-language],.font-mono,[data-markdown-copy='code-block'],[data-markdown-copy='exclude'],[data-user-message-bubble],[role='dialog'],[role='alertdialog'],[data-testid*='approval'],[data-testid*='permission']";
  const EDITOR_ATTR = "data-bidifix-editor-direction";
  const ROOTS = [
    "[data-message-author-role]",
    "[data-testid*='conversation-turn']",
    "[data-chatgpt-conversation-turn='true']",
    "[role='dialog']",
    "[role='alertdialog']",
    "[data-testid*='approval']",
    "[data-testid*='permission']",
    "[data-testid*='elicitation']",
    "[data-testid*='request-user-input']"
  ].join(",");
  const EDITORS = "textarea,input[type='text'],#prompt-textarea,[contenteditable]:not([contenteditable='false']),[role='textbox'],.ProseMirror,[data-lexical-editor='true']";
  const EDITOR_STYLE_TARGETS = EDITORS.split(",").flatMap(selector => [
    selector,
    `${selector} > *`,
    `${selector} p`
  ]).join(",");
  const CONTENT_AREAS = "main,[role='main']";
  const DOCUMENT_AREAS = [
    "article",
    "[role='document']",
    "[data-testid*='artifact']",
    "[data-testid*='file-preview']",
    "[data-testid*='markdown-preview']"
  ].join(",");
  const BLOCKS = "p,ol,ul,li,blockquote,h1,h2,h3,h4,h5,h6,td,th,dd,dt,figcaption,button,label,[role='button'],[role='heading'],[role='alert'],.whitespace-pre-wrap";
  const APPROVAL_ACTION_PATTERN = /^(allow|deny|approve|reject|continue|run|اجازه|تأیید|رد)/i;

  const css = `
    :root {
      --bidifix-editor-direction: ltr;
      --bidifix-editor-alignment: left;
    }
    [${ATTR}="rtl"] { direction: rtl !important; text-align: right !important; unicode-bidi: isolate !important; }
    [${ATTR}="ltr"] { direction: ltr !important; text-align: left !important; unicode-bidi: isolate !important; }
    ${RESPONSE_MARKDOWN} p[${RESPONSE_ATTR}="rtl"] {
      direction: rtl !important; text-align: right !important; unicode-bidi: isolate !important;
    }
    ${RESPONSE_MARKDOWN} p[${RESPONSE_ATTR}="rtl"] > span[data-fit-line] {
      direction: inherit !important; unicode-bidi: normal !important;
    }
    ${RESPONSE_MARKDOWN} table[${RESPONSE_TABLE_ATTR}="rtl"] {
      direction: rtl !important;
    }
    ${EDITOR_STYLE_TARGETS} {
      direction: var(--bidifix-editor-direction) !important;
      text-align: var(--bidifix-editor-alignment) !important;
      unicode-bidi: isolate !important;
    }
    ol[${ATTR}="rtl"], ul[${ATTR}="rtl"] {
      direction: rtl !important; text-align: right !important;
      padding-left: 0 !important; padding-right: 1.5rem !important;
    }
    ol[${ATTR}="ltr"], ul[${ATTR}="ltr"] {
      direction: ltr !important; text-align: left !important;
      padding-right: 0 !important; padding-left: 1.5rem !important;
    }
    pre, code, kbd, samp, [${ATTR}] pre, [${ATTR}] code, [${ATTR}] kbd, [${ATTR}] samp {
      direction: ltr !important; text-align: left !important; unicode-bidi: isolate !important;
    }
  `;

  function ensureStyle() {
    let style = document.getElementById(STYLE_ID);
    if (!style) {
      style = document.createElement("style");
      style.id = STYLE_ID;
      (document.head || document.documentElement).appendChild(style);
    }
    if (style.textContent !== css) {
      style.textContent = css;
      window.__bidiFixEditorDirection = null;
    }
    return style;
  }

  function ensureFontStyle() {
    const fontCSS = `
      html[${FONT_ATTR}="vazirmatn"] {
        --font-sans: "Vazirmatn", sans-serif !important;
        --font-serif: "Vazirmatn", sans-serif !important;
      }
      html[${FONT_ATTR}="vazirmatn"] body {
        font-family: "Vazirmatn", sans-serif !important;
      }
    `;
    let style = document.getElementById(FONT_STYLE_ID);
    if (!style) {
      style = document.createElement("style");
      style.id = FONT_STYLE_ID;
      (document.head || document.documentElement).appendChild(style);
    }
    if (style.textContent !== fontCSS) style.textContent = fontCSS;
  }

  function decodeFontData(fontDataURL) {
    const comma = fontDataURL.indexOf(",");
    if (comma < 0) throw new Error("Invalid bundled font data");
    const binary = window.atob(fontDataURL.slice(comma + 1));
    const bytes = new Uint8Array(binary.length);
    for (let index = 0; index < binary.length; index += 1) bytes[index] = binary.charCodeAt(index);
    return bytes.buffer;
  }

  async function loadBundledFont(fontDataURL) {
    if (window.__bidiFixVazirmatnFace?.status === "loaded") return window.__bidiFixVazirmatnFace;
    const face = new FontFace(
      "Vazirmatn",
      decodeFontData(fontDataURL)
    );
    const loadedFace = await face.load();
    document.fonts.add(loadedFace);
    window.__bidiFixVazirmatnFace = loadedFace;
    return loadedFace;
  }

  function fontStatus() {
    const sample = document.querySelector("main p,main li,[role='main'] p,[role='main'] li") || document.body;
    const computedFamily = sample ? getComputedStyle(sample).fontFamily : "";
    const desired = Boolean(window.__bidiFixVazirmatnDesired);
    const faceLoaded = window.__bidiFixVazirmatnFace?.status === "loaded";
    return {
      desired,
      enabled: Boolean(desired && faceLoaded && computedFamily.includes("Vazirmatn")),
      faceStatus: window.__bidiFixVazirmatnFace?.status || "missing",
      computedFamily,
      error: window.__bidiFixFontError || ""
    };
  }

  function setFont(enabled, fontDataURL) {
    if (fontDataURL) window.__bidiFixVazirmatnDataURL = fontDataURL;
    const dataURL = window.__bidiFixVazirmatnDataURL || "";
    const request = (window.__bidiFixFontRequest || 0) + 1;
    window.__bidiFixFontRequest = request;
    window.__bidiFixVazirmatnDesired = Boolean(enabled && dataURL);
    ensureFontStyle();

    if (!window.__bidiFixVazirmatnDesired) {
      document.documentElement.removeAttribute(FONT_ATTR);
      window.__bidiFixVazirmatnEnabled = false;
      return;
    }

    loadBundledFont(dataURL).then(() => {
      if (window.__bidiFixFontRequest !== request || !window.__bidiFixVazirmatnDesired) return;
      document.documentElement.setAttribute(FONT_ATTR, "vazirmatn");
      window.__bidiFixVazirmatnEnabled = true;
      window.__bidiFixFontError = null;
    }).catch(error => {
      if (window.__bidiFixFontRequest !== request) return;
      document.documentElement.removeAttribute(FONT_ATTR);
      window.__bidiFixVazirmatnEnabled = false;
      window.__bidiFixFontError = String(error);
    });
  }

  function beginFontTransfer(transferID, enabled) {
    window.__bidiFixFontTransfer = { id: String(transferID), enabled: Boolean(enabled), chunks: [] };
    return true;
  }

  function appendFontChunk(transferID, chunk) {
    const transfer = window.__bidiFixFontTransfer;
    if (!transfer || !Array.isArray(transfer.chunks)) throw new Error("Font transfer was not started");
    if (transfer.id !== String(transferID)) throw new Error("Font transfer was superseded");
    transfer.chunks.push(String(chunk || ""));
    return transfer.chunks.length;
  }

  function finishFontTransfer(transferID) {
    const transfer = window.__bidiFixFontTransfer;
    if (!transfer || !Array.isArray(transfer.chunks)) throw new Error("Font transfer is incomplete");
    if (transfer.id !== String(transferID)) throw new Error("Font transfer was superseded");
    const dataURL = "data:font/woff2;base64," + transfer.chunks.join("");
    delete window.__bidiFixFontTransfer;
    setFont(transfer.enabled, dataURL);
    return true;
  }

  const rtlPattern = /[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]/g;
  const latinPattern = /[A-Za-z]/g;
  const firstStrongPattern = /[A-Za-z\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]/;
  const firstRTLPattern = /[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]/;
  const rtlWordPattern = /[\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC]{2,}/g;

  function directionFor(text) {
    const value = (text || "").replace(/\s+/g, " ").trim();
    if (!value) return null;
    const rtlCount = (value.match(rtlPattern) || []).length;
    const latinCount = (value.match(latinPattern) || []).length;
    if (!rtlCount && !latinCount) return null;
    if (!rtlCount) return "ltr";
    if (!latinCount) return "rtl";
    const firstStrong = value.match(firstStrongPattern)?.[0] || "";
    if (firstRTLPattern.test(firstStrong)) return "rtl";
    const rtlWords = value.match(rtlWordPattern) || [];
    if (rtlWords.length >= 2) return "rtl";
    return rtlCount > latinCount ? "rtl" : "ltr";
  }

  function codeLike(element) {
    return Boolean(element.closest("pre,code,kbd,samp,[data-language],.font-mono"));
  }

  function textFor(element) {
    const tagName = (element?.tagName || "").toLowerCase();
    if ((tagName === "textarea" || tagName === "input") && typeof element.value === "string") {
      return element.value;
    }
    return element?.textContent || "";
  }

  function apply(element) {
    if (!(element instanceof HTMLElement) || codeLike(element)) return;
    diagnostics.applyCount += 1;
    const direction = directionFor(textFor(element));
    // Codex owns the Markdown paragraph's dir (normally "auto"). For
    // mixed RTL replies, give the paragraph an explicit CSS base direction
    // without rewriting that renderer-owned attribute.
    if (isResponseParagraph(element)) {
      if (direction === "rtl") {
        if (element.getAttribute(RESPONSE_ATTR) !== "rtl") {
          element.setAttribute(RESPONSE_ATTR, "rtl");
          diagnostics.directionWrites += 1;
        }
      } else if (element.hasAttribute(RESPONSE_ATTR)) {
        element.removeAttribute(RESPONSE_ATTR);
        diagnostics.directionWrites += 1;
      }
      return;
    }
    if (direction) {
      if (element.getAttribute(ATTR) !== direction) {
        element.setAttribute(ATTR, direction);
        diagnostics.directionWrites += 1;
      }
      if (element.getAttribute("dir") !== direction) {
        element.setAttribute("dir", direction);
        diagnostics.directionWrites += 1;
      }
    } else {
      if (element.hasAttribute(ATTR)) {
        element.removeAttribute(ATTR);
        diagnostics.directionWrites += 1;
      }
      if (element.hasAttribute("dir")) {
        element.removeAttribute("dir");
        diagnostics.directionWrites += 1;
      }
    }
  }

  function applyEditor(editor) {
    if (!(editor instanceof HTMLElement)) return;
    diagnostics.editorApplyCount += 1;
    const legacyDirection = editor.getAttribute(EDITOR_ATTR);
    if (legacyDirection) {
      editor.removeAttribute(EDITOR_ATTR);
      if (editor.getAttribute("dir") === legacyDirection) editor.removeAttribute("dir");
      diagnostics.legacyEditorAttributesRemoved += 1;
    }

    const direction = directionFor(textFor(editor)) || "ltr";
    const style = ensureStyle();
    if (window.__bidiFixEditorDirection === direction) return;
    const rootRule = Array.from(style?.sheet?.cssRules || []).find(rule => rule.selectorText === ":root");
    if (rootRule?.style) {
      rootRule.style.setProperty("--bidifix-editor-direction", direction);
      rootRule.style.setProperty("--bidifix-editor-alignment", direction === "rtl" ? "right" : "left");
      window.__bidiFixEditorDirection = direction;
      diagnostics.editorStyleWrites += 1;
    }
  }

  let pendingEditors = new Set();
  let editorApplyScheduled = false;

  function scheduleEditorApply(editor) {
    if (!(editor instanceof HTMLElement)) return;
    if (pendingEditors.has(editor)) diagnostics.editorMutationCoalesces += 1;
    pendingEditors.add(editor);
    if (editorApplyScheduled) return;
    editorApplyScheduled = true;
    diagnostics.editorMutationSchedules += 1;
    setTimeout(() => {
      editorApplyScheduled = false;
      const editors = Array.from(pendingEditors);
      pendingEditors.clear();
      editors.forEach(candidate => {
        if (candidate?.isConnected !== false) applyEditor(candidate);
      });
    }, 0);
  }

  function approvalCardFor(button) {
    let candidate = button?.parentElement || null;
    for (let depth = 0; candidate && depth < 9; depth += 1, candidate = candidate.parentElement) {
      const actionCount = Array.from(candidate.querySelectorAll("button")).filter(item =>
        APPROVAL_ACTION_PATTERN.test(textFor(item).trim())
      ).length;
      const hasRTLText = firstRTLPattern.test(textFor(candidate));
      if (actionCount >= 2 && hasRTLText) return candidate;
    }
    return null;
  }

  function applyApprovalCards() {
    const cards = new Set();
    document.querySelectorAll("button").forEach(button => {
      if (!APPROVAL_ACTION_PATTERN.test(textFor(button).trim())) return;
      const card = approvalCardFor(button);
      if (card) cards.add(card);
    });
    cards.forEach(card => {
      const regions = [];
      const collectRegions = element => {
        if (!(element instanceof HTMLElement) || codeLike(element)) return;
        const buttons = Array.from(element.querySelectorAll("button"));
        if (buttons.length) {
          Array.from(element.children).forEach(collectRegions);
          return;
        }
        if (textFor(element).trim()) regions.push(element);
      };
      Array.from(card.children).forEach(collectRegions);
      regions.forEach(apply);
      card.querySelectorAll("button").forEach(apply);
    });
  }

  function inDirectionScope(element) {
    return isResponseParagraph(element) || Boolean(element.closest(`${CONTENT_AREAS},${DOCUMENT_AREAS},${ROOTS}`));
  }

  function isResponseParagraph(element) {
    return element.tagName === "P" && Boolean(element.closest(RESPONSE_MARKDOWN)) &&
      !element.closest(`${RESPONSE_EXCLUDED},${EDITORS}`);
  }

  function applyResponseTable(table) {
    if (!table.isConnected || !table.closest(RESPONSE_MARKDOWN) ||
        table.closest(`${RESPONSE_EXCLUDED},${EDITORS}`)) return;
    const headers = table.tHead?.rows[0]?.cells;
    let rtl = 0;
    let ltr = 0;
    for (let i = 0; headers && i < Math.min(headers.length, 32); i += 1) {
      const direction = directionFor(textFor(headers[i]).slice(0, 256));
      if (direction === "rtl") rtl += 1;
      if (direction === "ltr") ltr += 1;
    }
    // Change the table's visual column order, not its DOM order, cells, or scroll wrapper.
    if (rtl > ltr && table.getAttribute(RESPONSE_TABLE_ATTR) !== "rtl") {
      table.setAttribute(RESPONSE_TABLE_ATTR, "rtl");
      diagnostics.directionWrites += 1;
    } else if (rtl <= ltr && table.hasAttribute(RESPONSE_TABLE_ATTR)) {
      table.removeAttribute(RESPONSE_TABLE_ATTR);
      diagnostics.directionWrites += 1;
    }
  }

  function applyMutation(record, changedTables) {
    const target = record.target instanceof Element ? record.target : record.target?.parentElement;
    if (target) {
      const editor = target.closest(EDITORS);
      if (editor) {
        scheduleEditorApply(editor);
        diagnostics.skippedEditorDescendants += record.addedNodes?.length || 0;
        return;
      }

      const block = target.matches(BLOCKS) ? target : target.closest(BLOCKS);
      if (block && inDirectionScope(block)) apply(block);
      if (changedTables && (target.tagName === "TABLE" || target.closest("thead"))) {
        const table = target.closest("table");
        if (table) changedTables.add(table);
      }
    }

    record.addedNodes?.forEach(node => {
      const element = node instanceof Element ? node : node.parentElement;
      if (!element) return;
      enqueueSubtree(element);
    });
  }

  let traversalQueue = [];
  let traversalHead = 0;
  let traversalPending = new WeakSet();
  let traversalScheduled = false;
  let approvalCheckPending = false;

  function enqueueSubtree(element) {
    if (!(element instanceof HTMLElement) || traversalPending.has(element)) return;
    traversalPending.add(element);
    traversalQueue.push(element);
    diagnostics.maxQueueDepth = Math.max(
      diagnostics.maxQueueDepth,
      traversalQueue.length - traversalHead
    );
    scheduleTraversal();
  }

  function scheduleTraversal() {
    if (traversalScheduled) return;
    traversalScheduled = true;
    setTimeout(processTraversalBatch, 16);
  }

  function processTraversalBatch() {
    traversalScheduled = false;
    const batchStartedAt = performance.now();
    let processed = 0;
    while (traversalHead < traversalQueue.length && processed < 64) {
      const element = traversalQueue[traversalHead++];
      traversalQueue[traversalHead - 1] = null;
      traversalPending.delete(element);
      processed += 1;
      if (!element?.isConnected) {
        diagnostics.skippedDetachedNodes += 1;
        continue;
      }
      const owningEditor = element.matches(EDITORS) ? element : element.closest(EDITORS);
      if (owningEditor) {
        scheduleEditorApply(owningEditor);
        diagnostics.skippedEditorDescendants += 1;
        continue;
      }
      if (element.matches(BLOCKS) && inDirectionScope(element)) apply(element);
      if (element.tagName === "TABLE") applyResponseTable(element);
      if (element.tagName === "BUTTON" && APPROVAL_ACTION_PATTERN.test(textFor(element).trim())) {
        approvalCheckPending = true;
      }
      Array.from(element.children).forEach(child => {
        if (child instanceof HTMLElement && !traversalPending.has(child)) {
          traversalPending.add(child);
          traversalQueue.push(child);
        }
      });
    }
    diagnostics.maxQueueDepth = Math.max(
      diagnostics.maxQueueDepth,
      traversalQueue.length - traversalHead
    );
    diagnostics.batchCount += 1;
    diagnostics.lastCandidateCount += processed;
    diagnostics.maxBatchMs = Math.max(
      diagnostics.maxBatchMs,
      Math.round((performance.now() - batchStartedAt) * 10) / 10
    );
    if (traversalHead < traversalQueue.length) {
      if (traversalHead >= 1024 && traversalHead * 2 >= traversalQueue.length) {
        traversalQueue = traversalQueue.slice(traversalHead);
        traversalHead = 0;
        diagnostics.queueCompactions += 1;
      }
      scheduleTraversal();
      return;
    }
    traversalQueue = [];
    traversalHead = 0;
    traversalPending = new WeakSet();
    if (approvalCheckPending) {
      approvalCheckPending = false;
      applyApprovalCards();
    }
    diagnostics.stage = "direction-running";
  }

  function refresh() {
    ensureStyle();
    diagnostics.refreshCount += 1;
    diagnostics.stage = "refresh-enqueueing";
    const collectionStartedAt = performance.now();
    const roots = document.querySelectorAll(`${CONTENT_AREAS},${ROOTS},${DOCUMENT_AREAS},${EDITORS},${RESPONSE_MARKDOWN}`);
    diagnostics.lastCandidateCount = 0;
    diagnostics.lastCollectionMs = Math.round((performance.now() - collectionStartedAt) * 10) / 10;
    roots.forEach(enqueueSubtree);
    diagnostics.stage = "refresh-traversing";
  }

  let burstGeneration = 0;
  function refreshBurst() {
    const generation = ++burstGeneration;
    setTimeout(() => {
      if (generation === burstGeneration) refresh();
    }, 0);
  }

  function startDirectionRuntime() {
    if (window.__bidiFixRuntimeStarted) {
      return window.__bidiFixDiagnosticsSnapshot();
    }
    const eventController = new AbortController();
    const eventOptions = { capture: true, signal: eventController.signal };
    window.__bidiFixEventController = eventController;

    document.addEventListener("input", event => {
      const editor = event.target instanceof Element ? event.target.closest(EDITORS) : null;
      if (editor) applyEditor(editor);
    }, eventOptions);
    document.addEventListener("click", event => {
      const target = event.target instanceof Element ? event.target : null;
      if (target?.closest("[role='dialog'],[role='alertdialog'],[data-testid*='approval'],[data-testid*='permission']")) {
        setTimeout(applyApprovalCards, 0);
      }
    }, eventOptions);
    document.addEventListener("visibilitychange", () => {
      if (!document.hidden) refreshBurst();
    }, { signal: eventController.signal });
    window.addEventListener("focus", refreshBurst, { signal: eventController.signal });
    window.addEventListener("popstate", refreshBurst, { signal: eventController.signal });

    window.__bidiFixObserver = new MutationObserver(records => {
      diagnostics.mutationCallbacks += 1;
      diagnostics.mutationRecords += records.length;
      const changedTables = new Set();
      records.forEach(record => applyMutation(record, changedTables));
      changedTables.forEach(applyResponseTable);
    });
    window.__bidiFixObserver.observe(document.documentElement, {
      childList: true,
      characterData: true,
      subtree: true
    });
    window.__bidiFixRuntimeStarted = true;
    diagnostics.stage = "direction-running";
    diagnostics.runtimeStartedAt = Date.now();
    return window.__bidiFixDiagnosticsSnapshot();
  }

  window.__bidiFixRefresh = refresh;
  window.__bidiFixRefreshBurst = refreshBurst;
  window.__bidiFixSetFont = setFont;
  window.__bidiFixStartDirection = startDirectionRuntime;
  window.__bidiFixBeginFontTransfer = beginFontTransfer;
  window.__bidiFixAppendFontChunk = appendFontChunk;
  window.__bidiFixFinishFontTransfer = finishFontTransfer;
  window.__bidiFixFontStatus = fontStatus;
  window.__bidiFixDirectionForTest = directionFor;
  window.__bidiFixTextForTest = textFor;
  window.__bidiFixApplyApprovalCardsForTest = applyApprovalCards;
  window.__bidiFixApplyMutationForTest = applyMutation;
  window.__bidiFixRenderInterval = null;
  window.__bidiFixDiagnosticsSnapshot = () => ({
    ...diagnostics,
    queuedNodeCount: traversalQueue.length - traversalHead,
    retainedQueueSlots: traversalQueue.length,
    pendingEditorCount: pendingEditors.size,
    now: Date.now()
  });
  window.__bidiFixVersion = VERSION;
  diagnostics.stage = "bootstrap-installed";
  return window.__bidiFixDiagnosticsSnapshot();
})();
"""#

    static func fontConfigurationSource(enabled: Bool) -> String {
        "window.__bidiFixSetFont?.(\(enabled ? "true" : "false"), \"\");"
    }

    static func javascriptString(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value]),
              let json = String(data: data, encoding: .utf8),
              json.count >= 2 else { return "\"\"" }
        return String(json.dropFirst().dropLast())
    }
}
