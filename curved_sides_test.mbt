///|
test "a dotted diamond retains its four vertices" {
  let input =
    #|    .
    #|  .' `.
    #|.'     `.
    #| `.   .'
    #|   `.'
  check_scene(input, 80, 96, [
    Label(34, 12, "."),
    Label(2, 44, "."),
    Label(66, 44, "."),
    Label(34, 76, "."),
    Broken(36, 8, 4, 40),
    Broken(36, 8, 68, 40),
    Broken(4, 40, 36, 72),
    Broken(68, 40, 36, 72),
  ])
}

///|
test "a long edge ends in a curved side without losing its last dash" {
  let input =
    #| .----.
    #|(      )
    #| `----'
  check_scene(input, 72, 64, [
    Arc("M 24,4 A 20,20 0,0,0 24,44"),
    Line(24, 8, 48, 8),
    Arc("M 48,8 A 8,8 0,0,1 54,12"),
    Line(54, 12, 56, 16),
    Arc("M 56,16 A 16,16 0,0,1 56,32"),
    Line(56, 32, 54, 36),
    Line(24, 40, 48, 40),
    Arc("M 54,36 A 8,8 0,0,1 48,40"),
  ])
}

///|
test "slanted sides use parentheses only as connected arcs" {
  check_scene("\\\n )\n/", 24, 64, [
    Line(0, 0, 8, 16),
    Arc("M 8,16 A 16,16 0,0,1 8,32"),
    Line(8, 32, 0, 48),
  ])
  check_scene("a(b) fn()", 80, 32, [Label(2, 12, "a(b)"), Label(42, 12, "fn()")])
}

///|
test "a touching circle leaves the neighbouring curved edge in place" {
  let input =
    #| .--.--.
    #|(  ( )  )
    #| `--'--'
  check_scene(input, 80, 64, [
    Circle(24, 24, 20),
    Arc("M 32,16 A 16,16 0,0,0 32,32"),
    Line(40, 8, 56, 8),
    Arc("M 56,8 A 8,8 0,0,1 62,12"),
    Line(62, 12, 64, 16),
    Arc("M 64,16 A 16,16 0,0,1 64,32"),
    Line(64, 32, 62, 36),
    Line(40, 40, 56, 40),
    Arc("M 62,36 A 8,8 0,0,1 56,40"),
  ])
}
