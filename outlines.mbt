// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer/endorse.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar. Changes: Luca, 2026. Trace closed orthogonal contours.

///|
priv enum OutlineKind {
  Rectangle(Int32, dashed~ : Bool)
  Circle
}

///|
priv struct Outline {
  left : Int32
  top : Int32
  right : Int32
  bottom : Int32
  kind : OutlineKind
}

///|
fn identify_outline(
  fragments : Array[Fragment],
  loop_edges : Array[Int32],
) -> Outline? {
  guard loop_edges.length() is (4 | 8) else { return None }
  let ((x, y), _) = fragments[loop_edges[0]].ends().unwrap()
  let mut left = x
  let mut right = x
  let mut top = y
  let mut bottom = y
  for index in loop_edges {
    let ((x1, y1), (x2, y2)) = fragments[index].ends().unwrap()
    left = left.min(x1).min(x2)
    right = right.max(x1).max(x2)
    top = top.min(y1).min(y2)
    bottom = bottom.max(y1).max(y2)
  }
  let mut bends = 0
  let mut dashed = false
  for index in loop_edges {
    match fragments[index] {
      Segment((x1, y1), (x2, y2), style) if style is (Solid | Dashed) &&
        (
          (x1 == x2 && (x1 == left || x1 == right)) ||
          (y1 == y2 && (y1 == top || y1 == bottom))
        ) => dashed = dashed || style is Dashed
      Bend(x, y, right=faces_right, down~) if x ==
        (if faces_right { left } else { right }) &&
        y == (if down { top } else { bottom }) => bends += 1
      _ => return None
    }
  }
  guard loop_edges.length() - bends == 4 else { return None }
  Some({
    left,
    top,
    right,
    bottom,
    kind: Rectangle(if bends == 4 { 4 } else { 0 }, dashed~),
  })
}

///|
/// A junction on the interior of a line also disqualifies the touching lines.
/// A crossing where both lines continue has no endpoint at the intersection.
fn block_branches(
  fragments : Array[Fragment],
  endpoints : Map[(Int32, Int32), Array[Int32]],
  contacts : Contacts,
) -> Array[Bool] {
  let blocked = Array::make(fragments.length(), false)
  for index, edge in fragments {
    guard edge is Segment((x1, y1), (x2, y2), _) else { continue }
    let vertical = x1 == x2
    if !vertical && y1 != y2 {
      if contacts.links is Some(_) && !(edge is Segment(_, _, Marked(_, ..))) {
        let (dx, dy) = lattice_step(x2 - x1, y2 - y1)
        let mut x = x1 + dx
        let mut y = y1 + dy
        while x != x2 {
          if endpoints.get((x, y)) is Some(touching) {
            for other in touching {
              if fragments[other] is Segment(_, _, Solid | Dashed) {
                contacts.join(index, other)
              }
            }
          }
          x += dx
          y += dy
        }
      }
      continue
    }
    let (lo, hi) = if vertical {
      (y1.min(y2), y1.max(y2))
    } else {
      (x1.min(x2), x1.max(x2))
    }
    for n in (lo + 1)..<hi {
      let point = if vertical { (x1, n) } else { (n, y1) }
      if endpoints.get(point) is Some(touching) {
        for other in touching {
          if fragments[other] is Segment(_, _, _) {
            if !(edge is Segment(_, _, Marked(_, ..)) ||
              fragments[other] is Segment(_, _, Marked(_, ..))) {
              contacts.join(index, other)
            } else if contacts.links is Some(_) {
              continue
            }
            blocked[index] = true
            blocked[other] = true
          }
        }
      }
    }
  }
  blocked
}

