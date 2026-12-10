// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and buffer/fragment_buffer in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Connect arcs, dashed runs, diagonal strokes and pointer markers.

///|
fn Grid::vertical_piece(
  self : Grid,
  x : Int32,
  y : Int32,
) -> (Int32, Int32, Bool)? {
  let top = y * CellHeight
  match self.mark(x, y) {
    Vertical if self.at(x, y) == '|' && self.at(x - 1, y + 1) == '/' =>
      Some((top, top + CellHeight / 2, false))
    Vertical if self.at(x, y) == '|' && self.at(x + 1, y - 1) == '/' => None
    Vertical => Some((top, top + 16, false))
    ForwardSlash if vertical_stroke(self.at(x, y + 1)) =>
      Some((top + CellHeight / 2, top + CellHeight, self.is_broken(x, y + 1)))
    VerticalArrow(down~, filled=true) =>
      if down {
        Some((top, top + 4, false))
      } else {
        Some((top + 12, top + 16, false))
      }
    BrokenVertical => Some((top, top + 16, true))
    Corner(down~, ..) | VerticalEnd(down~) =>
      if down {
        Some((top + 12, top + 16, self.is_broken(x, y + 1)))
      } else {
        Some((top, top + 4, self.is_broken(x, y - 1)))
      }
    BoxJoin(edges) => {
      let (start, end) = axis_span(
        top,
        CellHeight,
        (edges & TopEdge) != 0,
        (edges & BottomEdge) != 0,
      ).unwrap()
      Some((start, end, false))
    }
    Join => {
      let above = self.at(x, y - 1)
      let below = self.at(x, y + 1)
      let up = connects(above, BottomEdge) || above == ':'
      let down = connects(below, TopEdge) || below == ':'
      axis_span(top, CellHeight, up, down).map(span => {
        (span.0, span.1, self.is_broken(x, y - 1) || self.is_broken(x, y + 1))
      })
    }
    _ => None
  }
}

///|
fn Grid::write_vertical(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  guard self.vertical_piece(x, y) is Some((start, first_end, dashed)) else {
    return
  }
  if self.vertical_piece(x, y - 1) is Some((_, previous, same)) &&
    previous == start &&
    same == dashed {
    return
  }
  let mut end = first_end
  let mut row = y + 1
  while self.vertical_piece(x, row) is Some((next, limit, style)) &&
        next == end &&
        style == dashed {
    end = limit
    row += 1
  }
  let cx = x * CellWidth + 4
  if dashed {
    write_line(out, cx, start, cx, end, style=Dashed)
  } else if self.at(x, row) == 'o' && end == row * CellHeight {
    write_line(out, cx, start, cx, end + 8, style=OpenCircle(dashed=false))
  } else {
    write_line(out, cx, start, cx, end)
  }
}

///|
fn Grid::horizontal_piece(self : Grid, x : Int32, y : Int32) -> (Int32, Int32)? {
  let left = x * CellWidth
  match self.at(x, y) {
    '-' | '─' | '~' => Some((left, left + CellWidth))
    '+' =>
      axis_span(
        left,
        CellWidth,
        connects(self.at(x - 1, y), RightEdge),
        connects(self.at(x + 1, y), LeftEdge),
      )
    '|' | '/' => {
      let before = self.at(x - 1, y)
      let after = self.at(x + 1, y)
      axis_span(
        left,
        CellWidth,
        supports_horizontal(before, RightEdge),
        supports_horizontal(after, LeftEdge),
      )
    }
    ch => {
      let edges = box_edges(ch)
      axis_span(
        left,
        CellWidth,
        (edges & LeftEdge) != 0,
        (edges & RightEdge) != 0,
      )
    }
  }
}

///|
fn Grid::write_horizontal(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  guard self.horizontal_piece(x, y) is Some((first, end0)) else { return }
  if self.horizontal_piece(x - 1, y) is Some((_, previous)) && previous == first {
    return
  }
  let mut last = x
  let mut start = first
  let mut end = end0
  let mut dashed = self.at(x, y) == '~'
  while self.horizontal_piece(last + 1, y) is Some((next, limit)) && next == end {
    last += 1
    end = limit
    dashed = dashed || self.at(last, y) == '~'
  }
  let cy = y * CellHeight + 8
  if self.at(x - 1, y) == 'o' &&
    self.at(x, y) is ('-' | '~' | '─') &&
    self.at(x - 2, y) != '-' {
    let split = (start + 8).min(end)
    write_line(out, split, cy, start - 4, cy, style=OpenCircle(dashed~))
    start = split
  }
  if self.at(last + 1, y) == 'o' && self.at(last, y) is ('-' | '~' | '─') {
    write_line(out, start, cy, end + 4, cy, style=OpenCircle(dashed~))
  } else if start < end {
    write_line(
      out,
      start,
      cy,
      end,
      cy,
      style=if dashed { Dashed } else { Solid },
    )
  }
}

///|
/// Emit a diagonal once, starting at its upper-right end. A slash that
/// turns down at its center does not reach the next cell's diagonal.
fn Grid::write_slash(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  let above_right = self.at(x + 1, y - 1)
  if above_right == '/' && !vertical_stroke(self.at(x + 1, y)) {
    return
  }
  let mut x1 = (x + 1) * CellWidth
  let mut y1 = y * CellHeight
  if above_right == '|' {
    x1 += CellWidth / 2
    y1 -= CellHeight / 2
  }
  let mut column = x
  let mut row = y
  while !vertical_stroke(self.at(column, row + 1)) &&
        self.at(column - 1, row + 1) == '/' {
    column -= 1
    row += 1
  }
  let mut x2 = column * CellWidth
  let mut y2 = (row + 1) * CellHeight
  if vertical_stroke(self.at(column, row + 1)) {
    x2 += CellWidth / 2
    y2 -= CellHeight / 2
  }
  write_line(out, x1, y1, x2, y2)
}

///|
fn write_vertical_arrow(
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  down~ : Bool,
  filled~ : Bool,
) -> Unit {
  let left = x * CellWidth
  let right = left + CellWidth
  let mid = left + 4
  let top = y * CellHeight
  let tip = if down { top + 16 } else { top }
  if filled {
    let base = if down { top + 4 } else { top + 12 }
    let points = if down {
      "\{left},\{base} \{right},\{base} \{mid},\{tip}"
    } else {
      "\{left},\{base} \{mid},\{tip} \{right},\{base}"
    }
    out.push(Triangle(points))
  } else if down {
    write_line(out, left, top, mid, tip)
    write_line(out, right, top, mid, tip)
  } else {
    write_line(out, mid, tip, left, top + 16)
    write_line(out, mid, tip, right, top + 16)
  }
}

///|
const OpenEndAttr : String = " marker-end=\"url(#open_circle)\""

///|
const MarkerDefs : String = "<defs><marker id=\"open_circle\" viewBox=\"0 0 8 8\" refX=\"4\" refY=\"4\" markerWidth=\"7\" markerHeight=\"7\" orient=\"auto-start-reverse\"><circle cx=\"4\" cy=\"4\" r=\"2\" stroke=\"black\" stroke-width=\"1\" fill=\"white\"/></marker></defs>\n"
