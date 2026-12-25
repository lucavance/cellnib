// SPDX-License-Identifier: Apache-2.0
// Markdown fence information parsing kept out of the public parser package.

///|
/// Return the supported language, attributes and normalized info string.
pub fn fence_info(text : String) -> (String, String, String)? {
  let chars = text.trim().iter().collect()
  guard chars.length() > 0 else { return None }
  let mut end = 0
  while end < chars.length() && chars[end] != ' ' && chars[end] != '\t' {
    end += 1
  }
  let language = String::from_array(chars[:end].to_owned())
  guard language is ("bob" | "svgbob") else { return None }
  let mut attr = end
  while attr < chars.length() && (chars[attr] == ' ' || chars[attr] == '\t') {
    attr += 1
  }
  let attributes = String::from_array(chars[attr:].to_owned())
    .trim_end()
    .to_owned()
  Some((language, attributes, text.trim().to_owned()))
}
