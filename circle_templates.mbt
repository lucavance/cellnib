// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/map/circle_map.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Store the localized outlines in descending diameter
// order. Centers and radii use the same 8 x 16 display grid as the renderer.

///|
priv struct CircleTemplate {
  cx : Int32
  cy : Int32
  radius : Int32
  cells : Array[(Int32, Int32, Char)]
}

///|
fn CircleTemplate::new(
  cx : Int32,
  cy : Int32,
  radius : Int32,
  art : String,
) -> CircleTemplate {
  let cells = []
  for y, line in art.split("\n").collect() {
    for x, ch in line.iter().collect() {
      if ch != ' ' {
        cells.push((x, y, ch))
      }
    }
  }
  { cx, cy, radius, cells, }
}

///|
let circle_templates : Array[CircleTemplate] = [
  CircleTemplate::new(
    92,
    88,
    88,
    (
      #|    _.-'''''''''-._
      #|  ,'               `.
      #| /                   \
      #|.                     .
      #||                     |
      #||                     |
      #||                     |
      #||                     |
      #| \                   /
      #|  `._             _.'
      #|     '-.........-'
    ),
  ),
  CircleTemplate::new(
    88,
    88,
    84,
    (
      #|    _.-''''''''-._
      #|  ,'              `.
      #| /                  \
      #|.                    .
      #||                    |
      #||                    |
      #||                    |
      #||                    |
      #| \                  /
      #|  `._            _.'
      #|     '-........-'
    ),
  ),
  CircleTemplate::new(
    84,
    88,
    80,
    (
      #|    _.-'''''''-._
      #|  ,'             `.
      #| /                 \
      #|.                   .
      #||                   |
      #||                   |
      #||                   |
      #| \                 /
      #|  `._           _.'
      #|     '-.......-'
    ),
  ),
  CircleTemplate::new(
    80,
    88,
    76,
    (
      #|    _.-''''''-._
      #|  ,'            `.
      #| /                \
      #|.                  .
      #||                  |
      #||                  |
      #||                  |
      #| \                /
      #|  `._          _.'
      #|     '-......-'
    ),
  ),
  CircleTemplate::new(
    76,
    88,
    72,
    (
      #|    _.-'''''-._
      #|  ,'           `.
      #| /               \
      #|.                 .
      #||                 |
      #||                 |
      #||                 |
      #| \               /
      #|  `._         _.'
      #|     '-.....-'
    ),
  ),
  CircleTemplate::new(
    72,
    72,
    68,
    (
      #|    .--------.
      #|  ,'          `.
      #| /              \
      #||                |
      #||                |
      #||                |
      #| \              /
      #|  `.          .'
      #|    `--------'
    ),
  ),
  CircleTemplate::new(
    68,
    72,
    64,
    (
      #|    __-----__
      #|  ,'         `.
      #| /             \
      #||               |
      #||               |
      #||               |
      #| \             /
      #|  `.         .'
      #|    `-------'
    ),
  ),
  CircleTemplate::new(
    64,
    72,
    60,
    (
      #|    ________
      #|  ,'        `.
      #| /            \
      #||              |
      #||              |
      #||              |
      #| \            /
      #|  `.________.'
    ),
  ),
  CircleTemplate::new(
    60,
    64,
    56,
    (
      #|    _______
      #|  ,'       `.
      #| /           \
      #||             |
      #||             |
      #| \           /
      #|  `._______.'
    ),
  ),
  CircleTemplate::new(
    56,
    64,
    52,
    (
      #|    ______
      #|  ,'      `.
      #| /          \
      #||            |
      #||            |
      #| \          /
      #|  `.______.'
    ),
  ),
  CircleTemplate::new(
    52,
    56,
    48,
    (
      #|    _____
      #|  ,'     `.
      #| /         \
      #|(           )
      #| \         /
      #|  `._____.'
    ),
  ),
  CircleTemplate::new(
    48,
    56,
    44,
    (
      #|    ____
      #|  .'    `.
      #| /        \
      #|(          )
      #| \        /
      #|  `.____.'
    ),
  ),
  CircleTemplate::new(
    40,
    48,
    40,
    (
      #|   ____
      #| ,'    `.
      #|/        \
      #|\        /
      #| `.____.'
    ),
  ),
  CircleTemplate::new(
    36,
    48,
    36,
    (
      #|   ___
      #| ,'   `.
      #|/       \
      #|\       /
      #| `.___.'
    ),
  ),
  CircleTemplate::new(
    36,
    40,
    32,
    (
      #|   ___
      #| ,'   '.
      #|(       )
      #| `.   .'
      #|   `-'
    ),
  ),
  CircleTemplate::new(
    32,
    40,
    28,
    (
      #|   __
      #| ,'  '.
      #|(      )
      #| `.__.'
    ),
  ),
  CircleTemplate::new(
    28,
    40,
    24,
    (
      #|   _
      #| .' '.
      #|(     )
      #| `._.'
    ),
  ),
  CircleTemplate::new(
    24,
    24,
    20,
    (
      #| .--.
      #|(    )
      #| `--'
    ),
  ),
  CircleTemplate::new(
    20,
    24,
    16,
    (
      #| ,-.
      #|(   )
      #| `-'
    ),
  ),
  CircleTemplate::new(
    16,
    24,
    12,
    (
      #| __
      #|(__)
    ),
  ),
  CircleTemplate::new(
    12,
    8,
    8,
    (
      #|(_)
    ),
  ),
  CircleTemplate::new(
    8,
    8,
    4,
    (
      #|()
    ),
  ),
]
