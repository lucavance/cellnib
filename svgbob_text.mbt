// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/{string_buffer,cell_buffer}.rs and
// buffer/fragment_buffer/fragment/text.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Offer upstream cell and text grouping as an opt-in.

///|
/// Use Svgbob 0.7.6 text placement for existing diagrams. Punctuation in
/// identifiers may become strokes. Non-ASCII words can split because this
/// mode follows byte-based adjacency. Put literal labels in double quotes.
/// This mode also follows the reference's stroke joining and paint order.
/// Set strict_elements=true to replay box strokes shared with open contacts.
///
/// ```mbt check
/// test {
///   assert_true(@cellnib.to_svg_with_svgbob_text("a_b").contains("<line"))
///   assert_true(@cellnib.to_svg("a_b").contains(">a_b</text>"))
///   let box = "┌─┐\n└┬┘\n │\n o"
///   let strict = @cellnib.to_svg_with_svgbob_text(box, strict_elements=true)
///   assert_eq(
///     strict,
///     @cellnib.parse(box, svgbob_text=true, strict_elements=true).to_svg(),
///   )
/// }
/// ```
pub fn to_svg_with_svgbob_text(
  input : String,
  settings~ : Settings = Settings::default(),
  strict_elements~ : Bool = false,
) -> String {
  parse(input, svgbob_text=true, strict_elements~).to_svg(settings~)
}

///|
/// Match the eight-neighbour spans before any curve can consume a cell.
fn Grid::text_groups(self : Grid) -> Array[Array[Int32]] {
  let groups = self.rows.map(row => Array::make(row.cells.length(), -1))
  let mut id = 0
  for y, row in self.rows {
    for x, ch in row.cells {
      if blank(ch) || groups[y][x] >= 0 {
        continue
      }
      groups[y][x] = id
      let todo = [(x, y)]
      while todo.pop() is Some((a, b)) {
        for v in (b - 1)..<=(b + 1) {
          for u in (a - 1)..<=(a + 1) {
            if !blank(self.at(u, v)) && groups[v][u] < 0 {
              groups[v][u] = id
              todo.push((u, v))
            }
          }
        }
      }
      id += 1
    }
  }
  groups
}

///|
/// Remember the newest word ending at each column within each span.
/// Rust CellText::can_merge measures content.len() in UTF-8 bytes.
priv struct LegacyWords {
  waiting : Map[(Int32, Int32), Int32]
  words : Array[(Int32, StringBuilder)]
}

///|
fn LegacyWords::new() -> LegacyWords {
  { waiting: Map([]), words: [], }
}

///|
fn LegacyWords::add(
  self : LegacyWords,
  group : Int32,
  x : Int32,
  ch : Char,
) -> Unit {
  let index = match self.waiting.get((group, x)) {
    Some(index) => index
    None => {
      self.words.push((x, StringBuilder()))
      self.words.length() - 1
    }
  }
  self.waiting.remove((group, x))
  self.words[index].1.write_char(ch)
  let key = (group, x + svgbob_width(ch))
  self.waiting[key] = self.waiting.get(key).unwrap_or(-1).max(index)
}

///|
fn LegacyWords::emit(
  self : LegacyWords,
  y : Int32,
  out : Array[Fragment],
) -> Unit {
  for word in self.words {
    out.push(
      Text(
        word.0 * CellWidth + 2,
        y * CellHeight + 12,
        word.1.to_string(),
        preserve=false,
      ),
    )
  }
}

///|
fn svgbob_width(ch : Char) -> Int32 {
  if ch <= '\u007f' {
    1
  } else if ch <= '\u07ff' {
    2
  } else if ch <= '\uffff' {
    3
  } else {
    4
  }
}
