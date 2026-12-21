///|
#derive(Eq, Compare, @debug.Debug)
priv enum Shape {
  Line(Int32, Int32, Int32, Int32)
  Broken(Int32, Int32, Int32, Int32)
  OpenMarker(Int32, Int32, Int32, Int32)
  LargeMarker(Int32, Int32, Int32, Int32)
  FilledMarker(Int32, Int32, Int32, Int32)
  FilledRect(Int32, Int32, Int32, Int32)
  Arc(String)
  RoundedRect(Int32, Int32, Int32, Int32, Int32)
  Circle(Int32, Int32, Int32)
  FilledDot(Int32, Int32, Int32)
  Polygon(String)
  Label(Int32, Int32, String)
}

///|
fn attr(node : @xml.Element, key : String) -> String raise {
  guard node.attr(key) is Some(value) else {
    fail("Missing \{key} on <\{node.name}>")
  }
  value
}

///|
fn coord(node : @xml.Element, key : String) -> Int32 raise {
  @string.parse_int(attr(node, key))
}

///|
/// Compare visible geometry, including rectangles represented as four strokes.
/// SVG definitions do not draw on the canvas by themselves.
fn collect_shapes(node : @xml.Element, shapes : Array[Shape]) -> Unit raise {
  match node.name {
    "svg" | "g" =>
      for child in node.elements() {
        collect_shapes(child, shapes)
      }
    "defs" | "style" => ()
    "rect" if node.attr("class") == Some("backdrop") => ()
    "rect" => {
      let x = coord(node, "x")
      let y = coord(node, "y")
      let right = x + coord(node, "width")
      let bottom = y + coord(node, "height")
      if node.attr("class") == Some("solid filled") {
        shapes.push(FilledRect(x, y, right, bottom))
        return
      } else if node.attr("rx") is Some(rx) && rx != "0" {
        shapes.push(RoundedRect(x, y, right, bottom, @string.parse_int(rx)))
        return
      }
      shapes.append([
        Line(x, y, right, y),
        Line(x, y, x, bottom),
        Line(right, y, right, bottom),
        Line(x, bottom, right, bottom),
      ])
    }
    "circle" if node.attr("class") == Some("filled") =>
      shapes.push(
        FilledDot(coord(node, "cx"), coord(node, "cy"), coord(node, "r")),
      )
    "circle" =>
      shapes.push(
        Circle(coord(node, "cx"), coord(node, "cy"), coord(node, "r")),
      )
    "line" => {
      let a = coord(node, "x1")
      let b = coord(node, "y1")
      let c = coord(node, "x2")
      let d = coord(node, "y2")
      let classes = node.attr("class").unwrap_or("").split(" ").collect()
      if classes.contains("end_marked_big_open_circle") {
        shapes.push(LargeMarker(a, b, c, d))
      } else if classes.contains("end_marked_circle") {
        shapes.push(FilledMarker(a, b, c, d))
      } else if classes.contains("broken") ||
        node.attr("stroke-dasharray") == Some("8") {
        shapes.push(Broken(a, b, c, d))
      } else if classes.contains("end_marked_open_circle") ||
        node.attr("marker-end") == Some("url(#open_circle)") {
        shapes.push(OpenMarker(a, b, c, d))
      } else {
        shapes.push(Line(a, b, c, d))
      }
    }
    "path" => shapes.push(Arc(attr(node, "d")))
    "polygon" => shapes.push(Polygon(attr(node, "points")))
    "text" =>
      shapes.push(
        Label(coord(node, "x"), coord(node, "y"), node.text_content()),
      )
    _ => fail("Unexpected visible SVG element <\{node.name}>")
  }
}

///|
fn scene(svg : String) -> (Int32, Int32, Array[Shape]) raise {
  let root = @xml.Document::read_from(svg).root
  assert_eq(root.name, "svg")
  assert_eq(attr(root, "xmlns"), "http://www.w3.org/2000/svg")
  let shapes = []
  collect_shapes(root, shapes)
  shapes.sort()
  (coord(root, "width"), coord(root, "height"), shapes)
}

///|
fn check_scene(
  input : String,
  w : Int32,
  h : Int32,
  expected : Array[Shape],
) -> Unit raise {
  expected.sort()
  assert_eq(scene(@cellnib.to_svg(input)), (w, h, expected))
}

