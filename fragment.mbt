// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/fragment_buffer/fragment.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar. Changes: Luca, 2026. Stage visible SVG fragments.

///|
priv enum Stroke {
  Solid
  Dashed
  Marked(Marker, dashed~ : Bool)
}

///|
priv enum Fragment {
  Segment((Int32, Int32), (Int32, Int32), Stroke)
  Arc((Int32, Int32), (Int32, Int32), Int32, large~ : Bool, sweep~ : Bool)
  Bend(Int32, Int32, right~ : Bool, down~ : Bool)
  SlopingSquare(Int32, Int32)
  Block(Int32, Int32, Int32, filled~ : Bool)
  Dot(Int32, Int32, Int32, filled~ : Bool)
  Diamond(Int32, Int32)
  Triangle((Int32, Int32), (Int32, Int32), (Int32, Int32))
  Text(Int32, Int32, String, preserve~ : Bool)
}

///|
fn Fragment::ends(self : Fragment) -> ((Int32, Int32), (Int32, Int32))? {
  match self {
    Segment(a, b, _) | Arc(a, b, _, ..) => Some((a, b))
    Bend(x, y, right~, down~) => {
      let side = (if right { x + 4 } else { x - 4 }, y)
      let vertical = (x, if down { y + 4 } else { y - 4 })
      if down {
        Some((side, vertical))
      } else {
        Some((vertical, side))
      }
    }
    _ => None
  }
}

///|
fn Fragment::write_svg(
  self : Fragment,
  settings : Settings,
  out : StringBuilder,
) -> Unit {
  match self {
    Segment((x1, y1), (x2, y2), style) => {
      let attrs = match style {
        Solid => "solid"
        Dashed => "broken"
        Marked(marker, dashed~) => {
          let stroke = if dashed { "broken" } else { "solid" }
          stroke + " end_marked_" + marker.id()
        }
      }
      out.write_string(
        "<line x1=\"\{settings.px(x1)}\" y1=\"\{settings.px(y1)}\" x2=\"\{settings.px(x2)}\" y2=\"\{settings.px(y2)}\" class=\"\{attrs}\"/>\n",
      )
    }
    Bend(_, _, right~, ..) => {
      let (start, end) = self.ends().unwrap()
      Arc(start, end, 4, large=false, sweep=!right).write_svg(settings, out)
    }
    Arc((x1, y1), (x2, y2), radius, large~, sweep~) => {
      let r = settings.px(radius)
      let major_flag = if large { 1 } else { 0 }
      let sweep_flag = if sweep { 1 } else { 0 }
      out.write_string(
        "<path d=\"M \{settings.px(x1)},\{settings.px(y1)} A \{r},\{r} 0,\{major_flag},\{sweep_flag} \{settings.px(x2)},\{settings.px(y2)}\" class=\"nofill\"/>\n",
      )
    }
    Block(x, y, h, filled~) => {
      let fill = if filled { "filled" } else { "nofill" }
      out.write_string(
        "<rect x=\"\{settings.px(x)}\" y=\"\{settings.px(y)}\" width=\"\{settings.px(8)}\" height=\"\{settings.px(h)}\" rx=\"0\" class=\"solid \{fill}\"/>\n",
      )
    }
    Dot(x, y, r, filled~) => {
      let fill = if filled { "filled" } else { "nofill" }
      out.write_string(
        "<circle cx=\"\{settings.px(x)}\" cy=\"\{settings.px(y)}\" r=\"\{settings.px(r)}\" class=\"\{fill}\"/>\n",
      )
    }
    Diamond(x, y) =>
      out.write_string(
        "<polygon points=\"\{settings.px(x-4)},\{settings.px(y)} \{settings.px(x)},\{settings.px(y-4)} \{settings.px(x+4)},\{settings.px(y)} \{settings.px(x)},\{settings.px(y+4)} \{settings.px(x-4)},\{settings.px(y)}\" class=\"filled\"/>\n",
      )
    SlopingSquare(x, y) => {
      // Keep fifth-pixel positions exact until applying the user's scale.
      let l = settings.px(x * 5 - 14) / 5.0
      let r = settings.px(x * 5 + 14) / 5.0
      let top = settings.px(y - 4)
      let bottom = settings.px(y + 4)
      out.write_string(
        "<polygon points=\"\{r},\{bottom} \{r},\{top} \{l},\{top} \{l},\{bottom}\" class=\"filled\"/>\n",
      )
    }
    Triangle((ax, ay), (bx, by), (cx, cy)) =>
      out.write_string(
        "<polygon points=\"\{settings.px(ax)},\{settings.px(ay)} \{settings.px(bx)},\{settings.px(by)} \{settings.px(cx)},\{settings.px(cy)}\" class=\"filled\"/>\n",
      )
    Text(x, y, text, preserve~) => {
      // The embedded CSS already supplies white-space:pre, as in Svgbob.
      let space = if preserve && !settings.include_styles {
        " xml:space=\"preserve\""
      } else {
        ""
      }
      out.write_string(
        "<text x=\"\{settings.px(x)}\" y=\"\{settings.px(y)}\"\{space}>",
      )
      for ch in text {
        write_xml_char(out, ch)
      }
      out.write_string("</text>\n")
    }
  }
}
