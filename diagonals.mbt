// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/{ascii_map,unicode_map}.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Join collinear half-cell segments in display coordinates.

///|
/// step is the change of column when moving down one row.
fn has_diagonal(ch : Char, step : Int32) -> Bool {
  match ch {
    '╳' => true
    '/' | '╱' => step == -1
    '\\' | '╲' => step == 1
    _ => false
  }
}

///|
fn Grid::incoming_fork(self : Grid, x : Int32, y : Int32) -> Bool {
  has_diagonal(self.at(x - 1, y - 1), 1) &&
  has_diagonal(self.at(x + 1, y - 1), -1)
}

///|
/// A diagonal ASCII neighbour cancels the bar's full default stroke. The
/// upper and lower halves are then supplied by the actual connected branches.
fn Grid::bar_span(self : Grid, x : Int32, y : Int32) -> (Int32, Int32)? {
  let lower_left = self.at(x - 1, y + 1)
  let lower_right = self.at(x + 1, y + 1)
  let top = y * CellHeight
  if lower_left != '/' &&
    lower_right != '\\' &&
    self.at(x - 1, y - 1) != '\\' &&
    self.at(x + 1, y - 1) != '/' {
    return Some((top, top + CellHeight))
  }
  axis_span(
    top,
    CellHeight,
    has_diagonal(lower_left, -1) || has_diagonal(lower_right, 1),
    self.incoming_fork(x, y),
  )
}

///|
fn Grid::slash_feeds_column(self : Grid, x : Int32, y : Int32) -> Bool {
  let ch = self.at(x, y)
  guard ch is ('/' | '\\') else { return false }
  let below = self.at(x, y + 1)
  vertical_stroke(below) ||
  (box_edges(below) & TopEdge) != 0 ||
  (ch == '\\' && below == '+')
}

///|
/// Endpoints are measured in half cells from the top of this row: 0, 1, 2.
fn Grid::diagonal_span(
  self : Grid,
  x : Int32,
  y : Int32,
  step : Int32,
) -> (Int32, Int32)? {
  let ch = self.at(x, y)
  if ch is ('|' | '+') {
    let upper = if ch == '|' {
      self.incoming_fork(x, y)
    } else {
      has_diagonal(self.at(x - step, y - 1), step)
    }
    return axis_span(0, 2, upper, has_diagonal(self.at(x + step, y + 1), step))
  }
  guard has_diagonal(ch, step) else { return None }
  let turns = (ch == '/' && self.slash_feeds_column(x, y)) ||
    (ch == '\\' && self.at(x, y + 1) == '|')
  Some((0, if turns { 1 } else { 2 }))
}

///|
fn diagonal_point(
  x : Int32,
  y : Int32,
  step : Int32,
  half : Int32,
) -> (Int32, Int32) {
  let top_x = (if step < 0 { x + 1 } else { x }) * CellWidth
  (
    top_x + step * half * (CellWidth / 2),
    y * CellHeight + half * (CellHeight / 2),
  )
}

///|
fn Grid::write_diagonal(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  step : Int32,
) -> Unit {
  guard self.diagonal_span(x, y, step) is Some((first, last)) else { return }
  if first == 0 && self.diagonal_span(x - step, y - 1, step) is Some((_, 2)) {
    return
  }
  let mut col = x
  let mut row = y
  let mut end = last
  while end == 2 &&
        self.diagonal_span(col + step, row + 1, step) is Some((0, next)) {
    col += step
    row += 1
    end = next
  }
  out.push(
    Segment(
      diagonal_point(x, y, step, first),
      diagonal_point(col, row, step, end),
      Solid,
    ),
  )
}
