// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/circle_map.rs and
// crates/svgbob/src/buffer/cell_buffer/span.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Find and consume only the occupied cells of a pattern.

///|
/// Index positions once, before matching. Quoted text has already been masked.
fn Grid::curve_positions(self : Grid) -> Map[Char, Array[(Int32, Int32)]] {
  let positions : Map[Char, Array[(Int32, Int32)]] = Map([])
  for y, row in self.rows {
    for x, ch in row.cells {
      if ch
        is ('(' | ')' | '_' | ',' | '.' | '\'' | '`' | '-' | '|' | '/' | '\\') {
        positions.get_or_init(ch, fn() { [] }).push((x, y))
      }
    }
  }
  positions
}

///|
fn Grid::find_curves(
  self : Grid,
  positions : Map[Char, Array[(Int32, Int32)]],
  cells : Array[(Int32, Int32, Char)],
  emit : (Int32, Int32) -> Unit,
) -> Unit {
  let (first_x, first_y, anchor) = cells[0]
  guard positions.get(anchor) is Some(starts) else { return }
  for point in starts {
    let x = point.0 - first_x
    let y = point.1 - first_y
    guard x >= 0 && y >= 0 else { continue }
    // Preserve a function name with trailing parentheses as ordinary text.
    if anchor == '(' && cells.last().unwrap().1 == 0 {
      let before = self.at(x - 1, y)
      if before.is_ascii_alphabetic() ||
        before.is_ascii_digit() ||
        before == '_' {
        continue
      }
    }
    guard cells.all(cell => self.at(x + cell.0, y + cell.1) == cell.2) else {
      continue
    }
    emit(x, y)
  }
}

///|
fn Grid::consume_curve(
  self : Grid,
  x : Int32,
  y : Int32,
  cells : Array[(Int32, Int32, Char)],
) -> Unit {
  for cell in cells {
    self.rows[y + cell.1].cells[x + cell.0] = ' '
  }
}

///|
fn Grid::extract_circles(
  self : Grid,
  positions : Map[Char, Array[(Int32, Int32)]],
) -> Array[Outline] {
  let circles = []
  for pattern in circle_templates {
    self.find_curves(positions, pattern.cells, fn(x, y) {
      if pattern.radius <= 20 && !self.at_curve_origin(x, y, pattern.cells[0]) {
        return
      }
      self.consume_curve(x, y, pattern.cells)
      let cx = x * CellWidth + pattern.cx
      let cy = y * CellHeight + pattern.cy
      let r = pattern.radius
      let cells = pattern.cells.map(cell => (x + cell.0, y + cell.1))
      self.source_regions.push(
        (Circle(point(cx, cy), radius=r, filled=false, classes=[]), cells),
      )
      circles.push({
        left: cx - r,
        top: cy - r,
        right: cx + r,
        bottom: cy + r,
        kind: Circle,
      })
    })
  }
  circles
}

///|
/// Short curves made from hyphens and parentheses can also occur at the
/// end of a longer edge. As in Span::localize, match from the upper-left
/// bounds of the connected drawing. Only visit cells while the candidate
/// could still be the origin.
fn Grid::at_curve_origin(
  self : Grid,
  x : Int32,
  y : Int32,
  anchor : (Int32, Int32, Char),
) -> Bool {
  let start = (x + anchor.0, y + anchor.1)
  let pending = [start]
  let seen = Map([(start, true)])
  while pending.pop() is Some((col, row)) {
    for j in (row - 1)..<=(row + 1) {
      for i in (col - 1)..<=(col + 1) {
        let ch = self.at(i, j)
        if blank(ch) || seen.contains((i, j)) {
          continue
        }
        if i < x || j < y {
          return false
        }
        seen[(i, j)] = true
        pending.push((i, j))
      }
    }
  }
  true
}
