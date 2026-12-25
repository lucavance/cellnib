///|
test "proposal shaft and tip have inspectable default coordinates" {
  let drawing = @cellnib.parse(box_input)
  assert_eq((drawing.width, drawing.height), (104, 64))
  assert_true(
    drawing.elements.any(e => {
      e is Line(a, b, dashed=false, marker=None) &&
      (a.x, a.y, b.x, b.y) == (60.0, 24.0, 88.0, 24.0)
    }),
  )
  assert_true(
    drawing.elements.any(e => {
      e is Polygon(points) &&
      points.length() == 3 &&
      (points[1].x, points[1].y) == (96.0, 24.0)
    }),
  )
  assert_true(
    drawing.elements.any(e => {
      e is Text(p, "Cell", preserve=false) && (p.x, p.y) == (18.0, 28.0)
    }),
  )
}

///|
test "scene semantic getters mirror the stable read-only view" {
  let drawing = @cellnib.parse(
    "+---+\n| X |\n+---+\n# Legend:\na = {fill: red;}",
  )
  assert_eq(drawing.canvas_size(), (48, 64))
  let visible = drawing.visible_elements()
  assert_eq(visible.length(), drawing.elements.length())
  for i, element in visible {
    assert_true(element == drawing.elements[i])
  }
  assert_eq(drawing.source_grid().line(1), drawing.grid.line(1))
  assert_eq(drawing.source_grid().columns(0), drawing.grid.columns(0))
  assert_eq(drawing.legend_entries(), drawing.legend)
}

///|
test "closed contours replace edge segments and consumed tags" {
  let drawing = @cellnib.parse(
    "╭───────╮\n│ {a,b} │\n╰───────╯\n# Legend:\na = {fill: red;}\nb = {stroke: blue;}",
  )
  assert_eq(drawing.elements.length(), 1)
  guard drawing.elements[0]
    is Rectangle(
      p,
      width~,
      height~,
      radius~,
      dashed=false,
      filled=false,
      classes~,
    ) else {
    fail("expected a rounded frame")
  }
  assert_eq((p.x, p.y, width, height, radius), (4.0, 8.0, 64, 32, 4))
  assert_eq(classes[:].to_owned(), ["a", "b"])
  assert_eq(drawing.legend[:].to_owned(), [
    ("a", "fill: red;"),
    ("b", "stroke: blue;"),
  ])
  assert_true(drawing.to_svg().contains("class=\"solid nofill a b\""))
}

///|
test "progress arcs and the tagged circle retain their flags and coordinates" {
  let drawing = @cellnib.parse(arc_progress)
  let mut arcs = 0
  for e in drawing.elements {
    if e is Arc(_, _, radius=32, sweep=true, ..) {
      arcs += 1
    }
  }
  assert_eq(arcs, 3)
  assert_true(
    drawing.elements.any(e => {
      e is Arc(a, b, radius=32, large=true, sweep=true) &&
      (a.x, a.y, b.x, b.y) == (196.0, 8.0, 164.0, 40.0)
    }),
  )
  assert_true(
    drawing.elements.any(e => {
      e is Circle(p, radius=32, filled=false, classes~) &&
      (p.x, p.y) == (284.0, 40.0) &&
      classes[0] == "a"
    }),
  )
}

///|
test "markers are endpoints while standalone symbols are ordinary elements" {
  let elements = @cellnib.parse("O~~~*").elements
  assert_true(
    elements.any(e => e is Line(_, _, dashed=true, marker=Some(Large))),
  )
  assert_true(
    elements.any(e => e is Line(_, _, dashed=true, marker=Some(Filled))),
  )
  assert_true(
    @cellnib.parse("--o").elements[0]
    is Line(_, _, dashed=false, marker=Some(Open)),
  )
  assert_true(
    @cellnib.parse("●").elements[0] is Circle(_, radius=4, filled=true, ..),
  )
  assert_true(
    @cellnib.parse("█").elements[0]
    is Rectangle(_, width=8, height=16, filled=true, ..),
  )
  assert_true(
    @cellnib.parse("  #\n /\n#").elements.any(e => {
      e is Polygon(points) && points[0].x == 22.8 && points[2].x == 17.2
    }),
  )
}

///|
test "quoted labels stay unescaped until serialization" {
  let drawing = @cellnib.parse("\"A & <B>\"")
  assert_true(drawing.elements[0] is Text(_, "A & <B>", preserve=true))
  let settings = { ..@cellnib.Settings::default(), include_styles: false, }
  let svg = drawing.to_svg(settings~)
  assert_true(svg.contains("xml:space=\"preserve\">A &amp; &lt;B&gt;</text>"))
}

