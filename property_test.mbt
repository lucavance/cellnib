// SPDX-License-Identifier: Apache-2.0
// Deterministic QuickCheck properties for hostile and mixed-Unicode input.

///|
fn valid_svg_document(value : String) -> Bool {
  try {
    ignore(@xml.Document::read_from(value))
    true
  } catch {
    _ => false
  }
}

///|
fn valid_scene_json(value : String) -> Bool {
  try {
    ignore(@json.parse(value))
    true
  } catch {
    _ => false
  }
}

///|
fn valid_annotation_ranges(source : String, scene : @cellnib.Scene) -> Bool {
  let line_count = source.split("\n").count()
  for item in scene.annotated_elements() {
    for i, span in item.spans {
      if span.start_line < 1 ||
        span.end_line < span.start_line ||
        span.end_line > line_count ||
        span.start_column < 0 ||
        span.end_column < 0 ||
        (
          span.start_line == span.end_line &&
          span.end_column <= span.start_column
        ) {
        return false
      }
      if i > 0 {
        let previous = item.spans[i - 1]
        if previous.start_line > span.start_line ||
          (
            previous.start_line == span.start_line &&
            previous.start_column > span.start_column
          ) {
          return false
        }
      }
    }
  }
  true
}

///|
fn render_property(source : String) -> Bool {
  let scene = @cellnib.parse(source)
  let first = scene.to_svg()
  let second = @cellnib.parse(source).to_svg()
  first == second &&
  valid_svg_document(first) &&
  valid_scene_json(scene.to_json()) &&
  valid_annotation_ranges(source, scene)
}

///|
test "deterministic hostile input rendering" {
  @quickcheck.check(
    (source : String) => render_property(source),
    count=128,
    max_size=48,
    max_shrinks=64,
    seed=20261225,
  )
}
