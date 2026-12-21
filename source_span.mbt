// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Luca.

///|
/// A half-open range in the original UTF-16 source text.
///
/// Lines are one-based. Columns count UTF-16 code units from zero. The end
/// position is excluded, so a span may be empty when a generated value has no
/// unique source character.
#derive(Eq)
pub struct SourceSpan {
  start_line : Int32
  start_column : Int32
  end_line : Int32
  end_column : Int32
}

///|
/// A visible element together with the source ranges that contributed to it.
/// A merged element can have more than one range. Empty ranges mean that the
/// element was generated without a unique source character.
pub struct AnnotatedElement {
  element : Element
  spans : ReadOnlyArray[SourceSpan]
}

///|
fn source_span_eq(a : SourceSpan, b : SourceSpan) -> Bool {
  a.start_line == b.start_line &&
  a.start_column == b.start_column &&
  a.end_line == b.end_line &&
  a.end_column == b.end_column
}

///|
fn SourceSpan::before(a : SourceSpan, b : SourceSpan) -> Bool {
  a.start_line < b.start_line ||
  (a.start_line == b.start_line && a.start_column < b.start_column)
}

///|
fn DisplayRow::utf16_offset(self : DisplayRow, codepoint : Int32) -> Int32 {
  let end = codepoint.min(self.source.length()).max(0)
  self.utf16_offsets[end]
}

///|
/// Count UTF-16 code units in a source string for public range endpoints.
fn utf16_length(text : String) -> Int32 {
  let mut length = 0
  for ch in text.iter() {
    length += ch.utf16_len()
  }
  length
}

///|
fn DisplayRow::source_span(
  self : DisplayRow,
  line : Int32,
  first : Int32,
  last : Int32,
) -> SourceSpan? {
  guard first >= 0 && first < self.offsets.length() else { return None }
  let end_index = last.min(self.offsets.length() - 1).max(first)
  let start = self.utf16_offset(self.offsets[first])
  let end = self.utf16_offset(self.offsets[end_index])
  guard start < end else { return None }
  Some({
    start_line: line + 1,
    start_column: start,
    end_line: line + 1,
    end_column: end,
  })
}

///|

///|
fn span_order(a : SourceSpan, b : SourceSpan) -> Bool {
  a.before(b) || source_span_eq(a, b)
}

///|
fn add_source_span(spans : Array[SourceSpan], span : SourceSpan) -> Unit {
  if !spans.any(existing => source_span_eq(existing, span)) {
    spans.push(span)
  }
}

///|
fn sort_source_spans(spans : Array[SourceSpan]) -> Unit {
  for i in 1..<spans.length() {
    let value = spans[i]
    let mut j = i
    while j > 0 && !span_order(spans[j - 1], value) {
      spans[j] = spans[j - 1]
      j -= 1
    }
    spans[j] = value
  }
}

///|
/// Coalesce adjacent source cells into the smallest set of half-open ranges.
/// This keeps a horizontal stroke as one range while retaining separate rows
/// and separate sides of a merged outline.
fn merge_source_spans(spans : Array[SourceSpan]) -> Unit {
  guard spans.length() > 1 else { return }
  let merged : Array[SourceSpan] = []
  for span in spans {
    if merged.length() > 0 {
      let last = merged[merged.length() - 1]
      if last.end_line == span.start_line &&
        last.end_column >= span.start_column {
        if span.end_column > last.end_column {
          merged[merged.length() - 1] = {
            start_line: last.start_line,
            start_column: last.start_column,
            end_line: span.end_line,
            end_column: span.end_column,
          }
        }
        continue
      }
    }
    merged.push(span)
  }
  spans.clear()
  spans.append(merged)
}

///|
fn Grid::source_cell_span(
  self : Grid,
  spans : Array[SourceSpan],
  x : Int32,
  y : Int32,
) -> Unit {
  guard y >= 0 && y < self.rows.length() else { return }
  guard self.rows[y].source_span(y, x, x + 1) is Some(span) else { return }
  add_source_span(spans, span)
}

