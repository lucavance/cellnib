// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/ascii_map.rs and buffer/cell_buffer.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Attach SVG markers to the ends of grid strokes.

///|
/// End of a marked line. Open and Large are hollow circles.
#derive(Eq)
pub enum Marker {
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
  (
    self.at(x, y) == '#' &&
    (
      self.at(x - 1, y) == '#' ||
      self.at(x + 1, y) == '#' ||
      self.at(x, y - 1) == '#' ||
      self.at(x, y + 1) == '#'
    )
  ) ||
  horizontal_stroke(self.at(x - 1, y)) ||
  horizontal_stroke(self.at(x + 1, y)) ||
  vertical_stroke(self.at(x, y - 1)) ||
  vertical_stroke(self.at(x, y + 1))
}

///|
fn Grid::marker_connected(self : Grid, x : Int32, y : Int32) -> Bool {
  (
    self.svgbob_text &&
    self.at(x, y) is ('o' | 'O') &&
    double_stem(self.at(x, y - 1))
  ) ||
  self.axis_marker(x, y) ||
  (
    self.at(x, y) != '#' &&
    (
      self.at(x - 1, y - 1) == 'X' ||
      self.at(x + 1, y - 1) == 'X' ||
      self.at(x - 1, y + 1) == 'X' ||
      self.at(x + 1, y + 1) == 'X'
    )
  ) ||
  self.incoming_diagonal(x, y, 1) ||
  self.incoming_diagonal(x, y, -1) ||
  self.outgoing_diagonal(x, y, 1) ||
  self.outgoing_diagonal(x, y, -1)
}

///|
priv enum MarkerArm {
  Left
  Top
  Incoming(Int32)
  Outgoing(Int32)
  Bottom
  Right
  Center
  SideBar(Int32)
  Stub
}

///|
/// Svgbob merges the marker with the last touching stroke in reading
/// order. All other incident strokes stop at the rim.
fn Grid::marker_arm(self : Grid, x : Int32, y : Int32) -> MarkerArm {
  let above = self.at(x, y - 1)
  if self.svgbob_text && self.at(x, y) is ('o' | 'O') {
    if double_stem(above) {
      return Top
    }
    // A bar encountered before the dot can claim its marker even when
    // its endpoint is one column away. A lone vertical stub can too.
    if (above is (':' | '!') && !self.is_broken(x, y - 1)) ||
      (above == '|' && self.bar_span(x, y - 1) is None) {
      return Stub
    }
    if self.at(x - 1, y) == '|' &&
      (vertical_stroke(above) || vertical_stroke(self.at(x, y + 1))) {
      return SideBar(-1)
    }
    if self.at(x + 1, y) == '|' &&
      self.at(x + 1, y - 1) == '|' &&
      !vertical_stroke(above) &&
      vertical_stroke(self.at(x, y + 1)) {
      return SideBar(1)
    }
  }
  if horizontal_stroke(self.at(x - 1, y)) {
    Left
  } else if self.incoming_diagonal(x, y, -1) || self.at(x + 1, y - 1) == 'X' {
    Incoming(-1)
  } else if vertical_stroke(self.at(x, y - 1)) || self.at(x, y - 1) == '+' {
    Top
  } else if self.incoming_diagonal(x, y, 1) || self.at(x - 1, y - 1) == 'X' {
    Incoming(1)
  } else if self.at(x, y) == '*' && horizontal_stroke(self.at(x + 1, y)) {
    Center
  } else if self.outgoing_diagonal(x, y, -1) || self.at(x - 1, y + 1) == 'X' {
    Outgoing(-1)
  } else if vertical_stroke(self.at(x, y + 1)) {
    Bottom
  } else if self.outgoing_diagonal(x, y, 1) || self.at(x + 1, y + 1) == 'X' {
    Outgoing(1)
  } else {
    Right
  }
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
  let style = Marked(circle_marker(ch).unwrap(), dashed=false)
  let owner = self.marker_arm(x, y)
  // X has diagonal arms at its corners even when it remains a label.
  for side in [-1, 1] {
    if self.at(x + side, y + 1) == 'X' &&
      !(owner is Outgoing(dir) && dir == side) {
      write_line(out, cx + side * 2, cy + 4, cx + side * 4, cy + 8)
    }
    if self.at(x + side, y - 1) == 'X' &&
      !(owner is Incoming(dir) && dir == -side) {
      write_line(out, cx + side * 4, cy - 8, cx + side * 2, cy - 4)
    }
  }
  match owner {
    Left if ch == '*' && !horizontal_stroke(self.at(x + 1, y)) =>
      write_line(out, cx - 4, cy, cx, cy)
    Incoming(step) if self.at(x - step, y - 1) == 'X' =>
      write_line(out, cx - 4 * step, cy - 8, cx, cy, style~)
    Stub => write_line(out, cx, cy - 8, cx, cy, style~)
    Bottom => write_line(out, cx, cy + 4, cx, cy, style~)
    Outgoing(side) => write_line(out, cx + side * 2, cy + 4, cx, cy, style~)
    Center => write_line(out, cx, cy, cx, cy, style~)
    _ => ()
  }
}
