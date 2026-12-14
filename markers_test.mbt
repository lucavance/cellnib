///|
test "only connected endpoints become circles and squares" {
  check_scene("a*b O #", 64, 32, [
    Label(2, 12, "a*b"),
    Label(34, 12, "O"),
    Label(50, 12, "#"),
  ])
  check_scene("*---o", 48, 32, [
    FilledMarker(4, 8, 4, 8),
    OpenMarker(8, 8, 36, 8),
  ])
  check_scene("O---*", 48, 32, [
    LargeMarker(16, 8, 4, 8),
    FilledMarker(16, 8, 36, 8),
    Line(32, 8, 36, 8),
  ])
  check_scene("--*--", 48, 32, [FilledMarker(0, 8, 20, 8), Line(16, 8, 40, 8)])
  check_scene("#--#", 40, 32, [
    FilledRect(0, 4, 8, 12),
    Line(8, 8, 24, 8),
    FilledRect(24, 4, 32, 12),
  ])
}

///|
test "vertical shafts stop at each marker boundary" {
  check_scene("O\n|\n*", 16, 64, [
    LargeMarker(4, 12, 4, 8),
    FilledMarker(4, 16, 4, 40),
  ])
  check_scene("#\n|\n#", 16, 64, [
    FilledRect(0, 4, 8, 12),
    Line(4, 12, 4, 36),
    FilledRect(0, 36, 8, 44),
  ])
  check_scene("^\n!\n!\nV", 16, 80, [
    Polygon("0,12 4,0 8,12"),
    Broken(4, 12, 4, 52),
    Polygon("0,52 8,52 4,64"),
  ])
}

///|
test "diagonal shafts touch arrowheads in all four directions" {
  check_scene("^\n \\\n  V", 32, 64, [
    Polygon("9,12 2,4 2,15"),
    Line(6, 12, 18, 36),
    Polygon("15,36 22,44 22,33"),
  ])
  check_scene("  ^\n /\nv", 32, 64, [
    Polygon("15,12 22,4 22,15"),
    Line(18, 12, 6, 36),
    Polygon("9,36 2,44 2,33"),
  ])
  check_scene(" ^\n/ \\", 32, 48, [
    Line(12, 0, 8, 16),
    Line(12, 0, 16, 16),
    Line(8, 16, 0, 32),
    Line(16, 16, 24, 32),
  ])
}

///|
test "diagonal marker placement follows the sloping stroke" {
  check_scene("O\n ╲\n  *", 32, 64, [
    LargeMarker(6, 12, 4, 8),
    FilledMarker(8, 16, 20, 40),
  ])
  check_scene("  #\n /\n#", 32, 64, [
    Polygon("22.8,12 22.8,4 17.2,4 17.2,12"),
    Line(18, 12, 6, 36),
    Polygon("6.8,44 6.8,36 1.2,36 1.2,44"),
  ])
}

///|
test "large and solid markers obey presentation switches" {
  let svg = @cellnib.to_svg("O~~~*")
  assert_true(svg.contains("broken end_marked_big_open_circle"))
  assert_true(svg.contains("broken end_marked_circle"))
  assert_true(svg.contains("marker-end:url(#big_open_circle)"))
  assert_true(svg.contains("marker-end:url(#circle)"))
  let opts = {
    ..@cellnib.Settings::default(),
    scale: 4.0,
    include_defs: false,
    include_styles: false,
  }
  let root = @xml.Document::read_from(
      @cellnib.to_svg_with_settings("O---*", opts),
    ).root
  assert_true(root.element("defs") is None)
  assert_true(root.element("style") is None)
  assert_eq(root.element("line").unwrap().attr("x2"), Some("2"))
}
