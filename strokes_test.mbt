///|
test "period and apostrophe extend a solid or dashed column at a gap" {
  check_scene("- .\n  :\n  :\n- '", 32, 80, [
    Line(0, 8, 8, 8),
    Broken(20, 12, 20, 52),
    Line(0, 56, 8, 56),
  ])
  for bar in ["|", "│"] {
    check_scene(".\n" + bar + "\n'", 16, 64, [Line(4, 12, 4, 36)])
  }
}

///|
test "a lone colon, ordinary punctuation and a trailing backtick retain their labels" {
  check_scene(".\n:\n'", 16, 64, [
    Line(4, 12, 4, 16),
    Label(2, 28, ":"),
    Line(4, 32, 4, 36),
  ])
  check_scene(":\n:\n`", 16, 64, [Broken(4, 0, 4, 32), Label(2, 44, "`")])
  check_scene("Done. '", 64, 32, [Label(2, 12, "Done."), Label(50, 12, "'")])
}

///|
test "parallel slashes draw separate strokes and quoted slashes remain text" {
  check_scene("a/b", 32, 32, [
    Label(2, 12, "a"),
    Line(16, 0, 8, 16),
    Label(18, 12, "b"),
  ])
  check_scene("//  \"//\" X", 88, 32, [
    Line(8, 0, 0, 16),
    Line(16, 0, 8, 16),
    Label(34, 12, "//"),
    Label(74, 12, "X"),
  ])
}

///|
test "only slashes that share diagonal endpoints form a single stroke" {
  check_scene("  /\n /\n/", 32, 64, [Line(24, 0, 0, 48)])
  check_scene(" //\n/  ", 32, 48, [Line(16, 0, 0, 32), Line(24, 0, 16, 16)])
  check_scene(" /\n/|\n|", 24, 64, [
    Line(16, 0, 12, 8),
    Line(12, 8, 12, 32),
    Line(8, 16, 4, 24),
    Line(4, 24, 4, 48),
  ])
}

///|
test "a slash joins adjacent horizontal strokes and turns onto a vertical stroke" {
  check_scene("-/-", 32, 32, [Line(0, 8, 24, 8), Line(16, 0, 8, 16)])
  check_scene("/-", 24, 32, [Line(8, 0, 0, 16), Line(4, 8, 16, 8)])
  check_scene("/\n|", 16, 48, [Line(8, 0, 4, 8), Line(4, 8, 4, 32)])
  check_scene("/\n:\n:", 16, 64, [Line(8, 0, 4, 8), Broken(4, 8, 4, 48)])
  check_scene(" |\n/", 24, 48, [Line(12, 0, 12, 8), Line(12, 8, 0, 32)])
  check_scene(" /\n|", 24, 48, [Line(16, 0, 8, 16), Label(2, 28, "|")])
}
