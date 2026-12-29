# 用 CellNib 构建文档插图

在源码仓库根目录运行。需要 MoonBit 工具链和本机 C 编译器。[工具链版本](../toolchain.json)与 CI 一致。首次构建请联网运行 `moon update`。CLI 使用 MoonBit 标准库和项目中的渲染库，生成的程序可独立运行。

## 转换一张图

```sh
moon install ./cmd/cellnib --bin _build/bin
_build/bin/cellnib verification/fixtures/chinese-flow.bob -o _build/flow.svg
_build/bin/cellnib --scale 2 --background '#fff7ed' -s 'A --> B' -o _build/large.svg
printf '%s\n' 'a_b --> c' | _build/bin/cellnib --svgbob > _build/legacy.svg
```

第一张图默认是 208 × 64 像素。试用单张图时也可以执行 `moon run --target native cmd/cellnib -- verification/fixtures/chinese-flow.bob -o _build/flow.svg`。

输入是 UTF-8 字符图，单文件可以使用任意扩展名。省略文件名或传入 `-` 时从标准输入读取到文件末尾。文件名以短横线开头时，使用 `cellnib -- -draft.bob`。传入 `-s` 或 `--inline` 后接一段文本，命令会把其中的字面量 `\n` 展开成换行。文件和管道输入保留原文。

省略 `-o`、`--output` 或指定 `-o -` 时，标准输出只含 SVG，末尾不追加换行。写入指定文件时，父目录须已存在。程序先在同目录写入临时文件，再替换目标文件。它会拒绝写回原稿路径或替换符号链接。请用 `-o` 指定目标，Shell 的 `>` 重定向会在程序启动前清空已有文件。

## 成批转换目录

```sh
_build/bin/cellnib build -i verification/course -o _build/course
_build/bin/cellnib build --svgbob --input 'verification/fixtures/*.bob' --outdir _build/fixtures
```

`build` 在指定目录的第一层读取以小写 `.bob` 结尾的普通文件，跳过符号链接。可传目录或加引号的 `目录/*.bob`，省略 `-i` 时读取当前目录。每个 `name.bob` 生成一个 `name.svg`。省略 `-o` 时写到原稿旁，指定输出目录时会自动创建目录。遇错停止，已经写好的 SVG 会保留。单图的 `-o` 指文件，批处理的 `-o` 指目录，放在 `build` 之后。

从 Markdown 生成插图可使用 [`cellnib markdown`](markdown.md)。应用需要反复渲染时，可用 `cellnib serve` 在本机启动[HTTP 服务](http.md)。它也支持下列渲染选项。

## 共用渲染选项

| 选项 | 行为 |
| --- | --- |
| `--svgbob` | 复用上游旧图的文字排版和绘制顺序。新图默认按显示列排版，适合中文和代码标识符。[排版与兼容模式](../README.md#选择文字排版方式) |
| `--svgbob-strict-elements` | 同时开启 `--svgbob`。当一个框线字符同时参与矩形和独立连线时，按 Svgbob 的规则保留重复笔画。适用于单图、批量、Markdown 和服务的默认设置。 |
| `--scale` | 正数倍数，默认 1。传 2 时每列宽 16 像素、每行高 32 像素。库中对应的 `Settings.scale` 是每列像素宽度。 |
| `--font-size`、`--font-family` | 默认 14 像素和 `Iosevka Fixed, monospace`。字号取正整数。 |
| `--stroke-width` | 线宽取正数，默认 2 像素。字号、线宽独立于缩放倍数。 |
| `--stroke-color`、`--fill-color`、`--background` | 分别设置线条与文字、实心图形、背景的 CSS 颜色，默认为黑、黑、白。 |

`-h` 或 `--help` 查看帮助，`-V` 或 `--version` 查看版本。成功退出码为 0。文件读写失败、输入编码错误或批量目录没有匹配原稿时返回 1。参数错误返回 2。错误信息写入标准错误。

[命令行验收](../verification/README.md#原生命令行工具) · [命令行源码](../cmd/cellnib/main.mbt) · [渲染参数](../settings.mbt)
