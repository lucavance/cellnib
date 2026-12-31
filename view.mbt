// SPDX-License-Identifier: Apache-2.0
// Stable semantic read-only views over CellNib geometry and source mapping.

///|
/// The SVG geometry family represented by an element.
#derive(Eq, Debug)
pub enum ElementKind {
  LineElement
  ArcElement
  RectangleElement
  CircleElement
  PolygonElement
  TextElement
}

///|
/// A conservative render-coordinate envelope for one visible element.
pub struct Bounds {
  min_x : Double
  min_y : Double
  max_x : Double
  max_y : Double
}

///|
/// The width of a bounds envelope.
pub fn Bounds::width(self : Bounds) -> Double {
  self.max_x - self.min_x
}

///|
/// The height of a bounds envelope.
pub fn Bounds::height(self : Bounds) -> Double {
  self.max_y - self.min_y
}

///|
/// The left edge of a bounds envelope.
pub fn Bounds::min_x(self : Bounds) -> Double {
  self.min_x
}

///|
/// The top edge of a bounds envelope.
pub fn Bounds::min_y(self : Bounds) -> Double {
  self.min_y
}

///|
/// The right edge of a bounds envelope.
pub fn Bounds::max_x(self : Bounds) -> Double {
  self.max_x
}

///|
/// The bottom edge of a bounds envelope.
pub fn Bounds::max_y(self : Bounds) -> Double {
  self.max_y
}

///|
/// Test whether a render-coordinate point lies inside the envelope.
pub fn Bounds::contains(self : Bounds, x : Double, y : Double) -> Bool {
  x >= self.min_x && x <= self.max_x && y >= self.min_y && y <= self.max_y
}

///|
/// A visible element together with its semantic kind, envelope and source spans.
pub struct ElementView {
  index : Int32
  element : Element
  kind : ElementKind
  bounds : Bounds
  source_spans : ReadOnlyArray[SourceSpan]
}

///|
/// Paint-order index in the owning scene.
pub fn ElementView::index(self : ElementView) -> Int32 {
  self.index
}

///|
/// Return the immutable geometry value represented by this view.
pub fn ElementView::element(self : ElementView) -> Element {
  self.element
}

///|
/// Return the geometry family without pattern matching on `Element`.
pub fn ElementView::kind(self : ElementView) -> ElementKind {
  self.kind
}

///|
/// Return a conservative render-coordinate envelope.
pub fn ElementView::bounds(self : ElementView) -> Bounds {
  self.bounds
}

///|
/// Return the source ranges that contributed to this element.
pub fn ElementView::source_spans(
  self : ElementView,
) -> ReadOnlyArray[SourceSpan] {
  self.source_spans
}

///|
/// Test a render-coordinate point against this element's conservative bounds.
/// This is suitable for editor overlays and keeps hit selection deterministic.
pub fn ElementView::contains(
  self : ElementView,
  x : Double,
  y : Double,
) -> Bool {
  self.bounds.contains(x, y)
}

///|
/// Return the line marker at the second endpoint, if this element has one.
pub fn ElementView::marker(self : ElementView) -> Marker? {
  match self.element {
    Line(_, _, marker~, ..) => marker
    _ => None
  }
}

///|
/// Return whether the element uses a dashed stroke.
pub fn ElementView::is_dashed(self : ElementView) -> Bool {
  match self.element {
    Line(_, _, dashed~, ..) => dashed
    Rectangle(_, dashed~, ..) => dashed
    _ => false
  }
}

///|
/// Return whether the element is filled.
pub fn ElementView::is_filled(self : ElementView) -> Bool {
  match self.element {
    Rectangle(_, filled~, ..) => filled
    Circle(_, filled~, ..) => filled
    Polygon(_) => true
    _ => false
  }
}

///|
/// Return user CSS classes attached to this element.
pub fn ElementView::classes(self : ElementView) -> ReadOnlyArray[String] {
  match self.element {
    Rectangle(_, classes~, ..) => classes
    Circle(_, classes~, ..) => classes
    _ => ReadOnlyArray::from_array([])
  }
}

///|
/// Return text content for a text element.
pub fn ElementView::text_content(self : ElementView) -> String? {
  match self.element {
    Text(_, text, ..) => Some(text)
    _ => None
  }
}

///|
/// A semantic read-only scene snapshot. Element views are in SVG paint order.
pub struct SceneView {
  width : Int32
  height : Int32
  grid : CellGrid
  elements : ReadOnlyArray[ElementView]
  legend : ReadOnlyArray[(String, String)]
}

///|
/// Return the intrinsic canvas size in default pixels.
pub fn SceneView::canvas_size(self : SceneView) -> (Int32, Int32) {
  (self.width, self.height)
}

///|
/// Return the original recognition grid.
pub fn SceneView::source_grid(self : SceneView) -> CellGrid {
  self.grid
}

