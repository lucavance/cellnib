// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/unicode_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar. Changes: Luca, 2026. Connect fixed box-drawing edges.

///|
const LeftEdge = 1

///|
const RightEdge = 2

///|
const TopEdge = 4

///|
const BottomEdge = 8

///|
fn box_edges(ch : Char) -> Int32 {
  match ch {
    '┌' => RightEdge | BottomEdge
    '┐' => LeftEdge | BottomEdge
    '└' => RightEdge | TopEdge
    '┘' => LeftEdge | TopEdge
    '├' => TopEdge | BottomEdge | RightEdge
    '┤' => TopEdge | BottomEdge | LeftEdge
    '┬' => LeftEdge | RightEdge | BottomEdge
    '┴' => LeftEdge | RightEdge | TopEdge
    '┼' => LeftEdge | RightEdge | TopEdge | BottomEdge
    _ => 0
  }
}

///|
fn supports_horizontal(ch : Char, edge : Int32) -> Bool {
  horizontal_stroke(ch) || (box_edges(ch) & edge) != 0
}

///|
fn connects(ch : Char, edge : Int32) -> Bool {
  if ch == '+' {
    return true
  }
  if edge == TopEdge || edge == BottomEdge {
    ch is ('|' | '│' | '╎' | '┊' | '┆') || (box_edges(ch) & edge) != 0
  } else {
    supports_horizontal(ch, edge)
  }
}

///|
/// The two halves run from the center to the indicated cell boundaries.
fn axis_span(
  origin : Int32,
  length : Int32,
  before : Bool,
  after : Bool,
) -> (Int32, Int32)? {
  if !before && !after {
    return None
  }
  let center = origin + length / 2
  Some(
    (
      if before {
        origin
      } else {
        center
      },
      if after {
        origin + length
      } else {
        center
      },
    ),
  )
}
