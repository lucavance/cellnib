///|
test "Unicode strokes and directional bends follow the source columns" {
  check_scene(
    "\n  ╭─────╮\n  │ API │\n  ╰─────╯",
    80,
    80,
    [RoundedRect(20, 24, 68, 56, 4), Label(34, 44, "API")],
  )
  check_scene("╭─╮\n╰─╯", 32, 48, [RoundedRect(4, 8, 20, 24, 4)])
  check_scene("╯ │", 32, 32, [
    Line(4, 0, 4, 4),
    Arc("M 4,4 A 4,4 0,0,1 0,8"),
    Line(20, 0, 20, 16),
  ])
}

///|
test "open or concave Unicode outlines retain their individual bends" {
  let open_shape = @cellnib.to_svg(" ╭─╮\n │\n ╰─╯")
  assert_false(open_shape.contains("<rect x="))
  let (_, _, shapes) = scene(
    @cellnib.to_svg("╭──╮\n│  ╰─╮\n╰────╯"),
  )
  assert_eq(shapes.length(), 12)
  assert_true(shapes.contains(Arc("M 28,20 A 4,4 0,0,0 32,24")))
  assert_true(shapes.contains(Line(28, 12, 28, 20)))
}

///|
test "tilde runs support arrowheads and mixed solid and broken characters" {
  check_scene("<~~~>", 48, 32, [
    Polygon("8,4 0,8 8,12"),
    Broken(8, 8, 32, 8),
    Polygon("32,4 40,8 32,12"),
  ])
  check_scene("~--~ ~", 56, 32, [Broken(0, 8, 32, 8), Broken(40, 8, 48, 8)])
}

///|
test "quotes preserve Unicode drawing characters and tildes as one label" {
  check_scene("\"╭─╮ ~\"", 16, 32, [Label(2, 12, "╭─╮ ~")])
}
