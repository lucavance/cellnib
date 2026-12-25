use std::env;
use std::fs;
use std::hint::black_box;
use std::time::Instant;

fn percentile(samples: &[u128], numerator: usize, denominator: usize) -> u128 {
    let mut sorted = samples.to_vec();
    sorted.sort_unstable();
    let index = ((sorted.len() - 1) * numerator + denominator / 2) / denominator;
    sorted[index]
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 2 {
        eprintln!("usage: rust_benchmark <fixture> [iterations]");
        std::process::exit(2);
    }
    let fixture = &args[1];
    let iterations = args
        .get(2)
        .and_then(|value| value.parse::<usize>().ok())
        .unwrap_or(20);
    let input = fs::read_to_string(fixture).expect("read fixture");

    for _ in 0..5 {
        black_box(svgbob::to_svg(&input));
    }

    let mut samples = Vec::with_capacity(20);
    for _ in 0..20 {
        let started = Instant::now();
        for _ in 0..iterations {
            black_box(svgbob::to_svg(&input));
        }
        samples.push(started.elapsed().as_micros() / iterations as u128);
    }
    let values = samples
        .iter()
        .map(ToString::to_string)
        .collect::<Vec<_>>()
        .join(",");
    println!(
        "samples_us={} p50_us={} p95_us={}",
        values,
        percentile(&samples, 1, 2),
        percentile(&samples, 19, 20)
    );
}
