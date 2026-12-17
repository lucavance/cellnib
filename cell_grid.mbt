// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Read the source at display-column offsets.

///|
/// One input column. A glyph includes its combining marks in default mode.
/// A width-two glyph is followed by a Continuation. Spaces are glyphs too.
#derive(Eq)
pub enum Cell {
  Glyph(String, width~ : Int32)
  Continuation
}

///|
/// Original drawing rows before shape recognition, excluding the Legend.
/// Empty input has zero rows. A final newline terminates the preceding row.
pub struct CellGrid {
  row_count : Int32
  priv data : Array[DisplayRow]
}

///|
fn Grid::source_grid(self : Grid) -> CellGrid {
  let n = self.rows.length()
  let row_count = if n > 0 && self.rows[n - 1].source.is_empty() {
    n - 1
  } else {
    n
  }
  { row_count, data: self.rows, }
}

///|
/// Read a source row with its quotes, combining marks and trailing spaces.
/// Rows and columns start at zero. Out-of-bounds lookups return None.
///
/// ```mbt check
/// test {
///   let grid = @cellnib.parse("a\n\nb\n").grid
///   assert_eq(grid.row_count, 3)
///   assert_eq(grid.line(1), Some(""))
///   assert_eq(grid.line(3), None)
/// }
/// ```
pub fn CellGrid::line(self : CellGrid, row : Int32) -> String? {
  guard row >= 0 && row < self.row_count else { return None }
  Some(String::from_array(self.data[row].source))
}

///|
/// Count display columns in one input row, including trailing spaces.
///
/// ```mbt check
/// test {
///   assert_eq(@cellnib.parse("中 ").grid.columns(0), Some(3))
/// }
/// ```
pub fn CellGrid::columns(self : CellGrid, row : Int32) -> Int32? {
  guard row >= 0 && row < self.row_count else { return None }
  Some(self.data[row].offsets.length() - 1)
}

///|
/// Read a zero-based (column, row). Leading marks with no base have no
/// column in default mode but remain available through line().
///
/// ```mbt check
/// test {
///   let grid = @cellnib.parse("中A").grid
///   assert_true(grid.cell(0, 0) is Some(Glyph("中", width=2)))
///   assert_true(grid.cell(1, 0) is Some(Continuation))
///   assert_true(grid.cell(2, 0) is Some(Glyph("A", width=1)))
///   assert_true(grid.cell(3, 0) is None)
/// }
/// ```
pub fn CellGrid::cell(self : CellGrid, column : Int32, row : Int32) -> Cell? {
  guard self.columns(row) is Some(count) && column >= 0 && column < count else {
    return None
  }
  let line = self.data[row]
  if line.offsets[column] == line.offsets[column + 1] {
    Some(Continuation)
  } else {
    Some(
      Glyph(
        line.label(column, column + 1),
        width=if line.is_wide(column) { 2 } else { 1 },
      ),
    )
  }
}
