// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Join sloping strokes to rounded corners and pointed tips.

///|
priv enum SlopingJoin {
  Tip
  FromBar(fork~ : Bool)
  Rounded(side~ : Int32)
}

///|
/// A period above two diagonals (or apostrophe below them) is a tip.
/// With a horizontal neighbour, use the end of that stroke as the
/// start of the corner arc.
fn Grid::sloping_join(self : Grid, x : Int32, y : Int32) -> SlopingJoin? {
  let ch = self.at(x, y)
  if ch == '`' {
    if self.incoming_diagonal(x, y, 1) && horizontal_stroke(self.at(x + 1, y)) {
      return Some(Rounded(side=1))
    }
    return None
  }
  guard ch is ('.' | ',' | '\'') else { return None }
  let down = ch != '\''
  let left = if down {
    self.outgoing_diagonal(x, y, -1)
  } else {
    self.incoming_diagonal(x, y, 1)
  }
  let right = if down {
    self.outgoing_diagonal(x, y, 1)
  } else {
    self.incoming_diagonal(x, y, -1)
  }
  guard left || right else { return None }
  if ch == '.' && vertical_stroke(self.at(x, y - 1)) {
    return Some(FromBar(fork=left && right))
  }
  if left && right && ch != ',' {
    return Some(Tip)
  }
  if horizontal_stroke(self.at(x + 1, y)) {
    Some(Rounded(side=1))
  } else if horizontal_stroke(self.at(x - 1, y)) {
    Some(Rounded(side=-1))
  } else {
    None
  }
}

///|
/// The horizontal arm meets the cell boundary. The diagonal continues
/// one quarter-cell into the corner (or half a cell into a tip).
fn SlopingJoin::geometry(
  self : SlopingJoin,
  x : Int32,
  y : Int32,
  step : Int32,
  top~ : Bool,
) -> ((Int32, Int32), Fragment?) {
  let dir = if top { -1 } else { 1 }
  if self is FromBar(fork~) {
    let cx = x - step * 4
    let mid = (x - step * 2, y - 4)
    let arc = Arc((cx, y - 12), mid, 16, large=false, sweep=step < 0)
    return (if fork { (cx, y - 8) } else { mid }, Some(arc))
  }
  guard self is Rounded(side~) else {
    return ((x + step * dir * 4, y + dir * 8), None)
  }
  let mid = (x + step * dir * 2, y + dir * 4)
  let arm = (x + step * dir * 4 + side * 4, y + dir * 8)
  let radius = if step * dir == side { 8 } else { 3 }
  let (start, end) = if top { (arm, mid) } else { (mid, arm) }
  (mid, Some(Arc(start, end, radius, large=false, sweep=side < 0)))
}
