// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/fragment_buffer/fragment.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar. Changes: Luca, 2026. Serialize final geometry in paint order.

///|
fn Element::write_svg(
  self : Element,
  settings : Settings,
  out : StringBuilder,
) -> Unit {
  let scale = settings.scale / CellWidth.to_double()
  match self {
    Line(a, b, dashed~, marker~) => {
      let stroke = if dashed { "broken" } else { "solid" }
      let attrs = if marker is Some(m) {
        stroke + " end_marked_" + m.id()
      } else {
        stroke
      }
      out.write_string(
        "<line x1=\"\{a.x*scale}\" y1=\"\{a.y*scale}\" x2=\"\{b.x*scale}\" y2=\"\{b.y*scale}\" class=\"\{attrs}\"/>\n",
      )
    }
    Arc(a, b, radius~, large~, sweep~) => {
      let r = settings.px(radius)
      let major_flag = if large { 1 } else { 0 }
      let sweep_flag = if sweep { 1 } else { 0 }
      out.write_string(
        "<path d=\"M \{a.x*scale},\{a.y*scale} A \{r},\{r} 0,\{major_flag},\{sweep_flag} \{b.x*scale},\{b.y*scale}\" class=\"nofill\"/>\n",
      )
    }
    Rectangle(origin, width~, height~, radius~, dashed~, filled~, classes~) => {
      let line = if dashed { "broken" } else { "solid" }
      let attrs = shape_classes(line + " ", filled, classes)
      out.write_string(
        "<rect x=\"\{origin.x*scale}\" y=\"\{origin.y*scale}\" width=\"\{settings.px(width)}\" height=\"\{settings.px(height)}\" rx=\"\{settings.px(radius)}\" class=\"\{attrs}\"/>\n",
      )
    }
    Circle(center, radius~, filled~, classes~) => {
      let attrs = shape_classes("", filled, classes)
      out.write_string(
        "<circle cx=\"\{center.x*scale}\" cy=\"\{center.y*scale}\" r=\"\{settings.px(radius)}\" class=\"\{attrs}\"/>\n",
      )
    }
    Polygon(points) => {
      out.write_string("<polygon points=\"")
      for i, p in points {
        if i > 0 {
          out.write_char(' ')
        }
        // Sloping square markers have vertices at fifth-pixel offsets.
        let x = if p.x == p.x.trunc() {
          p.x * scale
        } else {
          p.x * 5.0 * scale / 5.0
        }
        out.write_string("\{x},\{p.y*scale}")
      }
      out.write_string("\" class=\"filled\"/>\n")
    }
    Text(anchor, text, preserve~) => {
      let space = if preserve && !settings.include_styles {
        " xml:space=\"preserve\""
      } else {
        ""
      }
      out.write_string(
        "<text x=\"\{anchor.x*scale}\" y=\"\{anchor.y*scale}\"\{space}>",
      )
      for ch in text {
        write_xml_char(out, ch)
      }
      out.write_string("</text>\n")
    }
  }
}

///|
fn shape_classes(
  prefix : String,
  filled : Bool,
  tags : ReadOnlyArray[String],
) -> String {
  let base = prefix + (if filled { "filled" } else { "nofill" })
  if tags.is_empty() {
    base
  } else {
    base + " " + tags.join(" ")
  }
}
