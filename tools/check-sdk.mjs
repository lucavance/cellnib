import assert from "node:assert/strict";
import {
  parseJson,
  parseJsonWithModes,
  parseJsonWithSvgbobText,
  parseMarkdownJson,
  toSvg,
  toSvgWithModes,
} from "../_build/js/release/build/browser/browser.js";
import {
  CellNibJsonError,
  createCellNibClient,
  decodeMarkdownJson,
  decodeSceneJson,
} from "../browser/sdk.mjs";

const scene = decodeSceneJson(parseJson("A-->B"));
assert.equal(scene.schema, "cellnib.scene.v1");
assert.equal(scene.elements.some((element) => element.kind === "line"), true);
assert.equal(scene.annotations.length, scene.elements.length);
assert.match(toSvg("A-->B"), /^<svg/);
assert.match(toSvgWithModes("a_b", true, true), /^<svg/);
const strict = decodeSceneJson(parseJsonWithModes("┌─┐\n└┬┘\n │\n o", true, true));
assert.equal(strict.schema, "cellnib.scene.v1");
assert.ok(strict.elements.length > 2);

const legacy = decodeSceneJson(parseJsonWithSvgbobText("é-Z"));
assert.equal(legacy.elements[0].text, "éZ");
assert.deepEqual(legacy.annotations[0].spans.map(s => [s.start_column, s.end_column]), [[0, 1], [2, 3]]);

const markdown = decodeMarkdownJson(parseMarkdownJson("before\n```bob\nA-->B\n```"));
assert.equal(markdown.schema, "cellnib.markdown.v1");
assert.equal("blocks" in markdown && markdown.blocks.length, 1);

const error = decodeMarkdownJson(parseMarkdownJson("```bob\nA-->B"));
assert.equal("error" in error, true);

assert.throws(() => decodeSceneJson("{}"), (value) => {
  return value instanceof CellNibJsonError && value.code === "schema-mismatch";
});
assert.throws(() => decodeSceneJson("{"), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-json";
});
assert.throws(() => decodeSceneJson(JSON.stringify({
  schema: "cellnib.scene.v1",
  width: 1,
  height: 1,
  elements: [{ kind: "unknown" }],
  legend: [],
  annotations: [],
})), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-value";
});

const client = createCellNibClient(await import("../_build/js/release/build/browser/browser.js"));
assert.match(client.renderSvg("A-->B"), /^<svg/);
assert.equal(client.parseScene("A-->B").schema, "cellnib.scene.v1");
const fence = String.fromCharCode(96).repeat(3);
assert.equal(client.parseMarkdown(fence + "bob\nA-->B\n" + fence).blocks.length, 1);
assert.throws(() => client.renderSvg("A-->B", { strictElements: "true" }), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-value";
});
assert.throws(() => client.parseScene("A-->B", null), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-value";
});

assert.throws(() => decodeSceneJson(JSON.stringify({
  schema: "cellnib.scene.v1",
  width: 1,
  height: 1,
  elements: [],
  legend: [],
  annotations: [{ element_index: 0, spans: [{ start_line: 0, start_column: 0, end_line: 1, end_column: 1 }] }],
})), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-value";
});
assert.throws(() => decodeMarkdownJson(JSON.stringify({
  schema: "cellnib.markdown.v1",
  blocks: [{ index: 0, language: "bob" }],
  parts: [],
})), (value) => {
  return value instanceof CellNibJsonError && value.code === "invalid-value";
});

console.log("JavaScript SDK helper checks passed");
