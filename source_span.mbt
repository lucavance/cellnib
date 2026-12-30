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
/// Return the same half-open range translated by a line offset.
pub fn SourceSpan::translate_lines(
  self : SourceSpan,
  offset : Int32,
) -> SourceSpan {
  {
    ..self,
    start_line: self.start_line + offset,
    end_line: self.end_line + offset,
  }
}

///|
/// Test whether a source position is inside this half-open range.
/// Lines are one-based and columns are zero-based UTF-16 units.
pub fn SourceSpan::contains(
  self : SourceSpan,
  line : Int32,
  column : Int32,
) -> Bool {
  if line < self.start_line || line > self.end_line {
    return false
  }
  if self.start_line == self.end_line {
    return line == self.start_line &&
      column >= self.start_column &&
      column < self.end_column
  }
  if line == self.start_line {
    return column >= self.start_column
  }
  if line == self.end_line {
    return column < self.end_column
  }
  true
}

///|
/// Geometry in recognition units, independent of later class assignment.
#derive(Eq, Hash)
priv enum CurveKey {
  Ring(Int32, Int32, Int32)
  ArcKey((Int32, Int32), (Int32, Int32), Int32, Bool, Bool)
}

///|
fn Grid::record_curve(
  self : Grid,
  key : CurveKey,
  cells : Array[(Int32, Int32)],
) -> Unit {
  match self.source_regions.get(key) {
    Some(previous) => previous.append(cells)
    None => self.source_regions[key] = cells
  }
}

///|
fn Grid::record_arc(
  self : Grid,
  fragment : Fragment,
  x : Int32,
  y : Int32,
) -> Unit {
  if fragment is Arc(a, b, radius, large~, sweep~) {
    self.record_curve(ArcKey(a, b, radius, large, sweep), [(x, y)])
  }
}

///|
/// Merge monotone runs as they arrive, especially long horizontal strokes.
fn add_source_span(spans : Array[SourceSpan], span : SourceSpan) -> Unit {
  if spans.last() is Some(last) &&
    last.start_line == span.start_line &&
    last.start_column <= span.start_column &&
    span.start_column <= last.end_column {
    if last.end_column < span.end_column {
      spans[spans.length() - 1] = { ..last, end_column: span.end_column, }
    }
    return
  }
  spans.push(span)
}

///|
/// Only outlines and unordered templates normally need sorting. Fold
/// repeated corner cells and overlapping runs into the same array.
fn merge_source_spans(spans : Array[SourceSpan]) -> Unit {
  for i in 1..<spans.length() {
    let prev = spans[i - 1]
    let curr = spans[i]
    if prev.end_line < curr.start_line ||
      (prev.end_line == curr.start_line && prev.end_column < curr.start_column) {
      continue
    }
    spans.sort_by_key(s => (s.start_line, s.start_column))
    let mut n = 1
    for j in 1..<spans.length() {
      let prev = spans[n - 1]
      let next = spans[j]
      if prev.end_line == next.start_line &&
        prev.end_column >= next.start_column {
        if prev.end_column < next.end_column {
          spans[n - 1] = { ..prev, end_column: next.end_column, }
        }
      } else {
        spans[n] = next
        n += 1
      }
    }
    spans.truncate(n)
    return
  }
}

///|
fn Grid::source_cell_span(
  self : Grid,
  spans : Array[SourceSpan],
  x : Int32,
  y : Int32,
) -> Unit {
  guard y >= 0 && y < self.rows.length() else { return }
  let row = self.rows[y]
  guard x >= 0 && x < row.cells.length() else { return }
  let start = row.utf16_offsets[row.offsets[x]]
  let end = row.utf16_offsets[row.offsets[x + 1]]
  if start < end {
    add_source_span(spans, {
      start_line: y + 1,
      start_column: start,
      end_line: y + 1,
      end_column: end,
    })
  }
}

///|
fn Grid::source_char(self : Grid, x : Int32, y : Int32) -> Char? {
  guard y >= 0 && y < self.rows.length() else { return None }
  self.rows[y].original_char(x)
}

///|
fn source_corner(ch : Char) -> Bool {
  ch is ('.' | ',' | '\'' | '`' | '╭' | '╮' | '╰' | '╯')
}

///|
fn source_marker(ch : Char) -> Bool {
  ch is ('#' | 'o' | 'O' | '*' | '○' | '●' | '￮')
}

