// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer/span/test_span.rs
// and src/map/circle_map/test_circle_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: CellNib contributors, 2026. Check connected source cells and
// visible geometry in pixels (eight pixels per Rust drawing unit).

///|
fn upstream_bounds(art : String) -> Array[(Int32, Int32, Int32, Int32)] {
  let groups = Grid::from_text(art, svgbob_text=true).text_groups()
  let bounds : Array[(Int32, Int32, Int32, Int32)] = []
  for y, row in groups {
    for x, id in row {
      guard id >= 0 else { continue }
      if id == bounds.length() {
        bounds.push((x, y, x, y))
      } else {
        let (a, b, c, d) = bounds[id]
        bounds[id] = (a.min(x), b.min(y), c.max(x), d.max(y))
      }
    }
  }
  bounds
}

///|
fn upstream_shapes(
  art : String,
  spans~ : Int32 = 1,
) -> ReadOnlyArray[Element] raise {
  assert_eq(upstream_bounds(art).length(), spans)
  parse(art, svgbob_text=true, strict_elements=true).elements
}

///|
fn upstream_rect(
  e : Element,
  x : Int32,
  y : Int32,
  width : Int32,
  radius : Int32,
) -> Unit raise {
  assert_true(
    e
    is Rectangle(
      origin,
      width=w,
      height=32,
      radius=r,
      dashed=false,
      filled=false,
      ..
    ) &&
    origin == point(x, y) &&
    width == w &&
    radius == r,
  )
}

///|
test "span/test_bounds" {
  assert_eq(upstream_bounds("\n.--------.\n|________|\n    "), [(0, 1, 9, 2)])
}

///|
test "span/test_localize" {
  let art = "\n\n\n\n        .--------.\n        |________|\n    "
  assert_eq(upstream_bounds(art), [(8, 4, 17, 5)])
  let localized = ".--------.\n|________|"
  assert_eq(upstream_bounds(localized), [(0, 0, 9, 1)])
  let grid = Grid::from_text(art)
  let anchor = (0, 0, '.')
  assert_true(grid.at_curve_origin(8, 4, anchor))
  assert_false(grid.at_curve_origin(9, 4, anchor))
  assert_false(grid.at_curve_origin(8, 5, anchor))
}

///|
let span_box = "+--------+\n|        |\n+--------+"

///|
test "span/test_1span_1group" {
  let art = "\n" + span_box
  assert_eq(upstream_bounds(art), [(0, 1, 9, 3)])
  let elements = upstream_shapes(art)
  assert_eq(elements.length(), 1)
  upstream_rect(elements[0], 4, 24, 72, 0)
  upstream_rect(upstream_shapes(span_box)[0], 4, 8, 72, 0)
}

///|
test "span/test_2spans_1group_for_each_span" {
  let art = "\n" + span_box + "\n\n" + span_box
  assert_eq(upstream_bounds(art), [(0, 1, 9, 3), (0, 5, 9, 7)])
  let elements = upstream_shapes(art, spans=2)
  assert_eq(elements.length(), 2)
  upstream_rect(elements[0], 4, 24, 72, 0)
  upstream_rect(elements[1], 4, 88, 72, 0)
}

///|
test "span/test_1spans_2group_for_each_span" {
  let art = "\n.--------.\n|        |\n'--------'\n.--------.\n|        |\n'--------'"
  assert_eq(upstream_bounds(art), [(0, 1, 9, 6)])
  let elements = upstream_shapes(art)
  assert_eq(elements.length(), 2)
  upstream_rect(elements[0], 4, 24, 72, 4)
  upstream_rect(elements[1], 4, 72, 72, 4)
}

///|
let span_circle = "\n         .--.\n        (    )\n         `--'"

///|
test "span/test_endorse_circle" {
  assert_eq(upstream_bounds(span_circle), [(8, 1, 13, 3)])
  let elements = upstream_shapes(span_circle)
  assert_eq(elements.length(), 1)
  assert_true(
    elements[0] is Circle(c, radius=20, filled=false, ..) && c == point(88, 40),
  )
}

///|
test "span/test_endorse_circle_with_rect" {
  let art = span_circle +
    "\n         +---------+\n         |         |\n         +---------+"
  let elements = upstream_shapes(art)
  assert_eq(elements.length(), 2)
  assert_true(
    elements[0] is Circle(c, radius=20, filled=false, ..) && c == point(88, 40),
  )
  upstream_rect(elements[1], 76, 72, 80, 0)
}

///|
let span_large_circle =
  #|
  #|
  #|
  #|                _.-''''''-._
  #|              ,'            `.
  #|             /                \
  #|            .                  .
  #|            |                  |
  #|            |                  |
  #|            |                  |
  #|             \                /
  #|              `._          _.'
  #|                 '-......-'

///|
test "span/test_endorse_with_big_circle" {
  assert_eq(upstream_bounds(span_large_circle), [(12, 3, 31, 12)])
  let elements = upstream_shapes(span_large_circle)
  assert_eq(elements.length(), 1)
  assert_true(
    elements[0] is Circle(c, radius=76, filled=false, ..) &&
    c == point(176, 136),
  )
}

