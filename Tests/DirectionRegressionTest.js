const fs = require("fs");

const swiftSource = fs.readFileSync(process.argv[2], "utf8");
const match = swiftSource.match(/#\"\"\"\n([\s\S]*?)\n\"\"\"#/);
if (!match) throw new Error("Injected script not found");
const injectedSource = match[1];

class FakeElement {
  constructor(text = "") {
    this.innerText = text;
    this.textContent = text;
    this.children = [];
    this.parentElement = null;
    this.attributes = {};
    this.attributeWrites = 0;
  }
  querySelectorAll() { return []; }
  closest() { return null; }
  matches() { return false; }
  getAttribute(name) { return this.attributes[name] ?? null; }
  hasAttribute(name) { return Object.prototype.hasOwnProperty.call(this.attributes, name); }
  setAttribute(name, value) { this.attributes[name] = value; this.attributeWrites += 1; }
  removeAttribute(name) { delete this.attributes[name]; this.attributeWrites += 1; }
}
global.Element = FakeElement;
global.HTMLElement = FakeElement;
let observeMutations;
global.MutationObserver = class {
  constructor(callback) { observeMutations = callback; }
  observe() {}
};
global.window = { addEventListener() {} };
const scheduledCallbacks = [];
global.setTimeout = callback => { scheduledCallbacks.push(callback); return scheduledCallbacks.length; };
function flushTimers() {
  let turns = 0;
  while (scheduledCallbacks.length) {
    scheduledCallbacks.shift()();
    turns += 1;
    if (turns > 10_000) throw new Error("Injected script entered an unbounded timer loop");
  }
}
const editorVariables = {};
const capturedStyle = {
  textContent: "",
  sheet: {
    cssRules: [{
      selectorText: ":root",
      style: { setProperty(name, value) { editorVariables[name] = value; } }
    }]
  }
};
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
const startDirection = window.__bidiFixStartDirection;
const applyApprovalCards = window.__bidiFixApplyApprovalCardsForTest;
const applyMutation = window.__bidiFixApplyMutationForTest;
if (typeof directionFor !== "function") throw new Error("Direction test hook missing");
if (typeof textFor !== "function") throw new Error("Editor text test hook missing");
if (typeof refreshBurst !== "function") throw new Error("Startup refresh burst hook missing");
if (typeof startDirection !== "function") throw new Error("Staged direction startup hook missing");
if (typeof applyApprovalCards !== "function") throw new Error("Approval-card test hook missing");
if (typeof applyMutation !== "function") throw new Error("Mutation test hook missing");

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

startDirection();
refreshBurst();
flushTimers();
if (!capturedStyle.textContent.includes("unicode-bidi: isolate")) {
  throw new Error("RTL isolation CSS is missing");
}
if (capturedStyle.textContent.includes("unicode-bidi: plaintext")) {
  throw new Error("plaintext bidi mode reintroduced the first-English-word bug");
}

// Codex's assistant Markdown root may not be inside a known conversation
// container. The renderer still owns the paragraph's dir="auto".
const zonos = "Zonos سرویس ثبت اظهار گمرکی برای بستهٔ آمریکاست. Canada Post بسته را می‌رساند و Zonos اطلاعات کتاب‌ها را برای گمرک ثبت می‌کند، بررسی می‌کند عوارضی تعلق می‌گیرد یا نه و برای بسته یک شمارهٔ اظهار گمرکی می‌سازد. Canada Post برای ساخت برچسب آمریکا به همین شماره نیاز دارد.";
const responseMarker = "[data-markdown-text-style='assistant-message']";
const responseAttr = "data-bidifix-response-direction";
const responseRoot = new FakeElement();
responseRoot.isConnected = true;
const responseParagraph = (text, exclusion = "", assistant = true) => {
  const block = new FakeElement(text);
  block.isConnected = true;
  block.tagName = "P";
  block.parentElement = responseRoot;
  block.attributes.dir = "auto";
  block.matches = selector => selector.split(",").includes("p");
  block.closest = selector => {
    if (assistant && selector === responseMarker) return responseRoot;
    if (exclusion && selector.split(",").includes(exclusion)) return block;
    return null;
  };
  return block;
};
const zonosReply = responseParagraph(zonos);
const englishReply = responseParagraph("Canada Post delivers books.");
const userBubble = responseParagraph(zonos, "", false);
const excludedReply = responseParagraph(zonos, "[role='dialog']");
const codeInReply = responseParagraph(zonos, "[data-markdown-copy='code-block']");
const tableFixture = (labels, assistant = true) => {
  const table = new FakeElement();
  table.tagName = "TABLE";
  table.isConnected = true;
  table.attributes.dir = "auto";
  table.closest = selector => {
    if (selector === "table") return table;
    return assistant && selector === responseMarker ? responseRoot : null;
  };
  table.tHead = { rows: [{ cells: labels.map(label => new FakeElement(label)) }] };
  return table;
};
const persianLabels = ["شاخص", "دوره قبل", "دوره اخیر", "تغییر"];
const persianTable = tableFixture(persianLabels);
const englishTable = tableFixture(["Metric", "Previous", "Recent", "Change"]);
const unrelatedTable = tableFixture(persianLabels, false);
const tableAttr = "data-bidifix-table-direction";
responseRoot.children = [zonosReply, englishReply, userBubble, excludedReply, codeInReply, persianTable, englishTable, unrelatedTable];
document.querySelectorAll = selector => selector.includes(responseMarker) ? [responseRoot] : [];
refreshBurst();
flushTimers();
if (zonosReply.getAttribute(responseAttr) !== "rtl" || zonosReply.getAttribute("dir") !== "auto") {
  throw new Error("Zonos reply did not receive RTL without rewriting Codex's dir");
}
if (!capturedStyle.textContent.includes(`${responseMarker} table[${tableAttr}="rtl"]`) ||
    persianTable.getAttribute(tableAttr) !== "rtl" || persianTable.getAttribute("dir") !== "auto" ||
    persianTable.tHead.rows[0].cells.map(cell => cell.textContent).join("|") !== persianLabels.join("|")) {
  throw new Error("The Persian reply table did not keep all four headers while applying RTL layout");
}
if (englishTable.attributeWrites || unrelatedTable.attributeWrites) {
  throw new Error("Table RTL leaked into English or non-reply content");
}
persianTable.tHead.rows[0].cells = englishTable.tHead.rows[0].cells;
observeMutations([{ target: persianTable, addedNodes: [] }]);
if (persianTable.hasAttribute(tableAttr)) throw new Error("Changed table headers did not reset the column direction");
for (const unchanged of [englishReply, userBubble]) {
  if (unchanged.attributeWrites || unchanged.getAttribute("dir") !== "auto") {
    throw new Error("The reply-only override changed a user or English paragraph");
  }
}
for (const excluded of [excludedReply, codeInReply]) {
  if (excluded.hasAttribute(responseAttr)) throw new Error("Reply styling leaked into a dialog or code block");
}
if (!capturedStyle.textContent.includes(`${responseMarker} p[${responseAttr}="rtl"]`)) {
  throw new Error("The reply-only styling is not scoped to Codex assistant Markdown");
}
const inlineLink = new FakeElement("Canada Post");
inlineLink.parentElement = zonosReply;
inlineLink.closest = selector => selector.split(",").includes("p") ? zonosReply : null;
const replyWrites = zonosReply.attributeWrites;
applyMutation({ target: inlineLink, addedNodes: [] });
if (zonosReply.attributeWrites !== replyWrites) throw new Error("Unchanged reply was written again");
zonosReply.textContent = "Canada Post delivers books.";
applyMutation({ target: inlineLink, addedNodes: [] });
if (zonosReply.hasAttribute(responseAttr) || zonosReply.getAttribute("dir") !== "auto") {
  throw new Error("The reply override was not cleared after the paragraph became English");
}
document.querySelectorAll = () => [];

for (const selector of ["[role='dialog']", "[role='alertdialog']", "[data-testid*='approval']", "[data-testid*='permission']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Approval selector missing: ${selector}`);
}
for (const approvalPattern of ["APPROVAL_ACTION_PATTERN", "approvalCardFor", "applyApprovalCards", "actionCount >= 2", "collectRegions", "regions.forEach(apply)"]) {
  if (!injectedSource.includes(approvalPattern)) throw new Error(`Current approval-card detection missing: ${approvalPattern}`);
}

const body = new FakeElement("می‌توانم این فرمان را اجرا کنم؟");
const header = new FakeElement("Ask permission");
const deny = new FakeElement("Deny");
const allow = new FakeElement("Allow once");
const actionRow = new FakeElement("Deny Allow once");
const card = new FakeElement("Ask permission می‌توانم این فرمان را اجرا کنم؟ Deny Allow once");
deny.parentElement = actionRow;
allow.parentElement = actionRow;
actionRow.parentElement = card;
card.children = [header, body, actionRow];
actionRow.children = [deny, allow];
card.querySelectorAll = selector => selector === "button" ? [deny, allow] : [header, body, deny, allow];
actionRow.querySelectorAll = selector => selector === "button" ? [deny, allow] : [deny, allow];
document.querySelectorAll = selector => selector === "button" ? [deny, allow] : [];
applyApprovalCards();
if (body.attributes.dir !== "rtl") throw new Error("Persian approval text was not made RTL");
if (header.attributes.dir !== "ltr" || allow.attributes.dir !== "ltr" || deny.attributes.dir !== "ltr") {
  throw new Error("English approval controls must remain LTR");
}
const writesAfterFirstApprovalPass = [header, body, deny, allow].reduce((sum, item) => sum + item.attributeWrites, 0);
applyApprovalCards();
const writesAfterSecondApprovalPass = [header, body, deny, allow].reduce((sum, item) => sum + item.attributeWrites, 0);
if (writesAfterSecondApprovalPass !== writesAfterFirstApprovalPass) {
  throw new Error("Unchanged direction attributes were written again and can trigger a renderer feedback loop");
}
for (const selector of ["#prompt-textarea", ".ProseMirror", "[data-lexical-editor='true']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Composer selector missing: ${selector}`);
}
const pastedEditor = new FakeElement("متن فارسی https://example.com/path");
const editorChild = new FakeElement("متن فارسی");
const generatedLink = new FakeElement("https://example.com/path");
pastedEditor.matches = selector => selector.includes("#prompt-textarea");
pastedEditor.closest = selector => selector.includes("#prompt-textarea") ? pastedEditor : null;
editorChild.closest = selector => selector.includes("#prompt-textarea") ? pastedEditor : null;
generatedLink.closest = selector => selector.includes("#prompt-textarea") ? pastedEditor : null;
const beforePasteDirectionWrites = window.__bidiFixDiagnosticsSnapshot().directionWrites;
for (let index = 0; index < 1_000; index += 1) {
  applyMutation({ target: editorChild, addedNodes: [generatedLink] });
}
if (pastedEditor.hasAttribute("dir") || pastedEditor.hasAttribute("data-bidifix-editor-direction")) {
  throw new Error("Paste handling wrote direction attributes into ChatGPT's managed editor");
}
if (editorChild.attributeWrites || generatedLink.attributeWrites) {
  throw new Error("Paste-generated editor descendants were mutated and can trigger a React feedback loop");
}
flushTimers();
if (editorVariables["--bidifix-editor-direction"] !== "rtl" || editorVariables["--bidifix-editor-alignment"] !== "right") {
  throw new Error("Pasted Persian composer direction was not applied through the private stylesheet");
}
const pasteDiagnostics = window.__bidiFixDiagnosticsSnapshot();
if (pasteDiagnostics.editorMutationSchedules !== 1 || pasteDiagnostics.editorMutationCoalesces !== 999) {
  throw new Error(`Paste mutation burst was not coalesced: ${JSON.stringify(pasteDiagnostics)}`);
}
if (pasteDiagnostics.editorStyleWrites !== 1 || pasteDiagnostics.directionWrites !== beforePasteDirectionWrites) {
  throw new Error(`Paste handling caused repeated direction writes: ${JSON.stringify(pasteDiagnostics)}`);
}
for (const selector of ["main", "[role='main']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Main content selector missing: ${selector}`);
}
if (!injectedSource.includes('p,ol,ul,li,blockquote')) {
  throw new Error("List containers are missing from direction blocks");
}
for (const listRule of ['ol[${ATTR}="rtl"]', 'ul[${ATTR}="rtl"]', "padding-right: 1.5rem"]) {
  if (!injectedSource.includes(listRule)) throw new Error(`RTL list layout rule missing: ${listRule}`);
}
for (const selector of ["article", "[role='document']", "[data-testid*='artifact']", "[data-testid*='file-preview']", "[data-testid*='markdown-preview']"]) {
  if (!injectedSource.includes(selector)) throw new Error(`Document viewer selector missing: ${selector}`);
}
for (const unsafeSelector of ["[class*='prose']", "[class*='markdown']", "[class*='artifact']", "[class*='file-preview']"]) {
  if (injectedSource.includes(unsafeSelector)) throw new Error(`Unbounded preview selector returned: ${unsafeSelector}`);
}
if (!injectedSource.includes("${CONTENT_AREAS},${DOCUMENT_AREAS},${ROOTS}")) {
  throw new Error("Document and artifact viewers are not included in direction scope");
}
if (!injectedSource.includes("records.forEach(record => applyMutation(record, changedTables))")) {
  throw new Error("Streaming mutations are not processed immediately");
}
for (const performancePattern of ["traversalQueue", "processed < 64", "scheduleTraversal()", "enqueueSubtree(element)", "roots.forEach(enqueueSubtree)"] ) {
  if (!injectedSource.includes(performancePattern)) throw new Error(`Incremental traversal contract missing: ${performancePattern}`);
}
for (const memorySafetyPattern of [
  "traversalQueue[traversalHead - 1] = null",
  "traversalPending.delete(element)",
  "traversalQueue.slice(traversalHead)",
  "retainedQueueSlots: traversalQueue.length",
  "pendingEditorCount: pendingEditors.size",
  "scheduleEditorApply(editor);",
  "rootRule.style.setProperty(\"--bidifix-editor-direction\"",
  "element.getAttribute(ATTR) !== direction"
]) {
  if (!injectedSource.includes(memorySafetyPattern)) throw new Error(`Renderer memory guard missing: ${memorySafetyPattern}`);
}
if (injectedSource.includes("traversalSeen")) {
  throw new Error("Lifetime-wide traversalSeen set can retain stale queue state");
}
if (injectedSource.includes("element?.innerText")) {
  throw new Error("Layout-forcing innerText must not be used while scanning ChatGPT");
}
for (const unsafeEditorWrite of [
  "editor.setAttribute(EDITOR_ATTR",
  "editor.setAttribute(\"dir\"",
  "[${EDITOR_ATTR}=\"rtl\"]"
]) {
  if (injectedSource.includes(unsafeEditorWrite)) throw new Error(`React-managed editor write returned: ${unsafeEditorWrite}`);
}
if (injectedSource.includes("clearTimeout(timer)")) {
  throw new Error("Streaming direction updates were changed back to trailing debounce");
}
for (const trigger of ["refreshBurst();", 'addEventListener("focus", refreshBurst', 'addEventListener("popstate", refreshBurst']) {
  if (!injectedSource.includes(trigger)) throw new Error(`Automatic refresh trigger missing: ${trigger}`);
}
for (const forbiddenHotLoop of ["setInterval?.(() =>", "refreshAfterRender()", "attributes: true", 'addEventListener("click", refreshBurst']) {
  if (injectedSource.includes(forbiddenHotLoop)) throw new Error(`Renderer-freezing refresh loop returned: ${forbiddenHotLoop}`);
}
for (const nestedScan of ["root.querySelectorAll(BLOCKS)", "area.querySelectorAll(BLOCKS)", "area.querySelectorAll(DOCUMENT_BLOCKS)"]) {
  if (injectedSource.includes(nestedScan)) throw new Error(`Nested whole-document scan returned: ${nestedScan}`);
}
for (const synchronousSubtreeScan of ["document.querySelectorAll(BLOCKS)", "element.querySelectorAll?.(BLOCKS)", "element.querySelectorAll?.(EDITORS)"]) {
  if (injectedSource.includes(synchronousSubtreeScan)) throw new Error(`Synchronous subtree scan returned: ${synchronousSubtreeScan}`);
}

console.log("Direction and approval regressions: OK");
