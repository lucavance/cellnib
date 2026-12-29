# CellNib 性能复核

从源码仓库根目录运行 `node tools/check-performance.mjs`。也可以用 `moonx tools/benchmark.mbtx` 直接查看原始耗时。

## 同机回归

三份课程图和三份合成图（长行、并列圆、平行斜线）各测五次 Native 冷启动和六项核心操作。每个核心样本对课程图重复 20 次，对大图重复 2 次，取单次平均耗时。比较五个样本的中位数，单位为毫秒。

| 指标 | 测量内容 |
| --- | --- |
| `parse`、`svg` | 解析原稿、从原稿生成 SVG |
| `annotate`、`mapping` | 解析并查询来源、只查询已解析场景的来源 |
| `json`、`markdown` | 解析并序列化场景、提取 Markdown 图块 |

[基线](../verification/performance-baseline.json)覆盖六项核心操作。样本不完整、重复或无效会中止检查。[策略](../verification/performance-policy.json)规定两个阶段。

- `observe` 只报告中位数超过基线 20% 的项目。连续两个稳定周期后再人工评估是否启用阻断。
- `enforce` 连续运行三次，同一输入的同一指标三次都超限才阻断。可用 `node tools/check-performance.mjs --phase=enforce` 预演。

比较时应保持机器、工具链和负载条件一致。基线变更需要人工审核。

## 与 Rust 对照

准备 Cargo 和 GNU `/usr/bin/time` 后运行以下命令。

```sh
mkdir -p _build
node tools/benchmark-compare.mjs > _build/benchmark-compare.json
```

[对照脚本](../tools/benchmark-compare.mjs)构建固定 Svgbob master 与 CellNib 的 release 版本，报告核心 SVG 和 CLI 的 P50、P95、估算吞吐量，以及 CLI 峰值 RSS。CellNib 核心使用默认排版，CLI 使用 `--svgbob`。两端采样方式不同，结果仅供同机分析。渲染一致性由[独立测试](../verification/README.md)验证。
