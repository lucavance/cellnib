# CellNib 性能复核

Scene 仍然保存识别后的图元。源区间映射改为 annotated_elements 的按需计算，因此只生成 SVG 的调用不会为每个图元构造 SourceSpan 数组。圆和圆弧直接保留识别时的来源单元格，线段、文字、矩形和多边形只检查与自身方向或边界相符的原始字符。压缩 SVG 只移除序列化换行，不重复解析图形。

在仓库根目录运行以下命令，对三份课程图和三份合成大图各运行五次 Native 冷启动并报告每次耗时。脚本只创建临时目录，结束后会清理。

    moonx tools/benchmark.mbtx

在同一台机器上的一次复核结果如下，单位为毫秒。时间会受编译器缓存和系统负载影响，结果用于比较同一环境下的前后变化。

| 输入 | v0.11.1 五次样本 |
| --- | ---: |
| trait-objects-1.bob | 7.59, 10.02, 10.21, 10.98, 11.47 |
| complete-2.bob | 2.61, 1.96, 1.82, 1.99, 1.95 |
| definition-1.bob | 2.35, 1.78, 1.70, 1.91, 1.52 |

该脚本测量 CLI 冷启动加单次渲染。相同脚本同时报告 Native 核心操作的五次中位数，单位为毫秒，课程图每个样本内部重复 20 次，大图重复 2 次。

| 输入 | parse | SVG | annotated | JSON | Markdown |
| --- | ---: | ---: | ---: | ---: | ---: |
| trait-objects-1.bob | 1.5162 | 1.6261 | 1.7176 | 2.0464 | 0.0838 |
| complete-2.bob | 1.0778 | 1.1076 | 1.2015 | 1.3197 | 0.0673 |
| definition-1.bob | 0.2686 | 0.2841 | 0.3802 | 0.4165 | 0.0313 |

## v0.12.1 来源区间与大图

`mapping` 只测已解析 Scene 的 `annotated_elements()`，`annotate` 还包括重新解析。以下为同机 Native 五次样本的中位数，单位为毫秒。两个版本使用相同的生成器与测量代码。

| 输入 | mapping 改动前 | mapping 改动后 |
| --- | ---: | ---: |
| trait-objects-1.bob | 0.1601 | 0.0857 |
| complete-2.bob | 0.1283 | 0.0487 |
| definition-1.bob | 0.1184 | 0.0293 |
| 8,192 个连字符 | 134.1386 | 0.6595 |
| 512 个并列圆 | 2.2621 | 0.3701 |
| 160 行平行斜线 | 593.2010 | 0.4834 |

连续字符在读入时合并。遇到乱序区间才排序、去重并合并。斜线只检查每行与线段相交的列，圆和弧通过几何键查找已消费的字符。大图的结果反映这些特定形状，不能直接推算任意图的提速。

`node tools/check-performance.mjs` 会执行上述基准。三份课程图沿用原有五项基线，新增纯映射基线和三份大图的六项基线。每一项须有五个有效样本，缺项、重复或数值异常会中止检查。基线和策略分别记录在 `verification/performance-baseline.json` 与 `verification/performance-policy.json`。

性能门禁分为两个阶段。`observe` 阶段只报告超过基线 20% 的中位数，连续两个稳定周期后可把策略文件的 `phase` 改为 `enforce`。`enforce` 阶段连续执行三次，同一输入和操作只有在三次中位数都超过 20% 时才阻断。基线更新需要人工确认并随代码提交，避免一次机器抖动改变门禁。

Rust 对照使用固定课程图和三份合成大图。以下命令会构建固定 Svgbob master、CellNib 核心和两个 CLI，并输出 `cellnib.performance.compare.v1` JSON。报告包含核心吞吐延迟、CLI P50/P95 和峰值 RSS。

    node tools/benchmark-compare.mjs > _build/benchmark-compare.json

运行 `node tools/check-performance.mjs --phase=enforce` 可在本地预演阻断阶段。工具链 revision 由 CI 单独校验，避免编译器变化被误判为渲染器性能回归。

输出 SVG 仍通过逐字节对照门禁。性能结果不替代四后端测试和课程、上游样例复核。
