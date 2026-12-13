///|
test "the progress sample shows successive quarters at one radius" {
  check_scene(arc_progress, 328, 128, [
    Arc("M 20,8 A 32,32 0,0,1 52,40"),
    Arc("M 108,8 A 32,32 0,0,1 108,72"),
    Arc("M 196,8 A 32,32 0,1,1 164,40"),
    Circle(284, 40, 32),
    Label(266, 44, "完"),
    Label(282, 44, "成"),
    Label(10, 108, "25%"),
    Label(98, 108, "50%"),
    Label(186, 108, "75%"),
    Label(266, 108, "100%"),
  ])
}

///|
test "the legend color applies only to the completed step" {
  let root = @xml.Document::read_from(@cellnib.to_svg(arc_progress)).root
  assert_eq(root.element("circle").unwrap().attr("class"), Some("nofill a"))
  assert_true(
    root
    .elements()
    .filter(n => n.name == "path")
    .all(n => n.attr("class") == Some("nofill")),
  )
  assert_true(
    root
    .element("style")
    .unwrap()
    .text_content()
    .contains(".cellnib .a {fill: #ccfbf1; stroke: #0f766e;}"),
  )
}
