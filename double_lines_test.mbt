///|
test "both parallel borders become independent closed contours" {
  let input = "╔══╗\n║中║\n╚══╝"
  check_scene(input, 40, 64, [
    Line(2, 8, 30, 8),
    Line(2, 44, 30, 44),
    Line(2, 8, 2, 44),
    Line(30, 8, 30, 44),
    Line(6, 12, 26, 12),
    Line(6, 40, 26, 40),
    Line(6, 12, 6, 40),
    Line(26, 12, 26, 40),
    Label(10, 28, "中"),
  ])
  let root = @xml.Document::read_from(@cellnib.to_svg(input)).root
  assert_eq(
    root
    .elements()
    .count_if(e => e.name == "rect" && e.attr("class") != Some("backdrop")),
    2,
  )
}

///|
test "a cross in a double table closes four distinct inner cells" {
  let root = @xml.Document::read_from(
      @cellnib.to_svg("╔╦╗\n╠╬╣\n╚╩╝"),
    ).root
  let rects = []
  for e in root.elements() {
    if e.name == "rect" && e.attr("class") != Some("backdrop") {
      rects.push(
        (coord(e, "x"), coord(e, "y"), coord(e, "width"), coord(e, "height")),
      )
    }
  }
  assert_eq(rects, [
    (2, 8, 20, 36),
    (6, 12, 4, 12),
    (14, 12, 4, 12),
    (6, 28, 4, 12),
    (14, 28, 4, 12),
  ])
  assert_true(root.element("line") is None)
}

///|
test "mixed corners connect to single lines along the appropriate axis" {
  check_scene("╒═╕\n│ │\n╘═╛", 32, 64, [
    Line(4, 8, 20, 8),
    Line(4, 8, 4, 44),
    Line(4, 12, 20, 12),
    Line(20, 8, 20, 44),
    Line(4, 40, 20, 40),
    Line(4, 44, 20, 44),
  ])
  check_scene("╓─╖\n║ ║\n╙─╜", 32, 64, [
    Line(2, 8, 22, 8),
    Line(2, 8, 2, 40),
    Line(6, 8, 6, 40),
    Line(18, 8, 18, 40),
    Line(22, 8, 22, 40),
    Line(2, 40, 22, 40),
  ])
}

///|
test "parallel runs stop at spaces and quoted box glyphs" {
  check_scene("══ ═", 40, 32, [
    Line(0, 8, 16, 8),
    Line(0, 12, 16, 12),
    Line(24, 8, 32, 8),
    Line(24, 12, 32, 12),
  ])
  check_scene("\"╔═╝\"", 16, 32, [Label(2, 12, "╔═╝")])
}

///|
test "a double frame puts legend colors on the inner rectangle" {
  let input = "╔═══╗\n║{a}║\n╚═══╝\n# Legend:\na = {fill: orange;}"
  let settings = { ..@cellnib.Settings::default(), scale: 6.0, }
  let root = @xml.Document::read_from(
      @cellnib.to_svg_with_settings(input, settings),
    ).root
  let rects = root
    .elements()
    .filter(n => n.name == "rect" && n.attr("class") != Some("backdrop"))
  assert_eq(rects.map(n => n.attr("class")), [
    Some("solid nofill"),
    Some("solid nofill a"),
  ])
  assert_eq(rects.map(n => n.attr("x")), [Some("1.5"), Some("4.5")])
}
