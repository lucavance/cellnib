///|
test "semantic scene views expose immutable geometry and provenance" {
  let scene = @cellnib.parse("+--->\n 中")
  let view = scene.view()
  assert_eq(view.canvas_size(), scene.canvas_size())
  assert_eq(view.elements().length(), scene.visible_elements().length())
  assert_eq(view.legend_entries(), scene.legend_entries())
  for index, element in view.elements() {
    assert_eq(element.index(), index)
    assert_true(element.element() == scene.visible_elements()[index])
    let bounds = element.bounds()
    assert_true(bounds.width() >= 0.0)
    assert_true(bounds.height() >= 0.0)
    assert_true(bounds.min_x() <= bounds.max_x())
    assert_true(bounds.min_y() <= bounds.max_y())
    for span in element.source_spans() {
      assert_true(span.start_line >= 1)
      assert_true(span.end_line >= span.start_line)
    }
  }
  assert_eq(view.source_grid().row_count, scene.source_grid().row_count)
}

///|
test "point and diagram getters keep render values stable" {
  let scene = @cellnib.parse("-->")
  let diagram = @cellnib.render("-->")
  assert_eq(diagram.svg(), scene.to_svg())
  assert_eq((diagram.width(), diagram.height()), scene.canvas_size())
  let line = scene.visible_elements().filter(e => e is Line(_, _, ..))[0]
  guard line is Line(start, end, ..) else { fail("line missing") }
  assert_true(start.x() <= end.x())
  assert_eq(start.y(), end.y())
}
