// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Preserve grid columns while extracting quoted spans.

///|
fn extract_literals(
  row : Array[Char],
  y : Int32,
  literals : Array[(Int32, Int32, String)],
) -> Unit {
  let mut start = -1
  let mut escaped = false
  for x, ch in row {
    if ch == '"' && !escaped {
      if start < 0 {
        start = x
      } else {
        let text = StringBuilder()
        for pos in (start + 1)..<x {
          text.write_char(row[pos])
        }
        literals.push((start, y, text.to_string()))
        for pos in start..<=x {
          row[pos] = ' '
        }
        start = -1
      }
    }
    escaped = ch == '\\' && !escaped
  }
}
