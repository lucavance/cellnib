///|
test "a bridge leaves one continuous wire and stops the vertical at both rims" {
  for ch in ["(", ")"] {
    let flag = if ch == "(" { "0" } else { "1" }
    check_scene("  |\n--" + ch + "--\n  |", 48, 64, [
      Line(0, 24, 40, 24),
      Line(20, 0, 20, 16),
      Line(20, 32, 20, 48),
      Arc("M 20,16 A 12,12 0,0," + flag + " 20,32"),
    ])
  }
  check_scene("-(-", 32, 32, [
    Line(0, 8, 24, 8),
    Arc("M 16,0 A 16,16 0,0,0 16,16"),
  ])
}

///|
test "multiway nodes have one incoming marker and separate outgoing arms" {
  check_scene("  |\n--o--\n  |", 48, 64, [
    Line(20, 0, 20, 20),
    OpenMarker(0, 24, 20, 24),
    Line(20, 28, 20, 48),
    Line(24, 24, 40, 24),
  ])
  check_scene("  |\n--*--\n  |", 48, 64, [
    Line(20, 0, 20, 20),
    FilledMarker(0, 24, 20, 24),
    Line(20, 28, 20, 48),
    Line(16, 24, 40, 24),
  ])
  check_scene("  |\n  o---\n  |", 56, 64, [
    OpenMarker(20, 0, 20, 24),
    Line(20, 28, 20, 48),
    Line(24, 24, 48, 24),
  ])
}

///|
test "offset corners and a raised baseline have no seams" {
  check_scene("  |\n-'|'-\n  |", 48, 64, [
    Line(20, 0, 20, 48),
    Line(0, 24, 12, 24),
    Line(28, 24, 40, 24),
    Arc("M 20,16 A 8,8 0,0,1 12,24"),
    Arc("M 20,16 A 8,8 0,0,0 28,24"),
  ])
  check_scene("_.-._", 48, 32, [
    Line(0, 16, 8, 16),
    Line(16, 8, 8, 16),
    Line(16, 8, 24, 8),
    Line(24, 8, 32, 16),
    Line(32, 16, 40, 16),
  ])
  check_scene(".+.\n| |\n'+'", 32, 64, [RoundedRect(4, 8, 20, 40, 4)])
}

///|
test "parallel bars, terminals and adjacent resistance values" {
  check_scene("-===-", 48, 32, [
    Line(0, 8, 8, 8),
    Line(8, 6, 32, 6),
    Line(8, 10, 32, 10),
    Line(32, 8, 40, 8),
  ])
  check_scene("--X", 32, 32, [Line(0, 8, 20, 8)])
  check_scene(" ___2k\n|___|", 56, 48, [
    Line(4, 16, 36, 16),
    Line(4, 16, 4, 32),
    Line(36, 16, 36, 32),
    Line(4, 32, 36, 32),
    Label(34, 12, "2k"),
  ])
}

///|
test "normal text and quoted operators keep their literal meaning" {
  check_scene("a=b X fn() foo__bar", 160, 32, [
    Label(2, 12, "a=b"),
    Label(34, 12, "X"),
    Label(50, 12, "fn()"),
    Label(90, 12, "foo__bar"),
  ])
  check_scene("\"===(--)\" X", 96, 32, [
    Label(2, 12, "===(--)"),
    Label(82, 12, "X"),
  ])
}

///|
test "a pointed fork at the end of a bar is emitted just once" {
  check_scene(" |\n ^\n/ \\", 32, 64, [
    Line(12, 0, 12, 16),
    Line(12, 16, 8, 32),
    Line(12, 16, 16, 32),
    Line(8, 32, 0, 48),
    Line(16, 32, 24, 48),
  ])
}

///|
test "an eight-arm junction uses a single open marker" {
  check_scene(" \\|/\n--o--\n /|\\", 48, 64, [
    Line(8, 0, 18, 20),
    Line(20, 0, 20, 20),
    Line(32, 0, 22, 20),
    OpenMarker(0, 24, 20, 24),
    Line(24, 24, 40, 24),
    Line(18, 28, 8, 48),
    Line(20, 28, 20, 48),
    Line(22, 28, 32, 48),
  ])
  check_scene(" o--\n/|\\", 40, 48, [
    OpenMarker(10, 12, 12, 8),
    Line(12, 12, 12, 32),
    Line(14, 12, 24, 32),
    Line(16, 8, 32, 8),
    Line(8, 16, 0, 32),
  ])
}

///|
test "a vertical fork supplies both curves and a single shared stem" {
  check_scene(" |\n .\n/ \\", 32, 64, [
    Line(12, 0, 12, 20),
    Arc("M 12,20 A 16,16 0,0,1 10,28"),
    Arc("M 12,20 A 16,16 0,0,0 14,28"),
    Line(12, 24, 0, 48),
    Line(12, 24, 24, 48),
  ])
  check_scene(" |\n-'-", 32, 48, [
    Line(12, 0, 12, 20),
    Line(0, 24, 8, 24),
    Line(16, 24, 24, 24),
    Arc("M 12,20 A 4,4 0,0,0 16,24"),
    Arc("M 12,20 A 4,4 0,0,1 8,24"),
  ])
}

///|
test "a compact curved frame and a small capped cylinder stay distinct" {
  check_scene(",-.\n`-'", 32, 48, [RoundedRect(4, 8, 20, 24, 4)])
  check_scene(" _\n(_)", 32, 48, [
    Line(8, 16, 16, 16),
    Line(8, 32, 16, 32),
    Arc("M 8,16 A 16,16 0,0,0 8,32"),
    Arc("M 16,16 A 16,16 0,0,1 16,32"),
  ])
  check_scene("###", 32, 32, [
    FilledRect(0, 4, 8, 12),
    FilledRect(8, 4, 16, 12),
    FilledRect(16, 4, 24, 12),
  ])
}

///|
test "embedded node letters stay part of a word above a wire" {
  for word in ["CLOCK", "pivot", "BOXED", "LEVEL", "blood"] {
    check_scene(word + "\n  |", 48, 48, [
      Label(2, 12, word),
      Line(20, 16, 20, 32),
    ])
  }
}

///|
test "a rising shaft crosses a curved branch and keeps its final marker" {
  check_scene("   /\n  .--\n /\no", 48, 80, [
    OpenMarker(32, 0, 4, 56),
    Line(24, 24, 40, 24),
    Arc("M 24,24 A 8,8 0,0,0 18,28"),
  ])
}

///|
test "dotted diagonals and short arms use the punctuation on their own side" {
  check_scene("`.\n  V", 32, 48, [
    Label(2, 12, "`."),
    Polygon("16,20 24,24 20,16"),
  ])
  check_scene("  /\n-'-", 32, 48, [
    Line(24, 0, 14, 20),
    Line(0, 24, 8, 24),
    Line(16, 24, 24, 24),
    Arc("M 14,20 A 8,8 0,0,1 8,24"),
    Arc("M 14,20 A 3,3 0,0,0 16,24"),
  ])
}
