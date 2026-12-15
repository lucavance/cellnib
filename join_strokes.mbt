// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/fragment_buffer/fragment/line.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Group spans by primitive direction and line offset.

///|
fn lattice_step(dx : Int32, dy : Int32) -> (Int32, Int32) {
  let mut a = dx.abs()
  let mut b = dy.abs()
  while b != 0 {
    let r = a % b
    a = b
    b = r
  }
  (dx / a, dy / a)
}

///|
/// Order endpoints by row, then column. Overlapping spans and adjacent
/// spans share a stroke. Never extend a line carrying an endpoint marker.
fn join_strokes(fragments : Array[Fragment]) -> Array[Fragment] {
  let lines : Map[
    (Int32, Int32, Int32),
    Array[((Int32, Int32), (Int32, Int32), Int32)],
  ] = Map([])
  for i, edge in fragments {
    guard edge is Segment((x1, y1), (x2, y2), Solid | Dashed) &&
      (x1 != x2 || y1 != y2) else {
      continue
    }
    let (a, b) = if y1 < y2 || (y1 == y2 && x1 < x2) {
      ((y1, x1), (y2, x2))
    } else {
      ((y2, x2), (y1, x1))
    }
    let (dx, dy) = lattice_step(b.1 - a.1, b.0 - a.0)
    let key = (dx, dy, x1 * dy - y1 * dx)
    lines.get_or_init(key, fn() { [] }).push((a, b, i))
  }
  let removed = Array::make(fragments.length(), false)
  for _, spans in lines {
    guard spans.length() > 1 else { continue }
    spans.sort()
    let mut i = 0
    while i < spans.length() {
      let ((y, x), first, index) = spans[i]
      let mut end = first
      let mut dashed = fragments[index] is Segment(_, _, Dashed)
      let start = i
      i += 1
      while i < spans.length() && spans[i].0 <= end {
        let (_, limit, j) = spans[i]
        if limit > end {
          end = limit
        }
        dashed = dashed || fragments[j] is Segment(_, _, Dashed)
        removed[j] = true
        i += 1
      }
      if i > start + 1 {
        fragments[index] = Segment(
          (x, y),
          (end.1, end.0),
          if dashed {
            Dashed
          } else {
            Solid
          },
        )
      }
    }
  }
  let joined = []
  for i, f in fragments {
    if !removed[i] {
      joined.push(f)
    }
  }
  joined
}
