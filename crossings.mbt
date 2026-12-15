// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Trace wire crossings and connected X terminals.

///|
fn Grid::cross_connected(self : Grid, x : Int32, y : Int32) -> Bool {
  horizontal_stroke(self.at(x - 1, y)) ||
  horizontal_stroke(self.at(x + 1, y)) ||
  vertical_stroke(self.at(x, y - 1)) ||
  vertical_stroke(self.at(x, y + 1)) ||
  self.diagonal_span(x, y, -1) is Some(_) ||
  self.diagonal_span(x, y, 1) is Some(_)
}

///|
fn Grid::through_wire(self : Grid, x : Int32, y : Int32) -> Bool {
  connects(self.at(x - 1, y), RightEdge) &&
  connects(self.at(x + 1, y), LeftEdge)
}

///|
/// A wire passing behind the arc stays continuous. The vertical sides
/// stop at its endpoints. Parentheses within labels are left alone.
fn Grid::bridge(self : Grid, x : Int32, y : Int32) -> Fragment? {
  let left = self.at(x, y) == '('
  let above = connects(self.at(x, y - 1), BottomEdge) ||
    self.junction(x, y - 1) == '.'
  let below = connects(self.at(x, y + 1), TopEdge) ||
    self.junction(x, y + 1) is ('\'' | '`')
  let top = y * CellHeight
  let edge = x * CellWidth
  let (cx, radius) = if below && (left || above) {
    (edge + 4, 12)
  } else if !above &&
    !below &&
    (
      self.svgbob_text ||
      self.through_wire(x, y) ||
      (
        (self.at(x - 1, y) == '+' || self.at(x + 1, y) == '+') &&
        !word_cell(self.at(x + (if left { 1 } else { -1 }), y))
      ) ||
      (horizontal_stroke(self.at(x + 1, y)) && self.at(x - 1, y) == '|') ||
      (horizontal_stroke(self.at(x - 1, y)) && self.at(x + 1, y) == '|')
    ) {
    (if left { edge + CellWidth } else { edge }, 16)
  } else {
    return None
  }
  Some(Arc((cx, top), (cx, top + CellHeight), radius, large=false, sweep=!left))
}

///|
fn Grid::has_other_arms(
  self : Grid,
  x : Int32,
  y : Int32,
  side : Int32,
) -> Bool {
  self.at(x + side, y) is ('-' | '+' | '~') ||
  connects(self.at(x, y - 1), BottomEdge) ||
  connects(self.at(x, y + 1), TopEdge) ||
  self.diagonal_span(x, y, -1) is Some(_) ||
  self.diagonal_span(x, y, 1) is Some(_)
}

///|
/// An offset corner bends toward the bar one column beyond the dot
/// or apostrophe. A neighbouring baseline meets the arm diagonally.
fn Grid::offset_corner(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Bool {
  let down = self.at(x, y) == '.'
  let next_row = if down { y + 1 } else { y - 1 }
  let cx = x * CellWidth + 4
  let cy = y * CellHeight + 8
  let mut found = false
  for side in [-1, 1] {
    let opposite = self.at(x - side, y)
    guard horizontal_stroke(opposite) ||
      (
        down &&
        self.at(x + side, y) == '_' &&
        opposite is ('o' | 'O' | '*' | '#')
      ) else {
      continue
    }
    let edge = cx - side * 4
    if down && self.at(x + side, y) == '_' {
      write_line(out, edge, cy, cx + side * 4, cy + 8)
      found = true
    } else if self.is_broken(x + side, next_row) ||
      (if down {
        self.at(x + side, next_row) == '\''
      } else {
        self.at(x + side, next_row) == '.'
      }) ||
      connects(
        self.at(x + side, next_row),
        if down {
          TopEdge
        } else {
          BottomEdge
        },
      ) {
      let end = cx + side * CellWidth
      let (start, finish) = if down {
        ((cx, cy), (end, cy + 8))
      } else {
        ((end, cy - 8), (cx, cy))
      }
      out.push(Arc(start, finish, 8, large=false, sweep=side > 0))
      write_line(out, edge.min(cx), cy, edge.max(cx), cy)
      found = true
    }
  }
  // The offset arm may share its source with an ordinary round corner.
  // Keep that cell for the vertical stroke pass as well.
  found && !vertical_stroke(self.at(x, next_row))
}
