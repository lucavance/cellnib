///|
test "square and rounded closed contours become rectangles" {
  let square = @cellnib.to_svg("+---+\n| X |\n+---+")
  assert_true(
    square.contains("<rect x=\"4\" y=\"8\" width=\"32\" height=\"32\""),
  )
  check_scene(" .---.\n | X |\n '---'", 56, 64, [
    RoundedRect(12, 8, 44, 40, 4),
    Label(26, 28, "X"),
  ])
}

///|
test "open corners, shared walls and attached branches remain strokes" {
  for
    input in [
      "+---+\n| X |\n+---", "+---+---+\n| A | B |\n+---+---+", box_input,
    ] {
    assert_false(@cellnib.to_svg(input).contains("<rect x="))
  }
}

///|
test "horizontal strokes cross an ASCII vertical bar and end at its center from one side" {
  check_scene("--|--", 48, 32, [Line(0, 8, 40, 8), Line(20, 0, 20, 16)])
  check_scene("-||-", 40, 32, [
    Line(0, 8, 12, 8),
    Line(12, 0, 12, 16),
    Line(20, 0, 20, 16),
    Line(20, 8, 32, 8),
  ])
  check_scene("--│--", 48, 32, [
    Line(0, 8, 16, 8),
    Line(20, 0, 20, 16),
    Line(24, 8, 40, 8),
  ])
  check_scene("--:--\n  :", 48, 48, [
    Line(0, 8, 16, 8),
    Broken(20, 0, 20, 32),
    Line(24, 8, 40, 8),
  ])
}
