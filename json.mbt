// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 Luca. Stable versioned JSON views for public CellNib data.

///|
fn json_quote(value : String) -> String {
  @jsonview.quote(value)
}

///|
/// Read the stable schema identifier from a CellNib JSON view.
pub fn schema_name(value : String) -> String? {
  @jsonview.schema_name(value)
}

///|
fn json_span(span : SourceSpan) -> String {
  "{\"start_line\":\{span.start_line},\"start_column\":\{span.start_column},\"end_line\":\{span.end_line},\"end_column\":\{span.end_column}}"
}

///|
fn json_spans(spans : ReadOnlyArray[SourceSpan]) -> String {
  let out = StringBuilder()
  out.write_char('[')
  for i, span in spans {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string(json_span(span))
  }
  out.write_char(']')
  out.to_string()
}

///|
fn json_marker(marker : Marker?) -> String {
  match marker {
    None => "null"
    Some(Open) => "\"open\""
    Some(Large) => "\"large\""
    Some(Filled) => "\"filled\""
  }
}

///|
fn json_classes(classes : ReadOnlyArray[String]) -> String {
  let out = StringBuilder()
  out.write_char('[')
  for i, class_name in classes {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string(json_quote(class_name))
  }
  out.write_char(']')
  out.to_string()
}

///|
fn json_points(points : ReadOnlyArray[Point]) -> String {
  let out = StringBuilder()
  out.write_char('[')
  for i, point in points {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string("{\"x\":\{point.x},\"y\":\{point.y}}")
  }
  out.write_char(']')
  out.to_string()
}

///|
fn json_element(element : Element) -> String {
  match element {
    Line(a, b, dashed~, marker~) =>
      "{\"kind\":\"line\",\"x1\":\{a.x},\"y1\":\{a.y},\"x2\":\{b.x},\"y2\":\{b.y},\"dashed\":\{dashed},\"marker\":\{json_marker(marker)}}"
    Arc(a, b, radius~, large~, sweep~) =>
      "{\"kind\":\"arc\",\"x1\":\{a.x},\"y1\":\{a.y},\"x2\":\{b.x},\"y2\":\{b.y},\"radius\":\{radius},\"large\":\{large},\"sweep\":\{sweep}}"
    Rectangle(origin, width~, height~, radius~, dashed~, filled~, classes~) =>
      "{\"kind\":\"rectangle\",\"x\":\{origin.x},\"y\":\{origin.y},\"width\":\{width},\"height\":\{height},\"radius\":\{radius},\"dashed\":\{dashed},\"filled\":\{filled},\"classes\":\{json_classes(classes)}}"
    Circle(center, radius~, filled~, classes~) =>
      "{\"kind\":\"circle\",\"cx\":\{center.x},\"cy\":\{center.y},\"radius\":\{radius},\"filled\":\{filled},\"classes\":\{json_classes(classes)}}"
    Polygon(points) =>
      "{\"kind\":\"polygon\",\"points\":\{json_points(points)}}"
    Text(anchor, text, preserve~) =>
      "{\"kind\":\"text\",\"x\":\{anchor.x},\"y\":\{anchor.y},\"text\":\{json_quote(text)},\"preserve\":\{preserve}}"
  }
}

///|
fn json_annotations(annotated : ReadOnlyArray[AnnotatedElement]) -> String {
  let out = StringBuilder()
  out.write_char('[')
  for i, item in annotated {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string("{\"element_index\":\{i},\"spans\":")
    out.write_string(json_spans(item.spans))
    out.write_char('}')
  }
  out.write_char(']')
  out.to_string()
}

///|
/// Serialize a scene using the stable cellnib.scene.v1 schema.
///
/// This is a one-way, deterministic view. Object keys and arrays follow the
/// public paint order and are intentionally emitted without whitespace.
pub fn Scene::to_json(self : Scene) -> String {
  let annotated = self.annotated_elements()
  let out = StringBuilder()
  out.write_string(
    "{\"schema\":\"cellnib.scene.v1\",\"width\":\{self.width},\"height\":\{self.height},\"elements\":[",
  )
  for i, element in self.elements {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string(json_element(element))
  }
  out.write_string("],\"legend\":[")
  for i, (name, body) in self.legend {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string("{\"name\":")
    out.write_string(json_quote(name))
    out.write_string(",\"body\":")
    out.write_string(json_quote(body))
    out.write_char('}')
  }
  out.write_string("],\"annotations\":")
  out.write_string(json_annotations(annotated))
  out.write_char('}')
  out.to_string()
}

///|
fn json_language(language : MarkdownLanguage) -> String {
  if language is Bob {
    "\"bob\""
  } else {
    "\"svgbob\""
  }
}

///|
fn json_markdown_block(block : MarkdownBlock) -> String {
  "{\"index\":\{block.index},\"language\":\{json_language(block.language)},\"info\":\{json_quote(block.info)},\"attributes\":\{json_quote(block.attributes)},\"body\":\{json_quote(block.body)},\"raw\":\{json_quote(block.raw)},\"span\":\{json_span(block.span)},\"body_span\":\{json_span(block.body_span)}}"
}

///|
/// Serialize a parsed Markdown document using cellnib.markdown.v1.
///
/// Text parts remain lossless. Diagram parts carry their block index, while
/// the complete block records are available in blocks in source order.
pub fn MarkdownDocument::to_json(self : MarkdownDocument) -> String {
  let out = StringBuilder()
  out.write_string("{\"schema\":\"cellnib.markdown.v1\",\"parts\":[")
  for i, part in self.parts {
    if i > 0 {
      out.write_char(',')
    }
    match part {
      Text(text) => {
        out.write_string("{\"kind\":\"text\",\"text\":")
        out.write_string(json_quote(text))
        out.write_char('}')
      }
      Diagram(block) =>
        out.write_string("{\"kind\":\"diagram\",\"index\":\{block.index}}")
    }
  }
  out.write_string("],\"blocks\":[")
  for i, block in self.blocks {
    if i > 0 {
      out.write_char(',')
    }
    out.write_string(json_markdown_block(block))
  }
  out.write_string("]}")
  out.to_string()
}
