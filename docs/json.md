# Versioned JSON APIs

CellNib exposes deterministic, one-way JSON views for the public scene and
Markdown extraction APIs. The strings are compact JSON with stable object key
order and array order. Consumers should dispatch on the schema field and
reject schema identifiers they do not understand.

## Scene

Scene::to_json() returns a document with
"schema":"cellnib.scene.v1", canvas width and height, visible
elements in paint order, legend entries, and annotations. Each annotation
contains an element_index and source spans with one-based lines,
zero-based UTF-16 columns, and half-open endpoints.

The element kind values are line, arc, rectangle, circle, polygon,
and text. Numeric coordinates use the same default pixel coordinate system
as Scene::elements.

## Markdown

MarkdownDocument::to_json() returns
"schema":"cellnib.markdown.v1", lossless parts, and recognized blocks.
Text parts contain the original text. Diagram parts refer to a block by its
zero-based index. Blocks retain the language, information string,
attributes, body, raw fence, and both source spans.

## JavaScript

浏览器包导出 toSvg、parseJson、parseJsonWithSvgbobText 和
parseMarkdownJson。parseJson 的第二个参数可省略，省略时使用默认文字排版。
两个场景函数返回 cellnib.scene.v1，Markdown 函数返回
cellnib.markdown.v1。未闭合的 Markdown 围栏会返回带 Markdown schema
和 error 字段的对象。

## JavaScript helper

保留浏览器包的字符串导出后，可以从 `browser/sdk.mjs` 导入 `decodeSceneJson` 和 `decodeMarkdownJson`。helper 校验 `cellnib.scene.v1` 或 `cellnib.markdown.v1`，格式错误和 schema 不匹配抛出 `CellNibJsonError`。Markdown 解析失败仍返回带 `error` 字段的 v1 对象。
