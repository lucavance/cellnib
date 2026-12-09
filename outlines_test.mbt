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