///|
fn source_horizontal(ch : Char, offset : Int32) -> Bool {
  if offset == 8 &&
    (
      horizontal_stroke(ch) ||
      (box_edges(ch) & (LeftEdge | RightEdge)) != 0 ||
      ch is ('+' | 'X' | '|' | '/' | '\\' | '(' | ')' | '⊕' | '⦵') ||
      source_corner(ch) ||
      source_marker(ch)
    ) {
    return true
  }
  if ch == '≠' {
    return offset is (6 | 10)
  }
  double_lines.get(ch) is Some(lines) &&
  lines.any(part => part is HorizontalAt(y, _, _) && y == offset)
}

///|
fn source_vertical(ch : Char, offset : Int32) -> Bool {
  if offset == 4 &&
    (
      vertical_stroke(ch) ||
      (box_edges(ch) & (TopEdge | BottomEdge)) != 0 ||
      ch
      is ('+'
      | 'X'
      | '^'
      | 'v'
      | 'V'
      | '▲'
      | '▼'
      | '▴'
      | '▾'
      | '/'
      | '\\'
      | '⊕'
      | '◜'
      | '◝'
      | '◟'
      | '◞') ||
      source_corner(ch) ||
      source_marker(ch)
    ) {
    return true
  }
  match ch {
    '▏' => offset == 2
    '▕' => offset == 6
    '⌊' => offset == 0
    _ =>
      double_lines.get(ch) is Some(lines) &&
      lines.any(part => part is VerticalAt(x, _, _) && x == offset)
  }
}

///|
/// Only cells with positive overlap own a stroke. An underscore lives
/// above the row boundary while an overline lives directly below it.
fn Grid::horizontal_sources(
  self : Grid,
  spans : Array[SourceSpan],
  left : Int32,
  right : Int32,
  height : Int32,
) -> Unit {
  let row = height / CellHeight
  let offset = height % CellHeight
  let first = (left / CellWidth).max(0)
  let end = (right + CellWidth - 1) / CellWidth
  if offset == 0 && row > 0 && row <= self.rows.length() {
    for x in first..<end.min(self.rows[row - 1].cells.length()) {
      if self.source_char(x, row - 1) is Some('_' | '∠' | '△' | '⌊') {
        self.source_cell_span(spans, x, row - 1)
      }
    }
  }
  guard row >= 0 && row < self.rows.length() else { return }
  for x in first..<end.min(self.rows[row].cells.length()) {
    if self.source_char(x, row) is Some(ch) &&
      (if offset == 0 {
        ch is ('‾' | '¯')
      } else {
        source_horizontal(ch, offset)
      }) {
      self.source_cell_span(spans, x, row)
    }
  }
}

