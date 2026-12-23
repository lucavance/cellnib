// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Connect parenthesized sides left over after circle matching.

///|
/// A bracket whose inner corners meet slashes or punctuation supplies a
/// curved edge. Parentheses around ordinary words remain text.
fn Grid::curved_sides(
  self : Grid,
  outlines : Array[Outline],
  out : Array[Fragment],
) -> Unit {
  for y, row in self.rows {
    let mut winding_end = 0
    for x, ch in row.cells {
      guard ch is ('(' | ')') else { continue }
      // Repeated parentheses between two wires form a coil.
      if horizontal_stroke(self.at(x - 1, y)) {
        let mut end = x + 1
        while self.at(end, y) is ('(' | ')') {
          end += 1
        }
        if end > x + 1 && horizontal_stroke(self.at(end, y)) {
          winding_end = end
        }
      }
      let side = if ch == '(' { 1 } else { -1 }
      let col = x + side
      let upper = self.at(col, y - 1)
      let lower = self.at(col, y + 1)
      let up = upper == '.' || (upper == ',' && side == 1)
      let down = lower is ('\'' | '`')
      let sloping = has_diagonal(upper, -side) && has_diagonal(lower, side)
      let inside = !word_cell(self.at(x + side, y)) &&
        outlines.any(c => {
          let cx = x * CellWidth + 4
          let cy = y * CellHeight + 8
          cx > c.left && cx < c.right && cy > c.top && cy < c.bottom
        })
      if x >= winding_end && !up && !down && !sloping && !inside {
        continue
      }
      let at = if ch == '(' { (x + 1) * CellWidth } else { x * CellWidth }
      let top = y * CellHeight
      let bottom = top + CellHeight
      let sweep = side < 0
      let arm = at + 8 * side
      let short = at + 2 * side
      if up {
        out.push(Arc((arm, top - 8), (short, top - 4), 8, large=false, sweep~))
        self.record_arc(out.last().unwrap(), col, y - 1)
        write_line(out, short, top - 4, at, top)
        self.junctions[(col, y - 1)] = upper
      }
      // A vertical through the bracket takes precedence over an
      // unconnected side. Keep the bracket for the wire pass.
      let wired = self.bridge(x, y) is Some(_) ||
        self.at(x, y - 1) == '.' ||
        self.at(x, y + 1) is ('\'' | '`')
      if !wired {
        out.push(Arc((at, top), (at, bottom), 16, large=false, sweep~))
        self.record_arc(out.last().unwrap(), x, y)
      }
      if down {
        write_line(out, at, bottom, short, bottom + 4)
        out.push(
          Arc((short, bottom + 4), (arm, bottom + 8), 8, large=false, sweep~),
        )
        self.record_arc(out.last().unwrap(), col, y + 1)
        self.junctions[(col, y + 1)] = lower
      }
      for dy in [-1, 1] {
        if (if dy < 0 { up } else { down }) &&
          self.at(col + side, y + dy) == (if sweep { '<' } else { '>' }) {
          write_arrow(
            out,
            col + side,
            y + dy,
            right=!sweep,
            filled=true,
            outlined=false,
          )
          self.rows[y + dy].cells[col + side] = ' '
        }
      }
      if !wired {
        row.cells[x] = ' '
      }
    }
  }
}
