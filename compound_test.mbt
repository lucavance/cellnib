///|
test "side caps retain baseline reach and stems" {
  check_scene("( _)\n |", 40, 48, [
    Line(12, 16, 24, 16),
    Line(12, 16, 12, 32),
    Arc("M 8,0 A 16,16 0,0,0 8,16"),
    Arc("M 24,0 A 16,16 0,0,1 24,16"),
  ])
  check_scene("__)  (__", 72, 32, [
    Line(0, 16, 16, 16),
    Line(48, 16, 64, 16),
    Arc("M 16,0 A 16,16 0,0,1 16,16"),
    Arc("M 48,0 A 16,16 0,0,0 48,16"),
  ])
  check_scene("x(_arg)", 64, 32, [Label(2, 12, "x(_arg)")])
}

///|
test "diagonal terminal and solid junction keep the incoming shaft at the rim" {
  check_scene(" X\no", 24, 48, [Label(10, 12, "X"), OpenMarker(8, 16, 4, 24)])
  check_scene(" o\nX X", 32, 48, [
    OpenMarker(10, 12, 12, 8),
    Line(14, 12, 16, 16),
    Label(2, 28, "X"),
    Label(18, 28, "X"),
  ])
  check_scene(" +\n-*", 24, 48, [
    Line(12, 8, 12, 16),
    FilledMarker(0, 24, 12, 24),
    Line(8, 24, 12, 24),
  ])
}
