///|
test "annotated elements preserve paint order and carry source ranges" {
  let drawing = @cellnib.parse("A-->B")
  let annotated = drawing.annotated_elements()
  assert_eq(annotated.length(), drawing.elements.length())
  assert_true(annotated.any(item => !item.spans.is_empty()))
  for i, item in annotated {
    assert_true(item.element == drawing.elements[i])
  }
}

///|
test "source spans use one-based lines and utf16 columns" {
  let drawing = @cellnib.parse("中-->\n😀")
  let annotated = drawing.annotated_elements()
  assert_true(
    annotated.any(item => {
      item.spans.any(span => span.start_line == 1 && span.start_column == 0)
    }),
  )
  assert_true(
    annotated.any(item => {
      item.spans.any(span => {
        span.start_line == 2 && span.start_column == 0 && span.end_column == 2
      })
    }),
  )
}

///|
test "merged outlines retain multiple source ranges" {
  let drawing = @cellnib.parse("+---+\n| X |\n+---+")
  let annotated = drawing.annotated_elements()
  assert_true(
    annotated.any(item => {
      item.element is Rectangle(_, ..) && item.spans.length() >= 4
    }),
  )
}

///|
test "exact source mapping excludes unrelated rows and box contents" {
  let separated = @cellnib.parse("A\nB").annotated_elements()
  let texts = separated.filter(item => item.element is Text(_, _, ..))
  assert_eq(texts.length(), 2)
  assert_true(texts.all(item => item.spans.length() == 1))
  assert_true(texts[0].spans[0].start_line != texts[1].spans[0].start_line)
  let boxed = @cellnib.parse("+---+\n| X |\n+---+").annotated_elements()
  for item in boxed {
    if item.element is Rectangle(_, ..) {
      assert_true(item.spans.length() >= 4)
      assert_false(
        item.spans.any(span => span.start_line == 2 && span.start_column == 2),
      )
    }
  }
  let line = @cellnib.parse("A-->B")
    .annotated_elements()
    .filter(item => item.element is Line(_, _, ..))
  assert_true(line.length() > 0)
  assert_true(line.all(item => item.spans.all(span => span.start_line == 1)))
}

///|
test "curves retain consumed source cells" {
  let drawing = @cellnib.parse(" .--.\n( OK )\n `--'")
  let curves = drawing
    .annotated_elements()
    .filter(item => item.element is Circle(_, ..))
  assert_true(curves.length() == 1)
  assert_true(curves[0].spans.length() > 0)
  let arc = @cellnib.parse(" ,-.\n(   )")
    .annotated_elements()
    .filter(item => item.element is Arc(_, _, ..))
  assert_true(arc.length() == 1)
  assert_true(arc[0].spans.length() > 0)
}

///|
test "unicode marker glyphs retain their source cells" {
  for
    input in [
      "□", "◆", "▪", "◜", "⤹", "⋀", "△", "⊕", "⦵", "▏", "∠",
    ] {
    let annotated = @cellnib.parse(input).annotated_elements()
    assert_true(annotated.length() > 0)
    assert_true(annotated.all(item => !item.spans.is_empty()))
  }
}

///|
test "source spans count combining marks and surrogate pairs as utf16" {
  let combining = @cellnib.parse("e\u{301}").annotated_elements()
  assert_true(
    combining.any(item => {
      item.spans.any(span => {
        span.start_line == 1 && span.start_column == 0 && span.end_column == 2
      })
    }),
  )
  let emoji = @cellnib.parse("😀").annotated_elements()
  assert_true(
    emoji.any(item => {
      item.spans.any(span => {
        span.start_line == 1 && span.start_column == 0 && span.end_column == 2
      })
    }),
  )
}

