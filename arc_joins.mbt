// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Connect separated circular ends and their baseline strokes.

///|
/// A gap between two small curved ends splits the circle into arcs.
/// Leave parentheses enclosing ordinary words to the text renderer.
fn Grid::split_circle(
  self : Grid,
  fragments : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  let mut right = x + 1
  while right < self.rows[y].cells.length() && self.at(right, y) is (' ' | '_') {
    right += 1
  }
  // An unconsumed pair of caps in a connected drawing may have
  // underscores across the entire gap.
  guard right > x + 1 && self.at(right, y) == ')' else { return }
  let top = y * CellHeight
  let left_x = (x + 1) * CellWidth
  let right_x = right * CellWidth
  fragments.push(
    Arc(
      (left_x, top),
      (left_x, top + CellHeight),
      CellHeight,
      large=false,
      sweep=false,
    ),
  )
  fragments.push(
    Arc(
      (right_x, top),
      (right_x, top + CellHeight),
      CellHeight,
      large=false,
      sweep=true,
    ),
  )
  self.rows[y].cells[x] = ' '
  self.rows[y].cells[right] = ' '
  // Leave underscores for edge_strokes so adjoining bars and slashes
  // contribute their half-cell or full-cell extensions.
}

///|
/// In a descending run the apostrophes carry the dashed stroke through
/// adjacent dot centers. In a rising run the dots connect the tops of
/// the apostrophe cells. Keep unmatched punctuation as text.
fn Grid::dotted_diagonal(
  self : Grid,
  fragments : Array[Fragment],
  x : Int32,
  y : Int32,
  erase : Map[(Int32, Int32), Bool],
) -> Unit {
  let down = self.at(x, y) == '\''
  let step = if down { 1 } else { -1 }
  let neighbor = if down { '.' } else { '\'' }
  if erase.contains((x, y)) {
    return
  }
  let mut row = y
  let mut col = x
  while self.at(col, row) == self.at(x, y) &&
        self.at(col + 1, row) == neighbor &&
        self.at(col - 1, row - step) == neighbor {
    erase[(col, row)] = true
    if !down && row != y {
      erase[(col + 1, row)] = true
    }
    col += 2 * step
    row += 1
  }
  guard row > y else { return }
  let x1 = (x - step) * CellWidth + 4
  // The last apostrophe can meet the center of a terminal dot.
  let terminal = !down &&
    self.at(col, row) == '.' &&
    self.at(col + 1, row) == '\''
  if terminal {
    erase[(col + 1, row)] = true
  }
  let x2 = (if terminal { col } else { col - step }) * CellWidth + 4
  let top = if down { y * CellHeight - 8 } else { y * CellHeight }
  write_line(
    fragments,
    x1,
    top,
    x2,
    top + (row - y) * CellHeight + (if terminal { 8 } else { 0 }),
    style=Dashed,
  )
}

///|
/// Connect successive dot centers through a quote one column away on the
/// following row. Only the first and last dots of a straight run remain.
fn Grid::dot_runs(self : Grid, fragments : Array[Fragment]) -> Unit {
  let clear : Map[(Int32, Int32), Bool] = Map([])
  for y, row in self.rows {
    for x, ch in row.cells {
      guard ch == '.' else { continue }
      for side in [-1, 1] {
        // A leading apostrophe beside the first dot continues a contact
        // stroke through the quote cells, handled by dotted_diagonal.
        if side < 0 && self.at(x + 1, y) == '\'' {
          continue
        }
        let between = if side < 0 { '\'' } else { '`' }
        if self.at(x - side, y) == between &&
          self.at(x - 2 * side, y - 1) == '.' {
          continue
        }
        let mut col = x
        let mut end = y
        while self.at(col + side, end + 1) == between &&
              self.at(col + 2 * side, end + 1) == '.' {
          if end > y {
            clear[(col, end)] = true
          }
          clear[(col + side, end + 1)] = true
          end += 1
          col += 2 * side
        }
        if end > y {
          write_line(
            fragments,
            x * CellWidth + 4,
            y * CellHeight + 8,
            col * CellWidth + 4,
            end * CellHeight + 8,
            style=Dashed,
          )
        }
      }
    }
  }
  for pos, _ in clear {
    self.rows[pos.1].cells[pos.0] = ' '
  }
}

