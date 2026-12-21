///|
test "default settings produce the public renderer and preview bytes" {
  let settings = @cellnib.Settings::default()
  for input in ["", "o--x", "中-->", "{a}\n# Legend:\na = {fill:red}"] {
    assert_eq(
      @cellnib.render(input).svg,
      @cellnib.to_svg_with_settings(input, settings),
    )
    assert_eq(
      @cellnib.to_svg(input),
      @cellnib.to_svg_with_settings(input, settings),
    )
  }
}

///|
test "fractional scale moves geometry while font and stroke retain their pixel sizes" {
  let settings = {
    ..@cellnib.Settings::default(),
    scale: 5.5,
    font_size: 19,
    font_family: "A&B",
    background: "beige",
    fill_color: "orange",
    stroke_color: "navy",
    stroke_width: 1.25,
  }
  let root = @xml.Document::read_from(
      @cellnib.to_svg_with_settings("A-->", settings),
    ).root
  assert_eq(
    (root.attr("width"), root.attr("height")),
    (Some("27.5"), Some("22")),
  )
  let line = root.element("line").unwrap()
  assert_eq(
    (line.attr("x1"), line.attr("y1"), line.attr("x2")),
    (Some("5.5"), Some("5.5"), Some("16.5")),
  )
  let text = root.element("text").unwrap()
  assert_eq((text.attr("x"), text.attr("y")), (Some("1.375"), Some("8.25")))
  assert_eq(
    root.element("polygon").unwrap().attr("points"),
    Some("16.5,2.75 22,5.5 16.5,8.25"),
  )
  let css = root.element("style").unwrap().text_content()
  for
    rule in [
      "font-family:A&B", "font-size:19px", "stroke:navy", "fill:navy", "stroke-width:1.25",
      "fill:beige", "fill:orange",
    ] {
    assert_true(css.contains(rule))
  }
}

///|
test "viewport overrides preserve scale and work independently of presentation flags" {
  for styles in [false, true] {
    for defs in [false, true] {
      for backdrop in [false, true] {
        let settings = {
          ..@cellnib.Settings::default(),
          include_styles: styles,
          include_defs: defs,
          include_backdrop: backdrop,
        }
        let root = @xml.Document::read_from(
            @cellnib.to_svg_with_override_size("--o", settings, 24.5, 80.25),
          ).root
        assert_eq(
          (root.attr("width"), root.attr("height")),
          (Some("24.5"), Some("80.25")),
        )
        assert_eq(root.element("style") is Some(_), styles)
        assert_eq(root.element("defs") is Some(_), defs)
        assert_eq(
          root.elements().any(n => n.attr("class") == Some("backdrop")),
          backdrop,
        )
        let line = root.element("line").unwrap()
        assert_eq((line.attr("x1"), line.attr("x2")), (Some("0"), Some("20")))
      }
    }
  }
}

///|
test "fractional rounded corners and paths use the same scale as straight lines" {
  let settings = { ..@cellnib.Settings::default(), scale: 3.0, }
  let closed = @xml.Document::read_from(
      @cellnib.to_svg_with_settings("╭─╮\n╰─╯", settings),
    ).root
  let rect = closed
    .elements()
    .filter(n => n.attr("class") == Some("solid nofill"))[0]
  assert_eq(
    (rect.attr("x"), rect.attr("width"), rect.attr("rx")),
    (Some("1.5"), Some("6"), Some("1.5")),
  )
  let open_corner = @xml.Document::read_from(
      @cellnib.to_svg_with_settings("╯", settings),
    ).root
    .element("path")
    .unwrap()
  assert_eq(open_corner.attr("d"), Some("M 1.5,1.5 A 1.5,1.5 0,0,1 0,3"))
}

///|
test "quoted spaces remain in the SVG with or without CSS" {
  for include_styles in [false, true] {
    let settings = { ..@cellnib.Settings::default(), include_styles, }
    let svg = @cellnib.to_svg_with_settings("\"|       |\"", settings)
    let root = @xml.Document::read_from(svg).root
    assert_eq(root.element("text").unwrap().text_content(), "|       |")
    assert_eq(svg.contains("xml:space=\"preserve\""), !include_styles)
    assert_eq(svg.contains("white-space:pre"), include_styles)
  }
}

///|
test "debug settings omit presentation scaffolding" {
  let svg = @cellnib.to_svg_with_settings("-->", @cellnib.Settings::for_debug())
  assert_false(svg.contains("<style>"))
  assert_false(svg.contains("<defs>"))
  assert_false(svg.contains("backdrop"))
  assert_true(svg.contains("<line"))
}
