// SPDX-License-Identifier: Apache-2.0
// Small geometry primitives shared by the public semantic view adapters.

///|
pub fn point_bounds(
  ax : Double,
  ay : Double,
  bx : Double,
  by : Double,
) -> (Double, Double, Double, Double) {
  (ax.min(bx), ay.min(by), ax.max(bx), ay.max(by))
}

///|
pub fn expanded_bounds(
  ax : Double,
  ay : Double,
  bx : Double,
  by : Double,
  radius : Double,
) -> (Double, Double, Double, Double) {
  (
    ax.min(bx) - radius,
    ay.min(by) - radius,
    ax.max(bx) + radius,
    ay.max(by) + radius,
  )
}

///|
pub fn text_bounds(
  x : Double,
  y : Double,
  columns : Int32,
) -> (Double, Double, Double, Double) {
  (x, y - 12.0, x + columns.to_double() * 8.0, y + 4.0)
}
