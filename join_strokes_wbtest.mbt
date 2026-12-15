///|
test "overlapping collinear spans coalesce even when reversed or nested" {
  let merged = join_strokes([
    Segment((10, 20), (4, 8), Solid),
    Segment((8, 16), (0, 0), Dashed),
    Segment((2, 4), (6, 12), Solid),
    Segment((10, 20), (16, 32), Solid),
  ])
  assert_true(merged is [Segment((0, 0), (16, 32), Dashed)])
}

///|
test "markers, gaps and non-collinear arms stop a merge" {
  let merged = join_strokes([
    Segment((0, 4), (4, 4), Solid),
    Segment((4, 4), (8, 4), Marked(Open, dashed=false)),
    Segment((8, 4), (12, 4), Solid),
    Segment((14, 4), (16, 4), Solid),
    Segment((16, 4), (18, 8), Solid),
    Segment((0, 8), (12, 8), Solid),
  ])
  assert_eq(merged.length(), 6)
}
