// SPDX-License-Identifier: Apache-2.0
// Adapted from crates/svgbob_server/src/main.rs in Svgbob 0.7.6.
// Copyright 2016 Jovansonlee B. Cesar.
// Changes: Luca, 2026. Loopback HTTP rendering with bounded input and per-request settings.

///|
const MaxBody = 131072

///|
fn listen_port(option : String?, env : String?) -> UInt16 raise {
  let raw = option.unwrap_or(env.unwrap_or("3000"))
  if raw =~ re"^[0-9]+$" &&
    (Some(@string.parse_int(raw, radix=10)) catch { _ => None }) is Some(port) &&
    port <= 65535 {
    return port.to_uint16()
  }
  raise Failure("port must be an integer from 0 to 65535")
}

///|
fn Renderer::with_query(self : Renderer, query : StringView) -> Renderer raise {
  if query.is_empty() {
    return self
  }
  let mut scale = None
  let mut compatibility = None
  for pair in query.split("&") {
    guard pair.split_once("=") is Some((name, raw)) else {
      raise Failure("expected name=value")
    }
    let value = @percent.decode(raw)
    match @percent.decode(name) {
      "scale" if scale is None => scale = Some(scale_px(value))
      "svgbob" if compatibility is None =>
        compatibility = Some(@string.parse_bool(value))
      _ => raise Failure("unknown or duplicate option")
    }
  }
  {
    settings: { ..self.settings, scale: scale.unwrap_or(self.settings.scale), },
    svgbob_text: compatibility.unwrap_or(self.svgbob_text),
    strict_elements: self.strict_elements,
  }
}

///|
async fn respond(
  conn : @http.ServerConnection,
  code : Int32,
  reason : String,
  body : String,
  head~ : Bool = false,
  svg~ : Bool = false,
) -> Unit {
  let bytes = @utf8.encode(body)
  let headers : @http.Headers = {
    "Content-Type": if svg {
      "image/svg+xml; charset=utf-8"
    } else {
      "text/plain; charset=utf-8"
    },
    "Content-Length": bytes.length().to_string(),
    "Connection": "close",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'",
  }
  if code == 405 {
    headers["Allow"] = "GET, HEAD, POST"
  }
  conn.send_response(code, reason, extra_headers=headers)
  if !head {
    conn.write(bytes)
  }
  conn.end_response()
}

///|
/// Check the running size even when the client uses chunked transfer encoding.
async fn read_body(conn : @http.ServerConnection) -> Bytes? {
  let buf = @buffer.Buffer()
  while conn.read() is Some(chunk) {
    if chunk.length() > MaxBody - buf.length() {
      return None
    }
    buf.write_bytesview(chunk)
  }
  Some(buf.to_bytes())
}

///|
async fn too_large(conn : @http.ServerConnection) -> Unit {
  respond(
    conn,
    413,
    "Content Too Large",
    "Maximum body size is \{MaxBody} bytes\n",
  )
}

///|
async fn Renderer::handle(
  self : Renderer,
  conn : @http.ServerConnection,
) -> Unit {
  let request = conn.read_request() catch {
    _ => return respond(conn, 400, "Bad Request", "Invalid request\n")
  }
  let head = request.meth == Head
  let (path, query) = request.path
    .split_once("?")
    .unwrap_or((request.path[:], ""))
  guard path == "/" else {
    return respond(conn, 404, "Not Found", "Not found\n", head~)
  }
  match request.meth {
    Get | Head => return respond(conn, 200, "OK", "cellnib \{Version}\n", head~)
    Post => ()
    _ =>
      return respond(conn, 405, "Method Not Allowed", "Use GET, HEAD or POST\n")
  }
  let renderer = self.with_query(query) catch {
    _ =>
      return respond(
        conn, 400, "Bad Request", "Expected scale=<positive number> and svgbob=true or false\n",
      )
  }
  if request.headers.get("Content-Length") is Some(size) {
    if request.headers.contains("Transfer-Encoding") {
      return respond(conn, 400, "Bad Request", "Ambiguous body length\n")
    }
    if @string.parse_uint64(size, radix=10) > MaxBody.to_uint64() {
      return too_large(conn)
    }
  }
  if request.headers.get("Content-Encoding") is Some(encoding) &&
    @http.CaseInsensitiveString(encoding) != "identity" {
    return respond(
      conn, 415, "Unsupported Media Type", "Send uncompressed UTF-8 text\n",
    )
  }
  if request.headers.get("Expect") is Some(expect) {
    guard @http.CaseInsensitiveString(expect) == "100-continue" else {
      return respond(
        conn, 417, "Expectation Failed", "Unsupported expectation\n",
      )
    }
    conn.send_response(100, "Continue")
    conn.end_response()
  }
  let bytes = read_body(conn) catch {
    _ => return respond(conn, 400, "Bad Request", "Invalid request body\n")
  }
  guard bytes is Some(bytes) else { return too_large(conn) }
  let input = @utf8.decode(bytes) catch {
    _ => return respond(conn, 400, "Bad Request", "Expected UTF-8 text\n")
  }
  respond(conn, 200, "OK", renderer.svg(input), svg=true)
}

///|
async fn Renderer::serve(self : Renderer, port : UInt16) -> Unit {
  let server = @socket.TcpServer(
    @socket.Addr(@socket.IpAddr("127.0.0.1"), port),
  )
  defer server.close()
  @stdio.stdout.write(@utf8.encode("http://\{server.local_addr()}/\n"))
  // One request per connection bounds the time spent waiting for headers as well as the body.
  server.run_forever(max_connections=16) <| socket => {
    @async.with_timeout(15000, () => self.handle(@http.ServerConnection(socket)))
  }
}
