// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer/span.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: CellNib contributors, 2026. Replay shared box cells by edge ownership.

///|
/// Svgbob's second contact pass regenerates *all* strokes of a cell if at
/// least one was not accepted into an outline. Only the accepted parts need
/// replay here. Count across adjacent outlines before deciding on a cell.
fn Grid::replayed_strokes(
  self : Grid,
  fragments : Array[Fragment],
  consumed : Array[Bool],
) -> Array[Fragment] {
  let owned : Map[(Int32, Int32), Array[Fragment]] = Map([])
  for i, edge in fragments {
    guard consumed[i] && edge is Segment((x1, y1), (x2, y2), Solid) else {
      continue
    }
    let horizontal = y1 == y2
    let start = if horizontal { x1.min(x2) } else { y1.min(y2) }
    let end = if horizontal { x1.max(x2) } else { y1.max(y2) }
    let size = if horizontal { CellWidth } else { CellHeight }
    for n in (start / size)..<((end + size - 1) / size) {
      let x = if horizontal { n } else { x1 / CellWidth }
      let y = if horizontal { y1 / CellHeight } else { n }
      let ch = self.at(x, y)
      if double_lines.get(ch) is Some(parts) {
        for part in parts {
          match part {
            HorizontalAt(offset, a, b) if horizontal &&
              y * CellHeight + offset == y1 &&
              start <= x * CellWidth + a &&
              x * CellWidth + b <= end =>
              write_line(
                owned.get_or_init((x, y), fn() { [] }),
                x * CellWidth + a,
                y1,
                x * CellWidth + b,
                y1,
              )
            VerticalAt(offset, a, b) if !horizontal &&
              x * CellWidth + offset == x1 &&
              start <= y * CellHeight + a &&
              y * CellHeight + b <= end =>
              write_line(
                owned.get_or_init((x, y), fn() { [] }),
                x1,
                y * CellHeight + a,
                x1,
                y * CellHeight + b,
              )
            _ => ()
          }
        }
      } else if box_edges(ch) != 0 {
        // Single box glyphs have one horizontal and one vertical component.
        let parts = owned.get_or_init((x, y), fn() { [] })
        let a = start.max(n * size)
        let b = end.min((n + 1) * size)
        if horizontal {
          write_line(parts, a, y1, b, y1)
        } else {
          write_line(parts, x1, a, x1, b)
        }
      }
    }
  }
  let replay = []
  for pos, accepted in owned {
    let count = match double_lines.get(self.at(pos.0, pos.1)) {
      Some(parts) => parts.length()
      None => 2
    }
    if accepted.length() < count {
      replay.append(accepted)
    }
  }
  let joined = join_strokes(replay)
  joined.sort_by_key(paint_key)
  joined
}
