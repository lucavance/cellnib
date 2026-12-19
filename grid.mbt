// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs and
// crates/svgbob/src/map/{ascii_map,unicode_map}.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Classify text, stroke endpoints and junctions from neighbouring cells.

///|
priv struct Grid {
  rows : Array[DisplayRow]
  svgbob_text : Bool
  junctions : Map[(Int32, Int32), Char]
  literals : Array[(Int32, Int32, String)]
  legend : Array[(String, String)]
  // Curves consume their recognition cells. Keep their source ownership so
  // annotated elements do not have to rediscover those cells by geometry.
  source_regions : Array[(Element, Array[(Int32, Int32)])]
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
fn Grid::from_text(input : String, svgbob_text~ : Bool = false) -> Grid {
  let (drawing, legend) = split_legend(input)
  let rows = []
  let literals = []
  let mut last_column = 0
  let mut last_row = 0
  for line in drawing.split("\n") {
    let row = DisplayRow::from_line(
      line.iter().collect(),
      rows.length(),
      literals,
      svgbob_text~,
    )
    if extract_literals(row, rows.length(), literals) is Some(column) {
      if !svgbob_text {
        last_column = last_column.max(column)
      }
      last_row = rows.length()
    }
    for column, ch in row.cells {
      if !blank(ch) {
        last_column = last_column.max(
          if !svgbob_text && row.is_wide(column) {
            column + 1
          } else {
            column
          },
        )
        last_row = rows.length()
      }
    }
    rows.push(row)
  }
  {
    rows,
    svgbob_text,
    junctions: Map([]),
    literals,
    legend,
    source_regions: [],
    width: (last_column + 2) * CellWidth,
    height: (last_row + 2) * CellHeight,
  }
}

///|
fn Grid::at(self : Grid, x : Int32, y : Int32) -> Char {
  if y < 0 ||
    y >= self.rows.length() ||
    x < 0 ||
    x >= self.rows[y].cells.length() {
    ' '
  } else {
    let cells = self.rows[y].cells
    let ch = cells[x]
    // Diagram rules also query neighbouring cells. Present a neutral
    // text cell there, while DisplayRow::label retains the original word.
    if !self.svgbob_text &&
      ch is ('o' | 'O' | 'X' | 'v' | 'V') &&
      x > 0 &&
      x + 1 < cells.length() &&
      word_cell(cells[x - 1]) &&
      word_cell(cells[x + 1]) {
      '\uFFFC'
    } else {
      ch
    }
  }
}

///|
priv enum Mark {
  Space
  Label
  Horizontal
  Vertical
  Join
  BoxJoin(Int32)
  ParallelBox(Array[BoxStroke])
  Symbol(Char)
  BrokenVertical
  VerticalEnd(down~ : Bool)
  Diagonal
  Corner(right~ : Bool, down~ : Bool)
  Bridge
  EndMarker
  SlopingArrow
  SlopingCorner
  HorizontalArrow(right~ : Bool, filled~ : Bool, outlined~ : Bool)
  VerticalArrow(down~ : Bool, filled~ : Bool)
}

///|
fn horizontal_stroke(ch : Char) -> Bool {
  ch is ('-' | '─' | '–' | '—' | '~' | '┄')
}

///|
fn vertical_stroke(ch : Char) -> Bool {
  ch is ('|' | '│' | ':' | '!' | '╎' | '┊' | '┆')
}

///|
fn Grid::is_broken(self : Grid, x : Int32, y : Int32) -> Bool {
  let ch = self.at(x, y)
  ch is ('╎' | '┊' | '┆') ||
  (
    ch is (':' | '!') &&
    (vertical_stroke(self.at(x, y - 1)) || vertical_stroke(self.at(x, y + 1)))
  )
}

///|
fn join_arm(ch : Char, edge : Int32) -> Bool {
  connects(ch, edge) || ch is ('.' | ',' | '\'' | '`' | '*')
}

///|
fn Grid::mark(self : Grid, x : Int32, y : Int32) -> Mark {
  match self.at(x, y) {
    ch if horizontal_stroke(ch) => Horizontal
    '/' | '\\' | '╱' | '╲' | '╳' => Diagonal
    '|' if self.bar_span(x, y) is None &&
      !supports_horizontal(self.at(x - 1, y), RightEdge) &&
      !supports_horizontal(self.at(x + 1, y), LeftEdge) &&
      self.junction(x - 1, y) != '_' &&
      self.junction(x + 1, y) != '_' &&
      self.junction(x - 1, y - 1) != '_' &&
      self.junction(x + 1, y - 1) != '_' => Label
    '|' | '│' => Vertical
    '╭' => Corner(right=true, down=true)
    '╮' => Corner(right=false, down=true)
    '╰' => Corner(right=true, down=false)
    '╯' => Corner(right=false, down=false)
    ch if box_edges(ch) != 0 => BoxJoin(box_edges(ch))
    '=' if !self.svgbob_text &&
      word_cell(self.at(x - 1, y)) &&
      word_cell(self.at(x + 1, y)) => Label
    '(' | ')' if self.bridge(x, y) is Some(_) => Bridge
    'X' if self.cross_connected(x, y) => Join
    ch if double_lines.get(ch) is Some(lines) => ParallelBox(lines)
    '+' if join_arm(self.at(x - 1, y), RightEdge) ||
      join_arm(self.at(x + 1, y), LeftEdge) ||
      self.at(x, y - 1) is ('*' | '.' | ':' | '!') ||
      self.at(x, y + 1) is ('*' | '\'' | '`' | ':' | '!') ||
      connects(self.at(x, y - 1), BottomEdge) ||
      connects(self.at(x, y + 1), TopEdge) ||
      self.diagonal_span(x, y, -1) is Some(_) ||
      self.diagonal_span(x, y, 1) is Some(_) => Join
    ':' | '!' | '╎' | '┊' | '┆' if self.is_broken(x, y) => BrokenVertical
    '.' if self.through_slope(x, y) => SlopingCorner
    '.' | ',' | '\'' | '`' if self.sloping_join(x, y) is Some(_) =>
      SlopingCorner
    '.' | ',' | '\'' | '`' => {
      let ch = self.at(x, y)
      let down = ch is ('.' | ',')
      let side = self.junction(x, if down { y + 1 } else { y - 1 })
      let right = connects(self.at(x + 1, y), LeftEdge)
      // A two-row box joins opposite corners directly, without a bar.
      let opposite = if down {
        side is ('\'' | '`')
      } else {
        side == '.' || (ch == '`' && side == ',')
      }
      if (
          right ||
          (ch is ('.' | '\'') && connects(self.at(x - 1, y), RightEdge))
        ) &&
        (
          opposite ||
          side is (':' | '!') ||
          connects(side, if down { TopEdge } else { BottomEdge })
        ) {
        Corner(right~, down~)
      } else if ch is ('.' | '\'') && vertical_stroke(side) {
        VerticalEnd(down~)
      } else {
        Label
      }
    }
    'o' | 'O' | '*' | '#' if self.marker_connected(x, y) => EndMarker
    '◂' | '◄' | '◀' =>
      HorizontalArrow(right=false, filled=true, outlined=false)
    '▸' | '►' | '▶' =>
      HorizontalArrow(right=true, filled=true, outlined=false)
    '▲' | '▴' => VerticalArrow(down=false, filled=true)
    '▼' | '▾' => VerticalArrow(down=true, filled=true)
    ch if is_symbol(ch) => Symbol(ch)
    '>' | '<' => {
      let right = self.at(x, y) == '>'
      let direction = if right { 1 } else { -1 }
      let behind = self.at(x - direction, y)
      let shaft = connects(behind, if right { RightEdge } else { LeftEdge }) ||
        (self.svgbob_text && behind is ('o' | 'O' | '*' | '#'))
      let filled = shaft ||
        behind == self.at(x, y) ||
        behind == '.' ||
        (right && behind == '`') ||
        (!right && behind == '\'')
      let outlined = !shaft &&
        (
          (
            self.at(x + direction, y) is ('o' | 'O' | '*' | '#') &&
            (self.svgbob_text || self.marker_connected(x + direction, y))
          ) ||
          connects(
            self.at(x + direction, y),
            if right {
              LeftEdge
            } else {
              RightEdge
            },
          )
        )
      if filled || outlined {
        HorizontalArrow(right~, filled~, outlined~)
      } else {
        Label
      }
    }
    '^' | 'V' | 'v' => {
      let down = self.at(x, y) != '^'
      let direction = if down { 1 } else { -1 }
      let shaft = self.at(x, y - direction)
      let filled = self.is_broken(x, y - direction) ||
        connects(shaft, if down { BottomEdge } else { TopEdge })
      if filled ||
        connects(
          self.at(x, y + direction),
          if down {
            TopEdge
          } else {
            BottomEdge
          },
        ) {
        VerticalArrow(down~, filled~)
      } else if self.sloping_shaft(x, y, -1) ||
        self.sloping_shaft(x, y, 1) ||
        (down && (self.at(x - 1, y - 1) == '.' || self.at(x + 1, y - 1) == '.')) {
        SlopingArrow
      } else {
        Label
      }
    }
    ch if blank(ch) => Space
    _ => Label
  }
}

///|
/// A consumed dot or quote can still provide an end to another stroke.
fn Grid::junction(self : Grid, x : Int32, y : Int32) -> Char {
  self.junctions.get((x, y)).unwrap_or(self.at(x, y))
}
