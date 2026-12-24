# 在本机通过 HTTP 生成 SVG

如果文档构建器或编辑器需要多次渲染，可以启动一个常驻的 CellNib 进程。客户端将字符图原文发到根路径，直接使用返回的 SVG。服务使用 MoonBit 标准库，和命令行工具一起编译。

## 启动和调用

在源码仓库根目录打开一个终端，执行以下命令。启动后终端会显示服务地址。按 Ctrl+C 停止。

```sh
moon install ./cmd/cellnib --bin _build/bin
_build/bin/cellnib serve --port 3000
```

在同一目录打开第二个终端。第一条请求返回 `cellnib 0.14.0`。第二条把中文流程图渲染为 416 × 128 像素的 SVG。第三条用兼容模式渲染旧图。

```sh
curl -fsS http://127.0.0.1:3000/
curl -fsS -H 'Content-Type: text/plain' --data-binary @verification/fixtures/chinese-flow.bob 'http://127.0.0.1:3000/?scale=2' -o _build/flow.svg
curl -fsS --data-binary 'a_b --> c' 'http://127.0.0.1:3000/?svgbob=true' -o _build/legacy.svg
```

用 `--data-binary` 保留换行和缩进。请求体直接放 UTF-8 原文，无需 JSON 封装。空请求体会生成与库函数相同的空图。

## 接口

| 请求 | 成功结果 |
| --- | --- |
| `GET /` | 200，纯文本程序名和版本 |
| `HEAD /` | 200，版本信息的响应头，无正文 |
| `POST /` | 200，`image/svg+xml; charset=utf-8`，正文与本机 CLI 输出逐字节一致 |

用 `--svgbob-strict-elements` 启动服务时会开启严格兼容模式。单次请求使用 `?svgbob=false` 可切换到默认排版，后续请求仍按启动设置渲染。

启动时可以使用 [CLI 的渲染选项](cli.md#共用渲染选项)，例如 `cellnib serve --scale 2 --font-size 18 --svgbob`。每个 POST 请求可以单独覆盖以下两项，其他请求仍使用启动时的设置。

- `scale` 是相对库默认列宽 8 像素的正数倍数。传入 `scale=0.5` 得到 4 像素列宽，字号和线宽保持不变。
- `svgbob=true` 沿用旧图排版，`svgbob=false` 按显示列处理中文和代码标识符。两个选项可以组合，如 `/?svgbob=true&scale=1.25`。

## 运行范围与错误

服务只监听 IPv4 回环地址 `127.0.0.1`，供本机工具使用。端口按 `--port`（或 `-p`）、环境变量 `PORT`、默认值 3000 的顺序选择。传入 0 会由系统分配空闲端口。非法端口退出码为 2，监听失败为 1。

每个连接处理一次请求，最多同时处理 16 个连接。网络读写采用 15 秒超时，超时会断开连接。渲染在本机进程内同步完成。服务没有内置身份验证或 TLS。

| 状态码 | 处理方式 |
| --- | --- |
| 400 | 检查 UTF-8 编码、请求格式和查询参数。未知参数、重复参数和无效数值均会被拒绝。 |
| 404 | 使用根路径 `/`。 |
| 405 | 使用 GET、HEAD 或 POST。 |
| 413 | 将正文控制在 128 KiB（131,072 字节）以内。分块上传按累计字节数检查。 |
| 415 | 发送未压缩的原文。 |
| 417 | 省略 `Expect` 请求头或使用 `100-continue`。 |

[服务源码](../cmd/cellnib/serve.mbt) · [自动验收](../verification/README.md#本地-http-服务) · [上游来源](upstream.md)
