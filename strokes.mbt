// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and buffer/fragment_buffer in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Connect cell-local arcs, dashed runs, and pointer markers.

///|
fn Grid::vertical_piece(
  self : Grid,
  x : Int32,
  y : Int32,
) -> (Int32, Int32, Bool)? {
  let top = y * CellHeight
  match self.mark(x, y) {
    Vertical => Some((top, top + 16, false))
    VerticalArrow(down~, filled=true) =>
      if down {
        Some((top, top + 4, false))
      } else {
        Some((top + 12, top + 16, false))
      }
    BrokenVertical => Some((top, top + 16, true))
    Corner(down~, ..) =>
      if down {
        Some((top + 12, top + 16, self.is_broken(x, y + 1)))
      } else {
        Some((top, top + 4, self.is_broken(x, y - 1)))
      }
    Join => {
      let above = self.at(x, y - 1)
      let below = self.at(x, y + 1)
      let up = connects(above, '|') || above == ':'
      let down = connects(below, '|') || below == ':'
      if !up && !down {
        None
      } else {
        Some(
          (
            if up {
              top
            } else {
              top + 8
            },
            if down {
              top + 16
            } else {
              top + 8
            },
            self.is_broken(x, y - 1) || self.is_broken(x, y + 1),
          ),
        )
      }
    }
    _ => None
  }
}

///|
fn Grid::write_vertical(
  self : Grid,
  out : StringBuilder,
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
    write_line(out, cx, start, cx, end, attributes=" stroke-dasharray=\"8\"")
  } else if self.at(x, row) == 'o' && end == row * CellHeight {
    write_line(out, cx, start, cx, end + 8, attributes=OpenEndAttr)
  } else {
    write_line(out, cx, start, cx, end)
  }
}

///|
fn Grid::write_horizontal(
  self : Grid,
  out : StringBuilder,
  x : Int32,
  y : Int32,
) -> Unit {
  if connects(self.at(x - 1, y), '-') {
    return
  }
  let mut last = x
  while connects(self.at(last + 1, y), '-') {
    last += 1
  }
  let mut start = x * CellWidth
  if self.at(x, y) == '+' {
    start += 4
  }
  let mut end = (last + 1) * CellWidth
  if self.at(last, y) == '+' {
    end -= 4
  }
  let cy = y * CellHeight + 8
  if self.at(x - 1, y) == 'o' &&
    self.at(x, y) == '-' &&
    self.at(x - 2, y) != '-' {
    let split = (start + 8).min(end)
    write_line(out, split, cy, start - 4, cy, attributes=OpenEndAttr)
    start = split
  }
  if self.at(last + 1, y) == 'o' && self.at(last, y) == '-' {
    write_line(out, start, cy, end + 4, cy, attributes=OpenEndAttr)
  } else if start < end {
    write_line(out, start, cy, end, cy)
  }
}

///|
fn write_corner(
  out : StringBuilder,
  x : Int32,
  y : Int32,
  right~ : Bool,
  down~ : Bool,
) -> Unit {
  let cx = x * CellWidth + 4
  let cy = y * CellHeight + 8
  let side = if right { cx + 4 } else { cx - 4 }
  let sweep = if right { 0 } else { 1 }
  let path = if down {
    "M \{side},\{cy} A 4,4 0,0,\{sweep} \{cx},\{cy+4}"
  } else {
    "M \{cx},\{cy-4} A 4,4 0,0,\{sweep} \{side},\{cy}"
  }
  out.write_string("<path d=\"\{path}\" fill=\"none\"/>\n")
}

///|
fn write_vertical_arrow(
  out : StringBuilder,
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
    out.write_string("<polygon points=\"\{points}\"/>\n")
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
