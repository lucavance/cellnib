/** Render an ASCII or Unicode diagram to SVG. */
export function toSvg(input: string): string;

/** Parse a diagram and return stable cellnib.scene.v1 JSON. */
export function parseJson(input: string, svgbobText?: boolean): string;

/** Parse a diagram using the legacy Svgbob text layout. */
export function parseJsonWithSvgbobText(input: string): string;

/** Parse Markdown diagram fences and return stable cellnib.markdown.v1 JSON. */
export function parseMarkdownJson(markdown: string): string;
