///|
/// Source offsets span the original codepoints for each display cell.
/// The second column of a wide character has an empty source range.
priv struct DisplayRow {
  source : Array[Char]
  cells : Array[Char]
  offsets : Array[Int32]
  utf16_offsets : Array[Int32]
}

///|
fn display_width(ch : Char) -> Int32 {
  if ch <= '\u007F' {
    1
  } else {
    @unicodewidth.char_width(ch, cjk=false).unwrap_or(1)
  }
}

///|
fn DisplayRow::from_line(
  source : Array[Char],
  y : Int32,
  literals : Array[(Int32, Int32, String)],
  svgbob_text~ : Bool,
) -> DisplayRow {
  let cells = []
  let offsets = []
  let utf16_offsets = [0]
  for ch in source {
    utf16_offsets.push(utf16_offsets.last().unwrap() + ch.utf16_len())
  }
  let mut i = 0
  while !svgbob_text && i < source.length() && display_width(source[i]) == 0 {
    i += 1
  }
  if i > 0 {
    literals.push((0, y, String::from_array(source[:i].to_owned())))
  }
  while i < source.length() {
    let ch = source[i]
    let start = i
    offsets.push(i)
    cells.push(ch)
    i += 1
    while !svgbob_text && i < source.length() && display_width(source[i]) == 0 {
      i += 1
    }
    // A variation selector can change the width of its base character.
    let width = if i == start + 1 {
      display_width(ch)
    } else {
      @unicodewidth.str_width(String::from_array(source[start:i].to_owned()))
    }
    if width == 2 {
      offsets.push(i)
      cells.push(' ')
    }
  }
  offsets.push(source.length())
  { source, cells, offsets, utf16_offsets, }
}

///|
fn DisplayRow::label(self : DisplayRow, first : Int32, end : Int32) -> String {
  String::from_array(
    self.source[self.offsets[first]:self.offsets[end]].to_owned(),
  )
}

///|
/// The original base character for a display cell, before recognition
/// consumes a curve or quoted literal. Continuation cells have no character
/// of their own.
fn DisplayRow::original_char(self : DisplayRow, index : Int32) -> Char? {
  guard index >= 0 && index + 1 < self.offsets.length() else { return None }
  let start = self.offsets[index]
  let end = self.offsets[index + 1]
  guard start < end && start < self.source.length() else { return None }
  Some(self.source[start])
}

///|
fn DisplayRow::is_wide(self : DisplayRow, index : Int32) -> Bool {
  index + 1 < self.cells.length() &&
  self.offsets[index + 1] == self.offsets[index + 2]
}
