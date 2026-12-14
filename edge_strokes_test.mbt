///|
test "top and bottom strokes attach to the correct cell edge" {
  check_scene("‾¯‾\n___", 32, 48, [Line(0, 0, 24, 0), Line(0, 32, 24, 32)])
  check_scene("/__\\", 40, 32, [
    Line(8, 0, 0, 16),
    Line(0, 16, 32, 16),
    Line(24, 0, 32, 16),
  ])
  check_scene("  ___\n-|___|-", 64, 48, [
    Line(12, 16, 44, 16),
    Line(0, 24, 12, 24),
    Line(12, 16, 12, 32),
    Line(12, 32, 44, 32),
    Line(44, 16, 44, 32),
    Line(44, 24, 56, 24),
  ])
}

///|
test "underscores inside labels and quoted punctuation stay literal" {
  check_scene("a_b foo__bar _x y_ \"___\"", 152, 32, [
    Label(2, 12, "a_b"),
    Label(34, 12, "foo__bar"),
    Label(106, 12, "_x"),
    Label(130, 12, "y_"),
    Label(154, 12, "___"),
  ])
  check_scene("Hello!", 56, 32, [Label(2, 12, "Hello!")])
  check_scene("!\n:\n!", 16, 64, [Broken(4, 0, 4, 48)])
}

///|
test "vertically adjacent corners close a compact box" {
  check_scene(".-.\n'-'", 32, 48, [RoundedRect(4, 8, 20, 24, 4)])
}

///|
test "a dashed outline retains its stroke and legend tag" {
  let input = ".~~~.\n!{a}:\n!   :\n`~~~'\n# Legend:\na = {fill: yellow;}"
  let root = @xml.Document::read_from(@cellnib.to_svg(input)).root
  assert_true(
    root.elements().any(child => child.attr("class") == Some("broken nofill a")),
  )
  assert_true(root.element("text") is None)
}

///|
test "a baseline crosses a vertical and preserves a wide identifier" {
  check_scene("__|__", 48, 32, [Line(0, 16, 40, 16), Line(20, 0, 20, 16)])
  check_scene("值_ 名_称", 80, 32, [
    Label(2, 12, "值"),
    Label(18, 12, "_"),
    Label(34, 12, "名"),
    Label(50, 12, "_称"),
  ])
}
