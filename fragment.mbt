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
