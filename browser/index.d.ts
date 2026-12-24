/** Render an ASCII or Unicode diagram to SVG. */
export function toSvg(input: string): string;

/** Render with explicit legacy-layout and strict-element switches. */
export function toSvgWithModes(
  input: string,
  svgbobText?: boolean,
  strictElements?: boolean,
): string;

/** Parse a diagram and return stable cellnib.scene.v1 JSON. */
export function parseJson(input: string, svgbobText?: boolean): string;

/** Parse a diagram with explicit layout and strict-element switches. */
export function parseJsonWithModes(
  input: string,
  svgbobText?: boolean,
  strictElements?: boolean,
): string;

/** Parse a diagram using the legacy Svgbob text layout. */
export function parseJsonWithSvgbobText(input: string): string;

/** Parse Markdown diagram fences and return stable cellnib.markdown.v1 JSON. */
export function parseMarkdownJson(markdown: string): string;

export type SceneMarker = "open" | "large" | "filled" | null;

export interface SourceSpan {
  start_line: number;
  start_column: number;
  end_line: number;
  end_column: number;
}

export interface PointJson {
  x: number;
  y: number;
}

export interface LineElementJson {
  kind: "line";
  x1: number;
  y1: number;
  x2: number;
  y2: number;
  dashed: boolean;
  marker: SceneMarker;
}

export interface ArcElementJson {
  kind: "arc";
  x1: number;
  y1: number;
  x2: number;
  y2: number;
  radius: number;
  large: boolean;
  sweep: boolean;
}

export interface RectangleElementJson {
  kind: "rectangle";
  x: number;
  y: number;
  width: number;
  height: number;
  radius: number;
  dashed: boolean;
  filled: boolean;
  classes: string[];
}

export interface CircleElementJson {
  kind: "circle";
  cx: number;
  cy: number;
  radius: number;
  filled: boolean;
  classes: string[];
}

export interface PolygonElementJson {
  kind: "polygon";
  points: PointJson[];
}

export interface TextElementJson {
  kind: "text";
  x: number;
  y: number;
  text: string;
  preserve: boolean;
}

export type SceneElementJson =
  | LineElementJson
  | ArcElementJson
  | RectangleElementJson
  | CircleElementJson
  | PolygonElementJson
  | TextElementJson;

export interface SceneAnnotationJson {
  element_index: number;
  spans: SourceSpan[];
}

export interface SceneLegendJson {
  name: string;
  body: string;
}

export interface SceneJsonV1 {
  schema: "cellnib.scene.v1";
  width: number;
  height: number;
  elements: SceneElementJson[];
  legend: SceneLegendJson[];
  annotations: SceneAnnotationJson[];
}

export interface MarkdownTextPartJson {
  kind: "text";
  text: string;
}

export interface MarkdownDiagramPartJson {
  kind: "diagram";
  index: number;
}

export interface MarkdownBlockJson {
  index: number;
  language: "bob" | "svgbob";
  info: string;
  attributes: string;
  body: string;
  raw: string;
  span: SourceSpan;
  body_span: SourceSpan;
}

export interface MarkdownDocumentJsonV1 {
  schema: "cellnib.markdown.v1";
  parts: Array<MarkdownTextPartJson | MarkdownDiagramPartJson>;
  blocks: MarkdownBlockJson[];
}

export interface MarkdownErrorJsonV1 {
  schema: "cellnib.markdown.v1";
  error: string;
}

export type MarkdownJsonV1 = MarkdownDocumentJsonV1 | MarkdownErrorJsonV1;

export type CellNibJsonErrorCode =
  | "invalid-json"
  | "schema-mismatch"
  | "invalid-value";

export class CellNibJsonError extends Error {
  readonly code: CellNibJsonErrorCode;
  constructor(code: CellNibJsonErrorCode, message: string);
}

/** Decode and validate a cellnib.scene.v1 string returned by parseJson. */
export function decodeSceneJson(raw: string): SceneJsonV1;

/** Decode and validate a cellnib.markdown.v1 string returned by parseMarkdownJson. */
export function decodeMarkdownJson(raw: string): MarkdownJsonV1;

export interface RenderOptions {
  svgbobText?: boolean;
  strictElements?: boolean;
}

export interface CellNibRawApi {
  toSvg(input: string): string;
  toSvgWithModes(
    input: string,
    svgbobText?: boolean,
    strictElements?: boolean,
  ): string;
  parseJson(input: string, svgbobText?: boolean): string;
  parseJsonWithModes(
    input: string,
    svgbobText?: boolean,
    strictElements?: boolean,
  ): string;
  parseMarkdownJson(markdown: string): string;
}

export interface CellNibClient {
  renderSvg(input: string, options?: RenderOptions): string;
  parseScene(input: string, options?: RenderOptions): SceneJsonV1;
  parseMarkdown(markdown: string): MarkdownJsonV1;
}

/** Create typed object wrappers around the generated browser exports. */
export function createCellNibClient(api: CellNibRawApi): CellNibClient;
