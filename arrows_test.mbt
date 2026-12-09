///|
test "arrows at the ends of a horizontal shaft point outward" {
  check_scene("<-->", 40, 32, [
    Polygon("8,4 0,8 8,12"),
    Line(8, 8, 24, 8),
    Polygon("24,4 32,8 24,12"),
  ])
}

///|
test "vertical arrowheads extend the shaft to the base of each triangle" {
  check_scene("^\n|\nv", 16, 64, [
    Polygon("0,12 4,0 8,12"),
    Line(4, 12, 4, 36),
    Polygon("0,36 8,36 4,48"),
  ])
  check_scene("|\nV", 16, 48, [Line(4, 0, 4, 20), Polygon("0,20 8,20 4,32")])
}

///|
test "an isolated arrow stays text and the opposing shaft draws an open head" {
  check_scene("V", 16, 32, [Label(2, 12, "V")])
  check_scene("|\n^", 16, 48, [
    Line(4, 0, 4, 16),
    Line(4, 16, 0, 32),
    Line(4, 16, 8, 32),
  ])
}
