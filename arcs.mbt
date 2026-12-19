// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/circle_map.rs and
// crates/svgbob/src/buffer/fragment_buffer/fragment/arc.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Derive arcs from the four quadrants of each circle.

///|
priv struct ArcTemplate {
  cells : Array[(Int32, Int32, Char)]
  start : (Int32, Int32)
  end : (Int32, Int32)
  radius : Int32
  large : Bool
  sweep : Bool
}

///|
/// Quadrants run counterclockwise from the rightmost point. A cell that
/// straddles a center line belongs to both adjoining quadrants.
fn CircleTemplate::arc(
  self : CircleTemplate,
  first : Int32,
  count : Int32,
) -> ArcTemplate {
  let cx = self.cx
  let cy = self.cy
  let r = self.radius
  let points = [(cx + r, cy), (cx, cy - r), (cx - r, cy), (cx, cy + r)]
  let selected = Array::make(4, false)
  for i in 0..<count {
    selected[(first + i) % 4] = true
  }
  let x0 = if selected[1] || selected[2] { 0 } else { cx / CellWidth }
  let y0 = if selected[0] || selected[1] { 0 } else { cy / CellHeight }
  let cells = []
  for cell in self.cells {
    let (x, y, ch) = cell
    let left = x * CellWidth < cx
    let right = (x + 1) * CellWidth > cx
    let top = y * CellHeight < cy
    let bottom = (y + 1) * CellHeight > cy
    if (selected[0] && top && right) ||
      (selected[1] && top && left) ||
      (selected[2] && bottom && left) ||
      (selected[3] && bottom && right) {
      cells.push((x - x0, y - y0, ch))
    }
  }
  let relative_point = (point : (Int32, Int32)) => {
    (point.0 - x0 * CellWidth, point.1 - y0 * CellHeight)
  }
  let a = relative_point(points[first])
  let b = relative_point(points[(first + count) % 4])
  // Upstream orders endpoints by row, then column. Reversing the
  // endpoints reverses the sweep, including for the major arcs.
  let sweep = (a.1, a.0) > (b.1, b.0)
  {
    cells,
    start: if sweep {
      b
    } else {
      a
    },
    end: if sweep {
      a
    } else {
      b
    },
    radius: r,
    large: count == 3,
    sweep,
  }
}

///|
/// Prefer longer sweeps, then larger radii. Distinct diameters can yield
/// the same text, especially when only a single quadrant is visible.
let arc_templates : Array[Array[ArcTemplate]] = [3, 2, 1].map(count => {
  let templates = []
  let order = if count == 2 { [3, 1, 2, 0] } else { [3, 2, 1, 0] }
  for circle in circle_templates {
    if circle.radius < 2 * CellWidth {
      continue
    }
    for first in order {
      templates.push(circle.arc(first, count))
    }
  }
  templates
})

///|
fn Grid::extract_arcs(
  self : Grid,
  positions : Map[Char, Array[(Int32, Int32)]],
  fragments : Array[Fragment],
) -> Unit {
  for group in arc_templates {
    let matches = []
    for i, pattern in group {
      self.find_curves(positions, pattern.cells, fn(x, y) {
        matches.push((y, x, i))
      })
    }
    // For adjoining arcs the left arc can occupy cells that also fit a
    // larger right arc. Resolve origins in reading order, sizes largest first.
    matches.sort()
    for candidate in matches {
      let (row, col, i) = candidate
      let pattern = group[i]
      guard pattern.cells.all(cell => self.at(col + cell.0, row + cell.1) != ' ') else {
        continue
      }
      if !self.at_curve_origin(col, row, pattern.cells[0]) {
        continue
      }
      self.consume_curve(col, row, pattern.cells)
      let x = col * CellWidth
      let y = row * CellHeight
      let start = (x + pattern.start.0, y + pattern.start.1)
      let end = (x + pattern.end.0, y + pattern.end.1)
      let cells = pattern.cells.map(cell => (col + cell.0, row + cell.1))
      self.source_regions.push(
        (
          Arc(
            point(start.0, start.1),
            point(end.0, end.1),
            radius=pattern.radius,
            large=pattern.large,
            sweep=pattern.sweep,
          ),
          cells,
        ),
      )
      fragments.push(
        Arc(
          start,
          end,
          pattern.radius,
          large=pattern.large,
          sweep=pattern.sweep,
        ),
      )
    }
  }
}