///|
/// Return the original cell character even after shape recognition has
/// blanked the working grid.
fn Grid::source_char(self : Grid, x : Int32, y : Int32) -> Char? {
  guard y >= 0 && y < self.rows.length() else { return None }
  self.rows[y].original_char(x)
}

///|
fn source_horizontal_char(ch : Char) -> Bool {
  horizontal_stroke(ch) ||
  (box_edges(ch) & (LeftEdge | RightEdge)) != 0 ||
  ch
  is ('+' | 'X' | '<' | '>' | '◄' | '◀' | '►' | '▶' | '*' | 'o' | 'O')
}

///|
fn source_vertical_char(ch : Char) -> Bool {
  vertical_stroke(ch) ||
  (box_edges(ch) & (TopEdge | BottomEdge)) != 0 ||
  ch is ('+' | 'X' | '^' | 'v' | 'V' | '▲' | '▼' | '*' | 'o' | 'O')
}

///|
fn source_diagonal_char(ch : Char) -> Bool {
  ch is ('/' | '\\' | '╱' | '╲' | '╳' | '^' | 'v' | 'V' | '<' | '>')
}

///|
/// Unicode symbols are consumed before the generic stroke pass. Keep their
/// cell as provenance for the small generated block, diamond, arc, and marker
/// elements instead of treating the geometry as source-less.
fn source_marker_char(ch : Char) -> Bool {
  ch
  is ('#'
  | '□'
  | '◆'
  | '▪'
  | '▏'
  | '▕'
  | '∠'
  | '⋀'
  | '△'
  | '≠'
  | '⌊'
  | '⊕'
  | '⦵'
  | '○'
  | '●'
  | '￮'
  | '◜'
  | '◝'
  | '◟'
  | '◞'
  | '⤹'
  | '▁'..<='█')
}

///|
fn Grid::marker_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  left : Int32,
  right : Int32,
  top : Int32,
  bottom : Int32,
) -> Unit {
  // Symbol fragments are emitted from one source cell. Use the geometric
  // centre to avoid attributing a neighbouring marker merely because the
  // generated bounds touch a cell boundary.
  let x = (left + right) / 2 / CellWidth
  let y = (top + bottom) / 2 / CellHeight
  // A symbol can put a line exactly on the next row's boundary. Prefer the
  // geometric centre, then inspect the immediately adjacent source cells.
  for
    (candidate_x, candidate_y) in [
      (x, y),
      (x, y - 1),
      (x, y + 1),
      (x - 1, y),
      (x + 1, y),
    ] {
    if self.source_char(candidate_x, candidate_y) is Some(ch) &&
      source_marker_char(ch) {
      self.source_cell_span(spans, candidate_x, candidate_y)
      return
    }
  }
}

