///|
fn from_args(argv : Array[String]) -> Renderer raise {
  guard command().parse_outcome(argv~) is Parsed(args) else {
    fail("invalid test arguments")
  }
  renderer(args)
}

///|
test "both text modes agree with the corresponding library entry points" {
  let input = "a_b\n中文 --->"
  let normal = @diagram.to_svg(input)
  let legacy = @diagram.to_svg_with_svgbob_text(input)
  assert_true(normal != legacy)
  assert_eq(from_args([]).svg(input), normal)
  assert_eq(from_args(["--svgbob"]).svg(input), legacy)
}

///|
test "geometry uses a multiplier and presentation options use absolute values" {
  let renderer = from_args([
    "--scale", "1.25", "--stroke-width", "0.5", "--font-size", "18", "--font-family",
    "Noto Sans Mono", "--background", "transparent", "--stroke-color", "#006", "--fill-color",
    "red",
  ])
  let expected = {
    ..@diagram.Settings::default(),
    scale: 10.0,
    stroke_width: 0.5,
    font_size: 18,
    font_family: "Noto Sans Mono",
    background: "transparent",
    stroke_color: "#006",
    fill_color: "red",
  }
  let input = "A --> B"
  assert_eq(renderer.svg(input), @diagram.to_svg_with_settings(input, expected))
}

///|
test "build uses the same rendering settings before and after the subcommand" {
  let expected = { ..@diagram.Settings::default(), scale: 4.0, }
  let input = "a_b"
  for
    args in [
      ["--svgbob", "build", "--scale", "0.5"],
      ["--scale", "0.5", "build", "--svgbob"],
    ] {
    assert_eq(
      from_args(args).svg(input),
      @diagram.to_svg_with_svgbob_text(input, settings=expected),
    )
  }
}