///|
/// Return element views in SVG paint order.
pub fn SceneView::elements(self : SceneView) -> ReadOnlyArray[ElementView] {
  self.elements
}

///|
/// Return visible geometry values in SVG paint order.
pub fn SceneView::visible_elements(self : SceneView) -> ReadOnlyArray[Element] {
  self.elements.map(view => view.element)
}

///|
/// Return legend entries in declaration order.
pub fn SceneView::legend_entries(
  self : SceneView,
) -> ReadOnlyArray[(String, String)] {
  self.legend
}

///|
/// Return the semantic family of an element.
fn element_kind(element : Element) -> ElementKind {
  match element {
    Line(_, _, ..) => LineElement
    Arc(_, _, ..) => ArcElement
    Rectangle(_, ..) => RectangleElement
    Circle(_, ..) => CircleElement
    Polygon(_) => PolygonElement
    Text(_, _, ..) => TextElement
  }
}

///|
fn point_bounds(a : Point, b : Point) -> Bounds {
  let (min_x, min_y, max_x, max_y) = @core.point_bounds(a.x, a.y, b.x, b.y)
  { min_x, min_y, max_x, max_y, }
}

///|
fn polygon_bounds(points : ReadOnlyArray[Point]) -> Bounds {
  guard points.length() > 0 else {
    return { min_x: 0.0, min_y: 0.0, max_x: 0.0, max_y: 0.0, }
  }
  let first = points[0]
  let mut bounds = {
    min_x: first.x,
    min_y: first.y,
    max_x: first.x,
    max_y: first.y,
  }
  for point in points[1:] {
    bounds = {
      min_x: bounds.min_x.min(point.x),
      min_y: bounds.min_y.min(point.y),
      max_x: bounds.max_x.max(point.x),
      max_y: bounds.max_y.max(point.y),
    }
  }
  bounds
}

///|
/// Calculate a conservative envelope in the same coordinates used by SVG.
fn element_bounds(element : Element) -> Bounds {
  match element {
    Line(a, b, ..) => point_bounds(a, b)
    Arc(a, b, radius~, ..) => {
      let (min_x, min_y, max_x, max_y) = @core.expanded_bounds(
        a.x,
        a.y,
        b.x,
        b.y,
        radius.to_double(),
      )
      { min_x, min_y, max_x, max_y, }
    }
    Rectangle(origin, width~, height~, ..) =>
      {
        min_x: origin.x,
        min_y: origin.y,
        max_x: origin.x + width.to_double(),
        max_y: origin.y + height.to_double(),
      }
    Circle(center, radius~, ..) => {
      let r = radius.to_double()
      {
        min_x: center.x - r,
        min_y: center.y - r,
        max_x: center.x + r,
        max_y: center.y + r,
      }
    }
    Polygon(points) => polygon_bounds(points)
    Text(anchor, label, ..) => {
      // The anchor already reflects the layout mode. Measure the visible
      // label in display columns regardless of its UTF-16 source length.
      let (min_x, min_y, max_x, max_y) = @core.text_bounds(
        anchor.x,
        anchor.y,
        @unicodewidth.str_width(label, cjk=false),
      )
      { min_x, min_y, max_x, max_y, }
    }
  }
}

///|
/// Return semantic views without exposing mutable recognition buffers.
pub fn Scene::view(self : Scene) -> SceneView {
  let annotated = self.annotated_elements()
  let views = []
  for index, item in annotated {
    views.push({
      index,
      element: item.element,
      kind: element_kind(item.element),
      bounds: element_bounds(item.element),
      source_spans: item.spans,
    })
  }
  {
    width: self.width,
    height: self.height,
    grid: self.grid,
    elements: ReadOnlyArray::from_array(views),
    legend: self.legend,
  }
}

///|
/// Return semantic element views in paint order.
pub fn Scene::element_views(self : Scene) -> ReadOnlyArray[ElementView] {
  self.view().elements()
}

///|
/// Return one semantic element view by its SVG paint-order index.
///
/// An out-of-range index returns None. The returned view is read-only and
/// carries the same geometry and source spans as element_views()[index].
pub fn Scene::element_view(self : Scene, index : Int32) -> ElementView? {
  guard index >= 0 else { return None }
  let views = self.element_views()
  guard index < views.length() else { return None }
  Some(views[index])
}

///|
/// Read the coordinates of a point without relying on record field layout.
pub fn Point::x(self : Point) -> Double {
  self.x
}

///|
/// Read the coordinates of a point without relying on record field layout.
pub fn Point::y(self : Point) -> Double {
  self.y
}

///|
/// Return the serialized SVG from a rendered diagram.
pub fn Diagram::svg(self : Diagram) -> String {
  self.svg
}

///|
/// Return the intrinsic width of a rendered diagram.
pub fn Diagram::width(self : Diagram) -> Int32 {
  self.width
}

///|
/// Return the intrinsic height of a rendered diagram.
pub fn Diagram::height(self : Diagram) -> Int32 {
  self.height
}
