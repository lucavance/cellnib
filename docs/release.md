# CellNib 本地发布检查

CellNib 当前没有公开 Git 仓库或远端发布目标。发布检查只生成本地候选包和本地 Git 标签，不推送代码，也不执行正式发布。

当前候选版本为 `0.11.1`。`0.4.0` 记录 Markdown 图块接入，`0.5.0` 记录图元源区间映射，`0.5.1` 修复发布依赖和版本一致性，`0.5.2` 改进精确来源归属，`0.5.3` 优化源映射路径，`0.6.0` 完善 Markdown 解析与批量导出，`0.7.0` 增加版本化 JSON APIs，`0.8.0` 增加 JavaScript JSON SDK，`0.9.0` 增加只读 Playground 工作台，`0.9.1` 增加双轨上游验证、压缩 SVG、调试设置和核心性能基线，`0.9.2` 稳定化报告路径并补充公开兼容辅助 API，`0.10.0` 增加 Scene 语义化 getter 和 master SHA 检查，`0.11.0` 增加 JavaScript JSON 类型与 helper，`0.11.1` 增加 Chromium E2E、本地版本检查和性能警告。

## 发布前检查

在源码根目录运行以下命令。`moon check` 会确认开发构建规则生成的测试 fixture 已存在于工作树中。

```sh
moon check --no-mbti
moon test --target all --deny-warn
moon test scene.mbt.md --target all --deny-warn
moon run tools/check-cli.mbtx
moon run tools/check-http.mbtx
moon run tools/check-course.mbtx
moon run tools/check-upstream.mbtx
moon run tools/check-upstream.mbtx -- --svgbob-text
moon run tools/check-upstream.mbtx -- --circles
moon run tools/check-upstream.mbtx -- --strokes
moon run tools/check-upstream.mbtx -- --master
moon run tools/check-upstream.mbtx -- --check-latest
(cd playground && moon check --target js --no-mbti --deny-warn app)
moon run tools/build-demo.mbtx
test -s demo/playground.js
test -s demo/playground.css
moon build --target js --release browser
moonx tools/benchmark.mbtx
node tools/check-sdk.mjs
node tools/check-performance.mjs
node tools/check-browser.mjs
node --input-type=module - <<'NODE'
import {
  toSvg,
  parseJson,
  parseJsonWithSvgbobText,
  parseMarkdownJson,
} from "./_build/js/release/build/browser/browser.js";

if (!toSvg("-->").includes("<svg")) throw new Error("toSvg smoke failed");
for (const value of [
  parseJson("+--+"),
  parseJsonWithSvgbobText("+--+"),
  parseMarkdownJson("```bob\\n+--+\\n```"),
]) JSON.parse(value);
NODE
moon publish --dry-run
moon run tools/check-release.mbtx
```

`0.7.6` 是固定兼容门禁。`--master` 使用固定的 Svgbob master 提交并写入独立报告，不能覆盖固定基线报告。

`moon publish --dry-run` 允许在没有 `repository` 字段时显示 warning。它必须完成发布包解压后的检查，不能出现 fixture 未绑定错误。

## 本地标签

所有门禁通过后创建本地版本标签，例如 `git tag -a v0.11.1 -m 'CellNib 0.11.1'`。没有远端时不要执行 `git push` 或正式 `moon publish`。
