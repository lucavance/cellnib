///|
test "cell queries cover original columns even after tags and shapes are consumed" {
  let drawing = @cellnib.parse(
    "+-----+\n| {r} |\n+-----+\n# Legend:\nr = { fill: red; }",
  )
  let grid = drawing.grid
  assert_eq(grid.row_count, 3)
  assert_eq(grid.line(1), Some("| {r} |"))
  assert_true(grid.cell(0, 0) is Some(Glyph("+", width=1)))
  assert_true(grid.cell(2, 1) is Some(Glyph("{", width=1)))
  assert_true(grid.cell(4, 2) is Some(Glyph("-", width=1)))
  assert_eq(grid.columns(3), None)
  assert_true(grid.cell(1, 3) is None)
  assert_eq(drawing.legend[0], ("r", "fill: red;"))
  assert_eq(drawing.elements.length(), 1)
  assert_true(
    drawing.elements[0] is Rectangle(_, classes~, ..) && classes[0] == "r",
  )
}

///|
test "ragged rows distinguish missing cells from input whitespace and padded canvas" {
  let grid = @cellnib.parse("ab  \n\nc\n\n").grid
  assert_eq(grid.row_count, 4)
  assert_eq(grid.columns(0), Some(4))
  assert_eq(grid.columns(1), Some(0))
  assert_eq(grid.columns(3), Some(0))
  assert_true(grid.cell(3, 0) is Some(Glyph(" ", width=1)))
  assert_true(grid.cell(0, 1) is None)
  assert_true(grid.cell(1, 2) is None)
  assert_true(grid.cell(-1, 0) is None)
  assert_true(grid.cell(0, -1) is None)
  assert_true(grid.cell(2147483647, 0) is None)
  assert_eq(grid.line(-1), None)
  let empty = @cellnib.parse("")
  assert_eq(empty.grid.row_count, 0)
  assert_eq(empty.grid.columns(0), None)
  assert_true(empty.elements.is_empty())
  assert_eq((empty.width, empty.height), (16, 32))
}

///|
test "cells preserve double quotes wide glyphs and zero width marks" {
  let input = "\"中e\u{301}\"\n\u{301}X"
  let grid = @cellnib.parse(input).grid
  assert_eq(grid.columns(0), Some(5))
  assert_true(grid.cell(0, 0) is Some(Glyph("\"", width=1)))
  assert_true(grid.cell(1, 0) is Some(Glyph("中", width=2)))
  assert_true(grid.cell(2, 0) is Some(Continuation))
  assert_true(grid.cell(3, 0) is Some(Glyph("e\u{301}", width=1)))
  assert_true(grid.cell(4, 0) is Some(Glyph("\"", width=1)))
  assert_eq(grid.line(1), Some("\u{301}X"))
  assert_true(grid.cell(0, 1) is Some(Glyph("X", width=1)))
  let legacy = @cellnib.parse(input, svgbob_text=true).grid
  assert_eq(legacy.columns(0), Some(6))
  assert_true(legacy.cell(4, 0) is Some(Glyph("\u{301}", width=1)))
  assert_eq(legacy.line(0), grid.line(0))
}
