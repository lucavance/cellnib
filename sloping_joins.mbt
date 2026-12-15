// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Join sloping strokes to rounded corners and pointed tips.

///|
priv enum SlopingJoin {
  Tip
  FromBar(fork~ : Bool)
  Rounded(left~ : Bool, right~ : Bool, tip~ : Bool)
}

///|
/// A period above two diagonals (or apostrophe below them) is a tip.
/// With a horizontal neighbour, use the end of that stroke as the
/// start of the corner arc.
fn Grid::sloping_join(self : Grid, x : Int32, y : Int32) -> SlopingJoin? {
  let ch = self.at(x, y)
  if ch == '`' {
    if self.incoming_diagonal(x, y, 1) && connects(self.at(x + 1, y), LeftEdge) {
      return Some(Rounded(left=false, right=true, tip=false))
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
  let tip = left && right && ch != ','
  let left = connects(self.at(x - 1, y), RightEdge)
  let right = connects(self.at(x + 1, y), LeftEdge)
  if left || right {
    Some(Rounded(left~, right~, tip~))
  } else if tip {
    Some(Tip)
  } else {
    None
  }
}

///|
/// The horizontal arm meets the cell boundary. The diagonal continues
/// one quarter-cell into the corner (or half a cell into a tip).
fn SlopingJoin::attach(
  self : SlopingJoin,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  step : Int32,
  top~ : Bool,
) -> (Int32, Int32) {
  let dir = if top { -1 } else { 1 }
  if self is FromBar(fork~) {
    let cx = x - step * 4
    let mid = (x - step * 2, y - 4)
    out.push(Arc((cx, y - 12), mid, 16, large=false, sweep=step < 0))
    return if fork { (cx, y - 8) } else { mid }
  }
  let center = (x + step * dir * 4, y + dir * 8)
  guard self is Rounded(left~, right~, tip~) else { return center }
  let mid = (x + step * dir * 2, y + dir * 4)
  for side in [-1, 1] {
    if (if side < 0 { left } else { right }) {
      let arm = (center.0 + side * 4, center.1)
      let radius = if step * dir == side { 8 } else { 3 }
      let (start, end) = if top { (arm, mid) } else { (mid, arm) }
      out.push(Arc(start, end, radius, large=false, sweep=side < 0))
    }
  }
  if tip {
    center
  } else {
    mid
  }
}

///|
/// A rising diagonal can pass straight through a dot. Keep the
/// horizontal branch's curve without splitting the main shaft.
fn Grid::through_slope(self : Grid, x : Int32, y : Int32) -> Bool {
  self.incoming_diagonal(x, y, -1) && self.outgoing_diagonal(x, y, -1)
}

///|
fn Grid::write_slope_branch(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  guard self.at(x, y) == '.' else { return }
  let bottom = (y + 1) * CellHeight
  let cx = x * CellWidth + 4
  // Vertical and horizontal branches are independent of the two slopes.
  let stem = vertical_stroke(self.at(x, y + 1))
  if stem {
    write_line(out, cx, bottom - 4, cx, bottom)
  }
  guard self.sloping_join(x, y) is Some(join) else { return }
  if self.through_slope(x, y) {
    ignore(join.attach(out, cx - 4, bottom, -1, top=true))
  }
  let left = connects(self.at(x - 1, y), RightEdge)
  let right = connects(self.at(x + 1, y), LeftEdge)
  if stem && left {
    out.push(Bend(cx, bottom - 8, right=false, down=true))
  }
  if stem && right {
    out.push(Bend(cx, bottom - 8, right=true, down=true))
  }
  if (left || right) && join is FromBar(fork~) {
    let arms = Rounded(left~, right~, tip=fork)
    for step in [-1, 1] {
      if self.outgoing_diagonal(x, y, step) {
        ignore(arms.attach(out, cx + step * 4, bottom, step, top=true))
      }
    }
  }
}
