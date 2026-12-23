import { spawnSync } from "node:child_process";

const baselines = {
  "trait-objects-1.bob": { parse: 1.5162, svg: 1.6261, annotate: 1.7176, json: 2.0464, markdown: 0.0838 },
  "complete-2.bob": { parse: 1.0778, svg: 1.1076, annotate: 1.2015, json: 1.3197, markdown: 0.0673 },
  "definition-1.bob": { parse: 0.2686, svg: 0.2841, annotate: 0.3802, json: 0.4165, markdown: 0.0313 },
};

const result = spawnSync("moonx", ["tools/benchmark.mbtx"], {
  encoding: "utf8",
  maxBuffer: 8 * 1024 * 1024,
});
if (result.status !== 0) throw new Error(result.stderr || result.stdout);

const report = {};
let current = null;
for (const line of result.stdout.split("\n")) {
  const fixture = line.match(/verification\/course\/.*--([^/]+\.bob) samples_ms=/);
  if (fixture) {
    current = fixture[1];
    report[current] = { cold_start_ms: line.split("=")[1].split(",").map(Number), core_ms: {} };
    continue;
  }
  const operation = line.match(/^core_(parse|svg|annotate|json|markdown)_ms=([0-9.,-]+)$/);
  if (operation && current) report[current].core_ms[operation[1]] = operation[2].split(",").map(Number);
}

const warnings = [];
for (const [fixture, values] of Object.entries(report)) {
  const name = fixture.replace(/.*--/, "");
  const baseline = baselines[name];
  if (!baseline) continue;
  values.median_ms = {};
  for (const [operation, samples] of Object.entries(values.core_ms)) {
    const sorted = [...samples].sort((a, b) => a - b);
    const median = sorted[Math.floor(sorted.length / 2)];
    values.median_ms[operation] = median;
    if (median > baseline[operation] * 1.2) {
      warnings.push(`${name} ${operation} ${median.toFixed(4)}ms > baseline ${baseline[operation].toFixed(4)}ms`);
    }
  }
}

console.log(JSON.stringify({ schema: "cellnib.performance.v1", warnings, report }, null, 2));
if (warnings.length) console.error(`Performance warning: ${warnings.join("; ")}`);
