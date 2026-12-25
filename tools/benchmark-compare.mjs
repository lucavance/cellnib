import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { performance } from "node:perf_hooks";
import { spawnSync } from "node:child_process";

const root = resolve(".");
const upstreamPin = "6d00ad9b1b091eb08f0a149cc58d1abf24a30859";
const fixtures = [
  "verification/course/smart-pointers--trait-objects-1.bob",
  "verification/course/idiomatic--leveraging-the-type-system--typestate-pattern--typestate-generics--complete-2.bob",
  "verification/course/unsafe-deep-dive--introduction--definition-1.bob",
  "_build/benchmark-compare/long-line.bob",
  "_build/benchmark-compare/circles.bob",
  "_build/benchmark-compare/diagonals.bob",
];
const iterations = 20;

function run(command, args, options = {}) {
  const result = spawnSync(command, args, {
    cwd: root,
    encoding: "utf8",
    maxBuffer: 16 * 1024 * 1024,
    ...options,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    throw new Error(`${command} ${args.join(" ")}\n${result.stdout}\n${result.stderr}`);
  }
  return result.stdout;
}

function runWithStatus(command, args, options = {}) {
  const result = spawnSync(command, args, {
    cwd: root,
    encoding: "utf8",
    maxBuffer: 16 * 1024 * 1024,
    ...options,
  });
  if (result.error) throw result.error;
  if (result.status !== 0) {
    throw new Error(`${command} ${args.join(" ")}\n${result.stdout}\n${result.stderr}`);
  }
  return result;
}

function runCargo(args) {
  const offline = process.env.CARGO_NET_OFFLINE === "true";
  const first = spawnSync("cargo", offline ? [...args, "--offline"] : args, {
    cwd: root,
    encoding: "utf8",
    maxBuffer: 16 * 1024 * 1024,
  });
  if (first.error) throw first.error;
  if (first.status === 0) return first.stdout;
  if (offline) {
    throw new Error(`cargo ${args.join(" ")}\n${first.stdout}\n${first.stderr}`);
  }
  const retry = spawnSync("cargo", [...args, "--offline"], {
    cwd: root,
    encoding: "utf8",
    maxBuffer: 16 * 1024 * 1024,
  });
  if (retry.error) throw retry.error;
  if (retry.status !== 0) {
    throw new Error(`cargo ${args.join(" ")}\n${retry.stdout}\n${retry.stderr}`);
  }
  return retry.stdout;
}

function writeGeneratedFixtures() {
  const dir = join(root, "_build/benchmark-compare");
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, "long-line.bob"), "-".repeat(8192));
  writeFileSync(
    join(dir, "circles.bob"),
    [" .--.   ", "(    )  ", " `--'   "].map((line) => line.repeat(512)).join("\n"),
  );
  writeFileSync(
    join(dir, "diagonals.bob"),
    Array.from({ length: 160 }, (_, i) => " ".repeat(i) + "\\  \\".repeat(12)).join("\n"),
  );
}

function ensureUpstream(temp) {
  const local = join(root, "_build/upstream-check/svgbob-master");
  if (existsSync(join(local, "Cargo.toml")) && run("git", ["-C", local, "rev-parse", "HEAD"]).trim() === upstreamPin) {
    return local;
  }
  const checkout = join(temp, "svgbob-master");
  run("git", ["clone", "--quiet", "--branch", "master", "https://github.com/ivanceras/svgbob.git", checkout]);
  if (run("git", ["-C", checkout, "rev-parse", "HEAD"]).trim() !== upstreamPin) {
    throw new Error(`Svgbob master moved from ${upstreamPin}`);
  }
  return checkout;
}

function buildRust(temp, upstream) {
  const manifest = join(temp, "Cargo.toml");
  const source = join(temp, "src/main.rs");
  mkdirSync(join(temp, "src"), { recursive: true });
  writeFileSync(
    manifest,
    `[package]\nname = "cellnib_rust_benchmark"\nversion = "0.0.0"\nedition = "2021"\n\n[dependencies]\nsvgbob = { path = ${JSON.stringify(join(upstream, "crates/svgbob"))} }\n`,
  );
  writeFileSync(source, readFileSync(join(root, "tools/rust_benchmark.rs")));
  runCargo(["build", "--release", "--manifest-path", manifest, "--bin", "cellnib_rust_benchmark"]);
  runCargo(["build", "--release", "--manifest-path", join(upstream, "Cargo.toml"), "-p", "svgbob_cli", "--target-dir", join(temp, "rust-target")]);
  return {
    core: join(temp, "target/release/cellnib_rust_benchmark"),
    cli: join(temp, "rust-target/release/svgbob_cli"),
  };
}

