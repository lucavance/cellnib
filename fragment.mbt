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
  Bend(Int32, Int32, right~ : Bool, down~ : Bool)
  Triangle(String)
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
fn Fragment::write_svg(self : Fragment, out : StringBuilder) -> Unit {
  match self {
    Segment((x1, y1), (x2, y2), style) => {
      let attrs = match style {
        Solid => ""
        Dashed => " stroke-dasharray=\"8\""
        OpenCircle(dashed=false) => OpenEndAttr
        OpenCircle(dashed=true) => " stroke-dasharray=\"8\"" + OpenEndAttr
      }
      out.write_string(
        "<line x1=\"\{x1}\" y1=\"\{y1}\" x2=\"\{x2}\" y2=\"\{y2}\"\{attrs}/>\n",
      )
    }
    Bend(_, _, right~, ..) => {
      let ((x1, y1), (x2, y2)) = self.ends().unwrap()
      let sweep = if right { 0 } else { 1 }
      out.write_string(
        "<path d=\"M \{x1},\{y1} A 4,4 0,0,\{sweep} \{x2},\{y2}\" fill=\"none\"/>\n",
      )
    }
    Triangle(points) => out.write_string("<polygon points=\"\{points}\"/>\n")
    Text(x, y, text, preserve~) => {
      let space = if preserve { " xml:space=\"preserve\"" } else { "" }
      out.write_string("<text x=\"\{x}\" y=\"\{y}\" stroke=\"none\"\{space}>")
      for ch in text {
        write_xml_char(out, ch)
      }
      out.write_string("</text>\n")
    }
  }
}
