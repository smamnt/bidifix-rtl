const fs = require("fs");

const swiftSource = fs.readFileSync(process.argv[2], "utf8");
const match = swiftSource.match(/#\"\"\"\n([\s\S]*?)\n\"\"\"#/);
if (!match) throw new Error("Injected script not found");
const injectedSource = match[1];

class FakeElement {}
global.Element = FakeElement;
global.HTMLElement = FakeElement;
global.MutationObserver = class { observe() {} };
global.window = { addEventListener() {} };
global.setTimeout = callback => { callback(); return 1; };
const capturedStyle = { textContent: "" };
global.document = {
  head: { appendChild() {} },
  documentElement: {},
  getElementById() { return capturedStyle; },
  createElement() { return capturedStyle; },
  querySelectorAll() { return []; },
  addEventListener() {}
};

new Function(injectedSource)();
const directionFor = window.__bidiFixDirectionForTest;
const textFor = window.__bidiFixTextForTest;
const refreshBurst = window.__bidiFixRefreshBurst;
if (typeof directionFor !== "function") throw new Error("Direction test hook missing");
if (typeof textFor !== "function") throw new Error("Editor text test hook missing");
if (typeof refreshBurst !== "function") throw new Error("Startup refresh burst hook missing");

const cases = [
  ["ChatGPT لطفاً این کار را ادامه بده", "rtl"],
  ["GitHub یک ابزار مدیریت کد است", "rtl"],
  ["Commit محلی با موفقیت ساخته شد و ایمیل شخصی با آدرس ناشناس GitHub جایگزین شد", "rtl"],
  ["Brand Brief هویت بصری HAST", "rtl"],
  ["HAST جایگاه", "rtl"],
  ["سلام ChatGPT", "rtl"],
  ["ChatGPT can answer this question in English", "ltr"],
  ["The Persian word سلام means hello", "ltr"]
];

for (const [text, expected] of cases) {
  const actual = directionFor(text);
  if (actual !== expected) {
    throw new Error(`Direction mismatch for ${JSON.stringify(text)}: expected ${expected}, got ${actual}`);
  }
}

const liveTextarea = {
  tagName: "TEXTAREA",
  value: "ChatGPT لطفاً این کار را ادامه بده",
  innerText: "",
  textContent: ""
};
if (directionFor(textFor(liveTextarea)) !== "rtl") {
  throw new Error("Live textarea value was not detected as RTL");
}

if (!capturedStyle.textContent.includes("unicode-bidi: isolate")) {
  throw new Error("RTL isolation CSS is missing");
}
if (capturedStyle.textContent.includes("unicode-bidi: plaintext")) {
  throw new Error("plaintext bidi mode reintroduced the first-English-word bug");
}
for (const selector of ["[role='dialog']", "[role='alertdialog']", "[data-testid*='approval']", "[data-testid*='permission']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Approval selector missing: ${selector}`);
}
for (const selector of ["#prompt-textarea", ".ProseMirror", "[data-lexical-editor='true']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Composer selector missing: ${selector}`);
}
for (const selector of ["main", "[role='main']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Main content selector missing: ${selector}`);
}
if (!injectedSource.includes("document.querySelectorAll(CONTENT_AREAS)")) {
  throw new Error("Main conversation content is not refreshed");
}
if (!injectedSource.includes('p,ol,ul,li,blockquote')) {
  throw new Error("List containers are missing from direction blocks");
}
for (const listRule of ['ol[${ATTR}="rtl"]', 'ul[${ATTR}="rtl"]', "padding-right: 1.5rem"]) {
  if (!injectedSource.includes(listRule)) throw new Error(`RTL list layout rule missing: ${listRule}`);
}
for (const selector of ["article", "[role='document']", "[data-testid*='artifact']", "[data-testid*='file-preview']", "[class*='markdown']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Document viewer selector missing: ${selector}`);
}
if (!injectedSource.includes("document.querySelectorAll(DOCUMENT_AREAS)")) {
  throw new Error("Document and artifact viewers are not refreshed");
}
if (!injectedSource.includes("records.forEach(applyMutation)")) {
  throw new Error("Streaming mutations are not processed immediately");
}
if (injectedSource.includes("clearTimeout(timer)")) {
  throw new Error("Streaming direction updates were changed back to trailing debounce");
}
for (const trigger of ["refreshBurst();", 'addEventListener("click", refreshBurst', 'addEventListener("focus", refreshBurst', 'addEventListener("popstate", refreshBurst']) {
  if (!injectedSource.includes(trigger)) throw new Error(`Automatic refresh trigger missing: ${trigger}`);
}
for (const renderTrigger of ["refreshAfterRender()", "attributes: true", "__bidiFixRenderInterval", "requestAnimationFrame"]) {
  if (!injectedSource.includes(renderTrigger)) throw new Error(`Render-independent refresh missing: ${renderTrigger}`);
}

console.log("Direction and approval regressions: OK");
