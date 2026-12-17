// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/fragment_buffer/fragment.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Expose final geometry separately from recognition fragments.

///|
/// Default pixel coordinates, measured right and down from the canvas origin.
/// Each display cell spans 8 by 16 units. Polygon vertices may be fractional.
#derive(Eq)
pub struct Point {
  x : Double
  y : Double
}

///|
fn point(x : Int32, y : Int32) -> Point {
  { x: x.to_double(), y: y.to_double(), }
}

///|
/// Visible geometry in paint order. A line marker belongs to the second
/// endpoint. Arc flags are SVG's large-arc and sweep flags. Rectangle origins
/// are top left. Classes are user tags in source order. Polygons are filled.
/// Text starts at the baseline and contains the unescaped label.
#derive(Eq)
pub enum Element {
  Line(Point, Point, dashed~ : Bool, marker~ : Marker?)
  Arc(Point, Point, radius~ : Int32, large~ : Bool, sweep~ : Bool)
  Rectangle(
    Point,
    width~ : Int32,
    height~ : Int32,
    radius~ : Int32,
    dashed~ : Bool,
    filled~ : Bool,
    classes~ : ReadOnlyArray[String],
  )
  Circle(
    Point,
    radius~ : Int32,
    filled~ : Bool,
    classes~ : ReadOnlyArray[String],
  )
  Polygon(ReadOnlyArray[Point])
  Text(Point, String, preserve~ : Bool)
}

///|
fn Outline::element(self : Outline, tags : Array[String]) -> Element {
  let classes = ReadOnlyArray::from_array(tags)
  let width = self.right - self.left
  match self.kind {
    Rectangle(radius, dashed~) =>
      Rectangle(
        point(self.left, self.top),
        width~,
        height=self.bottom - self.top,
        radius~,
        dashed~,
        filled=false,
        classes~,
      )
    Circle => {
      let radius = width / 2
      Circle(
        point(self.left + radius, self.top + radius),
        radius~,
        filled=false,
        classes~,
      )
    }
  }
}

///|
fn Fragment::element(self : Fragment) -> Element {
  match self {
    Segment((x1, y1), (x2, y2), style) => {
      let (dashed, marker) = match style {
        Solid => (false, None)
        Dashed => (true, None)
        Marked(m, dashed~) => (dashed, Some(m))
      }
      Line(point(x1, y1), point(x2, y2), dashed~, marker~)
    }
    Bend(_, _, right~, ..) => {
      let ((x1, y1), (x2, y2)) = self.ends().unwrap()
      Arc(point(x1, y1), point(x2, y2), radius=4, large=false, sweep=!right)
    }
    Arc((x1, y1), (x2, y2), radius, large~, sweep~) =>
      Arc(point(x1, y1), point(x2, y2), radius~, large~, sweep~)
    Block(x, y, height, filled~) =>
      Rectangle(
        point(x, y),
        width=CellWidth,
        height~,
        radius=0,
        dashed=false,
        filled~,
        classes=[],
      )
    Dot(x, y, radius, filled~) =>
      Circle(point(x, y), radius~, filled~, classes=[])
    Diamond(x, y) =>
      Polygon([
        point(x - 4, y),
        point(x, y - 4),
        point(x + 4, y),
        point(x, y + 4),
        point(x - 4, y),
      ])
    SlopingSquare(x, y) => {
      let l = (x * 5 - 14).to_double() / 5.0
      let r = (x * 5 + 14).to_double() / 5.0
      let top = (y - 4).to_double()
      let bottom = (y + 4).to_double()
      Polygon([
        { x: r, y: bottom, },
        { x: r, y: top, },
        { x: l, y: top, },
        { x: l, y: bottom, },
      ])
    }
    Triangle((ax, ay), (bx, by), (cx, cy)) =>
      Polygon([point(ax, ay), point(bx, by), point(cx, cy)])
    Text(x, y, label, preserve~) => Text(point(x, y), label, preserve~)
  }
}
