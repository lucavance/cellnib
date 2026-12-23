import assert from "node:assert/strict";
import {
  parseJson,
  parseMarkdownJson,
  toSvg,
} from "../_build/js/release/build/browser/browser.js";
import {
  CellNibJsonError,
  decodeMarkdownJson,
  decodeSceneJson,
} from "../browser/sdk.mjs";

const scene = decodeSceneJson(parseJson("A-->B"));
assert.equal(scene.schema, "cellnib.scene.v1");
assert.equal(scene.elements.some((element) => element.kind === "line"), true);
assert.equal(scene.annotations.length, scene.elements.length);
assert.match(toSvg("A-->B"), /^<svg/);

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

console.log("JavaScript SDK helper checks passed");
