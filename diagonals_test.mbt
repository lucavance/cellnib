///|
test "isolated ASCII and Unicode diagonals use the full display cell" {
  for ch in ["\\", "╲"] {
    check_scene(ch, 16, 32, [Line(0, 0, 8, 16)])
  }
  for ch in ["/", "╱"] {
    check_scene(ch, 16, 32, [Line(8, 0, 0, 16)])
  }
  check_scene("╳", 16, 32, [Line(0, 0, 8, 16), Line(8, 0, 0, 16)])
}

///|
test "diagonal runs merge across alphabets but end at a missing cell" {
  check_scene("\\\n ╲\n  ╳", 32, 64, [
    Line(0, 0, 24, 48),
    Line(24, 32, 16, 48),
  ])
  check_scene(" ╳\n╱", 24, 48, [Line(8, 0, 16, 16), Line(16, 0, 0, 32)])
  check_scene("╲\n\n  \\", 32, 64, [Line(0, 0, 8, 16), Line(16, 32, 24, 48)])
  check_scene("╲╱\n╱╲", 24, 48, [Line(0, 0, 16, 32), Line(16, 0, 0, 32)])
}

///|
test "backslashes attach horizontal runs and turn onto ASCII verticals" {
  check_scene("-\\-", 32, 32, [Line(0, 8, 24, 8), Line(8, 0, 16, 16)])
  check_scene("\\\n|", 16, 48, [Line(0, 0, 4, 8), Line(4, 8, 4, 32)])
  check_scene("|\n \\", 24, 48, [Line(4, 0, 4, 8), Line(4, 8, 16, 32)])
  check_scene("\\\n |", 24, 48, [Line(0, 0, 8, 16), Label(10, 28, "|")])
  check_scene("\\\n│", 16, 48, [Line(0, 0, 8, 16), Line(4, 8, 4, 32)])
}

///|
test "fixed Unicode diagonals retain their own strokes beside other axes" {
  check_scene("╲\n|", 16, 48, [Line(0, 0, 8, 16), Line(4, 16, 4, 32)])
  check_scene("-╳-", 32, 32, [
    Line(0, 8, 8, 8),
    Line(8, 0, 16, 16),
    Line(16, 0, 8, 16),
    Line(16, 8, 24, 8),
  ])
  check_scene("╱\n╎", 16, 48, [Line(8, 0, 0, 16), Broken(4, 16, 4, 32)])
}

///|
test "forks and plus signs join sloping half-cells at their centers" {
  check_scene("\\ /\n |", 32, 48, [
    Line(0, 0, 12, 24),
    Line(24, 0, 12, 24),
    Line(12, 24, 12, 32),
  ])
  check_scene(" | \n/ \\", 32, 48, [
    Line(12, 0, 12, 8),
    Line(12, 8, 0, 32),
    Line(12, 8, 24, 32),
  ])
  check_scene("╳\n +", 24, 48, [Line(0, 0, 12, 24), Line(8, 0, 0, 16)])
  check_scene(" +\n╱", 24, 48, [Line(12, 8, 0, 32)])
}

///|
test "broken Unicode axes keep gaps, join solids, and stop at junction edges" {
  check_scene("┄", 16, 32, [Broken(0, 8, 8, 8)])
  for ch in ["╎", "┊", "┆"] {
    check_scene(ch, 16, 32, [Broken(4, 0, 4, 16)])
  }
  check_scene("┄+─ ┄", 48, 32, [Broken(0, 8, 24, 8), Broken(32, 8, 40, 8)])
  check_scene("┊\n│\n╎\n┆", 16, 80, [Broken(4, 0, 4, 64)])
  check_scene("╎\n\n┊", 16, 64, [Broken(4, 0, 4, 16), Broken(4, 32, 4, 48)])
  check_scene("┆\n+", 16, 48, [Broken(4, 0, 4, 24)])
}

///|
test "broken runs retain the end marker" {
  for input in ["┄o", "o┄", "╎\no"] {
    let line = @xml.Document::read_from(@cellnib.to_svg(input)).root
      .element("line")
      .unwrap()
    assert_eq(line.attr("class"), Some("broken end_marked_open_circle"))
  }
}

///|
test "quotes protect drawing characters and CJK text retains display columns" {
  check_scene("\"\\ ╱ ╲ ╳ ┄ ╎ ┊ ┆\"   X", 176, 32, [
    Label(2, 12, "\\ ╱ ╲ ╳ ┄ ╎ ┊ ┆"),
    Label(162, 12, "X"),
  ])
  check_scene("中╳", 32, 32, [
    Label(2, 12, "中"),
    Line(16, 0, 24, 16),
    Line(24, 0, 16, 16),
  ])
}

///|
test "slanted edges reach the tip and both sizes of corner arc" {
  check_scene(" .-----.\n  \\   /\n   \\ /\n    '", 72, 80, [
    Arc("M 16,8 A 3,3 0,0,0 14,12"),
    Line(14, 12, 36, 56),
    Line(16, 8, 56, 8),
    Arc("M 56,8 A 3,3 0,0,1 58,12"),
    Line(58, 12, 36, 56),
  ])
  check_scene(" .----.\n  \\    \\\n   \\    \\\n    '----'", 88, 80, [
    Arc("M 16,8 A 3,3 0,0,0 14,12"),
    Line(14, 12, 34, 52),
    Line(16, 8, 48, 8),
    Arc("M 48,8 A 8,8 0,0,1 54,12"),
    Line(54, 12, 74, 52),
    Arc("M 34,52 A 8,8 0,0,0 40,56"),
    Line(40, 56, 72, 56),
    Arc("M 74,52 A 3,3 0,0,1 72,56"),
  ])
}
