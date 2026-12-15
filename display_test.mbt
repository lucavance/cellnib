///|
test "Chinese, fullwidth Latin and combining accents use display columns" {
  for ch in ["中", "Ａ"] {
    check_scene(ch + "-->", 48, 32, [
      Label(2, 12, ch),
      Line(16, 8, 32, 8),
      Polygon("32,4 40,8 32,12"),
    ])
  }
  check_scene("e\u{0301}-->", 40, 32, [
    Label(2, 12, "e\u{0301}"),
    Line(8, 8, 24, 8),
    Polygon("24,4 32,8 24,12"),
  ])
  check_scene("中A", 32, 32, [Label(2, 12, "中"), Label(18, 12, "A")])
  check_scene("中", 24, 32, [Label(2, 12, "中")])
  check_scene("中\u{0301}A", 32, 32, [
    Label(2, 12, "中\u{0301}"),
    Label(18, 12, "A"),
  ])
  check_scene("·-->", 40, 32, [
    Label(2, 12, "·"),
    Line(8, 8, 24, 8),
    Polygon("24,4 32,8 24,12"),
  ])
}

///|
test "quotes preserve original codepoints and reserve the original display columns" {
  check_scene("\n  \"中文\"", 56, 48, [Label(18, 28, "中文")])
  check_scene("\n  \"e\u{0301}\"", 32, 48, [Label(18, 28, "e\u{0301}")])
  check_scene("\"中\"-->", 64, 32, [
    Label(2, 12, "中"),
    Line(32, 8, 48, 8),
    Polygon("48,4 56,8 48,12"),
  ])
  check_scene("中\"文\"-->", 80, 32, [
    Label(2, 12, "中"),
    Label(18, 12, "文"),
    Line(48, 8, 64, 8),
    Polygon("64,4 72,8 64,12"),
  ])
  check_scene("\"e\u{0301}\"-->", 56, 32, [
    Label(2, 12, "e\u{0301}"),
    Line(24, 8, 40, 8),
    Polygon("40,4 48,8 40,12"),
  ])
  check_scene("\"中< & 文\" X", 104, 32, [
    Label(2, 12, "中< & 文"),
    Label(90, 12, "X"),
  ])
}

///|
test "square box edges connect only in their indicated directions" {
  check_scene("┘┌", 24, 32, [
    Line(4, 0, 4, 8),
    Line(0, 8, 4, 8),
    Line(12, 8, 16, 8),
    Line(12, 8, 12, 16),
  ])
  check_scene("─┌─", 32, 32, [
    Line(0, 8, 8, 8),
    Line(12, 8, 24, 8),
    Line(12, 8, 12, 16),
  ])
  let framed = @cellnib.to_svg("┌──┐\n│中│\n└──┘")
  assert_true(
    framed.contains("<rect x=\"4\" y=\"8\" width=\"24\" height=\"32\""),
  )
}

///|
test "shared walls and crossing preserve Chinese label positions" {
  check_scene(
    "┌──────┬──────┐\n│ 输入 │ 校验 │\n├──────┼──────┤\n│ 解析 │ 输出 │\n└──────┴──────┘",
    128,
    96,
    [
      Line(4, 8, 116, 8),
      Line(4, 8, 4, 72),
      Line(60, 8, 60, 72),
      Line(116, 8, 116, 72),
      Line(4, 40, 116, 40),
      Line(4, 72, 116, 72),
      Label(18, 28, "输"),
      Label(34, 28, "入"),
      Label(74, 28, "校"),
      Label(90, 28, "验"),
      Label(18, 60, "解"),
      Label(34, 60, "析"),
      Label(74, 60, "输"),
      Label(90, 60, "出"),
    ],
  )
}

///|
test "Chinese flow example joins an ASCII arrow to a Unicode frame" {
  check_scene(chinese_flow, 208, 64, [
    Line(4, 8, 76, 8),
    Line(4, 8, 4, 40),
    Line(76, 8, 76, 40),
    Line(4, 40, 76, 40),
    Line(76, 24, 112, 24),
    Polygon("112,20 120,24 112,28"),
    Line(124, 8, 196, 8),
    Line(124, 8, 124, 40),
    Line(196, 8, 196, 40),
    Line(124, 40, 196, 40),
    Label(18, 28, "输"),
    Label(34, 28, "入"),
    Label(138, 28, "输"),
    Label(154, 28, "出"),
  ])
}

///|
test "emoji presentation changes width without separating the selector from its base" {
  let symbol = "\u{26D1}\u{FE0F}"
  check_scene(symbol, 24, 32, [Label(2, 12, symbol)])
  check_scene(symbol + " Name", 64, 32, [
    Label(2, 12, symbol),
    Label(26, 12, "Name"),
  ])
  check_scene(symbol + "-->", 48, 32, [
    Label(2, 12, symbol),
    Line(16, 8, 32, 8),
    Polygon("32,4 40,8 32,12"),
  ])
  check_scene("\u{26D1}-->", 40, 32, [
    Label(2, 12, "\u{26D1}"),
    Line(8, 8, 24, 8),
    Polygon("24,4 32,8 24,12"),
  ])
}
