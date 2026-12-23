///|
test "strict replay only adds the junction component shared with a marked line" {
  let input = "┌─┐\n└┬┘\n │\n o"
  let legacy = @cellnib.parse(input, svgbob_text=true)
  let strict = @cellnib.parse(input, svgbob_text=true, strict_elements=true)
  assert_eq(legacy.elements.length(), 2)
  assert_eq(strict.elements.length(), 3)
  assert_true(strict.elements[0] == legacy.elements[0])
  assert_true(
    strict.elements[1] is Line(a, b, marker=None, dashed=false) &&
    (a.x, a.y, b.x, b.y) == (8.0, 24.0, 16.0, 24.0),
  )
  assert_true(strict.elements[2] == legacy.elements[1])
  assert_eq(span_ranges(strict.annotated_elements()[1]), [(2, 1, 2)])
  assert_eq(
    @cellnib.parse(input, strict_elements=true).to_svg(),
    @cellnib.to_svg(input),
  )
  assert_eq(legacy.to_svg(), @cellnib.to_svg_with_svgbob_text(input))
  assert_eq(
    strict.to_svg(),
    @cellnib.to_svg_with_svgbob_text(input, strict_elements=true),
  )
  check_paint_order(strict)
}

///|
test "strict replay coalesces shared cells into the four inner edges" {
  let art = "╔╧╗\n║ ║\n╚╤╝"
  let (_, _, legacy) = scene(@cellnib.to_svg_with_svgbob_text(art))
  let (_, _, strict) = scene(
    @cellnib.to_svg_with_svgbob_text(art, strict_elements=true),
  )
  legacy.append([
    Line(6, 12, 18, 12),
    Line(6, 12, 6, 40),
    Line(18, 12, 18, 40),
    Line(6, 40, 18, 40),
  ])
  legacy.sort()
  assert_eq(strict, legacy)
}

///|
test "strict replay uses each table cell once and stays local after translation" {
  let table = "╔╪╗\n║│║\n╠╪╣\n║│║\n╚╪╝"
  for offset in [0, 48] {
    let prefix = "\n".repeat(offset)
    let input = prefix + table + "\n\n" + table
    let drawing = @cellnib.parse(input, svgbob_text=true, strict_elements=true)
    assert_eq(drawing.elements.length(), 20)
    let rows = []
    for e in drawing.elements {
      if e is Line(a, b, dashed=false, marker=None) && a.y == b.y {
        assert_eq((a.x, b.x), (8.0, 16.0))
        rows.push(a.y.to_int() - 16 * offset)
      }
    }
    rows.sort()
    assert_eq(rows, [8, 12, 40, 44, 72, 76, 104, 108, 136, 140, 168, 172])
  }
}

///|
test "fully consumed borders and quoted cells never replay" {
  for
    input in [
      "╔╦╗\n╠╬╣\n╚╩╝", "╔══╗\n║中║\n╚══╝",
      "\"╪╔╤╝\"", "+---+\n|   |\n+---+", ".~~~.\n!   !\n'~~~'",
    ] {
    assert_eq(
      @cellnib.to_svg_with_svgbob_text(input, strict_elements=true),
      @cellnib.to_svg_with_svgbob_text(input),
    )
  }
}