///|
test "reusing a scene with fractional scale or an independent viewport is stable" {
  let input = "╭─╮\n╰─╯"
  let drawing = @cellnib.parse(input)
  let first = drawing.to_svg()
  let settings = {
    ..@cellnib.Settings::default(),
    scale: 3.0,
    include_backdrop: false,
  }
  let small = drawing.to_svg(settings~)
  assert_eq(small, @cellnib.to_svg_with_settings(input, settings))
  let sized = drawing.to_svg(settings~, width=71.5, height=82.25)
  assert_eq(
    sized,
    @cellnib.to_svg_with_override_size(input, settings, 71.5, 82.25),
  )
  assert_true(
    sized.contains("x=\"1.5\" y=\"3\" width=\"6\" height=\"6\" rx=\"1.5\""),
  )
  assert_true(
    drawing
    .to_svg(settings~, height=41.0)
    .contains("width=\"12\" height=\"41\""),
  )
  assert_eq(drawing.to_svg(), first)
  assert_eq((drawing.width, drawing.height), (32, 48))
}

///|
/// Compare the published sequence to visible SVG nodes without sorting.
/// This also catches definitions or background decorations leaking into it.
fn check_paint_order(drawing : @cellnib.Scene) -> Unit raise {
  let root = @xml.Document::read_from(drawing.to_svg()).root
  let nodes = root
    .elements()
    .filter(node => {
      !(node.name is ("defs" | "style")) &&
      node.attr("class") != Some("backdrop")
    })
  assert_eq(nodes.length(), drawing.elements.length())
  for i, element in drawing.elements {
    let node = nodes[i]
    match element {
      Line(a, b, dashed~, marker~) => {
        assert_eq(node.name, "line")
        assert_eq(
          (
            attr(node, "x1"),
            attr(node, "y1"),
            attr(node, "x2"),
            attr(node, "y2"),
          ),
          (a.x.to_string(), a.y.to_string(), b.x.to_string(), b.y.to_string()),
        )
        let cls = attr(node, "class")
        assert_eq(cls.has_prefix("broken"), dashed)
        assert_eq(cls.contains("end_marked_"), marker is Some(_))
      }
      Rectangle(p, width~, height~, radius~, ..) => {
        assert_eq(node.name, "rect")
        assert_eq(
          (attr(node, "x"), attr(node, "y")),
          (p.x.to_string(), p.y.to_string()),
        )
        assert_eq(
          (coord(node, "width"), coord(node, "height"), coord(node, "rx")),
          (width, height, radius),
        )
      }
      Circle(p, radius~, ..) => {
        assert_eq(node.name, "circle")
        assert_eq(
          (attr(node, "cx"), attr(node, "cy"), coord(node, "r")),
          (p.x.to_string(), p.y.to_string(), radius),
        )
      }
      Arc(a, b, radius~, large~, sweep~) => {
        assert_eq(node.name, "path")
        let flags = match (large, sweep) {
          (false, false) => "0,0"
          (false, true) => "0,1"
          (true, false) => "1,0"
          (true, true) => "1,1"
        }
        assert_eq(
          attr(node, "d"),
          "M \{a.x},\{a.y} A \{radius},\{radius} 0,\{flags} \{b.x},\{b.y}",
        )
      }
      Polygon(vertices) => {
        assert_eq(node.name, "polygon")
        let points = vertices.map(p => "\{p.x},\{p.y}")
        assert_eq(attr(node, "points"), points.join(" "))
      }
      Text(p, label, ..) => {
        assert_eq(node.name, "text")
        assert_eq(
          (attr(node, "x"), attr(node, "y"), node.text_content()),
          (p.x.to_string(), p.y.to_string(), label),
        )
      }
    }
  }
}

///|
test "visible nodes preserve the scene order for default and legacy diagrams" {
  for
    input in [
      box_input, move_before, arc_progress, "  #\n /\n#", "O~~~*", "█ ● ◆",
      "\"<&>\" fn()", "| |\n-)-\n| |", "o--o",
    ] {
    for svgbob_text in [false, true] {
      let drawing = @cellnib.parse(input, svgbob_text~)
      check_paint_order(drawing)
      if svgbob_text {
        assert_eq(drawing.to_svg(), @cellnib.to_svg_with_svgbob_text(input))
      } else {
        assert_eq(drawing.to_svg(), @cellnib.to_svg(input))
      }
    }
  }
}

///|
test "scene JSON is versioned deterministic and escaped" {
  let source = "\"A & <B>\" --> C"
  let drawing = @cellnib.parse(source)
  let first = drawing.to_json()
  let second = drawing.to_json()
  assert_eq(first, second)
  assert_true(first.has_prefix("{\"schema\":\"cellnib.scene.v1\",\"width\":"))
  assert_true(first.contains("\"elements\":["))
  assert_true(first.contains("\"kind\":\"line\""))
  assert_true(first.contains("\"text\":\"A & <B>\""))
  assert_true(first.contains("\"annotations\":["))
  assert_true(first.contains("\"width\":"))
  assert_true(first.contains("\"height\":"))
  assert_true(first.contains("\"elements\":"))
  assert_true(first.contains("\"legend\":"))
  let decoded = @json.parse(first)
  assert_true(decoded is @json.Json::Object(_))
  assert_eq(@cellnib.schema_name(first), Some("cellnib.scene.v1"))
}

///|
test "scene source lookup preserves element paint order" {
  let scene = @cellnib.parse("+--->")
  let indices = scene.elements_at_source(1, 2)
  assert_true(indices.length() > 0)
  for i in 1..<indices.length() {
    assert_true(indices[i - 1] < indices[i])
  }
}
