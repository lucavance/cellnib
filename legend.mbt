// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob/src/util.rs and buffer/fragment_buffer/fragment_tree.rs
// in Svgbob 0.7.6. Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Read named CSS rules and tags on the MoonBit display grid.

///|
fn class_name(name : StringView) -> Bool {
  let chars = name.iter()
  guard chars.next() is Some(first) &&
    (first == '_' || first.is_ascii_alphabetic()) else {
    return false
  }
  chars.all(ch => ch == '_' || ch.is_ascii_alphabetic() || ch.is_ascii_digit())
}

///|
fn tag_classes(label : String) -> Array[String]? {
  guard label.strip_prefix("{") is Some(after) &&
    after.strip_suffix("}") is Some(names) else {
    return None
  }
  let classes = []
  for name in names.split(",") {
    guard class_name(name) else { return None }
    classes.push(name.to_owned())
  }
  Some(classes)
}

///|
/// The drawing ends at the Legend heading. Preserve rule order for the CSS
/// cascade and stop at the first incomplete declaration, as in the upstream parser.
fn split_legend(input : String) -> (String, Array[(String, String)]) {
  let rules = []
  guard input.contains("# Legend:") else { return (input, rules) }
  let mut start = 0
  for line in input.split("\n") {
    let next = start + line.length() + 1
    if line.trim() == "# Legend:" && next <= input.length() {
      let mut tail = input[next:].trim_start()
      while tail.find("=") is Some(equal) {
        let name = tail[:equal].trim()
        guard class_name(name) &&
          tail[equal + 1:].trim_start().strip_prefix("{") is Some(body) &&
          body.find("}") is Some(close) &&
          !body[:close].contains("{") else {
          break
        }
        rules.push((name.to_owned(), body[:close].trim().to_owned()))
        tail = body[close + 1:].trim_start()
      }
      return (input[:start].to_owned(), rules)
    }
    start = next
  }
  (input, rules)
}