///|
test "span/test_endorse_with_big_circle_extra_match" {
  let art = span_large_circle.replace_all(
    old="|\n            |                  |\n            |",
    new="|\n            | ---------------- |\n            |",
  )
  assert_eq(upstream_bounds(art), [(12, 3, 31, 12), (14, 8, 29, 8)])
  let elements = upstream_shapes(art, spans=2)
  assert_eq(elements.length(), 2)
  assert_true(
    elements[0] is Circle(c, radius=76, filled=false, ..) &&
    c == point(176, 136),
  )
  assert_true(
    elements[1] is Line(a, b, dashed=false, marker=None) &&
    a == point(112, 136) &&
    b == point(240, 136),
  )
}

///|
test "span/test_absolute_positions" {
  let art =
    #|
    #|        This is some sort of a paragraph
    #|        with long words such as supercalifragilisticexpialiducios
    #|        and pneumonoultramicrospocisilicovulcanoconiosis
    #|
    #|        Loren ipsum is a second paragrapah.
    #|        This is in one span since all the letters
    #|        are adjacent since they are right next to
    #|        each other taking account the top and bottom
    #|        neighbor cell
  let bounds = upstream_bounds(art)
  assert_eq(bounds.length(), 2)
  assert_eq((bounds[0].0, bounds[0].1, bounds[1].0, bounds[1].1), (8, 1, 8, 5))
  let elements = upstream_shapes(art, spans=2)
  assert_true(
    elements.any(e => e is Text(p, "since", ..) && p == point(226, 108)),
  )
  let localized = upstream_shapes(
    "Loren ipsum is a second paragrapah.\nThis is in one span since all the letters",
    spans=2,
  )
  assert_true(
    localized.any(e => e is Text(p, "since", ..) && p == point(162, 28)),
  )
}

///|
fn upstream_arc(
  art : String,
  radius : Int32,
  x : Int32,
  y : Int32,
  ex : Int32,
  ey : Int32,
  clockwise : Bool,
) -> Unit raise {
  let elements = upstream_shapes("\n" + art)
  assert_eq(elements.length(), 1)
  assert_true(
    elements[0] is Arc(a, b, radius=r, large=false, sweep~) &&
    a == point(x, y) &&
    b == point(ex, ey) &&
    r == radius &&
    sweep == clockwise,
  )
}

///|
test "span/test_endorse_arc" {
  upstream_arc("         .-\n        (", 20, 88, 20, 68, 40, false)
}

///|
test "circle_map/test_circle1" {
  // Rust counts 11 intermediate contacts. CellNib consumes this template
  // before the contacts pass, exposing one circle at the absolute position.
  let art =
    #|
    #|                _.-'''''''-._
    #|              ,'             `.
    #|             /                 \
    #|            .                   .
    #|            |                   |
    #|            |                   |
    #|            |                   |
    #|             \                 /
    #|              `._           _.'
    #|                 '-.......-'
  let elements = upstream_shapes(art)
  assert_eq(elements.length(), 1)
  assert_true(
    elements[0] is Circle(c, radius=80, filled=false, ..) &&
    c == point(180, 104),
  )
}

///|
test "circle_map/test_half_arc_span5_top" {
  upstream_arc(
    "           ___\n         ,'   `.\n        /       \\", 36, 64, 64, 136, 64,
    true,
  )
}

///|
test "circle_map/test_half_arc_span5_bottom" {
  upstream_arc(
    "            \\       /\n             `.___.'", 36, 96, 16, 168, 16, false,
  )
}

///|
test "circle_map/test_half_arc_span5_left" {
  upstream_arc("    __\n  ,'\n /\n \\\n  `.__", 40, 48, 24, 48, 104, false)
}

///|
test "circle_map/test_half_arc_span5_right" {
  upstream_arc(
    "         __\n           `.\n             \\\n             /\n         __.'",
    40, 72, 24, 72, 104, true,
  )
}

///|
test "circle_map/test_arc9_top_right" {
  upstream_arc(
    "            __\n              `.\n                \\", 40, 96, 24, 136, 64,
    true,
  )
}

///|
test "circle_map/test_arc5_top_right" {
  upstream_arc("            -.\n              )", 20, 96, 20, 116, 40, true)
}

///|
test "circle_map/test_arc5_top_left" {
  upstream_arc("           .-\n          (", 20, 104, 20, 84, 40, false)
}

///|
test "circle_map/test_arc5_bottom_left" {
  upstream_arc("          (\n           `-", 20, 84, 24, 104, 44, false)
}

///|
test "circle_map/test_arc5_bottom_right" {
  upstream_arc("              )\n            -'", 20, 116, 24, 96, 44, true)
}

///|
test "circle_map/test_arc20_top_right" {
  upstream_arc(
    "            ''''-._\n                   `.\n                     \\\n                      .\n                      |\n                      |",
    84, 96, 20, 180, 104, true,
  )
}

///|
test "circle_map/test_arc20_top_left" {
  upstream_arc(
    "                    _.-''''\n                  ,'\n                 /\n                .\n                |\n                |",
    84, 216, 20, 132, 104, false,
  )
}

///|
test "circle_map/test_arc20_bottom_left" {
  upstream_arc(
    "                |\n                |\n                 \\\n                  `._\n                     '-....",
    80, 132, 24, 212, 104, false,
  )
}

///|
test "circle_map/test_arc20_bottom_right" {
  upstream_arc(
    "                          |\n                          |\n                         /\n                      _.'\n                ....-'",
    80, 212, 24, 132, 104, true,
  )
}