function buildCellNib() {
  run("moon", ["build", "--target", "native", "--release", "cmd/cellnib"]);
  run("moon", ["build", "--target", "native", "--release", "verification"]);
  return {
    core: join(root, "_build/native/release/build/verification/verification.exe"),
    cli: join(root, "_build/native/release/build/cmd/cellnib/cellnib.exe"),
  };
}

function parseRustCore(output) {
  const match = output.match(/samples_us=([^\s]+) p50_us=(\d+) p95_us=(\d+)/);
  if (!match) throw new Error(`Invalid Rust benchmark output: ${output}`);
  return {
    samples_ms: match[1].split(",").map((value) => Number(value) / 1000),
    p50_ms: Number(match[2]) / 1000,
    p95_ms: Number(match[3]) / 1000,
    throughput_per_second: 1000000 / Number(match[2]),
  };
}

function parseCellNibCore(output) {
  const values = {};
  for (const line of output.split("\n")) {
    const match = line.match(/^core_(parse|svg)_ms=([^\s]+)$/);
    if (match) {
      const samples = match[2].split(",").map(Number);
      const sorted = [...samples].sort((a, b) => a - b);
      values[match[1]] = {
        samples_ms: samples,
        p50_ms: sorted[Math.floor((sorted.length - 1) * 0.5)],
        p95_ms: sorted[Math.floor((sorted.length - 1) * 0.95)],
      };
    }
  }
  if (!values.svg) throw new Error(`Invalid CellNib benchmark output: ${output}`);
  return {
    operation: "svg",
    samples_ms: values.svg.samples_ms,
    p50_ms: values.svg.p50_ms,
    p95_ms: values.svg.p95_ms,
    throughput_per_second: 1000 / values.svg.p50_ms,
  };
}

function coreBenchmark(binary, fixture, kind) {
  if (kind === "rust") {
    return parseRustCore(run(binary, [fixture, String(iterations)]));
  }
  return parseCellNibCore(run(binary, ["--benchmark", readFileSync(fixture, "utf8")]));
}

function cliBenchmark(binary, fixture, temp, kind) {
  const output = join(temp, `${kind}-${fixture.replaceAll("/", "-")}.svg`);
  const samples = [];
  for (let i = 0; i < 20; i += 1) {
    const started = performance.now();
    const args = kind === "rust"
      ? [fixture, "-o", output]
      : ["--svgbob", fixture, "-o", output];
    run(binary, args);
    samples.push(performance.now() - started);
  }
  const sorted = [...samples].sort((a, b) => a - b);
  const timed = runWithStatus("/usr/bin/time", ["-v", binary, ...(kind === "rust" ? [fixture, "-o", output] : ["--svgbob", fixture, "-o", output])], { stdio: ["ignore", "pipe", "pipe"] });
  const rss = Number((timed.stderr.match(/Maximum resident set size \(kbytes\): (\d+)/) || [])[1] || 0);
  return {
    samples_ms: samples,
    p50_ms: sorted[Math.floor((sorted.length - 1) * 0.5)],
    p95_ms: sorted[Math.floor((sorted.length - 1) * 0.95)],
    throughput_per_second: 1000 / sorted[Math.floor((sorted.length - 1) * 0.5)],
    peak_rss_kib: rss,
  };
}

const temp = mkdtempSync(join(tmpdir(), "cellnib-benchmark-compare-"));
try {
  writeGeneratedFixtures();
  const upstream = ensureUpstream(temp);
  const rust = buildRust(temp, upstream);
  const cellnib = buildCellNib();
  const report = {
    schema: "cellnib.performance.compare.v1",
    upstream_pin: upstreamPin,
    iterations,
    fixtures: {},
  };
  for (const fixture of fixtures) {
    const path = resolve(fixture);
    report.fixtures[fixture] = {
      rust_core: coreBenchmark(rust.core, path, "rust"),
      cellnib_core: coreBenchmark(cellnib.core, path, "cellnib"),
      rust_cli: cliBenchmark(rust.cli, path, temp, "rust"),
      cellnib_cli: cliBenchmark(cellnib.cli, path, temp, "cellnib"),
    };
  }
  console.log(JSON.stringify(report, null, 2));
} finally {
  rmSync(temp, { recursive: true, force: true });
}
