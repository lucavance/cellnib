// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs and
// crates/svgbob/src/map/{ascii_map,unicode_map}.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Classify text, stroke endpoints and junctions from neighbouring cells.

///|
priv struct Grid {
  rows : Array[Array[Char]]
  literals : Array[(Int32, Int32, String)]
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
  let literals = []
  let mut last_column = 0
  let mut last_row = 0
  for line in input.split("\n") {
    let row = line.iter().collect()
    extract_literals(row, rows.length(), literals)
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
    literals,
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
  match stroke {
    '-' => ch is ('-' | '+' | '─' | '~')
    '|' => ch is ('|' | '+' | '│')
    _ => false
  }
}

///|
priv enum Mark {
  Space
  Label
  Horizontal
  Vertical
  Join
  BrokenVertical
  VerticalEnd(down~ : Bool)
  ForwardSlash
  Corner(right~ : Bool, down~ : Bool)
  OpenEnd
  HorizontalArrow(right~ : Bool, filled~ : Bool, outlined~ : Bool)
  VerticalArrow(down~ : Bool, filled~ : Bool)
}

///|
fn horizontal_stroke(ch : Char) -> Bool {
  ch is ('-' | '─' | '~')
}

///|
fn vertical_stroke(ch : Char) -> Bool {
  ch is ('|' | '│' | ':')
}

///|
fn Grid::is_broken(self : Grid, x : Int32, y : Int32) -> Bool {
  self.at(x, y) == ':' &&
  (vertical_stroke(self.at(x, y - 1)) || vertical_stroke(self.at(x, y + 1)))
}

///|
fn Grid::mark(self : Grid, x : Int32, y : Int32) -> Mark {
  match self.at(x, y) {
    '-' | '─' | '~' => Horizontal
    '/' => ForwardSlash
    // Beside an upper-right slash, the ASCII bar needs another stroke to draw.
    '|' if self.at(x + 1, y - 1) == '/' &&
      self.at(x - 1, y + 1) != '/' &&
      !horizontal_stroke(self.at(x - 1, y)) &&
      !horizontal_stroke(self.at(x + 1, y)) => Label
    '|' | '│' => Vertical
    '╭' => Corner(right=true, down=true)
    '╮' => Corner(right=false, down=true)
    '╰' => Corner(right=true, down=false)
    '╯' => Corner(right=false, down=false)
    '+' if connects(self.at(x - 1, y), '-') ||
      connects(self.at(x + 1, y), '-') ||
      connects(self.at(x, y - 1), '|') ||
      connects(self.at(x, y + 1), '|') => Join
    ':' if self.is_broken(x, y) => BrokenVertical
    '.' | '\'' | '`' => {
      let down = self.at(x, y) == '.'
      let side = self.at(x, if down { y + 1 } else { y - 1 })
      let right = connects(self.at(x + 1, y), '-')
      if (right || connects(self.at(x - 1, y), '-')) &&
        (side == ':' || connects(side, '|')) {
        Corner(right~, down~)
      } else if self.at(x, y) != '`' && vertical_stroke(side) {
        VerticalEnd(down~)
      } else {
        Label
      }
    }
    'o' if self.at(x - 1, y) is ('-' | '~' | '─') ||
      self.at(x + 1, y) is ('-' | '~' | '─') ||
      self.at(x, y - 1) == '|' ||
      self.at(x, y + 1) == '|' => OpenEnd
    '>' | '<' => {
      let right = self.at(x, y) == '>'
      let direction = if right { 1 } else { -1 }
      let behind = self.at(x - direction, y)
      let shaft = connects(behind, '-')
      let filled = shaft || behind == self.at(x, y)
      let outlined = !shaft && connects(self.at(x + direction, y), '-')
      if filled || outlined {
        HorizontalArrow(right~, filled~, outlined~)
      } else {
        Label
      }
    }
    '^' | 'V' | 'v' => {
      let down = self.at(x, y) != '^'
      let direction = if down { 1 } else { -1 }
      let filled = connects(self.at(x, y - direction), '|')
      if filled || connects(self.at(x, y + direction), '|') {
        VerticalArrow(down~, filled~)
      } else {
        Label
      }
    }
    ch if blank(ch) => Space
    _ => Label
  }
}