///|
fn Grid::arc_joins(self : Grid, fragments : Array[Fragment]) -> Unit {
  self.dot_runs(fragments)
  let erase : Map[(Int32, Int32), Bool] = Map([])
  for y, row in self.rows {
    for x, ch in row.cells {
      let left = x * CellWidth
      let top = y * CellHeight
      match ch {
        '.' | '\'' if self.offset_corner(fragments, x, y) =>
          erase[(x, y)] = true
        '(' | ')' => {
          if ch == '(' {
            self.split_circle(fragments, x, y)
          }
          if self.at(x, y) == ch &&
            (
              (self.at(x - 1, y) == '_' && !word_cell(self.at(x - 2, y))) ||
              (self.at(x + 1, y) == '_' && !word_cell(self.at(x + 2, y)))
            ) &&
            self.bridge(x, y) is None {
            let edge = if ch == '(' { left + CellWidth } else { left }
            fragments.push(
              Arc(
                (edge, top),
                (edge, top + CellHeight),
                16,
                large=false,
                sweep=ch == ')',
              ),
            )
            erase[(x, y)] = true
          }
        }
        '.' if self.at(x + 1, y) == '\'' && self.at(x - 1, y + 1) == '\'' =>
          self.dotted_diagonal(fragments, x, y, erase)
        '\'' if self.at(x + 1, y) == '.' && self.at(x - 1, y - 1) == '.' =>
          self.dotted_diagonal(fragments, x, y, erase)
        '.' if self.at(x + 1, y) == '\'' && self.at(x - 1, y + 1) == '/' => {
          fragments.push(
            Arc(
              (left + 16, top),
              (left, top + 16),
              32,
              large=false,
              sweep=false,
            ),
          )
          erase[(x, y)] = true
        }
        '.' if self.at(x - 1, y) is ('\'' | '`') &&
          self.at(x + 1, y + 1) == '\\' => {
          fragments.push(
            Arc(
              (left - 8, top),
              (left + 8, top + 16),
              32,
              large=false,
              sweep=true,
            ),
          )
          erase[(x, y)] = true
        }
        '`' if self.at(x + 1, y) == '.' && self.at(x - 1, y - 1) == '\\' => {
          fragments.push(
            Arc(
              (left, top),
              (left + 16, top + 16),
              32,
              large=false,
              sweep=false,
            ),
          )
          erase[(x, y)] = true
        }
        '\'' if self.at(x - 1, y) == '.' && self.at(x + 1, y - 1) == '/' => {
          fragments.push(
            Arc(
              (left + 8, top),
              (left - 8, top + 16),
              32,
              large=false,
              sweep=true,
            ),
          )
          erase[(x, y)] = true
          if self.at(x - 2, y) == '_' {
            erase[(x - 2, y)] = true
          }
        }
        '\'' | '`' =>
          for side in [-1, 1] {
            if ch == '`' && side < 0 {
              continue
            }
            let next = self.at(x + side, y)
            guard horizontal_stroke(next) || next == '+' else { continue }
            let above = self.at(x - side, y - 1)
            if above == '.' {
              let center = left + 4
              let end = if next == '+' {
                center + side * 8
              } else {
                center + side * 4
              }
              fragments.push(
                Arc(
                  (center - side * 8, top),
                  (center, top + 8),
                  8,
                  large=false,
                  sweep=side < 0,
                ),
              )
              write_line(
                fragments,
                center.min(end),
                top + 8,
                center.max(end),
                top + 8,
              )
              if next == '+' && !self.has_other_arms(x + side, y, side) {
                erase[(x + side, y)] = true
              }
              erase[(x, y)] = true
            } else if above == '_' {
              let edge = left + 4 - side * 4
              write_line(fragments, edge, top, edge + side * 8, top + 8)
              if !vertical_stroke(self.at(x, y - 1)) {
                erase[(x, y)] = true
              }
            }
          }
        _ => ()
      }
    }
  }
  // A baseline shared by two joins is drawn once, at the cell's bottom edge.
  for pos, _ in erase {
    let (x, y) = pos
    if self.at(x, y) == '_' {
      let base = (y + 1) * CellHeight
      write_line(fragments, x * CellWidth, base, (x + 1) * CellWidth, base)
    }
    self.rows[y].cells[x] = ' '
  }
}