///|
test "arrows and merged strokes keep ordered deduplicated spans" {
  let arrow = @cellnib.parse("-->").annotated_elements()
  assert_true(
    arrow.any(item => item.element is Polygon(_) && !item.spans.is_empty()),
  )
  let adjacent_marker = @cellnib.parse("◆-->").annotated_elements()
  let arrow_polygons = adjacent_marker.filter(item => {
    item.element is Polygon(points) && points.any(point => point.x > 8.0)
  })
  assert_true(arrow_polygons.length() > 0)
  assert_true(
    arrow_polygons.all(item => item.spans.all(span => span.start_column > 0)),
  )
  let boxed = @cellnib.parse("+---+\n|   |\n+---+").annotated_elements()
  for item in boxed {
    let spans = item.spans
    for i in 1..<spans.length() {
      let previous = spans[i - 1]
      let current = spans[i]
      assert_true(
        previous.start_line < current.start_line ||
        (
          previous.start_line == current.start_line &&
          previous.start_column <= current.start_column
        ),
      )
      assert_false(
        previous.start_line == current.start_line &&
        previous.start_column == current.start_column &&
        previous.end_line == current.end_line &&
        previous.end_column == current.end_column,
      )
    }
  }
}

///|
test "all annotation spans are valid ordered utf16 half-open ranges" {
  for
    input in [
      "中😀-->e\u{301}", "□◆▪◜⤹⋀△⊕⦵▏∠", "╭────╮\n│ x  │\n╰────╯",
      " .--.\n( OK )\n `--'",
    ] {
    let annotated = @cellnib.parse(input).annotated_elements()
    for item in annotated {
      for i, span in item.spans {
        assert_true(span.start_line >= 1)
        assert_true(span.end_line >= span.start_line)
        assert_true(span.start_column >= 0)
        assert_true(span.end_column >= 0)
        assert_true(
          span.end_line > span.start_line || span.end_column > span.start_column,
        )
        if i > 0 {
          let previous = item.spans[i - 1]
          assert_true(
            previous.start_line < span.start_line ||
            (
              previous.start_line == span.start_line &&
              previous.start_column <= span.start_column
            ),
          )
          assert_false(
            previous.start_line == span.start_line &&
            previous.start_column == span.start_column &&
            previous.end_line == span.end_line &&
            previous.end_column == span.end_column,
          )
        }
      }
    }
  }
}

///|
fn span_ranges(
  item : @cellnib.AnnotatedElement,
) -> Array[(Int32, Int32, Int32)] {
  item.spans
  .iter()
  .map(s => (s.start_line, s.start_column, s.end_column))
  .collect()
}

///|
test "parallel diagonals own only the crossed cells in either direction" {
  for step in [-1, 1] {
    let slash = if step == 1 { "\\" } else { "/" }
    let source = Array::makei(32, i => {
      let x = if step == 1 { i } else { 31 - i }
      " ".repeat(x) + slash + " " + slash
    }).join("\n")
    for legacy in [false, true] {
      let lines = @cellnib.parse(source, svgbob_text=legacy).annotated_elements()
      assert_eq(lines.length(), 2)
      for line in lines {
        assert_true(line.element is Line(_, _, ..))
        let first = line.spans[0].start_column
        assert_eq(line.spans.length(), 32)
        for i, span in line.spans {
          assert_eq(span.start_line, i + 1)
          assert_eq(span.start_column, first + step * i)
          assert_eq(span.end_column, span.start_column + 1)
        }
      }
    }
  }
}

///|
test "touching arrow heads, glyphs, baselines and markers stay distinct" {
  for input in ["->>", "◆◆◆", "□□□", "○○○"] {
    let items = @cellnib.parse(input).annotated_elements()
    assert_eq(items.length(), 3)
    for i, item in items {
      assert_eq(span_ranges(item), [(1, i, i + 1)])
    }
  }
  let rows = @cellnib.parse("___\n---").annotated_elements()
  assert_eq(span_ranges(rows[0]), [(1, 0, 3)])
  assert_eq(span_ranges(rows[1]), [(2, 0, 3)])
  assert_eq(span_ranges(@cellnib.parse("--o").annotated_elements()[0]), [
    (1, 0, 3),
  ])
  let adjacent = @cellnib.parse("⤹⤹").annotated_elements()
  assert_eq(adjacent.length(), 4)
  for i, item in adjacent {
    assert_eq(span_ranges(item), [(1, i / 2, i / 2 + 1)])
  }
}

