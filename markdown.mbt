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
  normalize_newlines(self.body)
}

///|
fn horizontal_space(ch : Char) -> Bool {
  ch == ' ' || ch == '\t'
}

///|
priv struct MarkdownLine {
  text : String
  ending : String
}

///|
fn split_markdown_lines(input : String) -> Array[MarkdownLine] {
  let chars = input.iter().collect()
  let lines = []
  let mut builder = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    let ch = chars[i]
    if ch == '\n' || ch == '\r' {
      let ending = if ch == '\r' &&
        i + 1 < chars.length() &&
        chars[i + 1] == '\n' {
        i += 1
        "\r\n"
      } else if ch == '\r' {
        "\r"
      } else {
        "\n"
      }
      lines.push({ text: builder.to_string(), ending, })
      builder = StringBuilder()
    } else {
      builder.write_char(ch)
    }
    i += 1
  }
  let tail = builder.to_string()
  if !tail.is_empty() || lines.is_empty() {
    lines.push({ text: tail, ending: "", })
  }
  lines
}

///|
fn raw_line(line : MarkdownLine) -> String {
  line.text + line.ending
}

///|
fn normalized_info(text : String) -> (String, String, String) {
  let chars = text.iter().collect()
  let start = 0
  let mut end = start
  while end < chars.length() && !horizontal_space(chars[end]) {
    end += 1
  }
  let language = String::from_array(chars[start:end].to_owned())
  let mut attr = end
  while attr < chars.length() && horizontal_space(chars[attr]) {
    attr += 1
  }
  let attributes = String::from_array(chars[attr:].to_owned())
    .trim_end()
    .to_owned()
  let info = String::from_array(chars[start:].to_owned()).trim().to_owned()
  (language, attributes, info)
}

///|
fn any_fence_open(line : String) -> (Int32, String)? {
  let chars = line.iter().collect()
  let mut i = 0
  while i < chars.length() && horizontal_space(chars[i]) {
    i += 1
  }
  let start = i
  while i < chars.length() && chars[i] == '`' {
    i += 1
  }
  guard i - start >= 3 else { return None }
  let info = String::from_array(chars[i:].to_owned()).trim().to_owned()
  Some((i - start, info))
}

///|
/// Return the UTF-16 column at which a fence marker begins. Fence indentation
/// is restricted to spaces and tabs, so each leading character contributes one
/// UTF-16 code unit.
fn fence_start_column(line : String) -> Int32 {
  let chars = line.iter().collect()
  let mut i = 0
  while i < chars.length() && horizontal_space(chars[i]) {
    i += 1
  }
  i
}

///|
fn fence_open(line : String) -> (Int32, String, String, String)? {
  guard any_fence_open(line) is Some((fence, raw_info)) else { return None }
  guard !raw_info.is_empty() else { return None }
  let (language, attributes, info) = normalized_info(raw_info)
  guard language is ("bob" | "svgbob") else { return None }
  Some((fence, language, attributes, info))
}

///|
fn fence_close(line : String, minimum : Int32) -> Bool {
  let chars = line.iter().collect()
  let mut i = 0
  while i < chars.length() && horizontal_space(chars[i]) {
    i += 1
  }
  let start = i
  while i < chars.length() && chars[i] == '`' {
    i += 1
  }
  if i - start < minimum {
    return false
  }
  while i < chars.length() && horizontal_space(chars[i]) {
    i += 1
  }
  i == chars.length()
}

///|
fn append_text(parts : Array[MarkdownPart], text : String) -> Unit {
  if text.is_empty() {
    return
  }
  if parts.length() > 0 && parts[parts.length() - 1] is Text(previous) {
    parts[parts.length() - 1] = Text(previous + text)
  } else {
    parts.push(Text(text))
  }
}

///|
fn normalize_newlines(input : String) -> String {
  let chars = input.iter().collect()
  let out = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    if chars[i] == '\r' {
      if i + 1 < chars.length() && chars[i + 1] == '\n' {
        i += 1
      }
      out.write_char('\n')
    } else {
      out.write_char(chars[i])
    }
    i += 1
  }
  out.to_string()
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
  let lines = split_markdown_lines(input)
  let parts = []
  let blocks = []
  let mut text = StringBuilder()
  let mut i = 0
  let mut index = 0
  while i < lines.length() {
    if fence_open(lines[i].text) is None {
      // Keep an entire ordinary fence in the text stream. This matters for a
      // no-language fence containing a line that happens to look like a
      // supported CellNib opening fence. Markdown treats that inner line as
      // fence content, so it must not become a diagram block of its own.
      if any_fence_open(lines[i].text) is Some((fence, _)) {
        text.write_string(raw_line(lines[i]))
        i += 1
        while i < lines.length() {
          text.write_string(raw_line(lines[i]))
          if fence_close(lines[i].text, fence) {
            i += 1
            break
          }
          i += 1
        }
      } else {
        text.write_string(raw_line(lines[i]))
        i += 1
      }
      continue
    }
    let (fence, language, attributes, info) = fence_open(lines[i].text).unwrap()
    append_text(parts, text.to_string())
    text = StringBuilder()
    let open_line = i + 1
    let open = raw_line(lines[i])
    let body_start = i + 1
    let mut close = i + 1
    while close < lines.length() && !fence_close(lines[close].text, fence) {
      close += 1
    }
    guard close < lines.length() else {
      raise Failure("unclosed Markdown diagram fence at line \{open_line}")
    }
    let body_builder = StringBuilder()
    for line_index in body_start..<close {
      body_builder.write_string(raw_line(lines[line_index]))
    }
    let body = body_builder.to_string()
    let close_line = close + 1
    let close_raw = raw_line(lines[close])
    let raw = open + body + close_raw
    let language = if language == "bob" { Bob } else { Svgbob }
    let body_span = if body_start < close {
      {
        start_line: body_start + 1,
        start_column: 0,
        end_line: close_line,
        end_column: 0,
      }
    } else {
      {
        start_line: close_line,
        start_column: 0,
        end_line: close_line,
        end_column: 0,
      }
    }
    let block = {
      index,
      language,
      info,
      attributes,
      body,
      raw,
      span: {
        start_line: open_line,
        start_column: fence_start_column(lines[open_line - 1].text),
        end_line: close_line,
        end_column: lines[close].text.length(),
      },
      body_span,
    }
    parts.push(Diagram(block))
    blocks.push(block)
    index += 1
    i = close + 1
  }
  append_text(parts, text.to_string())
  {
    parts: ReadOnlyArray::from_array(parts),
    blocks: ReadOnlyArray::from_array(blocks),
  }
}
