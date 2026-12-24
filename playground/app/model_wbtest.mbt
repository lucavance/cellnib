///|
test "playground mode switching and markdown state" {
  let initial = Model::from_example(MoveBefore)
  assert_true(initial.mode is DiagramMode)

  let markdown = update(initial, Choose("markdown-guide"))
  assert_true(markdown.mode is MarkdownMode)
  let document = @cellnib.parse_markdown(markdown.source)
  assert_eq(document.blocks.length(), 2)

  let selected = update(markdown, Inspect(Some(1)))
  assert_eq(selected.selected_element, Some(1))
  let source_selected = update(Model::from_example(Box), InspectSource(1, 0))
  assert_true(source_selected.selected_element is Some(_))
  let edited = update(selected, Edit(markdown.source + "\n"))
  assert_eq(edited.selected_element, None)

  let diagram = update(edited, SetMode(DiagramMode))
  assert_true(diagram.mode is DiagramMode)
  assert_eq(diagram.selected_element, None)
  let toggled = update(diagram, ToggleLayout)
  assert_true(toggled.svgbob_text)

  let reset = update(toggled, Reset)
  assert_true(reset.mode is MarkdownMode)
  assert_true(!reset.svgbob_text)
  assert_eq(reset.selected_element, None)
}
