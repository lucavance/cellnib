// SPDX-License-Identifier: Apache-2.0

///|
/// Validate the public API against the *input*, independently of CellGrid.
/// False means an invalid UTF-16 boundary inside a surrogate pair.
fn check_provenance(source : String) -> Unit {
  let lines = source.split("\n").collect()
  let boundaries = lines.map(line => {
    let valid = [true]
    for ch in line.iter() {
      if ch.utf16_len() == 2 {
        valid.push(false)
      }
      valid.push(true)
    }
    valid
  })
  for mode in ["default", "svgbob", "strict"] {
    let scene = @cellnib.parse(
      source,
      svgbob_text=mode != "default",
      strict_elements=mode == "strict",
    )
    let annotations = scene.annotated_elements()
    let kinds = ["line", "arc", "circle", "rectangle", "polygon", "text"]
    let counts = Array::make(kinds.length(), 0)
    let mapped = Array::make(kinds.length(), 0)
    guard annotations.length() == scene.elements.length() else {
      abort("Annotation count changed")
    }
    for i, item in annotations {
      guard scene.elements[i] == item.element else {
        abort("Paint order changed")
      }
      let kind = match item.element {
        Line(_, _, ..) => 0
        Arc(_, _, ..) => 1
        Circle(_, ..) => 2
        Rectangle(_, ..) => 3
        Polygon(_) => 4
        Text(_, _, ..) => 5
      }
      counts[kind] += 1
      if !item.spans.is_empty() {
        mapped[kind] += 1
      }
      let mut last_line = 0
      let mut last_column = 0
      for span in item.spans {
        let row = span.start_line - 1
        guard row >= 0 &&
          row < boundaries.length() &&
          span.start_line == span.end_line &&
          span.start_column >= 0 &&
          span.start_column < span.end_column &&
          span.end_column < boundaries[row].length() &&
          boundaries[row][span.start_column] &&
          boundaries[row][span.end_column] &&
          (
            span.start_line > last_line ||
            (span.start_line == last_line && span.start_column > last_column)
          ) else {
          abort("Invalid UTF-16 range in \{mode} element \{i}")
        }
        last_line = span.end_line
        last_column = span.end_column
      }
      if item.element is Text(_, label, preserve~) {
        let extracted = item.spans
          .iter()
          .map(span => {
            lines[span.start_line - 1][span.start_column:span.end_column].to_owned()
          })
          .collect()
          .join("")
        guard extracted == label ||
          (preserve && extracted == "\"" + label + "\"") else {
          abort(
            "Text mismatch in \{mode} element \{i}: \{extracted} != \{label}",
          )
        }
      }
    }
    for i, kind in kinds {
      println("\{mode} \{kind} \{mapped[i]} \{counts[i]}")
    }
  }
}
