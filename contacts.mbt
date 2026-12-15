// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer/contacts.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Index touching fragments by their endpoints.

///|
priv struct Contacts {
  roots : Array[Int32]
  links : Array[(Int32, Int32)]?
}

///|
fn Contacts::root(self : Contacts, index : Int32) -> Int32 {
  let mut i = index
  while self.roots[i] != i {
    self.roots[i] = self.roots[self.roots[i]]
    i = self.roots[i]
  }
  i
}

///|
fn Contacts::join(self : Contacts, a : Int32, b : Int32) -> Unit {
  if self.links is Some(links) {
    links.push((a, b))
  }
  let first = self.root(a)
  let second = self.root(b)
  self.roots[first.max(second)] = first.min(second)
}

///|
/// Marked lines and text are standalone objects. Joined components are
/// painted after them, in order of the first fragment in each component.
fn Contacts::paint(
  self : Contacts,
  fragments : Array[Fragment],
  consumed : Array[Bool],
  settings : Settings,
  out : StringBuilder,
) -> Unit {
  let groups : Map[Int32, Array[Int32]] = Map([])
  let order = if self.links is Some(links) {
    contact_order(links, fragments.length())
  } else {
    Array::makei(fragments.length(), i => i)
  }
  for i in order {
    if !consumed[i] {
      groups.get_or_init(self.root(i), fn() { [] }).push(i)
    }
  }
  for _, indices in groups {
    if indices.length() == 1 {
      fragments[indices[0]].write_svg(settings, out)
    }
  }
  for _, indices in groups {
    if indices.length() > 1 {
      if self.links is None {
        indices.sort_by_key(i => paint_key(fragments[i]))
      }
      for i in indices {
        fragments[i].write_svg(settings, out)
      }
    }
  }
}

///|
/// Match Svgbob's repeated contact merges. Attach each group to the last
/// earlier group it touches. Remaining contacts join on the next pass.
fn contact_order(links : Array[(Int32, Int32)], size : Int32) -> Array[Int32] {
  let mut groups = Array::makei(size, i => [i])
  let owner = Array::makei(size, i => i)
  while true {
    let before = Array::makei(groups.length(), _ => [])
    let mut done = true
    for pair in links {
      let a = owner[pair.0]
      let b = owner[pair.1]
      if a != b {
        before[a.max(b)].push(a.min(b))
        done = false
      }
    }
    if done {
      break
    }
    let next = []
    let index = []
    for i, members in groups {
      let mut into = -1
      for j in before[i] {
        into = into.max(index[j])
      }
      if into < 0 {
        into = next.length()
        next.push(members)
      } else {
        next[into].append(members)
      }
      index.push(into)
      for j in members {
        owner[j] = into
      }
    }
    groups = next
  }
  groups.flatten()
}

///|
/// CellText uses byte intervals on a row, restricted to the original span.
fn Contacts::join_words(
  self : Contacts,
  fragments : Array[Fragment],
  groups : Array[Array[Int32]],
) -> Unit {
  let latest : Map[(Int32, Int32), (Int32, Int32)] = Map([])
  for i, fragment in fragments {
    guard fragment is Text(x, y, label, preserve=false) else { continue }
    let col = x / CellWidth
    let row = y / CellHeight
    let key = (row, groups[row][col])
    let mut limit = col
    for ch in label {
      limit += svgbob_width(ch)
    }
    if latest.get(key) is Some((end, j)) && end >= col {
      self.join(j, i)
      limit = end.max(limit)
    }
    latest[key] = (limit, i)
  }
}
