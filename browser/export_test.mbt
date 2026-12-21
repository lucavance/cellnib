///|
test "parseMarkdownJson always returns valid JSON on malformed Markdown" {
  let encoded = @browser.parse_markdown_json("```bob\nA-->B\n")
  let decoded = @json.parse(encoded)
  assert_true(decoded is @json.Json::Object(_))
  assert_true(
    encoded.contains("\\\"error\\\":") || encoded.contains("\"error\":"),
  )
}
