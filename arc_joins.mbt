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
  if self.at(x, y - 1) == '.' ||
    self.at(right, y - 1) == '.' ||
    self.at(x, y + 1) is ('\'' | '`') ||
    self.at(right, y + 1) is ('\'' | '`') {
    return
  }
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
  self.record_arc(fragments[fragments.length() - 2], x, y)
  self.record_arc(fragments.last().unwrap(), right, y)
  self.rows[y].cells[x] = ' '
  self.rows[y].cells[right] = ' '
  // Leave underscores for edge_strokes so adjoining bars and slashes
  // contribute their half-cell or full-cell extensions.
}

///|
/// Dots connect quote tops. Quotes connect dot centers. Record these
/// strokes before consuming punctuation shared with another corner.
fn Grid::dotted_diagonal(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Bool {
  let ch = self.at(x, y)
  let cx = x * CellWidth + 4
  let top = y * CellHeight
  let mut found = false
  for step in [-1, 1] {
    let quote = if step < 0 { '\'' } else { '`' }
    let dx = step * CellWidth
    if ch == '.' &&
      self.at(x - step, y) == quote &&
      self.at(x + step, y + 1) == quote {
      write_line(out, cx - dx, top, cx + dx, top + 16, style=Dashed)
      found = true
    }
    if (ch == '\'' || (ch == '`' && step > 0)) &&
      self.at(x + step, y) == '.' &&
      self.at(x - step, y - 1) == '.' {
      write_line(out, cx - dx, top - 8, cx + dx, top + 8, style=Dashed)
      found = true
    }
  }
  found
}

///|
fn Grid::arc_joins(self : Grid, fragments : Array[Fragment]) -> Unit {
  let erase : Map[(Int32, Int32), Bool] = Map([])
  for pos, _ in self.junctions {
    erase[pos] = true
  }
  for y, row in self.rows {
    for x, ch in row.cells {
      let left = x * CellWidth
      let top = y * CellHeight
      if ch is ('.' | '\'' | '`') && self.dotted_diagonal(fragments, x, y) {
        erase[(x, y)] = true
      }
      if ch == '(' {
        self.split_circle(fragments, x, y)
        if self.at(x, y) != ch {
          continue
        }
      }
      let first = fragments.length()
      match ch {
        '.' | '\'' if self.offset_corner(fragments, x, y) =>
          erase[(x, y)] = true
        '(' | ')' =>
          if (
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
            if above == '.' && ch == '\'' && !vertical_stroke(self.at(x, y - 1)) {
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
      for i in first..<fragments.length() {
        self.record_arc(fragments[i], x, y)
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
    let ch = self.at(x, y)
    if ch is ('.' | '\'' | '`') {
      self.junctions[(x, y)] = ch
      if self.mark(x, y) is (Corner(..) | VerticalEnd(..)) {
        continue
      }
    }
    self.rows[y].cells[x] = ' '
  }
}
