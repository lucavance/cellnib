// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/fragment_buffer/fragment.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar. Changes: Luca, 2026. Stage visible SVG fragments.

///|
priv enum Stroke {
  Solid
  Dashed
  OpenCircle(dashed~ : Bool)
}

///|
priv enum Fragment {
  Segment((Int32, Int32), (Int32, Int32), Stroke)
  Arc((Int32, Int32), (Int32, Int32), Int32, large~ : Bool, sweep~ : Bool)
  Bend(Int32, Int32, right~ : Bool, down~ : Bool)
  Triangle((Int32, Int32), (Int32, Int32), (Int32, Int32))
  Text(Int32, Int32, String, preserve~ : Bool)
}

///|
fn Fragment::ends(self : Fragment) -> ((Int32, Int32), (Int32, Int32))? {
  match self {
    Segment(a, b, _) => Some((a, b))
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
        OpenCircle(dashed=false) => "solid end_marked_open_circle"
        OpenCircle(dashed=true) => "broken end_marked_open_circle"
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
    Triangle((ax, ay), (bx, by), (cx, cy)) =>
      out.write_string(
        "<polygon points=\"\{settings.px(ax)},\{settings.px(ay)} \{settings.px(bx)},\{settings.px(by)} \{settings.px(cx)},\{settings.px(cy)}\" class=\"filled\"/>\n",
      )
    Text(x, y, text, preserve~) => {
      let space = if preserve { " xml:space=\"preserve\"" } else { "" }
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
