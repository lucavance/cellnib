// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/unicode_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Draw single-cell symbols with the shared SVG primitives.

///|
fn is_symbol(ch : Char) -> Bool {
  ch
  is ('□'
  | '▏'
  | '▕'
  | '∠'
  | '⋀'
  | '△'
  | '◆'
  | '▪'
  | '▁'..<='█'
  | '⌊'
  | '≠'
  | '⊕'
  | '○'
  | '⦵'
  | '●'
  | '￮'
  | '◜'
  | '◝'
  | '◟'
  | '◞'
  | '⤹')
}

///|
fn Grid::write_symbol(
  self : Grid,
  out : Array[Fragment],
  x : Int32,
  y : Int32,
  ch : Char,
) -> Unit {
  let l = x * CellWidth
  let t = y * CellHeight
  let r = l + 8
  let b = t + 16
  let cx = l + 4
  let cy = t + 8
  match ch {
    '□' => out.push(Block(l, t, 16, filled=false))
    '▏' => write_line(out, l + 2, t, l + 2, b)
    '▕' => write_line(out, l + 6, t, l + 6, b)
    '∠' | '≠' => {
      write_line(out, r, t, l, b)
      if ch == '∠' {
        write_line(out, l, b, r, b)
      } else {
        write_line(out, l, t + 6, r, t + 6)
        write_line(out, l, t + 10, r, t + 10)
      }
    }
    '⋀' | '△' => {
      write_line(out, cx, t, l, b)
      write_line(out, cx, t, r, b)
      if ch == '△' {
        write_line(out, l, b, r, b)
      }
    }
    '◆' => out.push(Diamond(cx, cy))
    '▪' => out.push(Block(l, t + 4, 8, filled=true))
    '▁'..<='█' => {
      // Svgbob 0.7.6 starts both U+2581 and U+2587 at y=2.
      let h = if ch == '▁' { 14 } else { (ch.to_int() - '▀'.to_int()) * 2 }
      out.push(Block(l, b - h, h, filled=true))
    }
    '⌊' => {
      write_line(out, l, t, l, b)
      write_line(out, l, b, cx, b)
    }
    '⊕' => {
      write_line(out, cx, t, cx, cy, style=Marked(Large, dashed=false))
      write_line(out, l, cy, r, cy)
    }
    '⦵' => write_line(out, l, cy, cx, cy, style=Marked(Large, dashed=false))
    '○' | '●' | '￮' =>
      // An incoming line already carries its own SVG marker.
      if !horizontal_stroke(self.at(x - 1, y)) &&
        !vertical_stroke(self.at(x, y - 1)) &&
        !self.incoming_diagonal(x, y, -1) &&
        !self.incoming_diagonal(x, y, 1) &&
        !horizontal_stroke(self.at(x + 1, y)) &&
        !vertical_stroke(self.at(x, y + 1)) &&
        !self.outgoing_diagonal(x, y, 1) &&
        !self.outgoing_diagonal(x, y, -1) {
        out.push(marker_dot(ch, cx, cy))
      }
    '◜' | '◝' | '◟' | '◞' => {
      let sweep = ch is ('◝' | '◞')
      let side = if sweep { l } else { r }
      if ch is ('◜' | '◝') {
        out.push(Arc((side, t), (cx, cy), 8, large=false, sweep~))
        write_line(out, cx, cy, cx, b)
      } else {
        write_line(out, cx, t, cx, cy)
        out.push(Arc((cx, cy), (side, b), 8, large=false, sweep~))
      }
    }
    '⤹' => {
      out.push(Arc((r, t + 4), (cx, t + 12), 4, large=false, sweep=false))
      out.push(Triangle((l + 7, t + 15), (l + 5, t + 11), (l + 3, t + 13)))
    }
    _ => ()
  }
}
