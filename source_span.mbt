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
  let mut offset = 0
  for i in 0..<end {
    offset += self.source[i].utf16_len()
  }
  offset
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
fn element_bounds(element : Element) -> (Double, Double, Double, Double) {
  match element {
    Line(a, b, ..) =>
      (a.x.min(b.x), a.y.min(b.y), a.x.max(b.x), a.y.max(b.y))
    Arc(a, b, radius~, ..) => {
      let r = radius.to_double()
      (a.x.min(b.x) - r, a.y.min(b.y) - r, a.x.max(b.x) + r, a.y.max(b.y) + r)
    }
    Rectangle(origin, width~, height~, ..) =>
      (
        origin.x,
        origin.y,
        origin.x + width.to_double(),
        origin.y + height.to_double(),
      )
    Circle(center, radius~, ..) => {
      let r = radius.to_double()
      (center.x - r, center.y - r, center.x + r, center.y + r)
    }
    Polygon(points) => {
      guard points.length() > 0 else { return (0.0, 0.0, 0.0, 0.0) }
      let mut left = points[0].x
      let mut top = points[0].y
      let mut right = points[0].x
      let mut bottom = points[0].y
      for point in points {
        left = left.min(point.x)
        top = top.min(point.y)
        right = right.max(point.x)
        bottom = bottom.max(point.y)
      }
      (left, top, right, bottom)
    }
    Text(anchor, text, ..) => {
      let width = @unicodewidth.str_width(text).to_double() * CellWidth.to_double()
      (anchor.x, anchor.y - CellHeight.to_double(), anchor.x + width, anchor.y)
    }
  }
}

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
fn Grid::source_spans(self : Grid, element : Element) -> ReadOnlyArray[SourceSpan] {
  let (left, top, right, bottom) = element_bounds(element)
  let text_element = element is Text(_, _, ..)
  let spans = []
  for y, row in self.rows {
    let cell_top = (y * CellHeight).to_double()
    let cell_bottom = cell_top + CellHeight.to_double()
    if cell_bottom < top || cell_top > bottom {
      continue
    }
    for x in 0..<row.cells.length() {
      // The continuation cell of a wide character has no independent source
      // range. Attribute the glyph once, through its leading cell.
      guard x + 1 < row.offsets.length() &&
        row.offsets[x] < row.offsets[x + 1] else {
        continue
      }
      let cell_left = (x * CellWidth).to_double()
      let cell_right = cell_left + CellWidth.to_double()
      if cell_right < left || cell_left > right {
        continue
      }
      if !text_element {
        let mark = self.mark(x, y)
        if mark is (Label | Space) {
          continue
        }
      }
      guard row.source_span(y, x, x + 1) is Some(span) else { continue }
      add_source_span(spans, span)
    }
  }
  sort_source_spans(spans)
  ReadOnlyArray::from_array(spans)
}
