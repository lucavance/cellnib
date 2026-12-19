///|
test "markdown keeps ordinary text and extracts bob blocks" {
  let source = "before\n```bob theme=dark\n+--+\n```\nafter\n"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks.length(), 1)
  guard document.parts[0] is Text(before) else { fail("missing prefix") }
  assert_eq(before, "before\n")
  guard document.parts[1] is Diagram(block) else { fail("missing diagram") }
  assert_eq(block.index, 0)
  assert_true(block.language is @cellnib.MarkdownLanguage::Bob)
  assert_eq(block.info, "bob theme=dark")
  assert_eq(block.attributes, "theme=dark")
  assert_eq(block.body, "+--+\n")
  assert_eq(block.input(), "+--+\n")
  assert_eq(block.raw, "```bob theme=dark\n+--+\n```\n")
  assert_eq(block.span.start_line, 2)
  assert_eq(block.span.start_column, 0)
  assert_eq(block.span.end_line, 4)
  assert_eq(block.span.end_column, 3)
  guard document.parts[2] is Text(after) else { fail("missing suffix") }
  assert_eq(after, "after\n")
}

///|
test "markdown supports svgbob, indentation, and empty blocks" {
  let source = "  ```svgbob legacy\n  A-->B\n  ```\n```bob\n```"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks.length(), 2)
  assert_true(document.blocks[0].language is @cellnib.MarkdownLanguage::Svgbob)
  assert_eq(document.blocks[0].body, "  A-->B\n")
  assert_eq(document.blocks[0].input(), "  A-->B\n")
  assert_eq(document.blocks[0].body_span.start_line, 2)
  assert_eq(document.blocks[1].body, "")
  assert_eq(document.blocks[1].input(), "")
}

///|
test "markdown preserves CRLF and normalizes renderer input" {
  let document = @cellnib.parse_markdown("a\r\n```bob\r\n中-->\r\n```\r\nz")
  assert_eq(document.blocks[0].body, "中-->\r\n")
  assert_eq(document.blocks[0].input(), "中-->\n")
  guard document.parts[0] is Text(prefix) else { fail("missing prefix") }
  assert_eq(prefix, "a\r\n")
  guard document.parts[2] is Text(suffix) else { fail("missing suffix") }
  assert_eq(suffix, "z")
}

///|
test "markdown uses a matching longer fence and ignores ordinary fences" {
  let source = "```rust\n```bob\n```\n````bob\n``` inside\n````\n"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks.length(), 1)
  assert_eq(document.blocks[0].body, "``` inside\n")
  guard document.parts[0] is Text(prefix) else { fail("missing ordinary text") }
  assert_eq(prefix, "```rust\n```bob\n```\n")
}

///|
test "markdown reports an unclosed supported fence" {
  let result = try {
    ignore(@cellnib.parse_markdown("head\n```bob\nA-->B\n"))
    None
  } catch {
    err => Some(err.to_string())
  }
  guard result is Some(message) else { fail("expected an error") }
  assert_true(message.contains("line 2"))
}
