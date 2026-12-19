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