///|
test "proposal diagram agrees with the SVG rendered by Svgbob 0.7.6" {
  assert_eq(scene(@cellnib.to_svg(box_input)), scene(box_reference))
}

///|
test "preview dimensions match the exported SVG for empty and nonempty inputs" {
  for input in ["", box_input, "a\n\n    b"] {
    let diagram = @cellnib.render(input)
    let (width, height, _) = scene(diagram.svg)
    assert_eq((diagram.width, diagram.height), (width, height))
    assert_eq(diagram.svg, @cellnib.to_svg(input))
  }
}

///|
test "offset, larger box and changed label move the joint and arrow together" {
  check_scene("\n  +---------+\n  | Wider   +--->\n  +---------+\n", 144, 80, [
    Line(20, 24, 100, 24),
    Line(20, 24, 20, 56),
    Line(100, 24, 100, 56),
    Line(20, 56, 100, 56),
    Line(100, 40, 128, 40),
    Polygon("128,36 136,40 128,44"),
    Label(34, 44, "Wider"),
  ])
}

///|
test "four joined strokes close a box without an arrow" {
  check_scene("+---+\r\n| X |\r\n+---+\r\n", 48, 64, [
    Line(4, 8, 36, 8),
    Line(4, 8, 4, 40),
    Line(36, 8, 36, 40),
    Line(4, 40, 36, 40),
    Label(18, 28, "X"),
  ])
}

///|
test "standalone right arrow fills the last cell" {
  check_scene("--->", 40, 32, [Line(0, 8, 24, 8), Polygon("24,4 32,8 24,12")])
}

///|
test "right arrowheads respond to the direction of the shaft and a preceding tip" {
  check_scene(">-", 24, 32, [
    Line(0, 4, 8, 8),
    Line(8, 8, 0, 12),
    Line(8, 8, 16, 8),
  ])
  check_scene("->>", 32, 32, [
    Line(0, 8, 8, 8),
    Polygon("8,4 16,8 8,12"),
    Polygon("16,4 24,8 16,12"),
  ])
}

///|
test "a gap splits a horizontal run and leaves a disconnected arrow as text" {
  check_scene("---  ---", 72, 32, [Line(0, 8, 24, 8), Line(40, 8, 64, 8)])
  check_scene("-- >", 40, 32, [Line(0, 8, 16, 8), Label(26, 12, ">")])
}

///|
test "ragged rows bound vertical runs at gaps" {
  check_scene("  |\n  |\n\n  |", 32, 80, [
    Line(20, 0, 20, 32),
    Line(20, 48, 20, 64),
  ])
}

///|
test "a plus joins along the stroke axis and survives alone as text" {
  check_scene("--+--", 48, 32, [Line(0, 8, 40, 8)])
  check_scene("|\n+", 16, 48, [Line(4, 0, 4, 24)])
  check_scene("+", 16, 32, [Label(2, 12, "+")])
}

///|
test "short labels occupy their source columns" {
  check_scene("  Hi   all ", 88, 32, [Label(18, 12, "Hi"), Label(58, 12, "all")])
}

///|
test "XML escapes round-trip to the original text" {
  check_scene("A<B & C>", 72, 32, [
    Label(2, 12, "A<B"),
    Label(34, 12, "&"),
    Label(50, 12, "C>"),
  ])
}

///|
test "characters forbidden in XML become the replacement character" {
  check_scene("A\u0001B", 32, 32, [Label(2, 12, "A\uFFFDB")])
}

///|
test "empty and whitespace-only inputs have the upstream minimum canvas" {
  for input in ["", "  \n \t\r\n"] {
    check_scene(input, 16, 32, [])
  }
}

///|
test "compressed SVG preserves visible content without serializer newlines" {
  let pretty = @cellnib.to_svg("-->")
  let compact = @cellnib.to_svg_compressed("-->")
  assert_false(compact.contains("\n"))
  assert_false(compact.contains("\r"))
  assert_true(compact.has_prefix("<svg"))
  assert_true(compact.has_suffix("</svg>"))
  assert_true(compact.contains("<polygon"))
  assert_true(
    pretty.replace_all(old="\n", new="").replace_all(old="\r", new="") ==
    compact,
  )
}
