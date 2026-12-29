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

///|
test "README example keeps its geometry when editing the input label" {
  let model = update(Model::from_example(Box), Choose("chinese-flow"))
  assert_eq(model.source, chinese_flow)
  let scene = @cellnib.parse(model.source)
  assert_eq(scene.canvas_size(), (208, 64))
  let changed = update(
    model,
    Edit(model.source.replace_all(old="输入", new="采集")),
  )
  let svg = @cellnib.to_svg(changed.source)
  // The two wide characters occupy separate SVG text nodes.
  assert_true(svg.contains("采") && svg.contains("集"))
  assert_eq(
    svg.replace_all(old="采", new="输").replace_all(old="集", new="入"),
    scene.to_svg(),
  )
  assert_eq(update(changed, Reset).source, chinese_flow)
}

///|
test "source selection uses exact UTF-16 columns" {
  let model = Model::from_example(ChineseFlow)
  let leading_space = update(model, InspectSource(2, 1))
  assert_eq(leading_space.selected_element, None)
  let input_text = update(model, InspectSource(2, 2))
  assert_true(input_text.selected_element is Some(_))
  let output_text = update(model, InspectSource(2, 15))
  assert_true(output_text.selected_element is Some(_))
  assert_true(input_text.selected_element != output_text.selected_element)
}
