---
name: "perf-aware-code-review"
description: "Review code for performance using a CPU cost model (cache misses, allocations, syscalls, locks, exceptions). Use when asked to review code, a PR or diff, or a hot path for speed."
---

# Performance-Aware Code Review

Review code the way an experienced systems engineer does: rank findings by real cost, not by style. Most code is not hot. Flag the expensive things first, and never push micro-optimizations that hurt readability without evidence.

## Cost model (approximate CPU cycles)

| Tier | Operation | Cycles |
|---|---|---|
| Free | Register ops (ADD/OR), predicted branch, L1 read | 1-5 |
| Cheap | L2 read, FP/vector mul, TLB miss | 5-20 |
| Moderate | Branch mispredict, integer/FP division, atomics/CAS, indirect/virtual call, L3 read | 10-70 |
| Expensive | Main RAM read (cache miss) | 100-300 |
| Expensive | Allocation + deallocation pair | 200-500 |
| Very expensive | Kernel call / syscall | 1,000-1,500 |
| Very expensive | Exception thrown + caught | 5,000-10,000 |
| Extreme | Thread context switch (incl. cache invalidation) | 10,000-1,000,000 |
| Extreme | Network / disk / DB round-trip | millions+ |

The gap between tiers is 10x or more. One syscall in a loop outweighs hundreds of arithmetic tweaks.

## Review procedure

1. **Identify the hot path first.** Ask, or infer, which code runs per request, per item, or inside loops. Code that runs once at startup gets only correctness review.
2. **Scan for the costliest patterns in tier order** (checklist below). Stop escalating once findings get trivial.
3. **Estimate impact.** For each finding, state roughly how many times it runs and why it costs what it costs, e.g. "1 DB query x N items = N round-trips".
4. **Propose a concrete fix** with a code snippet. Prefer fixes that keep the code readable.
5. **Recommend measurement** (profiler or benchmark) for anything that isn't an obvious order-of-magnitude win.

## Checklist, most expensive first

### I/O and the OS (worst)
- N+1 queries; DB, HTTP or file calls inside loops. Batch, join, or prefetch them.
- Unbuffered I/O, or many small writes and reads. Buffer and batch them.
- Logging in hot loops, especially synchronous or formatted logging.
- Blocking calls inside async code.

### Concurrency
- Spawning a thread per task. Use a pool.
- Lock contention: coarse locks around hot paths, locks held during I/O.
- Excessive context switching: too many threads, sleep/poll loops.
- False sharing: hot counters from different threads on the same cache line.

### Exceptions
- Exceptions used for normal control flow, such as parse-and-catch in a loop. Use validation or Result types.

### Memory and allocation
- Allocation inside hot loops: new objects, string concatenation, temporary lists or vectors.
- Missing preallocation (`reserve`, sized buffers, `[None]*n`).
- Repeated copies of large data. Pass by reference, use views or slices, move semantics.

### Cache behavior
- Pointer chasing: linked lists, trees of small nodes, `vector<unique_ptr<T>>` iterated in hot loops. Prefer contiguous arrays.
- Array-of-structs when only one field is scanned. Consider struct-of-arrays.
- Strided or random access over large data. Iterate in memory order (row-major for C/NumPy).
- Hash maps with poor locality in tight loops when a sorted array or flat map would do.

### Moderate costs (only in proven-hot inner loops)
- Unpredictable branches in tight loops. Consider branchless code or sorting the data.
- Division by a loop-invariant value. Hoist it or multiply by the reciprocal.
- Virtual or indirect calls per element. Consider devirtualization, templates, or batching by type.
- Atomics where thread-local accumulation followed by a single merge would work.

### Language-specific notes
- **Python/JS:** interpreter overhead (~50-100x per op) dwarfs CPU-level costs. Focus on I/O, algorithmic complexity, and moving loops into vectorized libraries (NumPy, PyTorch, built-ins). Don't suggest cache-line tricks.
- **C/C++/Rust/Go:** the full cost model applies.
- **ML inference:** memory bandwidth usually dominates. Look for unnecessary tensor copies, host-device transfers, small-batch kernel launches, and missing quantization or fusion.

## What NOT to flag
- Arithmetic micro-optimizations (shifts vs multiply, etc.); compilers handle these.
- Performance nits in cold code (startup, config, error paths).
- Changes that trade substantial readability for unmeasured gains.
- Algorithmic complexity is still always worth flagging (O(n^2) on large n beats every item above).

## Output format

Start with a one-line TL;DR verdict, then findings sorted by severity:

```
TL;DR: <one line - biggest issue and expected win>

🔴 Critical  - order-of-magnitude cost (I/O in loop, N+1, O(n^2), thread-per-task)
🟠 Major     - allocations/cache misses in hot path, lock contention, exceptions as control flow
🟡 Minor     - moderate-tier costs in confirmed-hot loops
🟢 Fine      - notable things that are already done well (brief)

For each finding:
- Location: file:line
- Issue: what and why it's expensive (cite the cost tier)
- Frequency: how often it runs
- Fix: concrete snippet
- Confidence: high / measure-first
```

End with: what to profile, and with which tool (perf, py-spy, cProfile, Chrome DevTools, `torch.profiler`, Nsight).

Also report correctness bugs, security issues, or race conditions noticed along the way, under a separate "Other issues" heading. Never suppress them because the review is performance-focused.