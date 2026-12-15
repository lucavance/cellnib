// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/{merge,util}.rs and
// buffer/fragment_buffer/fragment/line.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Reproduce the single-precision join test on long slopes.

///|
/// Svgbob tests collinearity using the triangle's area in cell units.
/// Rounding the sides to Float can leave two overlapping caps visible.
fn merge_slope(a : Int32, b : Int32) -> Bool {
  fn length(width : Int32) -> Float {
    let cells = Float::from_double(width.to_double() / CellWidth.to_double())
    (cells * cells * 5).sqrt()
  }
  let longest = length(a + b)
  let middle = length(a.max(b))
  let shortest = length(a.min(b))
  let excess = shortest - (longest - middle)
  if excess <= 0 {
    return true
  }
  let product = (longest + (middle + shortest)) *
    excess *
    (shortest + (longest - middle)) *
    (longest + (middle - shortest))
  product.sqrt() / 4 < 0.01
}

///|
/// After coalescing the runs, attach markers at the ends of double-line
/// junctions and reconstruct any diagonal splits in drawing order.
fn Grid::svgbob_scene(self : Grid, scene : Array[Fragment]) -> Array[Fragment] {
  let out = []
  for edge in scene {
    if edge is Segment((x, y), (ex, ey), Solid) &&
      x == ex &&
      y < ey &&
      ey % CellHeight == 0 &&
      x % CellWidth == 4 {
      let row = ey / CellHeight
      let col = x / CellWidth
      if double_stem(self.at(col, row - 1)) &&
        self.at(col, row) is ('o' | 'O') &&
        circle_marker(self.at(col, row)) is Some(marker) {
        write_line(out, x, y, ex, ey + 8, style=Marked(marker, dashed=false))
        continue
      }
    }
    guard edge is Segment((x, y), (ex, ey), Solid) &&
      ey - y == 2 * (ex - x).abs() &&
      y % 2 == 0 &&
      ey - y > 8 * CellHeight else {
      out.push(edge)
      continue
    }
    let step = if ex > x { 1 } else { -1 }
    // Eight full cells can be joined without exceeding the area tolerance.
    // A later pass may join longer sections that initially stayed apart.
    let widths = []
    let mut row = y
    while row < ey {
      let next = (row + CellHeight - row % CellHeight).min(ey)
      widths.push((next - row) / 2)
      row = next
    }
    let mut count = widths.length()
    while count > 1 {
      let mut last = 0
      for i in 1..<count {
        if merge_slope(widths[last], widths[i]) {
          widths[last] += widths[i]
        } else {
          last += 1
          widths[last] = widths[i]
        }
      }
      if last + 1 == count {
        break
      }
      count = last + 1
    }
    let mut col = x
    row = y
    for i in 0..<count {
      let w = widths[i]
      write_line(out, col, row, col + step * w, row + 2 * w)
      col += step * w
      row += 2 * w
    }
  }
  out.sort_by_key(paint_key)
  out
}

///|
/// Sort cells in reading order, then order ties by stroke endpoints.
fn paint_key(edge : Fragment) -> (Int32, Int32, Int32, Int32, Int32) {
  let (x, y, ex, ey) = match edge {
    Segment((x, y), (ex, ey), _) | Arc((x, y), (ex, ey), _, ..) =>
      (x, y, ex, ey)
    Bend(x, y, right~, down~) =>
      if down {
        (if right { x + 4 } else { x - 4 }, y, x, y + 4)
      } else {
        (x, y - 4, if right { x + 4 } else { x - 4 }, y)
      }
    Triangle((x, y), _, _)
    | SlopingSquare(x, y)
    | Block(x, y, _, ..)
    | Dot(x, y, _, ..)
    | Diamond(x, y)
    | Text(x, y, _, ..) => (x, y, x, y)
  }
  let row = if y == ey && y > 0 {
    (y - 1) / CellHeight
  } else {
    y.min(ey) / CellHeight
  }
  let col = if (y - ey).abs() < CellHeight { x.min(ex) } else { x }
  (row, col / CellWidth, y, x, ex)
}
