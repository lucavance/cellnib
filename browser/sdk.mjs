/**
 * Type-safe runtime helpers for the JSON strings exported by browser.js.
 * The generated MoonBit module intentionally remains string-based so existing
 * callers keep the same ABI.
 */

export class CellNibJsonError extends Error {
  constructor(code, message) {
    super(message)
    this.name = "CellNibJsonError"
    this.code = code
  }
}

function decode(raw, schema) {
  let value
  try {
    value = JSON.parse(raw)
  } catch (error) {
    throw new CellNibJsonError("invalid-json", `Invalid JSON: ${error.message}`)
  }
  if (!value || typeof value !== "object" || value.schema !== schema) {
    throw new CellNibJsonError(
      "schema-mismatch",
      `Expected ${schema} JSON`,
    )
  }
  return value
}

export function decodeSceneJson(raw) {
  const value = decode(raw, "cellnib.scene.v1")
  if (!Array.isArray(value.elements) || !Array.isArray(value.annotations)) {
    throw new CellNibJsonError("schema-mismatch", "Invalid scene arrays")
  }
  return value
}

export function decodeMarkdownJson(raw) {
  const value = decode(raw, "cellnib.markdown.v1")
  if (typeof value.error === "string") return value
  if (!Array.isArray(value.parts) || !Array.isArray(value.blocks)) {
    throw new CellNibJsonError("schema-mismatch", "Invalid Markdown arrays")
  }
  return value
}
