// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and
// crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Merge orthogonal strokes in the grid and write SVG directly.

///|
/// Renders an ASCII diagram with horizontal and vertical strokes, junctions,
/// arrows, rounded corners, dashed columns, pointer markers and text. Coordinates use Svgbob's default 8 × 16 pixel cells.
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
  let mut has_marker = false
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
        Horizontal => grid.write_horizontal(out, x, y)
        Vertical | BrokenVertical => grid.write_vertical(out, x, y)
        Corner(right~, down~) => {
          write_corner(out, x, y, right~, down~)
          grid.write_vertical(out, x, y)
        }
        OpenEnd => {
          has_marker = true
          if grid.at(x, y + 1) == '|' && grid.at(x, y - 1) != '|' {
            write_line(
              out,
              x * 8 + 4,
              y * 16 + 12,
              x * 8 + 4,
              y * 16 + 8,
              attributes=OpenEndAttr,
            )
          }
        }
        Join => {
          grid.write_horizontal(out, x, y)
          grid.write_vertical(out, x, y)
        }
        HorizontalArrow(right~, filled~, outlined~) =>
          write_arrow(out, x, y, right~, filled~, outlined~)
        VerticalArrow(down~, filled~) => {
          grid.write_vertical(out, x, y)
          write_vertical_arrow(out, x, y, down~, filled~)
        }
        Space => ()
      }
      x += 1
    }
  }
  for literal in grid.literals {
    let (x, y, label) = literal
    out.write_string(
      "<text x=\"\{x*8+2}\" y=\"\{y*16+12}\" stroke=\"none\" xml:space=\"preserve\">",
    )
    for ch in label {
      write_xml_char(out, ch)
    }
    out.write_string("</text>\n")
  }
  out.write_string("</g>\n")
  if has_marker {
    out.write_string(MarkerDefs)
  }
  out.write_string("</svg>")
  { svg: out.to_string(), width: grid.width, height: grid.height, }
}

///|
fn write_line(
  out : StringBuilder,
  x1 : Int32,
  y1 : Int32,
  x2 : Int32,
  y2 : Int32,
  attributes~ : String = "",
) -> Unit {
  out.write_string(
    "<line x1=\"\{x1}\" y1=\"\{y1}\" x2=\"\{x2}\" y2=\"\{y2}\"\{attributes}/>\n",
  )
}

///|
fn write_arrow(
  out : StringBuilder,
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
