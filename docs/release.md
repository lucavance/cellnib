# CellNib 本地发布检查

CellNib 的公开源码仓库为 [github.com/lucavance/cellnib](https://github.com/lucavance/cellnib)。发布检查生成候选包和本地 Git 标签，推送与注册表发布均由维护者显式执行。

当前比赛锁定版本为 `0.17.0`，锁定提交为 `de4e621`、标签为 `v0.17.0`，Mooncakes 已完成发布。本地后续开发线使用 `0.18.0`，尚未创建发布标签。[项目结构](development.md) · [验证步骤](../verification/README.md)

模块版本为 `0.18.0`，对应标签 `v0.18.0`。该版本目前只在本地开发分支验证。

比赛锁定后，后续兼容修复和 Playground 交互工作应使用新的本地分支和版本号。不要在 `v0.17.0` 标签上追加提交，也不要复用已发布版本号。

## 发布前检查

在源码根目录执行。首次构建需要准备 MoonBit、Cargo、CairoSVG 和 PyPNG 的依赖。已有固定版本缓存时可设置 `UV_OFFLINE=1`。浏览器验收需要支持内置 WebSocket 的 Node.js 和系统 Chrome 或 Chromium。

工具链版本集中记录在 [`toolchain.json`](../toolchain.json)。CI 和本地发布检查都要求 `moon`、`moonc`、`moonrun` 与该文件一致。registry 依赖保持 `moon.mod` 中的精确版本，依赖审计只报告可用更新，遇到撤回或弃用的包会阻断。

```sh
moon update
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
node tools/check-property.mjs
node tools/check-performance.mjs
node tools/check-browser.mjs --required
```

公开仓库的 `CI` workflow 在 `main` 和 pull request 上运行快速门禁。`Svgbob compatibility` workflow 每周运行一次，也可以手动触发固定版本和 master 兼容性对照。两个 workflow 都只报告结果，不执行 push 或注册表发布。

`0.7.6` 与固定 master 各保留默认、兼容、严格、非文字几何、圆弧和字符连线报告。[上游核对流程](upstream.md#核对与更新)中的 `moon run tools/check-upstream.mbtx -- --check-latest` 需要访问指定 Git 来源。查询失败时记录原因，并将结果限定在固定提交范围内。

日常可运行 `node tools/check-browser.mjs`。没有浏览器时该命令会明确跳过，保留构建与 SDK 检查。`--required` 用于确认已执行[真实下载](../verification/README.md#浏览器实际下载)。

## 本地候选包

更新版本后、创建标签前运行 `moon run tools/check-release.mbtx -- --pre-tag`。命令校验版本、两条兼容轨的报告、来源覆盖及 Git 远端设置，拒绝已有的同名标签。脚本通过 `moon package --frozen` 生成 ZIP，使用 `unzip` 解压到临时目录，复用已安装的依赖，重新执行四后端检查、接口比对与 Native 测试，随后清理临时目录。当前工具链的 `moon publish --dry-run` 会访问注册表，已从本地检查中移除。

## 本地标签与发布

提交候选改动并确认 CI 通过后，用新版本号创建附注标签。例如，设置 `version` 为 `moon.mod` 中尚未发布的版本号，再运行以下命令。

```sh
git tag -a "v${version:?}" -m "CellNib ${version}"
moon run tools/check-release.mbtx
```

此时还要求工作树干净、标签指向当前 HEAD，并重新验证候选包。经维护者确认后推送分支及该标签，再运行 `moon publish`。发布后用 `moon view lampclaw/cellnib --versions` 核对版本，保留既有版本和标签。
