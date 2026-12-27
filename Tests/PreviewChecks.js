// Run with node Tests/PreviewChecks.js. No browser, network or account required.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const read = path => fs.readFileSync(__dirname + "/../" + path, "utf8");
const script = read("docs/preview.html").split("<script>")[1].split("</script>")[0];
const timers = [];
const element = () => ({
  dataset: {}, classList: { add() {}, remove() {} },
  addEventListener(type, callback) { this[type] = callback; },
  querySelectorAll() { return []; }
});
const action = element(), preset = element();
const document = {
  getElementById: element,
  querySelectorAll(selector) {
    if (selector === "[data-act]") return [action];
    if (selector === "#presetSeg button") return [preset];
    return [];
  }
};
const context = vm.createContext({
  document, structuredClone, clearTimeout() {},
  setTimeout(callback) { timers.push(callback); }
});
const run = code => vm.runInContext(code, context);
run(script);
function tap(act, key) {
  action.dataset = {act, key};
  action.click({stopPropagation() {}});
}
function select(name) {
  preset.dataset.preset = name;
  preset.click();
}
const design = read("ios-spike/Design.swift");
assert.ok(design.includes(run('shortcuts.slice(0,4).map(row => row[0]).join(",")')));
for (const name of run("Object.keys(PRESETS)")) {
  select(name);
  for (const page of ["control", "info", "profile"]) {
    assert.doesNotMatch(run(`buildPhone("${page}", "")`), /undefined|NaN/);
  }
  for (const [key, title] of [["空调组", "车内温度"], ["充电组", "电池电量"]]) {
    assert.ok(design.includes('"' + title + '"'));
    const card = run("renderControlScreen()").split('<button class="card summary-card"')
      .slice(1).map(part => part.split("</button>")[0]).find(part => part.includes(title));
    assert.ok(card?.includes(`data-act="sheet" data-key="${key}"`));
    tap("sheet", key);
    assert.ok(run("renderSheet()").includes(key));
  }
}
select("locked");
tap("sheet", "空调组");
tap("tempUp");
assert.equal(run("state.climate.targetTempC"), 23);
assert.equal(run("state.climate.active"), false);
tap("toggleLock");
tap("sync");
select("winter");
timers.forEach(callback => callback());
assert.equal(run("JSON.stringify(state) === JSON.stringify(PRESETS.winter)"), true);
assert.equal(run("lockPending || syncing"), false);
console.log("Offline preview checks passed");
