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
fn Grid::incoming_diagonal(
  self : Grid,
  x : Int32,
  y : Int32,
  step : Int32,
) -> Bool {
  has_diagonal(self.at(x - step, y - 1), step)
}

///|
fn Grid::outgoing_diagonal(
  self : Grid,
  x : Int32,
  y : Int32,
  step : Int32,
) -> Bool {
  has_diagonal(self.at(x + step, y + 1), step)
}

///|
fn Grid::sloping_shaft(self : Grid, x : Int32, y : Int32, step : Int32) -> Bool {
  match self.at(x, y) {
    '^' => self.outgoing_diagonal(x, y, step)
    'V' | 'v' => self.incoming_diagonal(x, y, step)
    _ => false
  }
}

///|
fn Grid::split_caret(self : Grid, x : Int32, y : Int32) -> Bool {
  self.at(x, y) == '^' &&
  self.outgoing_diagonal(x, y, 1) &&
  self.outgoing_diagonal(x, y, -1)
}

///|
/// Each tip is four pixels from its base in grid units, with an extra
/// pixel of overhang on the two outer vertices of the sloping triangle.
fn Grid::write_sloping_heads(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  let cx = x * CellWidth + 4
  let cy = y * CellHeight + 8
  if self.split_caret(x, y) {
    for dx in [-4, 4] {
      write_line(out, cx, cy - 8, cx + dx, cy + 8)
    }
    return
  }
  for step in [-1, 1] {
    if self.at(x, y) is ('v' | 'V') && self.at(x - step, y - 1) == '.' {
      out.push(
        Triangle((cx - step * 4, cy - 4), (cx + step * 4, cy), (cx, cy - 8)),
      )
    }
    if self.sloping_shaft(x, y, step) {
      let dy = if self.at(x, y) == '^' { -1 } else { 1 }
      let dx = dy * step
      out.push(
        Triangle(
          (cx - 5 * dx, cy - 4 * dy),
          (cx + 2 * dx, cy + 4 * dy),
          (cx + 2 * dx, cy - 7 * dy),
        ),
      )
    }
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
  (ch == '\\' && self.junction(x, y + 1) == '`') ||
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
  if ch == '.' && step == -1 && self.through_slope(x, y) {
    return Some((0, 2))
  }
  if ch is ('|' | '+' | 'X') {
    let upper = if ch == '|' {
      self.incoming_fork(x, y)
    } else {
      has_diagonal(self.at(x - step, y - 1), step) ||
      (ch == '+' && self.at(x - step, y - 1) == 'X')
    }
    let lower = self.at(x + step, y + 1)
    return axis_span(
      0,
      2,
      upper,
      has_diagonal(lower, step) || (ch == '+' && lower == 'X'),
    )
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
  let (x1, y1) = diagonal_point(x, y, step, first)
  let (x2, y2) = diagonal_point(col, row, step, end)
  let above = self.at(x - step, y - 1)
  let below = self.at(col + step, row + 1)
  let first_piece = first == 0 &&
    above is ('○' | '●' | '￮') &&
    !self.incoming_diagonal(x - step, y - 1, step)
  if first_piece {
    let (a, b) = diagonal_point(x, y, step, last)
    write_line(
      out,
      a,
      b,
      x1 - step * 4,
      y1 - 8,
      style=Marked(circle_marker(above).unwrap(), dashed=false),
    )
    if row == y {
      if circle_marker(below) is Some(_) {
        out.push(marker_dot(below, x2 + 4 * step, y2 + 8))
      }
      return
    }
  }
  let start = if first == 0 &&
    above is ('.' | ',') &&
    self.sloping_join(x - step, y - 1) is Some(join) {
    join.attach(out, x1, y1, step, top=true)
  } else if first == 0 &&
    above is ('o' | 'O' | '*') &&
    !(self.marker_arm(x - step, y - 1) is Outgoing(dir) && dir == step) {
    (x1 - 2 * step, y1 - 4)
  } else if first_piece {
    diagonal_point(x, y, step, last)
  } else if first == 0 &&
    (above == '#' || (above == '^' && !self.split_caret(x - step, y - 1))) {
    (x1 - 2 * step, y1 - 4)
  } else {
    (x1, y1)
  }
  if end == 2 &&
    below is ('\'' | '`') &&
    self.sloping_join(col + step, row + 1) is Some(join) {
    // The lower bends overlap the shaft's antialiased cap.
    let shaft = out.length()
    let point = join.attach(out, x2, y2, step, top=false)
    out.insert(shaft, Segment(start, point, Solid))
  } else if end == 2 &&
    below is ('o' | 'O' | '*') &&
    !(self.marker_arm(col + step, row + 1) is Incoming(dir) && dir == step) {
    out.push(Segment(start, (x2 + 2 * step, y2 + 4), Solid))
  } else if end == 2 && circle_marker(below) is Some(marker) {
    out.push(
      Segment(start, (x2 + 4 * step, y2 + 8), Marked(marker, dashed=false)),
    )
  } else if end == 2 && below is ('V' | 'v' | '#') {
    out.push(Segment(start, (x2 + 2 * step, y2 + 4), Solid))
  } else {
    out.push(Segment(start, (x2, y2), Solid))
  }
}
