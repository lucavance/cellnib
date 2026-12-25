// SPDX-License-Identifier: Apache-2.0
// Dependency-light JSON helpers used by the root compatibility API.

///|
pub fn quote(value : String) -> String {
  @json_core.Json::string(value).stringify()
}

///|
pub fn schema_name(value : String) -> String? {
  guard value.strip_prefix("{\"schema\":\"") is Some(rest) else { return None }
  let pieces = rest.split("\"").collect()
  if pieces.length() > 0 {
    Some(pieces[0].to_owned())
  } else {
    None
  }
}
