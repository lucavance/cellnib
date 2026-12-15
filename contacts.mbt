// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/buffer/cell_buffer/contacts.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Index touching fragments by their endpoints.

///|
priv struct Contacts {
  roots : Array[Int32]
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
  for i, _ in fragments {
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
      for i in indices {
        fragments[i].write_svg(settings, out)
      }
    }
  }
}
