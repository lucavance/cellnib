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
test "text bounds use visible columns while source spans count UTF-16 units" {
  for legacy in [false, true] {
    for
      (label, width) in [
        ("B", 8.0),
        ("中", 16.0),
        ("e\u{0301}", 8.0),
        ("😀", 16.0),
        ("⛑", 8.0),
        ("⛑\u{FE0F}", 16.0),
        ("B中e\u{0301}😀", 48.0),
      ] {
      // Quotes keep the mixed label in one SVG text element in both layouts.
      let source = "  \"\{label}\""
      let views = @cellnib.parse(source, svgbob_text=legacy).element_views()
      assert_eq(views.length(), 1)
      let view = views[0]
      guard view.element() is Text(anchor, text, ..) else {
        fail("expected text")
      }
      assert_eq(text, label)
      assert_eq(view.bounds().min_x(), anchor.x())
      assert_eq(view.bounds().width(), width)
      let spans = view.source_spans()
      assert_eq(spans.length(), 1)
      assert_eq(spans[0].start_column, 2)
      assert_eq(spans[0].end_column, source.length())
    }
  }
}

///|
test "scene element lookup returns paint-order views and handles bounds" {
  let scene = @cellnib.parse("A-->B")
  let views = scene.element_views()
  assert_true(views.length() > 0)
  for index, expected in views {
    let actual = scene.element_view(index)
    guard actual is Some(view) else { fail("missing element view") }
    assert_eq(view.index(), expected.index())
    assert_true(view.element() == expected.element())
    assert_true(view.source_spans() == expected.source_spans())
  }
  assert_true(scene.element_view(-1) is None)
  assert_true(scene.element_view(views.length()) is None)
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

///|
test "element views expose semantic paint properties and conservative hits" {
  let scene = @cellnib.parse("--o\n\"Box\"")
  let views = scene.element_views()
  let line = views.filter(view => view.kind() is LineElement)[0]
  assert_true(line.marker() is Some(Open))
  assert_false(line.is_dashed())
  assert_false(line.is_filled())
  assert_true(line.contains(4.0, 8.0))
  assert_eq(line.text_content(), None)

  let text = views.filter(view => view.kind() is TextElement)[0]
  assert_eq(text.text_content(), Some("Box"))
  assert_eq(text.classes().length(), 0)
  assert_true(text.contains(text.bounds().min_x(), text.bounds().min_y()))
}

///|
test "external class styles are appended and invalid names are ignored" {
  let settings = @cellnib.Settings::default().with_custom_styles(
    ReadOnlyArray::from_array([
      ("accent", "stroke: purple;"),
      ("bad selector", "stroke: red;"),
    ]),
  )
  let svg = @cellnib.to_svg_with_settings(
    "{accent}\n# Legend:\naccent = {stroke: blue;}", settings,
  )
  let style = @xml.Document::read_from(svg).root
    .element("style")
    .unwrap()
    .text_content()
  assert_true(style.contains(".cellnib .accent {stroke: blue;}"))
  assert_true(style.contains(".cellnib .accent {stroke: purple;}"))
  assert_false(style.contains("bad selector"))
}
