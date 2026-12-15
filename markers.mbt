// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and buffer/cell_buffer.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Attach SVG markers to the ends of grid strokes.

///|
priv enum Marker {
  Open
  Large
  Filled
}

///|
fn Marker::id(self : Marker) -> String {
  match self {
    Open => "open_circle"
    Large => "big_open_circle"
    Filled => "circle"
  }
}

///|
fn circle_marker(ch : Char) -> Marker? {
  match ch {
    'o' => Some(Open)
    'O' | '○' => Some(Large)
    '*' | '●' | '￮' => Some(Filled)
    _ => None
  }
}

///|
fn marker_dot(ch : Char, x : Int32, y : Int32) -> Fragment {
  let radius = match ch {
    'o' | '*' => 3
    '￮' => 2
    _ => 4
  }
  Dot(x, y, radius, filled=ch is ('●' | '￮' | '*'))
}

///|
fn write_marker_defs(out : StringBuilder, extra_markers~ : Bool) -> Unit {
  out.write_string("<defs>")
  let marker = (shape : Marker, r : Int32, fill : String) => {
    out.write_string(
      "<marker id=\"\{shape.id()}\" viewBox=\"0 0 8 8\" refX=\"4\" refY=\"4\" markerWidth=\"7\" markerHeight=\"7\" orient=\"auto-start-reverse\"><circle cx=\"4\" cy=\"4\" r=\"\{r}\" class=\"\{fill}\"/></marker>",
    )
  }
  marker(Open, 2, "bg_filled")
  if extra_markers {
    marker(Filled, 2, "filled")
    marker(Large, 3, "bg_filled")
  }
  out.write_string("</defs>\n")
}

///|
fn Grid::axis_marker(self : Grid, x : Int32, y : Int32) -> Bool {
  horizontal_stroke(self.at(x - 1, y)) ||
  horizontal_stroke(self.at(x + 1, y)) ||
  vertical_stroke(self.at(x, y - 1)) ||
  vertical_stroke(self.at(x, y + 1))
}

///|
fn Grid::marker_connected(self : Grid, x : Int32, y : Int32) -> Bool {
  self.axis_marker(x, y) ||
  self.incoming_diagonal(x, y, 1) ||
  self.incoming_diagonal(x, y, -1) ||
  self.outgoing_diagonal(x, y, 1) ||
  self.outgoing_diagonal(x, y, -1)
}

///|
/// One marker can only belong to one stroke. A shaft arriving from
/// the left wins over a shaft from above. Other arms stop at the rim.
fn Grid::left_marker_arm(self : Grid, x : Int32, y : Int32) -> Bool {
  horizontal_stroke(self.at(x - 1, y))
}

///|
fn Grid::top_marker_arm(self : Grid, x : Int32, y : Int32) -> Bool {
  vertical_stroke(self.at(x, y - 1)) || self.at(x, y - 1) == '+'
}

///|
/// Incoming strokes carry their own marker. Only a marker at the start
/// of a run needs a short reversed segment pointing back at its center.
fn Grid::write_marker(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
) -> Unit {
  let cx = x * CellWidth + 4
  let cy = y * CellHeight + 8
  let ch = self.at(x, y)
  if ch == '#' {
    if self.axis_marker(x, y) {
      out.push(Block(cx - 4, cy - 4, 8, filled=true))
    }
    if self.incoming_diagonal(x, y, 1) ||
      self.incoming_diagonal(x, y, -1) ||
      self.outgoing_diagonal(x, y, 1) ||
      self.outgoing_diagonal(x, y, -1) {
      out.push(SlopingSquare(cx, cy))
    }
    return
  }
  let left = self.left_marker_arm(x, y)
  if left && ch == '*' && !horizontal_stroke(self.at(x + 1, y)) {
    write_line(out, cx - 4, cy, cx, cy)
  }
  guard !left &&
    !self.top_marker_arm(x, y) &&
    !self.incoming_diagonal(x, y, 1) &&
    !self.incoming_diagonal(x, y, -1) else {
    return
  }
  let style = Marked(circle_marker(ch).unwrap(), dashed=false)
  if vertical_stroke(self.at(x, y + 1)) {
    write_line(out, cx, cy + 4, cx, cy, style~)
  } else if self.outgoing_diagonal(x, y, 1) || self.outgoing_diagonal(x, y, -1) {
    let side = if self.outgoing_diagonal(x, y, 1) { 1 } else { -1 }
    write_line(out, cx + side * 2, cy + 4, cx, cy, style~)
  } else if ch == '*' {
    write_line(out, cx, cy, cx, cy, style~)
  }
}
