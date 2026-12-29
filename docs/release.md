# CellNib 本地发布检查

CellNib 的公开源码仓库为 [github.com/lucavance/cellnib](https://github.com/lucavance/cellnib)。发布检查生成候选包和本地 Git 标签，推送与注册表发布均由维护者显式执行。

当前发布版本为 `0.15.0`。当前候选版本为 `0.15.0`。版本历史见[开发路线](development.md#已完成里程碑)。

## 发布前检查

在源码根目录执行。首次构建需要准备 MoonBit、Cargo、CairoSVG 和 PyPNG 的依赖。已有固定版本缓存时可设置 `UV_OFFLINE=1`。浏览器验收需要支持内置 WebSocket 的 Node.js 和系统 Chrome 或 Chromium。

工具链版本集中记录在 [`toolchain.json`](../toolchain.json)。CI 和本地发布检查都要求 `moon`、`moonc`、`moonrun` 与该文件一致。registry 依赖保持 `moon.mod` 中的精确版本，依赖审计只报告可用更新，遇到撤回或弃用的包会阻断。

```sh
moon run tools/check-toolchain.mbtx
MOON_REGISTRY_API=1 moon run tools/check-dependencies.mbtx
moon fmt --check
moon check --target all --deny-warn
moon test --target all --deny-warn
moon test scene.mbt.md --target all --deny-warn
moon run tools/check-cli.mbtx
moon run tools/check-http.mbtx
moon run tools/check-course.mbtx
moon run tools/check-upstream.mbtx
moon run tools/check-upstream.mbtx -- --default-geometry
moon run tools/check-upstream.mbtx -- --svgbob-text
moon run tools/check-upstream.mbtx -- --svgbob-text --strict-elements
moon run tools/check-upstream.mbtx -- --internal-tests
moon run tools/check-provenance.mbtx -- --upstream
moon run tools/check-upstream.mbtx -- --circles
moon run tools/check-upstream.mbtx -- --strokes
moon run tools/check-upstream.mbtx -- --master
moon run tools/check-upstream.mbtx -- --master --default-geometry
moon run tools/check-upstream.mbtx -- --master --svgbob-text
moon run tools/check-upstream.mbtx -- --master --svgbob-text --strict-elements
moon run tools/check-upstream.mbtx -- --master --internal-tests
moon run tools/check-upstream.mbtx -- --master --circles
moon run tools/check-upstream.mbtx -- --master --strokes
moon run tools/check-upstream.mbtx -- --refresh-report
moon run tools/build-demo.mbtx
moon -C playground check --target js --no-mbti --deny-warn app
moon -C playground test --target js --deny-warn app
test -s demo/playground.js
test -s demo/playground.css
moon build --target js --release browser
node tools/check-sdk.mjs
node tools/check-performance.mjs
node tools/check-browser.mjs --required
moon run tools/check-release.mbtx -- --pre-tag
```

公开仓库的 `CI` workflow 在 `main` 和 pull request 上运行快速门禁。`Svgbob compatibility` workflow 每周运行一次，也可以手动触发固定版本和 master 兼容性对照。两个 workflow 都只报告结果，不执行 push 或注册表发布。

`0.7.6` 与固定 master 各保留三份报告。[上游核对流程](upstream.md#核对与更新)中的 `moon run tools/check-upstream.mbtx -- --check-latest` 需要访问指定 Git 来源。查询失败时记录原因，并将结果限定在固定提交范围内。

日常可运行 `node tools/check-browser.mjs`。没有浏览器时该命令会明确跳过，保留构建与 SDK 检查。`--required` 用于确认已执行[真实下载](../verification/README.md#浏览器实际下载)。

## 本地候选包

`--pre-tag` 校验版本、两条兼容轨的报告、来源覆盖及 Git 远端设置，拒绝已有的同名标签。脚本通过 `moon package --frozen` 生成 ZIP，使用 `unzip` 解压到临时目录，复用已安装的依赖，重新执行四后端检查、接口比对与 Native 测试，随后清理临时目录。当前工具链的 `moon publish --dry-run` 会访问注册表，已从本地检查中移除。

发布检查会再次运行工具链校验和 registry 依赖审计。依赖有新版本时保留当前精确声明并在 `_build/dependency-audit.json` 中记录，撤回或弃用状态会使发布检查失败。Playground 的 Rabbita 继续使用 `0.17.2`，等待 MoonStyle 发布兼容版本后单独升级。

## 本地标签

先检查并提交候选改动，再创建本地附注标签，例如 `git tag -a v0.15.0 -m 'CellNib 0.15.0'`。随后运行 `moon run tools/check-release.mbtx`。此时还要求工作树干净、标签指向当前 HEAD，并重新验证候选包。

确认远程分支和标签后运行 `moon publish` 发布模块。该命令会重新校验源码和解包后的候选包，再上传到 MoonBit 注册表。发布成功后不要复用同一版本号重复发布。

首次公开推送使用以下命令。标签已经在本地验证，不使用 force push。

```sh
git push -u origin main
git push origin v0.15.0
```
