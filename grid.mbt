// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs and
// crates/svgbob/src/map/ascii_map.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Use ragged MoonBit rows and classify orthogonal joins.

///|
priv struct Grid {
  rows : Array[Array[Char]]
  width : Int32
  height : Int32
}

///|
const CellWidth : Int32 = 8

///|
const CellHeight : Int32 = 16

///|
fn blank(ch : Char) -> Bool {
  ch == '\u0000' || ch.is_whitespace()
}

///|
fn Grid::from_text(input : String) -> Grid {
  let rows = []
  let mut last_column = 0
  let mut last_row = 0
  for line in input.split("\n") {
    let row = line.iter().collect()
    for column, ch in row {
      if !blank(ch) {
        last_column = last_column.max(column)
        last_row = rows.length()
      }
    }
    rows.push(row)
  }
  {
    rows,
    width: (last_column + 2) * CellWidth,
    height: (last_row + 2) * CellHeight,
  }
}

///|
fn Grid::at(self : Grid, x : Int32, y : Int32) -> Char {
  if y < 0 || y >= self.rows.length() || x < 0 || x >= self.rows[y].length() {
    ' '
  } else {
    self.rows[y][x]
  }
}

///|
fn connects(ch : Char, stroke : Char) -> Bool {
  ch == stroke || ch == '+'
}

///|
priv enum Mark {
  Space
  Label
  Horizontal
  Vertical
  Join
  RightArrow(filled~ : Bool, outlined~ : Bool)
}

///|
fn Grid::mark(self : Grid, x : Int32, y : Int32) -> Mark {
  match self.at(x, y) {
    '-' => Horizontal
    '|' => Vertical
    '+' if connects(self.at(x - 1, y), '-') ||
      connects(self.at(x + 1, y), '-') ||
      connects(self.at(x, y - 1), '|') ||
      connects(self.at(x, y + 1), '|') => Join
    '>' => {
      let left = self.at(x - 1, y)
      let shaft_on_left = connects(left, '-')
      let filled = shaft_on_left || left == '>'
      let outlined = !shaft_on_left && connects(self.at(x + 1, y), '-')
      if filled || outlined {
        RightArrow(filled~, outlined~)
      } else {
        Label
      }
    }
    ch if blank(ch) => Space
    _ => Label
  }
}
