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

///|
test "Svgbob keeps separate caps when a long diagonal fails its area test" {
  let shaft = Array::makei(9, i => " ".repeat(i) + "\\").join("\n")
  check_scene(shaft, 80, 160, [Line(0, 0, 72, 144)])
  let (_, _, pieces) = scene(@cellnib.to_svg_with_svgbob_text(shaft))
  assert_eq(pieces, [Line(0, 0, 64, 128), Line(64, 128, 72, 144)])
  let (_, _, joined) = scene(
    @cellnib.to_svg_with_svgbob_text(shaft + "\n         \\\n          '--"),
  )
  assert_eq(joined, [
    Line(0, 0, 82, 164),
    Line(88, 168, 104, 168),
    Arc("M 82,164 A 8,8 0,0,0 88,168"),
  ])
}

///|
test "switch contacts split the bar where the next marker attaches" {
  let (_, _, contacts) = scene(
    @cellnib.to_svg_with_svgbob_text("  |\n |o\n | \n |o\n  |"),
  )
  assert_eq(contacts, [
    Line(20, 0, 20, 20),
    Line(20, 60, 20, 80),
    OpenMarker(12, 16, 20, 24),
    OpenMarker(12, 32, 20, 56),
  ])
  let (_, _, stub) = scene(@cellnib.to_svg_with_svgbob_text(":\no"))
  assert_eq(stub, [OpenMarker(4, 16, 4, 24), Label(2, 12, ":")])
}

///|
test "dot shared with one bracket still blocks a second curved side" {
  let (_, _, coil) = scene(@cellnib.to_svg_with_svgbob_text("  .\n ((("))
  assert_eq(coil, [
    Line(18, 12, 16, 16),
    Arc("M 24,8 A 8,8 0,0,0 18,12"),
    Arc("M 16,16 A 16,16 0,0,0 16,32"),
    Arc("M 32,16 A 16,16 0,0,0 32,32"),
    Label(18, 28, "("),
  ])
}

///|
test "double rules only claim the marker at a vertical outlet" {
  let (_, _, free) = scene(@cellnib.to_svg_with_svgbob_text("═\no-"))
  assert_eq(free, [
    Line(0, 8, 8, 8),
    Line(0, 12, 8, 12),
    OpenMarker(16, 24, 4, 24),
  ])
  let (_, _, connected) = scene(@cellnib.to_svg_with_svgbob_text("╪\no"))
  assert_eq(connected, [
    Line(0, 8, 8, 8),
    Line(0, 12, 8, 12),
    OpenMarker(4, 0, 4, 24),
  ])
}

///|
test "a solid pointer leaves an adjacent open marker on its own wire" {
  let (_, _, segments) = scene(@cellnib.to_svg_with_svgbob_text("->O--"))
  assert_eq(segments, [
    Line(0, 8, 8, 8),
    Line(32, 8, 40, 8),
    LargeMarker(32, 8, 20, 8),
    Polygon("8,4 16,8 8,12"),
  ])
}
