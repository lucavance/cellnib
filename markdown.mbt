// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Luca. Markdown fenced-diagram extraction for CellNib.

///|
/// A supported Markdown diagram fence language.
#derive(Eq, Debug)
pub enum MarkdownLanguage {
  Bob
  Svgbob
}

///|
/// One recognized diagram block and its exact source locations.
pub struct MarkdownBlock {
  index : Int32
  language : MarkdownLanguage
  info : String
  attributes : String
  body : String
  raw : String
  span : SourceSpan
  body_span : SourceSpan
}

///|
/// A lossless Markdown segment. Text segments contain every source byte
/// outside recognized diagram fences. Diagram segments retain the complete
/// fenced source in `MarkdownBlock.raw`.
pub enum MarkdownPart {
  Text(String)
  Diagram(MarkdownBlock)
}

///|
/// A Markdown document split into lossless text and diagram segments.
pub struct MarkdownDocument {
  parts : ReadOnlyArray[MarkdownPart]
  blocks : ReadOnlyArray[MarkdownBlock]
}

///|
/// Return a parsed Scene using the block language to select text layout.
pub fn MarkdownBlock::scene(self : MarkdownBlock) -> Scene {
  parse(self.input(), svgbob_text=self.language is Svgbob)
}

///|
/// Render this block without changing the source Markdown document.
pub fn MarkdownBlock::to_svg(
  self : MarkdownBlock,
  settings~ : Settings = Settings::default(),
) -> String {
  self.scene().to_svg(settings~)
}

///|
/// Return the diagram body with line endings normalized for the renderer.
pub fn MarkdownBlock::input(self : MarkdownBlock) -> String {
  self.body.replace_all(old="\r\n", new="\n").replace_all(old="\r", new="\n")
}

///|
/// Offsets into the original UTF-16 string, excluding and including the EOL.
priv struct MarkdownLine {
  start : Int32
  end : Int32
  next : Int32
}

///|
fn markdown_line(input : String, start : Int32) -> MarkdownLine {
  let mut end = start
  while end < input.length() && input[end] != '\r' && input[end] != '\n' {
    end += 1
  }
  let mut next = end
  if next < input.length() && input[next] == '\r' {
    next += 1
  }
  if next < input.length() && input[next] == '\n' {
    next += 1
  }
  { start, end, next, }
}

///|
/// Both opening and closing fences share the same indentation and marker rules.
fn scan_fence(line : StringView) -> (Int32, Int32, StringView)? {
  let mut start = 0
  while start < line.length() && (line[start] == ' ' || line[start] == '\t') {
    start += 1
  }
  let mut end = start
  while end < line.length() && line[end] == '`' {
    end += 1
  }
  guard end - start >= 3 else { return None }
  Some((start, end - start, line[end:]))
}

///|
/// Return block indices whose source ranges contain the given position.
pub fn MarkdownDocument::blocks_at_source(
  self : MarkdownDocument,
  line : Int32,
  column : Int32,
) -> ReadOnlyArray[Int32] {
  let indices = []
  for block in self.blocks {
    if block.span.contains(line, column) {
      indices.push(block.index)
    }
  }
  ReadOnlyArray::from_array(indices)
}

///|
/// Parse Markdown while preserving all unrecognized source text exactly.
///
/// Only backtick fences with an information token of `bob` or `svgbob` are
/// extracted. The returned parts can be joined with each block's `raw` field
/// to reconstruct the original document.
pub fn parse_markdown(input : String) -> MarkdownDocument raise {
  let parts : Array[MarkdownPart] = []
  let blocks = []
  let mut text_start = 0
  let mut offset = 0
  let mut line = 0
  while offset < input.length() {
    let open = markdown_line(input, offset)
    line += 1
    offset = open.next
    guard scan_fence(input[open.start:open.end]) is Some((indent, width, rest)) else {
      continue
    }
    let open_line = line
    let diagram = @markdown_helpers.fence_info(rest.to_owned())
    // Consume ordinary fences too, so their contents cannot start a diagram.
    let mut closing = None
    while offset < input.length() {
      let candidate = markdown_line(input, offset)
      line += 1
      offset = candidate.next
      if scan_fence(input[candidate.start:candidate.end])
        is Some((_, count, tail)) &&
        count >= width &&
        tail.iter().all(ch => ch is (' ' | '\t')) {
        closing = Some(candidate)
        break
      }
    }
    guard diagram is Some((language, attributes, info)) else { continue }
    guard closing is Some(close) else {
      raise Failure("unclosed Markdown diagram fence at line \{open_line}")
    }
    if text_start < open.start {
      parts.push(Text(input[text_start:open.start].to_owned()))
    }
    let block : MarkdownBlock = {
      index: blocks.length(),
      language: if language == "bob" {
        Bob
      } else {
        Svgbob
      },
      info,
      attributes,
      body: input[open.next:close.start].to_owned(),
      raw: input[open.start:close.next].to_owned(),
      span: {
        start_line: open_line,
        start_column: indent,
        end_line: line,
        end_column: close.end - close.start,
      },
      body_span: {
        start_line: open_line + 1,
        start_column: 0,
        end_line: line,
        end_column: 0,
      },
    }
    parts.push(Diagram(block))
    blocks.push(block)
    text_start = close.next
  }
  if text_start < input.length() {
    parts.push(Text(input[text_start:].to_owned()))
  }
  {
    parts: ReadOnlyArray::from_array(parts),
    blocks: ReadOnlyArray::from_array(blocks),
  }
}
