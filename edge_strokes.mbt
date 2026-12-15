// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/{ascii_map,unicode_map}.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Trace baselines after curve recognition, preserving identifiers.

///|
fn word_cell(ch : Char) -> Bool {
  ch.is_ascii_alphabetic() ||
  ch.is_ascii_digit() ||
  (ch > '\u007F' && display_width(ch) == 2)
}

///|
/// A baseline can meet a bar on either side of the row boundary, or
/// span a diagonal down to its far corner.
fn Grid::edge_strokes(self : Grid, out : Array[Fragment]) -> Unit {
  for y, row in self.rows {
    let first = out.length()
    let mut x = 0
    while x < row.cells.length() {
      let ch = row.cells[x]
      let start = x
      x += 1
      guard ch is ('_' | '‾' | '¯') else { continue }
      let bottom = ch == '_'
      while x < row.cells.length() &&
            (if bottom {
              row.cells[x] == '_'
            } else {
              row.cells[x] is ('‾' | '¯')
            }) {
        x += 1
      }
      // The second display column of a wide character has an empty source range.
      let follows_wide = start > 0 &&
        row.offsets[start] == row.offsets[start - 1]
      let before = self.at(start - 1, y)
      let after = self.at(x, y)
      // An edge abutting a wall or turning into a sloping connector can
      // still touch a label. Keep unconnected identifiers as text.
      let attached = x - start > 1 &&
        (
          before is ('|' | '/' | '^') ||
          after is ('|' | '\\') ||
          (after.is_ascii_digit() && self.at(start - 1, y + 1) == '|')
        )
      if !self.svgbob_text &&
        bottom &&
        (follows_wide || (!attached && (word_cell(before) || word_cell(after)))) {
        continue
      }
      if bottom {
        self.junctions[(start, y)] = '_'
        self.junctions[(x - 1, y)] = '_'
      }
      for i in start..<x {
        row.cells[i] = ' '
      }
      let boundary = if bottom { y + 1 } else { y }
      let join = (col : Int32, slash : Char) => {
        if bottom && self.at(col, y) == slash {
          CellWidth
        } else if bottom &&
          (self.at(col, y) == '|' || self.at(col, y + 1) == '|') {
          CellWidth / 2
        } else {
          0
        }
      }
      let left = start * CellWidth - join(start - 1, '/')
      let right = x * CellWidth + join(x, '\\')
      let height = boundary * CellHeight
      if out.length() > first &&
        out.last() is Some(Segment((prev, h), (end, _), Solid)) &&
        h == height &&
        left == end {
        out[out.length() - 1] = Segment((prev, h), (right, h), Solid)
      } else {
        write_line(out, left, height, right, height)
      }
    }
  }
}