///|
fn Grid::line_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  a : Point,
  b : Point,
) -> Unit {
  let x1 = a.x.to_int()
  let y1 = a.y.to_int()
  let x2 = b.x.to_int()
  let y2 = b.y.to_int()
  let left = x1.min(x2)
  let right = x1.max(x2)
  let top = y1.min(y2)
  let bottom = y1.max(y2)
  if y1 == y2 {
    let row = y1 / CellHeight
    guard row >= 0 && row < self.rows.length() else { return }
    let first = (left / CellWidth - 1).max(0)
    let end = (right / CellWidth + 2).min(self.rows[row].cells.length())
    for x in first..<end {
      let cell_left = x * CellWidth
      let cell_right = cell_left + CellWidth
      if cell_right >= left &&
        cell_left <= right &&
        self.source_char(x, row) is Some(ch) &&
        source_horizontal_char(ch) {
        self.source_cell_span(spans, x, row)
      }
    }
  } else if x1 == x2 {
    let col = x1 / CellWidth
    let first = (top / CellHeight - 1).max(0)
    let end = (bottom / CellHeight + 2).min(self.rows.length())
    for y in first..<end {
      let cell_top = y * CellHeight
      let cell_bottom = cell_top + CellHeight
      if cell_bottom >= top &&
        cell_top <= bottom &&
        self.source_char(col, y) is Some(ch) &&
        source_vertical_char(ch) {
        self.source_cell_span(spans, col, y)
      }
    }
  } else {
    // Diagonal fragments occupy one cell per row. Restrict candidates to the
    // fragment box and require the original diagonal glyph, so nearby labels
    // and the interior of a box are never attributed to the stroke.
    let first_row = (top / CellHeight - 1).max(0)
    let end_row = (bottom / CellHeight + 2).min(self.rows.length())
    for y in first_row..<end_row {
      for x in 0..<self.rows[y].cells.length() {
        let cell_left = x * CellWidth
        if cell_left > right || cell_left + CellWidth < left {
          continue
        }
        if self.source_char(x, y) is Some(ch) && source_diagonal_char(ch) {
          self.source_cell_span(spans, x, y)
        }
      }
    }
  }
}

///|
fn Grid::region_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  element : Element,
) -> Bool {
  let mut found = false
  for (source, cells) in self.source_regions {
    let matches = match (source, element) {
      (Circle(center, radius~, ..), Circle(other, radius=other_radius, ..)) =>
        center == other && radius == other_radius
      (
        Arc(a, b, radius~, large~, sweep~),
        Arc(c, d, radius=other_radius, large=other_large, sweep=other_sweep),
      ) =>
        a == c &&
        b == d &&
        radius == other_radius &&
        large == other_large &&
        sweep == other_sweep
      _ => false
    }
    if matches {
      found = true
      for (x, y) in cells {
        self.source_cell_span(spans, x, y)
      }
    }
  }
  found
}

///|
fn Grid::text_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  anchor : Point,
  label : String,
  preserve : Bool,
) -> Unit {
  let row = (anchor.y.to_int() - 12) / CellHeight
  let col = (anchor.x.to_int() - 2) / CellWidth
  let width = if self.svgbob_text {
    label.iter().count().to_int()
  } else {
    @unicodewidth.str_width(label)
  }
  let first = col
  let last = if preserve { col + width + 2 } else { col + width }
  self.source_cell_span(spans, first, row)
  if row >= 0 && row < self.rows.length() {
    guard first >= 0 && first < self.rows[row].offsets.length() - 1 else {
      return
    }
    let end = last.min(self.rows[row].offsets.length() - 1)
    guard self.rows[row].source_span(row, first, end) is Some(span) else {
      return
    }
    // Replace the first-cell approximation with the complete contiguous label
    // span. This is one operation for ordinary text and avoids per-cell scans.
    if spans.length() > 0 {
      spans[spans.length() - 1] = span
    } else {
      spans.push(span)
    }
  }
}

///|
fn Grid::outline_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  origin : Point,
  width : Int32,
  height : Int32,
) -> Unit {
  let left = origin.x.to_int()
  let top = origin.y.to_int()
  let right = left + width
  let bottom = top + height
  // Horizontal edges are on cell centres at the top and bottom rows.
  for edge_y in [top, bottom] {
    let row = (edge_y - CellHeight / 2) / CellHeight
    guard row >= 0 && row < self.rows.length() else { continue }
    let first = (left / CellWidth - 1).max(0)
    let end = (right / CellWidth + 2).min(self.rows[row].cells.length())
    for x in first..<end {
      let cell_left = x * CellWidth
      if cell_left + CellWidth >= left &&
        cell_left <= right &&
        self.source_char(x, row) is Some(ch) &&
        source_horizontal_char(ch) {
        self.source_cell_span(spans, x, row)
      }
    }
  }
  // Vertical edges are on cell centres at the left and right columns.
  let first_row = (top / CellHeight - 1).max(0)
  let end_row = (bottom / CellHeight + 2).min(self.rows.length())
  let columns = [
    (left - CellWidth / 2) / CellWidth,
    (right - CellWidth / 2) / CellWidth,
  ]
  for y in first_row..<end_row {
    for x in columns {
      if x >= 0 &&
        x < self.rows[y].cells.length() &&
        self.source_char(x, y) is Some(ch) &&
        source_vertical_char(ch) {
        self.source_cell_span(spans, x, y)
      }
    }
  }
}

