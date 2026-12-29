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
  assert_eq(document.blocks[0].span.start_column, 2)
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
test "markdown leaves an unlabelled fence and nested supported-looking lines alone" {
  let source = "before\n```\n```bob\nA-->B\n```\n```\nafter\n"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks.length(), 0)
  assert_eq(document.parts.length(), 1)
  guard document.parts[0] is Text(text) else { fail("missing ordinary text") }
  assert_eq(text, source)
}

///|
test "markdown requires a lowercase first information token" {
  let source = "```BOB\nA-->B\n```\n```bobish\nC-->D\n```\n``` bob class=wide\nE-->F\n```\n"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks.length(), 1)
  assert_eq(document.blocks[0].info, "bob class=wide")
  assert_eq(document.blocks[0].attributes, "class=wide")
  guard document.parts[0] is Text(prefix) else {
    fail("missing ordinary prefix")
  }
  assert_true(prefix.contains("```BOB"))
  assert_true(prefix.contains("```bobish"))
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

///|
test "markdown JSON retains lossless parts and source ranges" {
  let source = "before\n```svgbob legacy\nA-->\n```\nafter"
  let document = @cellnib.parse_markdown(source)
  let encoded = document.to_json()
  assert_true(
    encoded.has_prefix("{\"schema\":\"cellnib.markdown.v1\",\"parts\":["),
  )
  assert_true(encoded.contains("\"kind\":\"text\",\"text\":\"before\\n\""))
  assert_true(encoded.contains("\"kind\":\"diagram\",\"index\":0"))
  assert_true(encoded.contains("\"language\":\"svgbob\""))
  assert_true(encoded.contains("\"attributes\":\"legacy\""))
  assert_true(encoded.contains("\"start_line\":2"))
  assert_true(encoded.contains("\"body\":\"A-->\\n\""))
  assert_true(
    encoded.find("\"parts\":").unwrap() < encoded.find("\"blocks\":").unwrap(),
  )
  assert_eq(document.to_json(), encoded)
  let decoded = @json.parse(encoded)
  assert_true(decoded is @json.Json::Object(_))
}

///|
test "markdown blocks expose source lookup and scene convenience methods" {
  let source = "head\n```bob\nA-->\n```\nmid\n```svgbob\nx_y\n```\n"
  let document = @cellnib.parse_markdown(source)
  assert_eq(document.blocks_at_source(2, 0), [0])
  assert_eq(document.blocks_at_source(6, 0), [1])
  assert_true(document.blocks_at_source(1, 0).is_empty())
  let first = document.blocks[0]
  let second = document.blocks[1]
  assert_eq(first.scene().to_svg(), @cellnib.to_svg(first.input()))
  assert_eq(second.to_svg(), @cellnib.to_svg_with_svgbob_text(second.input()))
}

///|
test "markdown slices preserve mixed endings, Unicode and closing columns" {
  let prefix = "📐前言\r"
  let raw = "\t``` bob\t标题=图 \r\n😀-->\r``` extra\n\t```` \t\r"
  let suffix = "末尾"
  let doc = @cellnib.parse_markdown(prefix + raw + suffix)
  assert_eq(doc.parts.length(), 3)
  guard doc.parts[0] is Text(before) && doc.parts[2] is Text(after) else {
    fail("missing surrounding text")
  }
  let block = doc.blocks[0]
  assert_eq(before, prefix)
  assert_eq(after, suffix)
  assert_eq(block.raw, raw)
  assert_eq(block.attributes, "标题=图")
  assert_eq(block.body, "😀-->\r``` extra\n")
  assert_eq(block.input(), "😀-->\n``` extra\n")
  assert_eq((block.span.start_line, block.span.start_column), (2, 1))
  assert_eq((block.span.end_line, block.span.end_column), (5, 7))
  assert_eq(doc.blocks_at_source(5, 6), [0])
  assert_eq(doc.blocks_at_source(5, 7), [])
}

///|
test "markdown keeps an unclosed ordinary fence after adjacent empty diagrams" {
  let tail = "````text\r```bob\rnot a diagram\r```"
  let doc = @cellnib.parse_markdown("```bob\r```\r```svgbob\r```\r" + tail)
  assert_eq(doc.blocks.length(), 2)
  assert_eq(doc.parts.length(), 3)
  let body = doc.blocks[1].body_span
  assert_eq((body.start_line, body.start_column), (4, 0))
  assert_eq((body.end_line, body.end_column), (4, 0))
  guard doc.parts[2] is Text(text) else { fail("missing ordinary fence") }
  assert_eq(text, tail)
}
