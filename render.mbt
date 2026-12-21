// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and
// crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Merge grid strokes and write SVG directly.

///|
/// Renders an ASCII or Unicode box diagram with orthogonal and diagonal strokes, junctions,
/// arrows, rounded corners, dashed strokes, pointer markers and text. Coordinates use Svgbob's default 8 × 16 pixel cells.
///
/// ```mbt check
/// test {
///   assert_true(@cellnib.to_svg("-->").contains("<polygon"))
/// }
/// ```
pub fn to_svg(input : String) -> String {
  render(input).svg
}

///|
/// Render a diagram as a compact SVG string. Newlines used only to format the
/// serializer output are removed. Text spaces, geometry, and CSS values are
/// preserved.
pub fn to_svg_compressed(input : String) -> String {
  compact_svg(to_svg(input))
}

///|
fn compact_svg(svg : String) -> String {
  let out = StringBuilder(capacity=svg.length())
  for ch in svg {
    if ch is ('\n' | '\r') {
      continue
    }
    out.write_char(ch)
  }
  out.to_string()
}

///|
/// The standalone SVG and the intrinsic size of its canvas in pixels.
pub struct Diagram {
  svg : String
  width : Int32
  height : Int32
}

///|
/// Renders once and returns both the SVG and its dimensions for preview clients.
pub fn render(input : String) -> Diagram {
  let scene = parse(input)
  { svg: scene.to_svg(), width: scene.width, height: scene.height, }
}

///|
/// Render with configurable presentation and an intrinsic canvas.
pub fn to_svg_with_settings(input : String, settings : Settings) -> String {
  parse(input).to_svg(settings~)
}

///|
/// Set the viewport in pixels. Geometry still uses the configured scale.
pub fn to_svg_with_override_size(
  input : String,
  settings : Settings,
  width : Double,
  height : Double,
) -> String {
  parse(input).to_svg(settings~, width~, height~)
}

///|
/// Render a parsed drawing again without recognizing its cells a second time.
/// Width and height override the viewport in pixels independently. Only
/// settings.scale changes the geometry, relative to a default cell width of 8.
///
/// ```mbt check
/// test {
///   let drawing = @cellnib.parse("-->")
///   let small = { ..@cellnib.Settings::default(), scale: 4.0, }
///   assert_eq(
///     drawing.to_svg(settings=small),
///     @cellnib.to_svg_with_settings("-->", small),
///   )
///   assert_true(drawing.to_svg(width=100.0).contains("width=\"100\""))
/// }
/// ```
pub fn Scene::to_svg(
  self : Scene,
  settings~ : Settings = Settings::default(),
  width? : Double,
  height? : Double,
) -> String {
  let width = width.unwrap_or(settings.px(self.width))
  let height = height.unwrap_or(settings.px(self.height))
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\{width}\" height=\"\{height}\" class=\"cellnib\">\n",
  )
  let extra_markers = self.extra_markers
  if settings.include_styles {
    settings.write_styles(self.legend, out, extra_markers~)
  }
  if settings.include_defs {
    write_marker_defs(out, extra_markers~)
  }
  if settings.include_backdrop {
    out.write_string(
      "<rect class=\"backdrop\" width=\"100%\" height=\"100%\"/>\n",
    )
  }
  for element in self.elements {
    element.write_svg(settings, out)
  }
  out.write_string("</svg>")
  out.to_string()
}

///|
fn write_line(
  out : Array[Fragment],
  x1 : Int32,
  y1 : Int32,
  x2 : Int32,
  y2 : Int32,
  style~ : Stroke = Solid,
) -> Unit {
  out.push(Segment((x1, y1), (x2, y2), style))
}

///|
fn write_arrow(
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  right~ : Bool,
  filled~ : Bool,
  outlined~ : Bool,
) -> Unit {
  let base = if right { x * CellWidth } else { (x + 1) * CellWidth }
  let tip = if right { (x + 1) * CellWidth } else { x * CellWidth }
  let center = y * CellHeight + CellHeight / 2
  let top = center - CellHeight / 4
  let bottom = center + CellHeight / 4
  if filled {
    out.push(Triangle((base, top), (tip, center), (base, bottom)))
  }
  if outlined {
    write_line(out, base, top, tip, center)
    write_line(out, tip, center, base, bottom)
  }
}

///|
fn write_xml_char(out : StringBuilder, ch : Char) -> Unit {
  match ch {
    '&' => out.write_string("&amp;")
    '<' => out.write_string("&lt;")
    '>' => out.write_string("&gt;")
    _ if ch < ' ' || ch == '\uFFFE' || ch == '\uFFFF' =>
      out.write_char('\uFFFD')
    _ => out.write_char(ch)
  }
}
