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
  let settings = Settings::default()
  let svg = render_grid(
    grid,
    settings,
    grid.width.to_double(),
    grid.height.to_double(),
  )
  { svg, width: grid.width, height: grid.height, }
}

///|
/// Render with configurable presentation and an intrinsic canvas.
pub fn to_svg_with_settings(input : String, settings : Settings) -> String {
  let grid = Grid::from_text(input)
  render_grid(grid, settings, settings.px(grid.width), settings.px(grid.height))
}

///|
/// Set the viewport in pixels. Geometry still uses the configured scale.
pub fn to_svg_with_override_size(
  input : String,
  settings : Settings,
  width : Double,
  height : Double,
) -> String {
  render_grid(Grid::from_text(input), settings, width, height)
}

///|
fn render_grid(
  grid : Grid,
  settings : Settings,
  width : Double,
  height : Double,
) -> String {
  let out = StringBuilder()
  out.write_string(
    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"\{width}\" height=\"\{height}\" class=\"cellnib\">\n",
  )
  let extra_markers = grid.rows.any(row => {
    row.cells.any(ch => {
      ch is ('*' | 'O' | '●' | '○' | '￮' | '⊕' | '⦵')
    })
  })
  if settings.include_styles {
    settings.write_styles(grid.legend, out, extra_markers~)
  }
  if settings.include_defs {
    write_marker_defs(out, extra_markers~)
  }
  if settings.include_backdrop {
    out.write_string(
      "<rect class=\"backdrop\" width=\"100%\" height=\"100%\"/>\n",
    )
  }
  let groups = if grid.svgbob_text { grid.text_groups() } else { [] }
  let positions = grid.curve_positions()
  let outlines = grid.extract_circles(positions)
  let fragments = []
  let templates = if grid.svgbob_text { [] } else { fragments }
  grid.extract_arcs(positions, templates)
  let joins = []
  grid.curved_sides(outlines, joins)
  grid.arc_joins(joins)
  grid.edge_strokes(fragments)
  for y, row in grid.rows {
    let words = if grid.svgbob_text { Some(LegacyWords::new()) } else { None }
    let mut x = 0
    while x < row.cells.length() {
      let mark = grid.mark(x, y)
      match mark {
        Label if words is Some(w) => w.add(groups[y][x], x, row.cells[x])
        Label => {
          let start = x
          while grid.mark(x, y) is Label {
            x += 1
          }
          let label = row.label(start, x)
          fragments.push(
            Text(
              start * CellWidth + 2,
              y * CellHeight + 12,
              label,
              preserve=false,
            ),
          )
          continue
        }
        Horizontal => grid.write_horizontal(fragments, x, y)
        Vertical | Diagonal => {
          grid.write_vertical(fragments, x, y)
          grid.write_horizontal(fragments, x, y)
        }
        BrokenVertical | VerticalEnd(down=_) =>
          grid.write_vertical(fragments, x, y)
        Corner(right~, down~) => {
          if right &&
            connects(grid.at(x - 1, y), RightEdge) &&
            grid.at(x, y) is ('.' | '\'') {
            fragments.push(
              Bend(x * CellWidth + 4, y * CellHeight + 8, right=false, down~),
            )
          }
          fragments.push(
            Bend(x * CellWidth + 4, y * CellHeight + 8, right~, down~),
          )
          grid.write_vertical(fragments, x, y)
        }
        Bridge => {
          fragments.push(grid.bridge(x, y).unwrap())
          grid.write_horizontal(fragments, x, y)
        }
        EndMarker => grid.write_marker(fragments, x, y)
        SlopingArrow => ()
        SlopingCorner => {
          grid.write_vertical(fragments, x, y)
          grid.write_slope_branch(fragments, x, y)
        }
        Symbol(ch) => grid.write_symbol(fragments, x, y, ch)
        ParallelBox(lines) => write_box_cell(fragments, x, y, lines)
        Join | BoxJoin(_) => {
          grid.write_horizontal(fragments, x, y)
          grid.write_vertical(fragments, x, y)
        }
        HorizontalArrow(right~, filled~, outlined~) => {
          write_arrow(fragments, x, y, right~, filled~, outlined~)
          if right &&
            outlined &&
            grid.at(x + 1, y) is ('o' | 'O') &&
            circle_marker(grid.at(x + 1, y)) is Some(marker) &&
            horizontal_stroke(grid.at(x + 2, y)) &&
            grid.marker_arm(x + 1, y) is Right {
            let tip = (x + 1) * CellWidth
            let center = y * CellHeight + 8
            fragments[fragments.length() - 1] = Segment(
              (tip, center),
              (tip + 4, center),
              Marked(marker, dashed=false),
            )
          }
        }
        VerticalArrow(down~, filled~) => {
          grid.write_vertical(fragments, x, y)
          write_vertical_arrow(fragments, x, y, down~, filled~)
        }
        Space => ()
      }
      if mark is (SlopingArrow | VerticalArrow(..)) &&
        !(mark is VerticalArrow(..) && grid.split_caret(x, y)) {
        grid.write_sloping_heads(fragments, x, y)
      }
      if mark is (Vertical | Diagonal | Join) {
        grid.write_diagonal(fragments, x, y, -1)
        grid.write_diagonal(fragments, x, y, 1)
      }
      x += 1
    }
    if words is Some(w) {
      w.emit(y, fragments)
    }
  }
  for literal in grid.literals {
    let (x, y, label) = literal
    fragments.push(
      Text(x * CellWidth + 2, y * CellHeight + 12, label, preserve=true),
    )
  }
  // Rust paints contacting strokes above standalone text and outlines.
  fragments.append(joins)
  let scene = join_strokes(fragments)
  write_scene(
    outlines,
    if grid.svgbob_text {
      grid.svgbob_scene(scene)
    } else {
      scene
    },
    groups~,
    templates=if grid.svgbob_text { templates } else { [] },
    ordered=grid.svgbob_text,
    settings,
    out,
  )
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