///|
fn Grid::polygon_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  points : ReadOnlyArray[Point],
) -> Unit {
  guard points.length() > 0 else { return }
  let mut left = points[0].x.to_int()
  let mut right = left
  let mut top = points[0].y.to_int()
  let mut bottom = top
  for p in points {
    left = left.min(p.x.to_int())
    right = right.max(p.x.to_int())
    top = top.min(p.y.to_int())
    bottom = bottom.max(p.y.to_int())
  }
  let first_row = (top / CellHeight - 1).max(0)
  let end_row = (bottom / CellHeight + 2).min(self.rows.length())
  for y in first_row..<end_row {
    let first_col = (left / CellWidth - 1).max(0)
    let end_col = (right / CellWidth + 2).min(self.rows[y].cells.length())
    for x in first_col..<end_col {
      let cell_left = x * CellWidth
      let cell_right = cell_left + CellWidth
      if cell_right >= left &&
        cell_left <= right &&
        self.source_char(x, y) is Some(ch) &&
        (
          source_diagonal_char(ch) ||
          ch is ('◄' | '◀' | '►' | '▶' | '▲' | '▼') ||
          source_marker_char(ch)
        ) {
        self.source_cell_span(spans, x, y)
      }
    }
  }
}

///|
fn Grid::source_spans(
  self : Grid,
  element : Element,
) -> ReadOnlyArray[SourceSpan] {
  let spans = []
  match element {
    Text(anchor, label, preserve~) =>
      self.text_source_spans(spans, anchor, label, preserve)
    Line(a, b, ..) => {
      self.line_source_spans(spans, a, b)
      if spans.length() == 0 {
        self.marker_source_spans(
          spans,
          a.x.to_int().min(b.x.to_int()),
          a.x.to_int().max(b.x.to_int()),
          a.y.to_int().min(b.y.to_int()),
          a.y.to_int().max(b.y.to_int()),
        )
      }
    }
    Arc(_, _, ..) | Circle(_, ..) =>
      if !self.region_source_spans(spans, element) {
        match element {
          Circle(center, ..) => {
            let x = center.x.to_int() / CellWidth
            let y = center.y.to_int() / CellHeight
            self.source_cell_span(spans, x, y)
          }
          Arc(a, b, ..) =>
            self.marker_source_spans(
              spans,
              a.x.to_int().min(b.x.to_int()),
              a.x.to_int().max(b.x.to_int()),
              a.y.to_int().min(b.y.to_int()),
              a.y.to_int().max(b.y.to_int()),
            )
          _ => ()
        }
      }
    Rectangle(origin, width~, height~, ..) => {
      self.outline_source_spans(spans, origin, width, height)
      // A single-cell symbol such as □ or ▪ is rendered as a rectangle, but
      // has no horizontal or vertical edge glyph for the outline scanner.
      // Attribute it only when the generated shape fits one display cell and
      // only to a recognized marker glyph. This avoids box interiors.
      if spans.length() == 0 && width <= CellWidth && height <= CellHeight {
        self.marker_source_spans(
          spans,
          origin.x.to_int(),
          origin.x.to_int() + width,
          origin.y.to_int(),
          origin.y.to_int() + height,
        )
      }
    }
    Polygon(points) => self.polygon_source_spans(spans, points)
  }
  sort_source_spans(spans)
  merge_source_spans(spans)
  ReadOnlyArray::from_array(spans)
}
