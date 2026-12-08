// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and
// crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Merge orthogonal strokes in the grid and write SVG directly.

///|
/// Renders an ASCII diagram with horizontal and vertical strokes, junctions,
/// right arrows and text. Coordinates use Svgbob's default 8 × 16 pixel cells.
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
/// The standalone SVG and the intrinsic size of its canvas in pixels.
pub struct Diagram {
  svg : String
  width : Int32
  height : Int32
}

///|
/// Renders once and returns both the SVG and its dimensions for preview clients.
pub fn render(input : String) -> Diagram {
  let grid = Grid::from_text(input)
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\{grid.width}\" height=\"\{grid.height}\">\n",
  )
  out.write_string(
    "<rect class=\"backdrop\" width=\"100%\" height=\"100%\" fill=\"white\"/>\n",
  )
  out.write_string(
    "<g stroke=\"black\" stroke-width=\"2\" stroke-linecap=\"round\" fill=\"black\" font-family=\"Iosevka Fixed, monospace\" font-size=\"14\">\n",
  )
  for y, row in grid.rows {
    let mut x = 0
    while x < row.length() {
      match grid.mark(x, y) {
        Label => {
          let start = x
          out.write_string(
            "<text x=\"\{start * CellWidth + 2}\" y=\"\{y * CellHeight + 12}\" stroke=\"none\">",
          )
          while grid.mark(x, y) is Label {
            write_xml_char(out, row[x])
            x += 1
          }
          out.write_string("</text>\n")
          continue
        }
        Horizontal => grid.write_stroke(out, x, y, '-')
        Vertical => grid.write_stroke(out, x, y, '|')
        Join => {
          grid.write_stroke(out, x, y, '-')
          grid.write_stroke(out, x, y, '|')
        }
        RightArrow(filled~, outlined~) =>
          write_arrow(out, x, y, filled~, outlined~)
        Space => ()
      }
      x += 1
    }
  }
  out.write_string("</g>\n</svg>")
  { svg: out.to_string(), width: grid.width, height: grid.height, }
}

///|
/// Emit each run from its first cell. A '+' ends at its center, while a
/// standalone dash or bar fills its cell from boundary to boundary.
fn Grid::write_stroke(
  self : Grid,
  out : StringBuilder,
  x : Int32,
  y : Int32,
  stroke : Char,
) -> Unit {
  let (dx, dy) = if stroke == '-' { (1, 0) } else { (0, 1) }
  if connects(self.at(x - dx, y - dy), stroke) {
    return
  }
  let mut end_x = x
  let mut end_y = y
  while connects(self.at(end_x + dx, end_y + dy), stroke) {
    end_x += dx
    end_y += dy
  }
  let half_w = CellWidth / 2
  let half_h = CellHeight / 2
  let mut x1 = x * CellWidth + half_w
  let mut y1 = y * CellHeight + half_h
  let mut x2 = end_x * CellWidth + half_w
  let mut y2 = end_y * CellHeight + half_h
  if self.at(x, y) != '+' {
    x1 -= dx * half_w
    y1 -= dy * half_h
  }
  if self.at(end_x, end_y) != '+' {
    x2 += dx * half_w
    y2 += dy * half_h
  }
  if x1 != x2 || y1 != y2 {
    write_line(out, x1, y1, x2, y2)
  }
}

///|
fn write_line(
  out : StringBuilder,
  x1 : Int32,
  y1 : Int32,
  x2 : Int32,
  y2 : Int32,
) -> Unit {
  out.write_string(
    "<line x1=\"\{x1}\" y1=\"\{y1}\" x2=\"\{x2}\" y2=\"\{y2}\"/>\n",
  )
}

///|
fn write_arrow(
  out : StringBuilder,
  x : Int32,
  y : Int32,
  filled~ : Bool,
  outlined~ : Bool,
) -> Unit {
  let base = x * CellWidth
  let tip = base + CellWidth
  let center = y * CellHeight + CellHeight / 2
  let top = center - CellHeight / 4
  let bottom = center + CellHeight / 4
  if filled {
    out.write_string(
      "<polygon points=\"\{base},\{top} \{tip},\{center} \{base},\{bottom}\"/>\n",
    )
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
