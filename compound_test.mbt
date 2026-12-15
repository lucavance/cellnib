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

///|
test "punctuation transfers the stroke to the next cell" {
  check_scene("   .'\n .'", 48, 48, [
    Broken(36, 0, 12, 24),
    Label(34, 12, "'"),
    Label(10, 28, "."),
  ])
  check_scene("O.__.O", 56, 32, [
    Label(2, 12, "O"),
    Label(42, 12, "O"),
    Line(8, 8, 16, 16),
    Line(16, 16, 32, 16),
    Line(40, 8, 32, 16),
  ])
  check_scene("  )\n--'", 32, 48, [
    Label(18, 12, ")"),
    Line(0, 24, 16, 24),
    Label(18, 28, "'"),
  ])
}

///|
test "a connected oval can use four local two-cell bends" {
  let oval = "   ____\n .'    '.\n/        \\\n\\        /\n `.____.'"
  check_scene(oval, 88, 96, [
    Label(18, 28, "'"),
    Label(58, 28, "'"),
    Label(18, 76, "."),
    Label(58, 76, "."),
    Line(24, 16, 56, 16),
    Line(24, 80, 56, 80),
    Line(8, 32, 0, 48),
    Line(72, 32, 80, 48),
    Line(0, 48, 8, 64),
    Line(80, 48, 72, 64),
    Arc("M 24,16 A 32,32 0,0,0 8,32"),
    Arc("M 56,16 A 32,32 0,0,1 72,32"),
    Arc("M 8,64 A 32,32 0,0,0 24,80"),
    Arc("M 72,64 A 32,32 0,0,1 56,80"),
  ])
}

///|
test "wire coils do not consume function names and comparisons" {
  check_scene("--()--", 56, 32, [
    Line(0, 8, 16, 8),
    Line(32, 8, 48, 8),
    Arc("M 24,0 A 16,16 0,0,0 24,16"),
    Arc("M 24,0 A 16,16 0,0,1 24,16"),
  ])
  check_scene("fn() >Option", 104, 32, [
    Label(2, 12, "fn()"),
    Label(42, 12, ">Option"),
  ])
  check_scene("#20", 32, 32, [Label(2, 12, "#20")])
}

///|
test "shared dot keeps a stem and both the upright and sloping bends" {
  check_scene("-.\n |\\", 32, 48, [
    Line(0, 8, 8, 8),
    Line(12, 12, 12, 32),
    Line(14, 12, 24, 32),
    Arc("M 8,8 A 4,4 0,0,1 12,12"),
    Arc("M 8,8 A 8,8 0,0,1 14,12"),
  ])
  check_scene("  :\n==+==\n  :", 48, 64, [
    Label(18, 12, ":"),
    Label(18, 44, ":"),
    Line(0, 22, 16, 22),
    Line(0, 26, 16, 26),
    Line(20, 16, 20, 32),
    Line(24, 22, 40, 22),
    Line(24, 26, 40, 26),
  ])
}

///|
test "a marker attached to an outlined pointer leaves its other arm visible" {
  check_scene(">O--", 40, 32, [
    Line(0, 4, 8, 8),
    LargeMarker(8, 8, 12, 8),
    Line(16, 8, 32, 8),
  ])
  check_scene("+10\n X", 32, 48, [
    Line(4, 8, 8, 16),
    Label(10, 12, "10"),
    Label(10, 28, "X"),
  ])
}