///|
test "outline ownership includes both double edges and rounded corner cells" {
  for
    (input, count) in [
      ("╔═╗\n║X║\n╚═╝", 2),
      ("╭─╮\n│X│\n╰─╯", 1),
      (".-.\n|X|\n'-'", 1),
    ] {
    let items = @cellnib.parse(input).annotated_elements()
    let boxes = items.filter(item => item.element is Rectangle(_, ..))
    assert_eq(boxes.length(), count)
    for item in boxes {
      assert_eq(span_ranges(item), [(1, 0, 3), (2, 0, 1), (2, 2, 3), (3, 0, 3)])
    }
  }
}

///|
test "unmerged bends and split circles retain the original punctuation" {
  let arcs = @cellnib.parse("(  )").annotated_elements()
  assert_eq(arcs.length(), 2)
  assert_eq(span_ranges(arcs[0]), [(1, 0, 1)])
  assert_eq(span_ranges(arcs[1]), [(1, 3, 4)])
  let bend = @cellnib.parse("-.\n |").annotated_elements()
  assert_true(bend[1].element is Arc(_, _, ..))
  assert_eq(span_ranges(bend[1]), [(1, 1, 2)])
  assert_eq(span_ranges(bend[2]), [(1, 1, 2), (2, 1, 2)])
}

///|
test "legacy UTF-8 adjacency skips unrelated cells while ranges count UTF-16" {
  for
    (input, expected) in [
      ("中 A\n ABC", [(1, 0, 1), (1, 2, 3)]),
      ("é-Z", [(1, 0, 1), (1, 2, 3)]),
      ("😀 -A\nBBBBB", [(1, 0, 2), (1, 4, 5)]),
    ] {
    let words = @cellnib.parse(input, svgbob_text=true).annotated_elements()
    assert_true(
      words.any(item => {
        item.element is Text(_, _, ..) && span_ranges(item) == expected
      }),
    )
  }
  for legacy in [false, true] {
    let quoted = @cellnib.parse("\"中😀\"X", svgbob_text=legacy).annotated_elements()
    assert_true(
      quoted.any(item => {
        item.element is Text(_, "中😀", ..) &&
        span_ranges(item) == [(1, 0, 5)]
      }),
    )
  }
}

///|
test "leading combining marks are distinct from a literal with the same anchor" {
  let scene = @cellnib.parse("\u{301}\"\u{301}\"")
  for _ in 0..<2 {
    let items = scene.annotated_elements()
    assert_eq(items.length(), 2)
    assert_eq(span_ranges(items[0]), [(1, 0, 1)])
    assert_eq(span_ranges(items[1]), [(1, 1, 4)])
  }
}

///|
test "long merged run produces one half-open range" {
  let items = @cellnib.parse("-".repeat(8192)).annotated_elements()
  assert_eq(items.length(), 1)
  assert_eq(span_ranges(items[0]), [(1, 0, 8192)])
}

///|
test "source span point queries use half-open UTF16 ranges" {
  let scene = @cellnib.parse("中-->B")
  assert_true(scene.elements_at_source(1, 0).length() > 0)
  assert_true(scene.elements_at_source(1, 5).is_empty())
  let span = scene.annotated_elements()[0].spans[0]
  assert_true(span.contains(span.start_line, span.start_column))
  assert_false(span.contains(span.end_line, span.end_column))
  assert_false(span.contains(0, 0))
}

///|
test "source spans can be translated for Markdown document coordinates" {
  let span = @cellnib.parse("中-->").annotated_elements()[0].spans[0]
  let shifted = span.translate_lines(5)
  assert_eq(shifted.start_line, span.start_line + 5)
  assert_eq(shifted.start_column, span.start_column)
  assert_eq(shifted.end_line, span.end_line + 5)
  assert_eq(shifted.end_column, span.end_column)
}
