///|
test "quarter arcs select the largest matching radius and preserve sweep" {
  check_scene("-.\n  )", 32, 48, [Arc("M 0,4 A 20,20 0,0,1 20,24")])
  check_scene(" ,-\n(", 32, 48, [Arc("M 20,8 A 16,16 0,0,0 4,24")])
  check_scene("(\n `-", 32, 48, [Arc("M 4,8 A 20,20 0,0,0 24,28")])
  check_scene("  )\n-'", 32, 48, [Arc("M 20,8 A 20,20 0,0,1 0,28")])
}

///|
test "horizontal and vertical half circles take precedence over quarters" {
  check_scene(" ,-.\n(   )", 48, 48, [Arc("M 4,24 A 16,16 0,0,1 36,24")])
  check_scene("(   )\n `-'", 48, 48, [Arc("M 4,8 A 16,16 0,0,0 36,8")])
  check_scene(" ,-\n(\n `-", 32, 64, [Arc("M 20,8 A 16,16 0,0,0 20,40")])
  check_scene("-.\n  )\n-'", 32, 64, [Arc("M 0,4 A 20,20 0,0,1 0,44")])
}

///|
test "three-quarter arcs carry the major and direction flags" {
  check_scene(" ,-.\n(   )\n `-", 48, 64, [Arc("M 36,24 A 16,16 0,1,0 20,40")])
  check_scene(" ,-\n(   )\n `-'", 48, 64, [Arc("M 20,8 A 16,16 0,1,0 36,24")])
  check_scene("  -.\n(   )\n `-'", 48, 64, [Arc("M 20,8 A 16,16 0,1,1 4,24")])
  check_scene(" ,-.\n(   )\n  -'", 48, 64, [Arc("M 4,24 A 16,16 0,1,1 20,40")])
}

///|
test "arcs keep adjacent strokes and labels at the correct display offsets" {
  check_scene("中  ,-.\n   (   )---", 96, 48, [
    Label(2, 12, "中"),
    Arc("M 28,24 A 16,16 0,0,1 60,24"),
    Line(64, 24, 88, 24),
  ])
  check_scene("\"-.\"\n  )", 32, 48, [Label(2, 12, "-."), Label(18, 28, ")")])
  check_scene("-.\n\n  )", 32, 64, [
    Line(0, 8, 8, 8),
    Label(10, 12, "."),
    Label(18, 44, ")"),
  ])
}

///|
test "fractional scale moves every endpoint and scales both radii" {
  let settings = { ..@cellnib.Settings::default(), scale: 5.5, }
  let svg = @cellnib.to_svg_with_override_size(
    "\n  -.\n    )", settings, 120.0, 64.0,
  )
  let path = @xml.Document::read_from(svg).root.element("path").unwrap()
  assert_eq(attr(path, "d"), "M 11,13.75 A 13.75,13.75 0,0,1 24.75,27.5")
}

///|
test "adjoining upper quadrants can take separate radii in reading order" {
  check_scene("   __\n .'  '.\n(      )", 72, 64, [
    Arc("M 28,16 A 24,24 0,0,0 4,40"),
    Arc("M 32,12 A 28,28 0,0,1 60,40"),
  ])
  check_scene("( _)", 40, 32, [
    Arc("M 8,0 A 16,16 0,0,0 8,16"),
    Line(16, 16, 24, 16),
    Arc("M 24,0 A 16,16 0,0,1 24,16"),
  ])
}

///|
test "a slash meets the baseline through an arc and a short angled connector" {
  check_scene("    /\n _.'\n'", 48, 64, [
    Line(40, 0, 32, 16),
    Line(8, 32, 16, 32),
    Label(18, 28, "."),
    Arc("M 32,16 A 32,32 0,0,1 16,32"),
    Label(2, 44, "'"),
  ])
  check_scene("  _\n-'", 32, 48, [
    Line(16, 16, 24, 16),
    Line(16, 16, 8, 24),
    Line(0, 24, 8, 24),
  ])
}

///|
test "dotted diagonals merge into one stroke before a curved branch" {
  check_scene("'.\n  '.\n    '.\n      '+", 72, 80, [
    Label(2, 12, "'."),
    Broken(12, 8, 44, 40),
    Label(26, 28, "."),
    Label(42, 44, "."),
    Arc("M 44,48 A 8,8 0,0,0 52,56"),
    Line(52, 56, 60, 56),
  ])
  check_scene("    .'\n  .'\n+'", 56, 64, [
    Broken(44, 0, 12, 32),
    Label(42, 12, "'"),
    Line(4, 40, 12, 40),
    Arc("M 20,32 A 8,8 0,0,1 12,40"),
  ])
}

///|
test "two joins sharing an underscore emit a single baseline" {
  check_scene("     /\n  _.'\n-'", 56, 64, [
    Line(48, 0, 40, 16),
    Line(16, 32, 24, 32),
    Label(26, 28, "."),
    Arc("M 40,16 A 32,32 0,0,1 24,32"),
    Line(16, 32, 8, 40),
    Line(0, 40, 8, 40),
  ])
}

///|
test "a baseline in an unrelated label above separated arcs stays text" {
  check_scene("foo_bar\n(     )", 64, 48, [
    Label(2, 12, "foo_bar"),
    Arc("M 8,16 A 16,16 0,0,0 8,32"),
    Arc("M 48,16 A 16,16 0,0,1 48,32"),
  ])
}