///|
fn write_scene(
  outlines : Array[Outline],
  fragments : Array[Fragment],
  groups~ : Array[Array[Int32]],
  templates~ : Array[Fragment],
  ordered~ : Bool,
  settings : Settings,
  out : StringBuilder,
) -> Unit {
  let endpoints : Map[(Int32, Int32), Array[Int32]] = Map([])
  for i, edge in fragments {
    if edge.ends() is Some((a, b)) {
      endpoints.get_or_init(a, fn() { [] }).push(i)
      endpoints.get_or_init(b, fn() { [] }).push(i)
    }
  }
  let contacts : Contacts = {
    roots: Array::makei(fragments.length(), i => i),
    links: if ordered {
      Some([])
    } else {
      None
    },
  }
  for _, indices in endpoints {
    let mut first = None
    for i, index in indices {
      if fragments[index] is Segment(_, _, Marked(_, ..)) {
        continue
      }
      if first is Some(head) {
        contacts.join(head, index)
        if contacts.links is Some(links) {
          // The contact pass visits the most recently attached group first.
          for j in 1..<i {
            let prev = indices[j]
            if prev != head &&
              !(fragments[prev] is Segment(_, _, Marked(_, ..))) {
              links.push((prev, index))
            }
          }
        }
      } else {
        first = Some(index)
      }
    }
  }
  if ordered {
    contacts.join_words(fragments, groups)
  }
  let visited = block_branches(fragments, endpoints, contacts)
  let consumed = Array::make(fragments.length(), false)
  for first, edge in fragments {
    guard !visited[first] && edge.ends() is Some((start, _)) else { continue }
    let edges = []
    let mut current = first
    let mut entry = start
    while !visited[current] {
      visited[current] = true
      let (a, b) = fragments[current].ends().unwrap()
      guard endpoints[a].length() == 2 && endpoints[b].length() == 2 else {
        break
      }
      edges.push(current)
      entry = if a == entry { b } else { a }
      let pair = endpoints[entry]
      current = if pair[0] == current { pair[1] } else { pair[0] }
      if current == first && entry == start {
        if identify_outline(fragments, edges) is Some(rect) {
          outlines.push(rect)
          for i in edges {
            consumed[i] = true
          }
        }
        break
      }
    }
  }
  outlines.sort_by_key(shape => {
    (shape.top, shape.left, -shape.bottom, -shape.right)
  })
  let classes = Array::makei(outlines.length(), _ => [])
  for i, fragment in fragments {
    guard fragment is Text(x, y, label, preserve=false) &&
      tag_classes(label) is Some(tags) else {
      continue
    }
    let mut owner = None
    for j, shape in outlines {
      if shape.left <= x &&
        x - 2 + label.length() * CellWidth <= shape.right &&
        shape.top <= y &&
        y <= shape.bottom {
        if owner is Some(parent) {
          let outer = outlines[parent]
          if shape.left < outer.left ||
            shape.right > outer.right ||
            shape.top < outer.top ||
            shape.bottom > outer.bottom {
            continue
          }
        }
        owner = Some(j)
      }
    }
    if owner is Some(j) {
      classes[j].append(tags)
      consumed[i] = true
    }
  }
  for j, shape in outlines {
    match shape.kind {
      Rectangle(radius, dashed~) => {
        let line = if dashed { "broken" } else { "solid" }
        let class_attr = ([line, "nofill"] + classes[j]).join(" ")
        out.write_string(
          "<rect x=\"\{settings.px(shape.left)}\" y=\"\{settings.px(shape.top)}\" width=\"\{settings.px(shape.right-shape.left)}\" height=\"\{settings.px(shape.bottom-shape.top)}\" rx=\"\{settings.px(radius)}\" class=\"\{class_attr}\"/>\n",
        )
      }
      Circle => {
        let class_attr = (["nofill"] + classes[j]).join(" ")
        let r = (shape.right - shape.left) / 2
        out.write_string(
          "<circle cx=\"\{settings.px(shape.left + r)}\" cy=\"\{settings.px(shape.top + r)}\" r=\"\{settings.px(r)}\" class=\"\{class_attr}\"/>\n",
        )
      }
    }
  }
  for arc in templates {
    arc.write_svg(settings, out)
  }
  if ordered {
    for i, edge in fragments {
      if edge is Block(_, _, _, filled=false) {
        edge.write_svg(settings, out)
        consumed[i] = true
      }
    }
  }
  contacts.paint(fragments, consumed, settings, out)
}
