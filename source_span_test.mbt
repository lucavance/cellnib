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
      item.spans.any(span => span.start_line == 2 && span.start_column == 0 &&
        span.end_column == 2)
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
