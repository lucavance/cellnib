///|
test "upstream styling attaches four classes and leaves two tags beside branches" {
  // Source: Svgbob 0.7.6 crates/svgbob/tests/styling.rs (Apache-2.0).
  let input =
    #|
    #|.----------.   .----------.
    #||{w} A     |-->|{w} B     |
    #|'----------'   '----------'
    #|
    #|.----------.   .----------.
    #||{w} A     |<--|{w} B     |
    #|'----------'   '----------'
    #|
    #|.----------.   .----------.
    #||{w} A     |<->|{w} B     |
    #|'----------'   '----------'
    #|
    #|# Legend:
    #|w = {
    #| fill: #abadb0;
    #|}
  let diagram = @cellnib.render(input)
  assert_eq((diagram.width, diagram.height), (224, 208))
  let root = @xml.Document::read_from(diagram.svg).root
  let rects = []
  let tags = []
  for child in root.elements() {
    if child.name == "rect" && child.attr("class") == Some("solid nofill w") {
      rects.push((coord(child, "x"), coord(child, "y")))
    } else if child.name == "text" && child.text_content() == "{w}" {
      tags.push((coord(child, "x"), coord(child, "y")))
    }
  }
  assert_eq(rects, [(124, 24), (4, 88), (4, 152), (124, 152)])
  assert_eq(tags, [(10, 44), (130, 108)])
  assert_true(
    root
    .element("style")
    .unwrap()
    .text_content()
    .contains(".cellnib .w {fill: #abadb0;}"),
  )
}

///|
test "multiple tag classes attach to the innermost box and quoted tags remain text" {
  let input =
    #|+---------------+
    #|| +-----------+ |
    #|| | {a,b}     | |
    #|| +-----------+ |
    #|| {outer} "{q}" |
    #|+---------------+
    #|{alone}
    #|# Legend:
    #|a = {fill: pink}
    #|b = {stroke: blue}
  let root = @xml.Document::read_from(@cellnib.to_svg(input)).root
  let rectangles = root
    .elements()
    .filter(n => n.name == "rect" && n.attr("class") != Some("backdrop"))
  assert_eq(rectangles.map(n => n.attr("class")), [
    Some("solid nofill outer"),
    Some("solid nofill a b"),
  ])
  assert_eq(
    root.elements().filter(n => n.name == "text").map(n => n.text_content()),
    ["{alone}", "{q}"],
  )
  let css = root.element("style").unwrap().text_content()
  assert_true(
    css.contains(".cellnib .a {fill: pink}\n.cellnib .b {stroke: blue}"),
  )
}

///|
test "legend heading respects quotes, Unicode display columns, CRLF and incomplete rules" {
  let input = "中--> \"# Legend:\"\r\n# Legend:\r\n_w2 = {\r\nfill: red;\r\n}\r\nbad = {"
  let root = @xml.Document::read_from(@cellnib.to_svg(input)).root
  let control = @xml.Document::read_from(
      @cellnib.to_svg("中--> \"# Legend:\""),
    ).root
  assert_eq(
    (root.attr("width"), root.attr("height")),
    (control.attr("width"), control.attr("height")),
  )
  assert_eq(root.element("line").unwrap().attr("x1"), Some("16"))
  assert_true(
    root
    .elements()
    .any(n => n.name == "text" && n.text_content() == "# Legend:"),
  )
  let css = root.element("style").unwrap().text_content()
  assert_true(css.contains("._w2 {fill: red;}"))
  assert_false(css.contains(".bad {"))
}

///|
test "a malformed class tag inside a closed box remains visible" {
  let input = "+-------+\n| {1ab} |\n+-------+"
  assert_eq(
    @xml.Document::read_from(@cellnib.to_svg(input)).root
    .element("text")
    .unwrap()
    .text_content(),
    "{1ab}",
  )
}
