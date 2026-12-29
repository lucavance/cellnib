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
    Vertical if self.at(x, y) == '|' =>
      self.bar_span(x, y).map(span => (span.0, span.1, false))
    Vertical => Some((top, top + CellHeight, false))
    SlopingCorner if self.sloping_join(x, y) is Some(FromBar(..)) =>
      Some((top, top + 4, false))
    Diagonal if self.slash_feeds_column(x, y) =>
      Some((top + CellHeight / 2, top + CellHeight, false))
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
      let strong = self.at(x, y) == 'X'
      let up = if strong {
        vertical_stroke(above)
      } else {
        connects(above, BottomEdge) || above is (':' | '!' | '*' | '.')
      }
      let down = if strong {
        vertical_stroke(below)
      } else {
        connects(below, TopEdge) || below is (':' | '!' | '*' | '\'' | '`')
      }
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
  guard self.vertical_piece(x, y) is Some((start, first_end, first_dashed)) else {
    return
  }
  if self.vertical_piece(x, y - 1) is Some((_, previous, _)) &&
    previous == start {
    return
  }
  let mut dashed = first_dashed
  let mut end = first_end
  let mut row = y + 1
  while self.vertical_piece(x, row) is Some((next, limit, style)) && next == end {
    dashed = dashed || style
    end = limit
    row += 1
  }
  let cx = x * CellWidth + 4
  let top = self.at(x, y - 1)
  let start = if start == y * CellHeight &&
    (
      top == '#' ||
      (
        circle_marker(top) is Some(_) &&
        vertical_stroke(self.at(x, y)) &&
        (if top is ('o' | 'O' | '*') {
          !(self.marker_arm(x, y - 1) is Bottom)
        } else {
          vertical_stroke(self.at(x, y - 2))
        })
      )
    ) {
    start - 4
  } else {
    start
  }
  let start = if top is ('○' | '●' | '￮') &&
    !vertical_stroke(self.at(x, y - 2)) &&
    vertical_stroke(self.at(x, y)) {
    write_line(
      out,
      cx,
      first_end,
      cx,
      start - 8,
      style=Marked(circle_marker(top).unwrap(), dashed=first_dashed),
    )
    first_end
  } else {
    start
  }
  let mut shaft = start
  if self.svgbob_text && self.at(x, y) == '|' {
    for i in y..<row {
      for side in [-1, 1] {
        let near = i + (if side < 0 { 1 } else { 0 })
        let ch = self.at(x + side, near)
        if ch is ('o' | 'O') &&
          self.at(x, near) == '|' &&
          self.marker_arm(x + side, near) is SideBar(offset) &&
          offset == -side {
          write_line(
            out,
            cx,
            shaft,
            cx + side * CellWidth,
            near * CellHeight + 8,
            style=Marked(circle_marker(ch).unwrap(), dashed~),
          )
          shaft = (i + 1) * CellHeight
          break
        }
      }
    }
  }
  let start = shaft
  let bottom = self.at(x, row)
  if start == end {
    if circle_marker(bottom) is Some(_) {
      out.push(marker_dot(bottom, cx, end + 8))
    }
    return
  }
  let shared = bottom is ('o' | 'O' | '*') &&
    self.marker_arm(x, row) is (Left | Incoming(-1) | SideBar(_))
  if circle_marker(bottom) is Some(marker) && !shared && end == row * CellHeight {
    write_line(out, cx, start, cx, end + 8, style=Marked(marker, dashed~))
  } else {
    write_line(
      out,
      cx,
      start,
      cx,
      if (bottom == '#' || (shared && vertical_stroke(self.at(x, row - 1)))) &&
        end == row * CellHeight {
        end + 4
      } else {
        end
      },
      style=if dashed { Dashed } else { Solid },
    )
  }
}

///|
fn Grid::horizontal_piece(self : Grid, x : Int32, y : Int32) -> (Int32, Int32)? {
  let left = x * CellWidth
  match self.at(x, y) {
    ch if horizontal_stroke(ch) => Some((left, left + CellWidth))
    '(' | ')' if self.through_wire(x, y) => Some((left, left + CellWidth))
    'X' =>
      axis_span(
        left,
        CellWidth,
        horizontal_stroke(self.at(x - 1, y)),
        horizontal_stroke(self.at(x + 1, y)),
      )
    '+' =>
      axis_span(
        left,
        CellWidth,
        join_arm(self.at(x - 1, y), RightEdge),
        join_arm(self.at(x + 1, y), LeftEdge),
      )
    '|' | '/' | '\\' => {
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
  let mut dashed = self.at(x, y) is ('~' | '┄')
  while self.horizontal_piece(last + 1, y) is Some((next, limit)) && next == end {
    last += 1
    end = limit
    dashed = dashed || self.at(last, y) is ('~' | '┄')
  }
  let cy = y * CellHeight + 8
  let before = self.at(x - 1, y)
  if before is ('o' | 'O' | '○' | '●' | '￮') &&
    horizontal_stroke(self.at(x, y)) &&
    !horizontal_stroke(self.at(x - 2, y)) &&
    (before is ('○' | '●' | '￮') || self.marker_arm(x - 1, y) is Right) {
    let attached = before is ('o' | 'O') &&
      self.at(x - 2, y) == '>' &&
      self.mark(x - 2, y) is HorizontalArrow(right=true, outlined=true, ..)
    if !attached {
      let split = (start + 8).min(end)
      write_line(
        out,
        split,
        cy,
        start - 4,
        cy,
        style=Marked(circle_marker(before).unwrap(), dashed~),
      )
      start = split
    }
  } else if before == '*' &&
    horizontal_stroke(self.at(x - 2, y)) &&
    horizontal_stroke(self.at(x, y)) {
    start -= CellWidth
  } else if before == '*' && self.marker_arm(x - 1, y) is (Top | Incoming(_)) {
    start -= CellWidth / 2
  }
  if circle_marker(self.at(last + 1, y)) is Some(marker) &&
    horizontal_stroke(self.at(last, y)) &&
    !(self.marker_arm(last + 1, y) is Stub) {
    if start == end {
      out.push(marker_dot(self.at(last + 1, y), end + 4, cy))
    } else {
      write_line(out, start, cy, end + 4, cy, style=Marked(marker, dashed~))
    }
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
fn write_line(
  out : Array[Fragment],
  x1 : Int32,
  y1 : Int32,
  x2 : Int32,
  y2 : Int32,
  style~ : Stroke = Solid,
) -> Unit {
  out.push(Segment((x1, y1), (x2, y2), style))
}

///|
fn write_arrow(
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  right~ : Bool,
  filled~ : Bool,
  outlined~ : Bool,
) -> Unit {
  let base = if right { x * CellWidth } else { (x + 1) * CellWidth }
  let tip = if right { (x + 1) * CellWidth } else { x * CellWidth }
  let center = y * CellHeight + CellHeight / 2
  let top = center - CellHeight / 4
  let bottom = center + CellHeight / 4
  if filled {
    out.push(Triangle((base, top), (tip, center), (base, bottom)))
  }
  if outlined {
    write_line(out, base, top, tip, center)
    write_line(out, tip, center, base, bottom)
  }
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
      Triangle((left, base), (right, base), (mid, tip))
    } else {
      Triangle((left, base), (mid, tip), (right, base))
    }
    out.push(points)
  } else if down {
    write_line(out, left, top, mid, tip)
    write_line(out, right, top, mid, tip)
  } else {
    write_line(out, mid, tip, left, top + 16)
    write_line(out, mid, tip, right, top + 16)
  }
}
