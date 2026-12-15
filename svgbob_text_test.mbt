///|
test "Svgbob text is opt-in and punctuation in quotes stays literal" {
  let (w, h, shapes) = scene(@cellnib.to_svg_with_svgbob_text("a_b"))
  assert_eq((w, h), (32, 32))
  assert_eq(shapes, [Line(8, 16, 16, 16), Label(2, 12, "a"), Label(18, 12, "b")])
  check_scene("a_b", 32, 32, [Label(2, 12, "a_b")])
  let quoted = "\"a_b fn()\" X"
  assert_eq(
    scene(@cellnib.to_svg_with_svgbob_text(quoted)),
    scene(@cellnib.to_svg(quoted)),
  )
  let (_, _, call) = scene(@cellnib.to_svg_with_svgbob_text("fn()"))
  assert_eq(call, [
    Arc("M 24,0 A 16,16 0,0,0 24,16"),
    Arc("M 24,0 A 16,16 0,0,1 24,16"),
    Label(2, 12, "fn"),
  ])
}

///|
test "Svgbob groups letters by byte distance only within a connected span" {
  let icon = "\u{26d1}\u{fe0f}"
  let (_, _, apart) = scene(@cellnib.to_svg_with_svgbob_text(icon + " Problem"))
  assert_eq(apart, [
    Label(2, 12, "\u{26d1}"),
    Label(10, 12, "\u{fe0f}"),
    Label(26, 12, "Problem"),
  ])
  let (_, _, together) = scene(
    @cellnib.to_svg_with_svgbob_text(icon + " Problem\n----------"),
  )
  assert_eq(together, [
    Line(0, 24, 80, 24),
    Label(2, 12, "\u{26d1}P"),
    Label(10, 12, "\u{fe0f}roblem"),
  ])
  check_scene(icon + " Problem", 88, 32, [
    Label(2, 12, icon),
    Label(26, 12, "Problem"),
  ])
}

///|
test "Svgbob canvas and scale account for padded columns" {
  let (w, h, words) = scene(
    @cellnib.to_svg_with_svgbob_text("\u{4e2d}\u{6587}"),
  )
  assert_eq((w, h), (32, 32))
  assert_eq(words, [Label(2, 12, "\u{4e2d}"), Label(18, 12, "\u{6587}")])
  let settings = {
    ..@cellnib.Settings::default(),
    scale: 4.0,
    include_backdrop: false,
  }
  let svg = @cellnib.to_svg_with_svgbob_text("x_y", settings~)
  assert_eq(
    scene(svg),
    (16, 16, [Line(4, 8, 8, 8), Label(1, 6, "x"), Label(9, 6, "y")]),
  )
  assert_false(svg.contains("<rect"))
}
