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
