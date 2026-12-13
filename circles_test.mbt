///|
test "adjacent and indented small circles keep the frame of their original cells" {
  check_scene("()  (_)", 64, 32, [Circle(8, 8, 4), Circle(44, 8, 8)])
  check_scene("\n   __\n  (__)", 56, 64, [Circle(32, 40, 12)])
  check_scene("中 ()", 48, 32, [Label(2, 12, "中"), Circle(32, 8, 4)])
}

///|
test "a circle consumes only its contour and preserves its contents" {
  check_scene(" .--.\n( OK )\n `--'", 56, 64, [
    Circle(24, 24, 20),
    Label(18, 28, "OK"),
  ])
  check_scene(" .--.\n(----)\n `--'", 56, 64, [
    Circle(24, 24, 20),
    Line(8, 24, 40, 24),
  ])
  check_scene(" .--.\n( 中 )\n `--'", 56, 64, [
    Circle(24, 24, 20),
    Label(18, 28, "中"),
  ])
}

///|
test "the circle edge can start at the left edge of the cell" {
  let input =
    #|   ___
    #| ,'   `.
    #|/       \
    #|\       /
    #| `.___.'
  check_scene(input, 80, 96, [Circle(36, 48, 36)])
  let settings = { ..@cellnib.Settings::default(), scale: 5.5, }
  let svg = @cellnib.to_svg_with_settings(input, settings)
  let c = @xml.Document::read_from(svg).root.element("circle").unwrap()
  assert_eq(
    (attr(c, "cx"), attr(c, "cy"), attr(c, "r")),
    ("24.75", "33", "24.75"),
  )
}

///|
test "circle tags attach to the inner shape while ordinary labels remain" {
  let input =
    #|+-----------+
    #||     _     |
    #||   .' '.   |
    #||  ({red})  |
    #||   `._.'   |
    #|| {outer}   |
    #|+-----------+
    #|# Legend:
    #|red = {fill: red;}
  let root = @xml.Document::read_from(@cellnib.to_svg(input)).root
  assert_eq(root.element("circle").unwrap().attr("class"), Some("nofill red"))
  assert_true(
    root.elements().any(n => n.attr("class") == Some("solid nofill outer")),
  )
  assert_true(root.element("text") is None)
}

///|
test "literal circles, function labels and unmatched parentheses stay text" {
  check_scene("\"() (_)\" fn() (a)", 144, 32, [
    Label(2, 12, "() (_)"),
    Label(74, 12, "fn()"),
    Label(114, 12, "(a)"),
  ])
  check_scene("\"()\"--> ", 64, 32, [
    Label(2, 12, "()"),
    Line(32, 8, 48, 8),
    Polygon("48,4 56,8 48,12"),
  ])
}

///|
test "a missing side leaves the horizontal stroke and opening as drawn" {
  check_scene("(---", 40, 32, [Label(2, 12, "("), Line(8, 8, 32, 8)])
}