///|
fn Grid::vertical_sources(
  self : Grid,
  spans : Array[SourceSpan],
  top : Int32,
  bottom : Int32,
  width : Int32,
) -> Unit {
  let col = width / CellWidth
  let end = ((bottom + CellHeight - 1) / CellHeight).min(self.rows.length())
  for y in (top / CellHeight).max(0)..<end {
    if self.source_char(col, y) is Some(ch) &&
      source_vertical(ch, width % CellWidth) {
      self.source_cell_span(spans, col, y)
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
  if x1 == x2 && y1 == y2 {
    self.source_cell_span(spans, x1 / CellWidth, y1 / CellHeight)
  } else if y1 == y2 {
    self.horizontal_sources(spans, x1.min(x2), x1.max(x2), y1)
  } else if x1 == x2 {
    self.vertical_sources(spans, y1.min(y2), y1.max(y2), x1)
  } else {
    // Clip against each intersected row. Do not claim parallel strokes
    // elsewhere in the bounding box, or cells touched only at a corner.
    let (start, finish) = if y1 < y2 { (a, b) } else { (b, a) }
    let slope = (finish.x - start.x) / (finish.y - start.y)
    let step = if slope > 0 { 1 } else { -1 }
    let first = (start.y.to_int() / CellHeight).max(0)
    let end = ((finish.y.to_int() + CellHeight - 1) / CellHeight).min(
      self.rows.length(),
    )
    let mut edge = start.x
    for y in first..<end {
      let next = start.x +
        (((y + 1) * CellHeight).to_double().min(finish.y) - start.y) * slope
      let left = (edge.min(next) / CellWidth.to_double())
        .floor()
        .to_int()
        .max(0)
      let right = (edge.max(next) / CellWidth.to_double())
        .ceil()
        .to_int()
        .min(self.rows[y].cells.length())
      for x in left..<right {
        if self.source_char(x, y) is Some(ch) &&
          (
            has_diagonal(ch, step) ||
            source_corner(ch) ||
            source_marker(ch) ||
            ch
            is ('+'
            | 'X'
            | '|'
            | '^'
            | 'v'
            | 'V'
            | '<'
            | '>'
            | '⋀'
            | '△'
            | '∠'
            | '≠')
          ) {
          self.source_cell_span(spans, x, y)
        }
      }
      edge = next
    }
  }
}

///|
fn Grid::region_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  key : CurveKey,
) -> Bool {
  guard self.source_regions.get(key) is Some(cells) else { return false }
  for (x, y) in cells {
    self.source_cell_span(spans, x, y)
  }
  true
}

///|
fn Grid::text_source_spans(
  self : Grid,
  spans : Array[SourceSpan],
  anchor : Point,
  label : String,
  preserve : Bool,
  leading : Bool,
) -> Unit {
  let y = (anchor.y.to_int() - 12) / CellHeight
  let x = (anchor.x.to_int() - 2) / CellWidth
  guard y >= 0 && y < self.rows.length() else { return }
  let row = self.rows[y]
  guard x >= 0 && x < row.offsets.length() else { return }
  if self.svgbob_text && !preserve {
    // LegacyWords advances by UTF-8 bytes. Characters of the same word
    // may be separated in the original input by a different word.
    let mut col = x
    for ch in label.iter() {
      self.source_cell_span(spans, col, y)
      col += svgbob_width(ch)
    }
    return
  }
  let start = if leading { 0 } else { row.utf16_offsets[row.offsets[x]] }
  let end = start + label.length() + (if preserve && !leading { 2 } else { 0 })
  if end > start {
    spans.push({
      start_line: y + 1,
      start_column: start,
      end_line: y + 1,
      end_column: end,
    })
  }
}

///|
fn Grid::source_spans(
  self : Grid,
  element : Element,
  leading : Bool,
) -> ReadOnlyArray[SourceSpan] {
  let spans = []
  match element {
    Text(anchor, label, preserve~) =>
      self.text_source_spans(spans, anchor, label, preserve, leading)
    Line(a, b, ..) => self.line_source_spans(spans, a, b)
    Arc(a, b, radius~, large~, sweep~) => {
      let key = ArcKey(
        (a.x.to_int(), a.y.to_int()),
        (b.x.to_int(), b.y.to_int()),
        radius,
        large,
        sweep,
      )
      if !self.region_source_spans(spans, key) {
        // Local bends, sloping corners, and symbols have their midpoint
        // inside the contributing cell. Templates and joins were indexed.
        let x = (a.x + b.x).to_int() / (2 * CellWidth)
        let y = (a.y + b.y).to_int() / (2 * CellHeight)
        if self.source_char(x, y) is Some(ch) &&
          (source_corner(ch) || is_symbol(ch)) {
          self.source_cell_span(spans, x, y)
        }
      }
    }
    Circle(center, radius~, ..) => {
      let x = center.x.to_int()
      let y = center.y.to_int()
      if !self.region_source_spans(spans, Ring(x, y, radius)) {
        self.source_cell_span(spans, x / CellWidth, y / CellHeight)
      }
    }
    Rectangle(origin, width~, height~, ..) => {
      let left = origin.x.to_int()
      let top = origin.y.to_int()
      let right = left + width
      let bottom = top + height
      let x = (left + right) / (2 * CellWidth)
      let y = (top + bottom) / (2 * CellHeight)
      if width == CellWidth &&
        height <= CellHeight &&
        self.source_char(x, y) is Some('#' | '□' | '▪' | '▁'..<='█') {
        self.source_cell_span(spans, x, y)
      } else {
        self.horizontal_sources(spans, left, right, top)
        self.vertical_sources(spans, top, bottom, left)
        self.vertical_sources(spans, top, bottom, right)
        self.horizontal_sources(spans, left, right, bottom)
      }
    }
    Polygon(points) => {
      guard points.length() > 0 else { return [] }
      let mut left = points[0].x
      let mut right = left
      let mut top = points[0].y
      let mut bottom = top
      for p in points {
        left = left.min(p.x)
        right = right.max(p.x)
        top = top.min(p.y)
        bottom = bottom.max(p.y)
      }
      // All polygons are single glyphs, even when a tip overhangs its cell.
      self.source_cell_span(
        spans,
        (left + right).to_int() / (2 * CellWidth),
        (top + bottom).to_int() / (2 * CellHeight),
      )
    }
  }
  merge_source_spans(spans)
  ReadOnlyArray::from_array(spans)
}
