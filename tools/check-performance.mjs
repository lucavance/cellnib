import { readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";

const baseline = JSON.parse(
  readFileSync("verification/performance-baseline.json", "utf8"),
);
const policy = JSON.parse(
  readFileSync("verification/performance-policy.json", "utf8"),
);

function option(name) {
  const prefix = `--${name}=`;
  const argument = process.argv.find((value) => value.startsWith(prefix));
  return argument ? argument.slice(prefix.length) : undefined;
}

const phase = option("phase") || process.env.PERFORMANCE_PHASE || policy.phase;
if (phase !== "observe" && phase !== "enforce") {
  throw new Error(`Unknown performance phase: ${phase}`);
}

function parseSamples(data, name) {
  const samples = data.split(",").map(Number);
  if (
    samples.length !== 5 ||
    samples.some((value) => !Number.isFinite(value) || value <= 0)
  ) {
    throw new Error(`Invalid samples for ${name}: ${data}`);
  }
  return samples;
}

function median(samples) {
  return [...samples].sort((a, b) => a - b)[Math.floor(samples.length / 2)];
}

function runBenchmark() {
  const result = spawnSync("moonx", ["tools/benchmark.mbtx"], {
    encoding: "utf8",
    maxBuffer: 8 * 1024 * 1024,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) throw new Error(result.stderr || result.stdout);

  const report = {};
  let current;
  for (const line of result.stdout.split("\n")) {
    if (!line.trim()) continue;
    const fixture = line.match(
      /^(?:verification\/course\/.*--|generated\/)([^/]+\.bob) samples_ms=(.+)$/,
    );
    if (fixture) {
      current = fixture[1];
      if (!Object.hasOwn(baseline.fixtures, current) || report[current]) {
        throw new Error(`Unknown or repeated benchmark: ${current}`);
      }
      report[current] = { cold_start_ms: parseSamples(fixture[2], current), core_ms: {} };
      continue;
    }
    const operation = line.match(/^core_(parse|svg|annotate|mapping|json|markdown)_ms=(.+)$/);
    if (!operation || !current || report[current].core_ms[operation[1]]) {
      throw new Error(`Unexpected benchmark output: ${line}`);
    }
    report[current].core_ms[operation[1]] = parseSamples(
      operation[2],
      `${current} ${operation[1]}`,
    );
  }

  for (const [name, operations] of Object.entries(baseline.fixtures)) {
    const values = report[name];
    if (!values) throw new Error(`Missing benchmark: ${name}`);
    values.median_ms = {};
    for (const operation of Object.keys(operations)) {
      const samples = values.core_ms[operation];
      if (!samples) throw new Error(`Missing benchmark: ${name} ${operation}`);
      values.median_ms[operation] = median(samples);
    }
  }
  return report;
}

const runCount = phase === "enforce" ? policy.enforce_consecutive_runs : 1;
const runs = [];
for (let index = 0; index < runCount; index += 1) {
  runs.push(runBenchmark());
}

const warnings = [];
const violations = [];
for (const [name, operations] of Object.entries(baseline.fixtures)) {
  for (const [operation, limit] of Object.entries(operations)) {
    const medians = runs.map((report) => report[name].median_ms[operation]);
    const breached = medians.map((value) => value > limit * policy.threshold);
    if (breached.some(Boolean)) {
      warnings.push(
        `${name} ${operation} ${medians.map((value) => value.toFixed(4)).join(",")}ms > baseline ${(limit * policy.threshold).toFixed(4)}ms`,
      );
    }
    if (phase === "enforce" && breached.every(Boolean)) {
      violations.push({
        fixture: name,
        operation,
        baseline_ms: limit,
        threshold_ms: limit * policy.threshold,
        medians_ms: medians,
      });
    }
  }
}

const output = {
  schema: "cellnib.performance.v2",
  phase,
  threshold: policy.threshold,
  observe_cycles_required: policy.observe_cycles_required,
  enforce_consecutive_runs: policy.enforce_consecutive_runs,
  warnings,
  violations,
  runs,
};
console.log(JSON.stringify(output, null, 2));
if (warnings.length) {
  console.error(`Performance warning: ${warnings.join("; ")}`);
}
if (violations.length) {
  throw new Error(
    `Performance gate blocked ${violations.length} fixture/operation pair(s) after ${runCount} consecutive breaches`,
  );
}
