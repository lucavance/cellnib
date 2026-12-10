// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Preserve grid columns while extracting quoted spans.

///|
/// Return the last column occupied by a width-adjusted quoted label, if any.
fn extract_literals(
  row : DisplayRow,
  y : Int32,
  literals : Array[(Int32, Int32, String)],
) -> Int32? {
  let mut last_column = None
  let mut start = -1
  let mut escaped = false
  for x, ch in row.cells {
    if ch == '"' && !escaped {
      if start < 0 {
        start = x
      } else {
        let start_offset = row.offsets[start] + 1
        let text = String::from_array(
          row.source[start_offset:row.offsets[x]].to_owned(),
        )
        literals.push((start, y, text))
        if text.iter().any(ch => display_width(ch) != 1) {
          // The text starts at the opening quote and excludes both delimiters.
          last_column = Some((x - 2).max(start))
        }
        for pos in start..<=x {
          row.cells[pos] = ' '
        }
        start = -1
      }
    }
    escaped = ch == '\\' && !escaped
  }
  last_column
}
