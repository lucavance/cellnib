///|
test "Unicode triangles include the shaft in a vertical arrow" {
  for input in ["◀─▶", "◄─►", "◂─▸"] {
    check_scene(input, 32, 32, [
      Polygon("8,4 0,8 8,12"),
      Line(8, 8, 16, 8),
      Polygon("16,4 24,8 16,12"),
    ])
  }
  for input in ["▲\n│\n▼", "▴\n│\n▾"] {
    check_scene(input, 16, 64, [
      Polygon("0,12 4,0 8,12"),
      Line(4, 12, 4, 36),
      Polygon("0,36 8,36 4,48"),
    ])
  }
}

///|
test "single-cell blocks follow the height table of Svgbob 0.7.6" {
  check_scene("▁▂▃▄▅▆▇█", 72, 32, [
    FilledRect(0, 2, 8, 16),
    FilledRect(8, 12, 16, 16),
    FilledRect(16, 10, 24, 16),
    FilledRect(24, 8, 32, 16),
    FilledRect(32, 6, 40, 16),
    FilledRect(40, 4, 48, 16),
    FilledRect(48, 2, 56, 16),
    FilledRect(56, 0, 64, 16),
  ])
  check_scene("◆–—▪", 40, 32, [
    Polygon("0,8 4,4 8,8 4,12 0,8"),
    Line(8, 8, 24, 8),
    FilledRect(24, 4, 32, 12),
  ])
}

///|
test "Unicode circles are visible with or without a shaft" {
  check_scene("● ○ ￮", 48, 32, [
    FilledDot(4, 8, 4),
    Circle(20, 8, 4),
    FilledDot(36, 8, 2),
  ])
  check_scene("○─●", 32, 32, [
    LargeMarker(16, 8, 4, 8),
    FilledDot(20, 8, 4),
  ])
  check_scene("o-o", 32, 32, [OpenMarker(16, 8, 4, 8), Circle(20, 8, 3)])
  check_scene("●\n│\n│\n○", 16, 80, [
    FilledMarker(4, 32, 4, 8),
    LargeMarker(4, 32, 4, 56),
  ])
  check_scene("○\n \\", 24, 48, [LargeMarker(16, 32, 4, 8)])
}

///|
test "quarter glyphs and turning arrows retain their own radii" {
  check_scene("◜\n│\n◟", 16, 64, [
    Arc("M 8,0 A 8,8 0,0,0 4,8"),
    Line(4, 8, 4, 40),
    Arc("M 4,40 A 8,8 0,0,0 8,48"),
  ])
  check_scene("⤹", 16, 32, [
    Arc("M 8,4 A 4,4 0,0,0 4,12"),
    Polygon("7,15 5,11 3,13"),
  ])
  check_scene("\"▁╬≠⤹\"", 16, 32, [Label(2, 12, "▁╬≠⤹")])
}
