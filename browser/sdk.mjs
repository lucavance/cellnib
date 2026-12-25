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

function invalid(message) {
  throw new CellNibJsonError("invalid-value", message)
}

function renderOptions(options) {
  if (options === undefined) return { svgbobText: false, strictElements: false }
  if (!isObject(options)) invalid("Render options must be an object")
  for (const key of ["svgbobText", "strictElements"]) {
    if (options[key] !== undefined && typeof options[key] !== "boolean") {
      invalid("Invalid render option " + key)
    }
  }
  return {
    svgbobText: options.svgbobText ?? false,
    strictElements: options.strictElements ?? false,
  }
}

function isObject(value) {
  return value !== null && typeof value === "object" && !Array.isArray(value)
}

function integer(value) {
  return Number.isInteger(value)
}

function span(value, name) {
  if (!isObject(value) ||
      !integer(value.start_line) || value.start_line < 1 ||
      !integer(value.start_column) || value.start_column < 0 ||
      !integer(value.end_line) || value.end_line < value.start_line ||
      !integer(value.end_column) || value.end_column < 0) {
    invalid("Invalid source span at " + name)
  }
  if (value.start_line === value.end_line &&
      value.end_column <= value.start_column) {
    invalid("Empty source span at " + name)
  }
  return value
}

function array(value, name) {
  if (!Array.isArray(value)) invalid("Expected array at " + name)
  return value
}

function finiteNumber(value, name) {
  if (typeof value !== "number" || !Number.isFinite(value)) {
    invalid("Expected finite number at " + name)
  }
  return value
}

function validateElement(element, index) {
  if (!isObject(element) || typeof element.kind !== "string") {
    invalid("Invalid element at " + index)
  }
  switch (element.kind) {
    case "line":
      for (const key of ["x1", "y1", "x2", "y2"]) {
        finiteNumber(element[key], index + "." + key)
      }
      if (typeof element.dashed !== "boolean") invalid("Invalid line at " + index)
      if (element.marker !== null &&
          !["open", "large", "filled"].includes(element.marker)) {
        invalid("Invalid line marker at " + index)
      }
      break
    case "arc":
      for (const key of ["x1", "y1", "x2", "y2"]) {
        finiteNumber(element[key], index + "." + key)
      }
      if (!integer(element.radius) || element.radius < 0 ||
          typeof element.large !== "boolean" || typeof element.sweep !== "boolean") {
        invalid("Invalid arc at " + index)
      }
      break
    case "rectangle":
      for (const key of ["x", "y"]) finiteNumber(element[key], index + "." + key)
      for (const key of ["width", "height", "radius"]) {
        if (!integer(element[key]) || element[key] < 0) {
          invalid("Invalid rectangle at " + index)
        }
      }
      for (const key of ["dashed", "filled"]) {
        if (typeof element[key] !== "boolean") invalid("Invalid rectangle at " + index)
      }
      array(element.classes, index + ".classes")
      if (element.classes.some(value => typeof value !== "string")) {
        invalid("Invalid rectangle classes at " + index)
      }
      break
    case "circle":
      for (const key of ["cx", "cy"]) finiteNumber(element[key], index + "." + key)
      if (!integer(element.radius) || element.radius < 0 ||
          typeof element.filled !== "boolean") {
        invalid("Invalid circle at " + index)
      }
      array(element.classes, index + ".classes")
      if (element.classes.some(value => typeof value !== "string")) {
        invalid("Invalid circle classes at " + index)
      }
      break
    case "polygon":
      array(element.points, index + ".points")
      for (const [pointIndex, point] of element.points.entries()) {
        if (!isObject(point)) invalid("Invalid polygon point at " + index + "." + pointIndex)
        finiteNumber(point.x, index + "." + pointIndex + ".x")
        finiteNumber(point.y, index + "." + pointIndex + ".y")
      }
      break
    case "text":
      finiteNumber(element.x, index + ".x")
      finiteNumber(element.y, index + ".y")
      if (typeof element.text !== "string" || typeof element.preserve !== "boolean") {
        invalid("Invalid text at " + index)
      }
      break
    default:
      invalid("Unknown element kind at " + index)
  }
  return element
}

function decode(raw, schema) {
  let value
  try {
    value = JSON.parse(raw)
  } catch (error) {
    throw new CellNibJsonError("invalid-json", "Invalid JSON: " + error.message)
  }
  if (!value || typeof value !== "object" || value.schema !== schema) {
    throw new CellNibJsonError("schema-mismatch", "Expected " + schema + " JSON")
  }
  return value
}

export function decodeSceneJson(raw) {
  const value = decode(raw, "cellnib.scene.v1")
  if (!integer(value.width) || value.width < 0 ||
      !integer(value.height) || value.height < 0) {
    throw new CellNibJsonError("schema-mismatch", "Invalid scene dimensions")
  }
  array(value.elements, "elements").forEach(validateElement)
  array(value.legend, "legend").forEach((entry, index) => {
    if (!isObject(entry) || typeof entry.name !== "string" || typeof entry.body !== "string") {
      invalid("Invalid legend entry at " + index)
    }
  })
  array(value.annotations, "annotations").forEach((annotation, index) => {
    if (!isObject(annotation) || !integer(annotation.element_index) ||
        annotation.element_index < 0 || annotation.element_index >= value.elements.length) {
      invalid("Invalid annotation at " + index)
    }
    array(annotation.spans, "annotations." + index + ".spans")
      .forEach((item, spanIndex) => span(item, "annotations." + index + "." + spanIndex))
  })
  return value
}

export function decodeMarkdownJson(raw) {
  const value = decode(raw, "cellnib.markdown.v1")
  if (typeof value.error === "string") return value
  array(value.blocks, "blocks").forEach((block, index) => {
    if (!isObject(block) || !integer(block.index) || block.index !== index ||
        !["bob", "svgbob"].includes(block.language) ||
        ["info", "attributes", "body", "raw"].some(key => typeof block[key] !== "string")) {
      invalid("Invalid Markdown block at " + index)
    }
    span(block.span, "blocks." + index + ".span")
    span(block.body_span, "blocks." + index + ".body_span")
  })
  array(value.parts, "parts").forEach((part, index) => {
    if (!isObject(part) || typeof part.kind !== "string") {
      invalid("Invalid Markdown part at " + index)
    }
    if (part.kind === "text" && typeof part.text !== "string") {
      invalid("Invalid Markdown text at " + index)
    }
    if (part.kind === "diagram" &&
        (!integer(part.index) || part.index < 0 || part.index >= value.blocks.length)) {
      invalid("Invalid Markdown diagram at " + index)
    }
    if (part.kind !== "text" && part.kind !== "diagram") {
      invalid("Unknown Markdown part at " + index)
    }
  })
  return value
}

export function createCellNibClient(api) {
  if (!api || typeof api !== "object" ||
      typeof api.toSvgWithModes !== "function" ||
      typeof api.parseJsonWithModes !== "function" ||
      typeof api.parseMarkdownJson !== "function") {
    throw new CellNibJsonError("invalid-value", "Incomplete CellNib browser API")
  }
  return {
    renderSvg(input, options = {}) {
      const modes = renderOptions(options)
      return api.toSvgWithModes(
        input,
        modes.svgbobText,
        modes.strictElements,
      )
    },
    parseScene(input, options = {}) {
      const modes = renderOptions(options)
      return decodeSceneJson(api.parseJsonWithModes(
        input,
        modes.svgbobText,
        modes.strictElements,
      ))
    },
    parseMarkdown(markdown) {
      return decodeMarkdownJson(api.parseMarkdownJson(markdown))
    },
  }
}
