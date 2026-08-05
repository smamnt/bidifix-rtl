import Foundation

enum DirectionScript {
    static let source = #"""
(() => {
  const VERSION = "0.3.4";
  if (window.__bidiFixVersion === VERSION) {
    if (typeof window.__bidiFixRefreshBurst === "function") window.__bidiFixRefreshBurst();
    else window.__bidiFixRefresh?.();
    return "already-installed";
  }
  window.__bidiFixVersion = VERSION;
  window.__bidiFixObserver?.disconnect?.();
  window.__bidiFixEventController?.abort?.();

  const STYLE_ID = "bidifix-local-style";
  const ATTR = "data-bidifix-direction";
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
  const CONTENT_AREAS = "main,[role='main']";
  const DOCUMENT_AREAS = [
    "article",
    "[role='document']",
    "[data-testid*='artifact']",
    "[data-testid*='file-preview']",
    "[data-testid*='markdown-preview']",
    "[class*='artifact']",
    "[class*='file-preview']",
    "[class*='markdown-preview']",
    "[class*='markdown']",
    "[class*='prose']"
  ].join(",");
  const BLOCKS = "p,li,blockquote,h1,h2,h3,h4,h5,h6,td,th,dd,dt,figcaption,button,label,[role='button'],[role='heading'],[role='alert'],.whitespace-pre-wrap";
  const DOCUMENT_BLOCKS = "p,li,blockquote,h1,h2,h3,h4,h5,h6,td,th,dd,dt,figcaption,.whitespace-pre-wrap";

  const css = `
    [${ATTR}="rtl"] { direction: rtl !important; text-align: right !important; unicode-bidi: isolate !important; }
    [${ATTR}="ltr"] { direction: ltr !important; text-align: left !important; unicode-bidi: isolate !important; }
    [${EDITOR_ATTR}="rtl"], [${EDITOR_ATTR}="rtl"] > *, [${EDITOR_ATTR}="rtl"] p {
      direction: rtl !important; text-align: right !important; unicode-bidi: isolate !important;
    }
    [${EDITOR_ATTR}="ltr"], [${EDITOR_ATTR}="ltr"] > *, [${EDITOR_ATTR}="ltr"] p {
      direction: ltr !important; text-align: left !important; unicode-bidi: isolate !important;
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
    style.textContent = css;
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
    return element?.innerText || element?.textContent || "";
  }

  function apply(element) {
    if (!(element instanceof HTMLElement) || codeLike(element)) return;
    const direction = directionFor(textFor(element));
    if (direction) {
      element.setAttribute(ATTR, direction);
      element.setAttribute("dir", direction);
    } else {
      element.removeAttribute(ATTR);
      element.removeAttribute("dir");
    }
  }

  function applyEditor(editor) {
    if (!(editor instanceof HTMLElement)) return;
    const direction = directionFor(textFor(editor));
    if (direction) {
      editor.setAttribute(EDITOR_ATTR, direction);
      editor.setAttribute("dir", direction);
    } else {
      editor.removeAttribute(EDITOR_ATTR);
      editor.removeAttribute("dir");
    }
  }

  function inDirectionScope(element) {
    return Boolean(element.closest(`${CONTENT_AREAS},${DOCUMENT_AREAS},${ROOTS}`));
  }

  function applyMutation(record) {
    const target = record.target instanceof Element ? record.target : record.target?.parentElement;
    if (target) {
      const editor = target.closest(EDITORS);
      if (editor) applyEditor(editor);

      const block = target.matches(BLOCKS) ? target : target.closest(BLOCKS);
      if (block && inDirectionScope(block)) apply(block);
    }

    record.addedNodes?.forEach(node => {
      const element = node instanceof Element ? node : node.parentElement;
      if (!element) return;

      if (element.matches(EDITORS)) applyEditor(element);
      element.querySelectorAll?.(EDITORS).forEach(applyEditor);

      if (element.matches(BLOCKS) && inDirectionScope(element)) apply(element);
      element.querySelectorAll?.(BLOCKS).forEach(block => {
        if (inDirectionScope(block)) apply(block);
      });
    });
  }

  function refresh() {
    ensureStyle();
    document.querySelectorAll(ROOTS).forEach(root => {
      const blocks = Array.from(root.querySelectorAll(BLOCKS));
      apply(root);
      blocks.forEach(apply);
    });
    document.querySelectorAll(CONTENT_AREAS).forEach(area => {
      area.querySelectorAll(BLOCKS).forEach(apply);
    });
    document.querySelectorAll(DOCUMENT_AREAS).forEach(area => {
      if (area.matches(DOCUMENT_BLOCKS)) apply(area);
      area.querySelectorAll(DOCUMENT_BLOCKS).forEach(apply);
    });
    document.querySelectorAll(EDITORS).forEach(applyEditor);
  }

  let burstGeneration = 0;
  function refreshBurst() {
    const generation = ++burstGeneration;
    [0, 60, 180, 450, 900, 1600, 3000, 5000].forEach(delay => {
      setTimeout(() => {
        if (generation === burstGeneration) refresh();
      }, delay);
    });
  }

  let timer = null;
  const schedule = () => {
    if (timer !== null) return;
    timer = setTimeout(() => {
      timer = null;
      refresh();
    }, 80);
  };

  const eventController = new AbortController();
  const eventOptions = { capture: true, signal: eventController.signal };
  window.__bidiFixEventController = eventController;

  document.addEventListener("input", event => {
    const editor = event.target instanceof Element ? event.target.closest(EDITORS) : null;
    if (editor) applyEditor(editor);
    schedule();
  }, eventOptions);
  document.addEventListener("click", refreshBurst, eventOptions);
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) refreshBurst();
  }, { signal: eventController.signal });
  window.addEventListener("focus", refreshBurst, { signal: eventController.signal });
  window.addEventListener("popstate", refreshBurst, { signal: eventController.signal });

  window.__bidiFixObserver = new MutationObserver(records => {
    records.forEach(applyMutation);
    schedule();
  });
  window.__bidiFixObserver.observe(document.documentElement, { childList: true, characterData: true, subtree: true });

  window.__bidiFixRefresh = refresh;
  window.__bidiFixRefreshBurst = refreshBurst;
  window.__bidiFixDirectionForTest = directionFor;
  window.__bidiFixTextForTest = textFor;
  refreshBurst();
  return "installed";
})();
"""#
}
