import { spawnSync } from "node:child_process";

const baselines = {
  "trait-objects-1.bob": { parse: 1.5162, svg: 1.6261, annotate: 1.7176, json: 2.0464, mapping: 0.0857, markdown: 0.0838 },
  "complete-2.bob": { parse: 1.0778, svg: 1.1076, annotate: 1.2015, json: 1.3197, mapping: 0.0487, markdown: 0.0673 },
  "definition-1.bob": { parse: 0.2686, svg: 0.2841, annotate: 0.3802, json: 0.4165, mapping: 0.0293, markdown: 0.0313 },
  "long-line.bob": { parse: 12.4865, svg: 12.5207, annotate: 13.5754, mapping: 0.6595, json: 13.8798, markdown: 0.2390 },
  "circles.bob": { parse: 6.3925, svg: 7.2850, annotate: 6.8253, mapping: 0.3701, json: 8.2332, markdown: 0.3574 },
  "diagonals.bob": { parse: 5.1235, svg: 5.1518, annotate: 5.8862, mapping: 0.4834, json: 7.2322, markdown: 0.7832 },
};

const result = spawnSync("moonx", ["tools/benchmark.mbtx"], {
  encoding: "utf8",
  maxBuffer: 8 * 1024 * 1024,
});
if (result.status !== 0) throw new Error(result.stderr || result.stdout);

function parseSamples(data, name) {
  const samples = data.split(",").map(Number);
  if (samples.length !== 5 || samples.some((x) => !Number.isFinite(x) || x <= 0)) {
    throw new Error(`Invalid samples for ${name}: ${data}`);
  }
  return samples;
}

const report = {};
let current;
for (const line of result.stdout.split("\n")) {
  if (!line.trim()) continue;
  const fixture = line.match(/^(?:verification\/course\/.*--|generated\/)([^/]+\.bob) samples_ms=(.+)$/);
  if (fixture) {
    current = fixture[1];
    if (!Object.hasOwn(baselines, current) || report[current]) {
      throw new Error(`Unknown or repeated benchmark: ${current}`);
    }
    report[current] = { cold_start_ms: parseSamples(fixture[2], current), core_ms: {} };
    continue;
  }
  const operation = line.match(/^core_(parse|svg|annotate|mapping|json|markdown)_ms=(.+)$/);
  if (!operation || !current || report[current].core_ms[operation[1]]) {
    throw new Error(`Unexpected benchmark output: ${line}`);
  }
  report[current].core_ms[operation[1]] = parseSamples(operation[2], current + " " + operation[1]);
}

const warnings = [];
for (const [name, baseline] of Object.entries(baselines)) {
  const values = report[name];
  if (!values) throw new Error(`Missing benchmark: ${name}`);
  values.median_ms = {};
  for (const [operation, limit] of Object.entries(baseline)) {
    const samples = values.core_ms[operation];
    if (!samples) throw new Error(`Missing benchmark: ${name} ${operation}`);
    const median = [...samples].sort((a, b) => a - b)[2];
    values.median_ms[operation] = median;
    if (median > limit * 1.2) {
      warnings.push(`${name} ${operation} ${median.toFixed(4)}ms > baseline ${limit.toFixed(4)}ms`);
    }
  }
}

console.log(JSON.stringify({ schema: "cellnib.performance.v1", warnings, report }, null, 2));
if (warnings.length) console.error(`Performance warning: ${warnings.join("; ")}`);
