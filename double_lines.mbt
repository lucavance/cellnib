// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/unicode_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Join parallel and mixed strokes on the display grid.

///|
priv enum BoxStroke {
  HorizontalAt(Int32, Int32, Int32)
  VerticalAt(Int32, Int32, Int32)
}

///|
/// Each entry gives a fixed axis coordinate, then the two endpoints
/// along the other axis. Svgbob uses y=8,12 for the horizontal pair
/// and x=2,6 for the vertical pair.
let double_lines : Map[Char, Array[BoxStroke]] = {
  let h = (y, left, right) => HorizontalAt(y, left, right)
  let v = (x, top, bottom) => VerticalAt(x, top, bottom)
  Map([
    ('=', [h(6, 0, 8), h(10, 0, 8)]),
    ('═', [h(8, 0, 8), h(12, 0, 8)]),
    ('║', [v(2, 0, 16), v(6, 0, 16)]),
    ('╔', [h(8, 2, 8), v(2, 8, 16), h(12, 6, 8), v(6, 12, 16)]),
    ('╗', [h(8, 0, 6), v(6, 8, 16), h(12, 0, 2), v(2, 12, 16)]),
    ('╚', [v(2, 0, 12), h(12, 2, 8), v(6, 0, 8), h(8, 6, 8)]),
    ('╝', [h(12, 0, 6), v(6, 0, 12), h(8, 0, 2), v(2, 0, 8)]),
    (
      '╬',
      [
        v(2, 0, 8),
        h(8, 0, 2),
        h(12, 0, 2),
        v(2, 12, 16),
        v(6, 0, 8),
        h(8, 6, 8),
        h(12, 6, 8),
        v(6, 12, 16),
      ],
    ),
    ('╦', [h(8, 0, 8), h(12, 0, 2), v(2, 12, 16), h(12, 6, 8), v(6, 12, 16)]),
    ('╩', [h(12, 0, 8), h(8, 0, 2), v(2, 0, 8), v(6, 0, 8), h(8, 6, 8)]),
    ('╠', [v(2, 0, 16), v(6, 0, 8), h(8, 6, 8), h(12, 6, 8), v(6, 12, 16)]),
    ('╣', [v(6, 0, 16), v(2, 0, 8), h(8, 0, 2), h(12, 0, 2), v(2, 12, 16)]),
    ('╒', [v(4, 8, 16), h(8, 4, 8), h(12, 4, 8)]),
    ('╓', [h(8, 2, 8), v(2, 8, 16), v(6, 8, 16)]),
    ('╞', [v(4, 0, 16), h(8, 4, 8), h(12, 4, 8)]),
    ('╡', [v(4, 0, 16), h(8, 0, 4), h(12, 0, 4)]),
    ('╤', [h(8, 0, 8), h(12, 0, 8), v(4, 12, 16)]),
    ('╥', [h(8, 0, 8), v(2, 8, 16), v(6, 8, 16)]),
    ('╖', [h(8, 0, 6), v(6, 8, 16), v(2, 8, 16)]),
    ('╙', [h(8, 2, 8), v(2, 0, 8), v(6, 0, 8)]),
    ('╜', [h(8, 0, 6), v(2, 0, 8), v(6, 0, 8)]),
    ('╕', [v(4, 8, 16), h(8, 0, 4), h(12, 0, 4)]),
    ('╛', [v(4, 0, 12), h(12, 0, 4), h(8, 0, 4)]),
    ('╘', [v(4, 0, 12), h(8, 4, 8), h(12, 4, 8)]),
    ('╢', [v(6, 0, 16), v(2, 0, 16), h(8, 0, 2)]),
    ('╟', [v(6, 0, 16), v(2, 0, 16), h(8, 6, 8)]),
    ('╪', [v(4, 0, 16), h(8, 0, 8), h(12, 0, 8)]),
    ('╧', [h(8, 0, 8), h(12, 0, 8), v(4, 0, 8)]),
    ('╫', [h(8, 0, 8), v(2, 0, 16), v(6, 0, 16)]),
    ('╨', [h(8, 0, 8), v(2, 0, 8), v(6, 0, 8)]),
  ])
}

///|
fn write_box_cell(
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  lines : Array[BoxStroke],
) -> Unit {
  let left = x * CellWidth
  let top = y * CellHeight
  for line in lines {
    match line {
      HorizontalAt(row, a, b) =>
        write_line(out, left + a, top + row, left + b, top + row)
      VerticalAt(col, a, b) =>
        write_line(out, left + col, top + a, left + col, top + b)
    }
  }
}

///|
/// Only a centered downstroke reaches a marker in the next row.
fn double_stem(ch : Char) -> Bool {
  double_lines.get(ch) is Some(parts) &&
  parts.any(p => p is VerticalAt(4, _, 16))
}
