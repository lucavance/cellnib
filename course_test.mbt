///|
test "course String before the move agrees with the Rust scene" {
  assert_eq(scene(@cellnib.to_svg(move_before)), scene(rust_before))
}

///|
test "course String after the move agrees with the Rust scene" {
  assert_eq(scene(@cellnib.to_svg(move_after)), scene(rust_after))
}

///|
test "a pointer marker requires a shaft and does not consume ordinary letters" {
  check_scene("o---", 40, 32, [OpenMarker(16, 8, 4, 8), Line(16, 8, 32, 8)])
  check_scene("Hello!", 56, 32, [Label(2, 12, "Hello!")])
}

///|
test "colons form dashed strokes only with a vertical neighbour" {
  check_scene(":\n:", 16, 48, [Broken(4, 0, 4, 32)])
  check_scene("A:B", 32, 32, [Label(2, 12, "A:B")])
}

///|
test "quoted labels keep punctuation and spaces at the opening quote" {
  check_scene("\"a  +->\"  X", 96, 32, [
    Label(2, 12, "a  +->"),
    Label(82, 12, "X"),
  ])
  check_scene("a\"b", 32, 32, [Label(2, 12, "a\"b")])
}

///|
test "round and square reference rectangles are distinct" {
  let square = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"64\"><rect x=\"4\" y=\"8\" width=\"32\" height=\"32\" rx=\"0\"/></svg>"
  assert_true(
    scene(square) != scene(square.replace_all(old="rx=\"0\"", new="rx=\"4\"")),
  )
}

///|
test "course FFI diagram agrees with the Rust scene including its dashed arrow" {
  assert_eq(scene(@cellnib.to_svg(ffi_input)), scene(ffi_reference))
}

///|
test "course Box linked list agrees with the complete Svgbob scene" {
  assert_eq(scene(@cellnib.to_svg(box_list_input)), scene(box_list_reference))
}
