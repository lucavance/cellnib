// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and
// crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Keep recognized geometry available to MoonBit callers.

///|
/// A read-only drawing. Width and height use the default 8 by 16 coordinates,
/// including canvas padding. Elements exclude SVG styles, definitions and the
/// backdrop. Legend entries are ordered pairs of class name and CSS body.
pub struct Scene {
  grid : CellGrid
  width : Int32
  height : Int32
  elements : ReadOnlyArray[Element]
  legend : ReadOnlyArray[(String, String)]
  priv extra_markers : Bool
  // Keep the recognition grid for on-demand source mapping. Ordinary SVG
  // rendering does not pay for annotation construction.
  priv source : Grid
}

///|
/// Return the visible elements together with source ranges from which they
/// were recognized. The order and geometry match `elements`. A merged shape
/// may contain multiple ranges in source order.
pub fn Scene::annotated_elements(
  self : Scene,
) -> ReadOnlyArray[AnnotatedElement] {
  let annotated = []
  // Leading combining marks are emitted before quoted literals. Both
  // can have the exact same anchor and text on the same input line.
  let mut previous_literal_row = -1
  for element in self.elements {
    let leading = if element is Text(anchor, _, preserve=true) {
      let y = (anchor.y.to_int() - 12) / CellHeight
      let first = previous_literal_row != y
      previous_literal_row = y
      first && self.source.rows[y].offsets[0] > 0
    } else {
      false
    }
    annotated.push({
      element,
      spans: self.source.source_spans(element, leading),
    })
  }
  ReadOnlyArray::from_array(annotated)
}

///|
/// Return element indices whose source ranges contain the given position.
/// Results preserve SVG paint order. Multiple elements can share a source cell.
pub fn Scene::elements_at_source(
  self : Scene,
  line : Int32,
  column : Int32,
) -> ReadOnlyArray[Int32] {
  let indices = []
  for index, item in self.annotated_elements() {
    if item.spans.any(span => span.contains(line, column)) {
      indices.push(index)
    }
  }
  ReadOnlyArray::from_array(indices)
}

///|
/// Return the intrinsic canvas width and height in default pixels.
pub fn Scene::canvas_size(self : Scene) -> (Int32, Int32) {
  (self.width, self.height)
}

///|
/// Return visible elements in their SVG paint order.
pub fn Scene::visible_elements(self : Scene) -> ReadOnlyArray[Element] {
  self.elements
}

///|
/// Return the original source grid used for recognition and provenance.
pub fn Scene::source_grid(self : Scene) -> CellGrid {
  self.grid
}

///|
/// Return legend entries in declaration order.
pub fn Scene::legend_entries(self : Scene) -> ReadOnlyArray[(String, String)] {
  self.legend
}

///|
/// Recognize the drawing once, retaining the original grid and the resulting
/// elements in paint order. Enable svgbob_text to use Svgbob 0.7.6 layout.
/// In that layout strict_elements also retains repeated strokes from box cells
/// shared between rectangles and unmerged lines. It has no effect otherwise.
///
/// ```mbt check
/// test {
///   let drawing = @cellnib.parse("-->")
///   assert_eq((drawing.width, drawing.height), (32, 32))
///   assert_true(drawing.elements[0] is Line(_, end, ..) && end.x == 16.0)
///   assert_true(drawing.elements[1] is Polygon(_))
///   let legacy = @cellnib.parse("a_b", svgbob_text=true)
///   assert_eq(legacy.to_svg(), @cellnib.to_svg_with_svgbob_text("a_b"))
/// }
/// ```
pub fn parse(
  input : String,
  svgbob_text~ : Bool = false,
  strict_elements~ : Bool = false,
) -> Scene {
  let grid = Grid::from_text(input, svgbob_text~)
  let extra_markers = grid.rows.any(row => {
    row.cells.any(ch => {
      ch is ('*' | 'O' | '●' | '○' | '￮' | '⊕' | '⦵')
    })
  })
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
  grid.collect_fragments(groups, fragments)
  // Rust paints contacting strokes above standalone text and outlines.
  fragments.append(joins)
  let scene = join_strokes(fragments)
  let elements = collect_elements(
    outlines,
    if grid.svgbob_text {
      grid.svgbob_scene(scene)
    } else {
      scene
    },
    groups~,
    templates=if grid.svgbob_text { templates } else { [] },
    ordered=grid.svgbob_text,
    strict_source=if strict_elements && grid.svgbob_text {
      Some(grid)
    } else {
      None
    },
  )
  {
    grid: grid.source_grid(),
    width: grid.width,
    height: grid.height,
    elements,
    legend: ReadOnlyArray::from_array(grid.legend),
    extra_markers,
    source: grid,
  }
}

///|
/// Visit marked cells in row order, then append quoted literals.
fn Grid::collect_fragments(
  grid : Grid,
  groups : Array[Array[Int32]],
  fragments : Array[Fragment],
) -> Unit {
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
          let arc = grid.bridge(x, y).unwrap()
          grid.record_arc(arc, x, y)
          fragments.push(arc)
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
}
