///|
test "port precedence permits automatic binding and rejects invalid port numbers" {
  assert_eq(listen_port(None, None), 3000)
  assert_eq(listen_port(None, Some("4000")), 4000)
  assert_eq(listen_port(Some("0"), Some("invalid")), 0)
  assert_eq(listen_port(Some("65535"), None), 65535)
  for invalid in ["-1", "65536", "", "1.5", "0x10", "999999999999"] {
    if (Some(listen_port(Some(invalid), None)) catch { _ => None }) is Some(_) {
      fail("accepted invalid port \{invalid}")
    }
  }
}

///|
test "HTTP overrides replace the configured factor and preserve presentation defaults" {
  let base = from_args([
    "serve", "--scale", "2", "--svgbob", "--font-size", "19",
  ])
  let expected = from_args(["--scale", "0.5", "--font-size", "19"])
  let input = "a_b -->"
  let before = base.svg(input)
  assert_eq(
    base.with_query("scale=0%2E5&svgbob=false").svg(input),
    expected.svg(input),
  )
  assert_eq(base.with_query("").svg(input), before)
  assert_true(before != expected.svg(input))
}
