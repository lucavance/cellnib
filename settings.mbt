// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/settings.rs and buffer/cell_buffer.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Apply render settings when serializing MoonBit geometry.

///|
/// SVG presentation and geometry. Scale is the width of one display column
/// in pixels. Font size and stroke width are independent pixel values.
pub(all) struct Settings {
  font_size : Int32
  font_family : String
  fill_color : String
  background : String
  stroke_color : String
  stroke_width : Double
  scale : Double
  include_backdrop : Bool
  include_styles : Bool
  include_defs : Bool
  /// Additional class rules emitted after the diagram Legend rules.
  /// Invalid class names are ignored during SVG serialization.
  custom_styles : ReadOnlyArray[(String, String)]
}

///|
pub fn Settings::default() -> Settings {
  {
    font_size: 14,
    font_family: "Iosevka Fixed, monospace",
    fill_color: "black",
    background: "white",
    stroke_color: "black",
    stroke_width: 2.0,
    scale: 8.0,
    include_backdrop: true,
    include_styles: true,
    include_defs: true,
    custom_styles: [],
  }
}

///|
/// Return settings with additional class-scoped CSS rules for SVG output.
/// Rules are emitted after `# Legend:` rules, so callers can override a
/// matching Legend declaration without changing the diagram source.
pub fn Settings::with_custom_styles(
  self : Settings,
  styles : ReadOnlyArray[(String, String)],
) -> Settings {
  { ..self, custom_styles: styles, }
}

///|
/// Return presentation settings suitable for inspecting only visible SVG
/// elements. This mirrors Svgbob's debug settings by omitting the backdrop,
/// embedded stylesheet, and marker definitions.
pub fn Settings::for_debug() -> Settings {
  {
    ..Settings::default(),
    include_backdrop: false,
    include_styles: false,
    include_defs: false,
  }
}

///|
fn Settings::px(self : Settings, coord : Int32) -> Double {
  coord.to_double() * (self.scale / CellWidth.to_double())
}

///|
fn Settings::write_styles(
  self : Settings,
  rules : ReadOnlyArray[(String, String)],
  out : StringBuilder,
  extra_markers~ : Bool,
) -> Unit {
  let css = StringBuilder()
  css.write_string(
    ".cellnib line,.cellnib path,.cellnib circle,.cellnib rect,.cellnib polygon {stroke:\{self.stroke_color};stroke-width:\{self.stroke_width};stroke-linecap:round;stroke-linejoin:miter}\n",
  )
  css.write_string(
    ".cellnib text {white-space:pre;fill:\{self.stroke_color};font-family:\{self.font_family};font-size:\{self.font_size}px}\n",
  )
  css.write_string(
    ".cellnib .filled {fill:\{self.fill_color}}\n.cellnib .nofill,.cellnib .bg_filled {fill:\{self.background}}\n",
  )
  css.write_string(
    ".cellnib .bg_filled {stroke-width:1}\n.cellnib rect.backdrop {stroke:none;fill:\{self.background}}\n.cellnib .broken {stroke-dasharray:8}\n.cellnib .end_marked_open_circle {marker-end:url(#open_circle)}\n",
  )
  if extra_markers {
    for id in ["circle", "big_open_circle"] {
      css.write_string(".cellnib .end_marked_\{id} {marker-end:url(#\{id})}\n")
    }
  }
  for rule in rules {
    css.write_string(".cellnib .\{rule.0} {\{rule.1}}\n")
  }
  for rule in self.custom_styles {
    guard valid_style_class(rule.0) else { continue }
    css.write_string(".cellnib .\{rule.0} {\{rule.1}}\n")
  }
  out.write_string("<style>")
  for ch in css.to_string() {
    if ch is ('\n' | '\r' | '\t') {
      out.write_char(ch)
    } else {
      write_xml_char(out, ch)
    }
  }
  out.write_string("</style>\n")
}

///|
fn valid_style_class(name : String) -> Bool {
  let chars = name.iter()
  guard chars.next() is Some(first) &&
    (first == '_' || first.is_ascii_alphabetic()) else {
    return false
  }
  chars.all(ch => {
    ch == '_' || ch == '-' || ch.is_ascii_alphabetic() || ch.is_ascii_digit()
  })
}
