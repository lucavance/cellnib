///|
test "multi-way contacts append the newest touching component before regrouping" {
  assert_eq(contact_order([(0, 2), (1, 3), (2, 3), (2, 4), (3, 4)], 6), [
    0, 2, 1, 3, 4, 5,
  ])
  assert_eq(contact_order([], 0), [])
}
