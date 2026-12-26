# blood-web Roadmap

`blood-web` is a pure-Blood (**zero `unsafe`, zero FFI**, `caps: []` across 8/10 core packages) web-platform engine workspace.

Our twin north stars:
1. **Standards Conformance:** 90%+ WPT Round 2, 99%+ WPT Expanded, 99.9%+ TC39 Test262, 100% `html5lib` & WHATWG URL.
2. **Engine Speed & Maintainability:** Become the **fastest pure-safe JS engine on earth** (matching or beating QuickJS, QuickJS-NG, Boa, Nova, Hermes, and V8 `--jitless` at `1.00×` in pure `caps: []` Blood), then rival **V8 / JavaScriptCore / Bun** via **Tier 0 + Tier 2** (`pkg/js` Register VM + `pkg/js-blood-aot` JS → Pure Safe Blood `caps: []` → LLVM `-O3`), backed by SIMD parsers, unified parallel CSS, incremental Fragment-Tree layout, and WebIDL-generated bindings.

---

## Completed Milestones

- [x] **v0.1–v0.12.0:** 10-package pure-Blood web stack (`html`, `css`, `layout`, `paint`, `js`, `webidl`, `web-cap`, `browser-ipc`, `web-storage`, `browser`), `100%` `html5lib` (`125.6 MB/s`), `100%` WHATWG URL, `99.934%` Test262-full, `97.6%` WPT Expanded (`1,118/1,145`), `83.9%` WPT Round 2 (`1,914/2,280`), `490/490` tests, `0` lint findings, `0` `unsafe`.
- [x] **Sprint 15 (`s15-integration`):**
  - Modularized `pkg/js` into 28 domain files + centralized `native_ids.blood` + promoted hot `Vm` fields.
  - Modularized `pkg/css` (9 files) and `pkg/layout` (11 files) + sparse table span tracks (`span-limits`) + hot-path speedups.
  - Built first-class workspace `tools/wpt-runner`, unified `scripts/wpt_cli.py` (`--smoke`, `--failing-from`, `--diff --fail-on-regression`), and upgraded toolchain to **Blood `0.0.23`** with **btrfs-reflink warm worktree cache seeding** (`2.85s` warm `--dev` builds, `0.18s` incremental no-op).

---

## Sprint 16 (Completed on `s15-integration`) — WPT Round 2 90%+ Conformance Swarm

Five file-disjoint parallel tracks pushed WPT Round 2 past **91%+** (**+162 all-pass files** combined with **0 regressions** across all 5 tracks):

- [x] **16A (`s16-cssom-cascade`, `3a9004e`):** **+36** all-pass files (`cssom` `209→243/272` 89.3%, `css-cascade` `82→84/95` 88.4%, `css-nesting` `25/26`), `+169` subtests, `0` regressions.
- [x] **16B (`s16-ce-shadow`, `99eb330`):** **+16** all-pass files (`custom-elements` `153→166/206` 80.6%, `shadow-dom` `127→130/154` 84.4%), `+93` subtests, `0` regressions.
- [x] **16C (`s16-dom-events-apis`, `b6fb785`):** **+45** all-pass files (`dom/nodes` `222→256/274` 93.4%, `dom/events` `46→56/62` 90.3%, `streams/readable` `19→20/20` 100%), `+118` subtests, `0` regressions.
- [x] **16D (`s16-observers-geom`, `d9b4758`):** **+32** all-pass files (`intersection-observer` `107→133/150` 88.7%, `resize-observer` `26→32/34` 94.1%), `+69` subtests, `0` regressions.
- [x] **16E (`s16-anim-layout`, `5213441`):** **+34** all-pass files (`css-animations` `115→128/138` 92.8%, `css-transitions` `104→114/131` 87.0%, `css-tables` `139→146/149` 98.0%, `css-position` `106→109/110` 99.1%, Expanded `css-flexbox` `358→359/368`), `+244` subtests, `0` regressions.

---

## Sprint 17 — Fastest Pure-Safe JS Engine (`pkg/js`, Target: Beat QuickJS & V8 `--jitless`)

Applying lessons from **Zipp**, **Ladybird LibJS**, **QuickJS**, **Nova**, **JavaScriptCore**, and **Blood `0.0.23`** zero-`unsafe` primitives:

### Wave 1 (Completed on `s15-integration` — `2.65×` Cumulative Pure-Blood Speedup!)
- [x] **17A (`s17-bench-pgo`, `8e821db`):** Pure-Blood `tools/js-bench/` (13 JS+DOM workloads, ABBA comparative harness vs `node`/`bun`/`deno`/`qjs`, `13/13 ALL_CORRECT=1`) + 0-stale 2-stage PGO+ThinLTO pipeline (**1.237× / +19.14%** geomean speedup; **1.51×** DOM).
- [x] **17B (`s17-vm-hotpath`, `5925e12`):** `@cold` unwind outlining, `@overflow(wrap)`, zero-clone views + `@budget(max_heap_allocs: 0)`, compact indexed `IcEntry` + 4-way polymorphic/proto/method ICs, cold `Object`/`Env` side-tables, Cons rope strings, and interleaved generational nursery GC — **2.141× (+53.3%)** geomean speedup on `blood-pgo` (`proto-method-hot` **8.77×**, `promise-microtask` **2.90×**, `map-set-heavy` **2.51×**, `json-roundtrip` **2.75 ms** vs Node V8 **5.25 ms**; microbench `str_concat` **104.24×**, `proto_method` **17.97×**, `-80%` RSS).

### Wave 2 (4/4 Completed on `s15-integration`!)
- [x] **17C (`s17-nanbox-regvm`, `6086560`):** 8-byte zero-`unsafe` NaN-boxed `u64` `NanVal` + immediate `i32` SMI (`pkg/js/nanval.blood`), interned `AtomId(u32)` shapes, explicit-frame 3-address Register VM (`pkg/js/regvm.blood`, 36-byte `RegFrame`, fused loop/compare ops, O(1) `StrRope`, zero-Vec Promise microtasks) — **`-38.8%` VM instructions**, **`4.11×` `loop-arith`**, **`2.64×` `typedarray-math`**, **`2.19×` `string-concat-rope`**, **`2.06×` `array-push-sum`**, **`6,911/6,911` `gethtml.html`**, `0` lint, `0` regressions.

### Wave 3B (In Flight — `s19-tier0-tier2-wire` — Tier-0 Turbo + Tier-2 Live Wiring)
- [ ] **17D — Tier-0 Turbo (`blood-browser` / `v8-blood` / Zipp pure-Blood patterns):**
  - **Compact 32-bit `u32` register bytecode + exhaustive 256-arm `u8` threaded dispatch:** (`code: [u32]` with biased immediate operands `0..127` regs / `128..255` small int literals) + explicit `0..255` `match` arms with zero `_` wildcard (eliminates LLVM switch range checks) paired with LLVM tail-duplication flags (`-mllvm -tail-dup-pred-size=... -mllvm -tail-dup-succ-size=...`) for computed-goto performance in 100% pure safe Blood (`v8-blood` proved `1.08× → 1.00× node --jitless`).
  - **Hot-loop `mut [u64]` slice parameters + `@inline(always)` discipline:** Pass `mut [u64]` / `mut [i32]` slices (not `mut Vec<T>`) into the register dispatch loop (~15% faster), mark tiny slot/IC helpers `@inline(always)`, and keep closures out of hot namespaces so they don't starve Blood's 40-fn/shard cross-shard inlining budget.
  - **Zero-frame fast entries:** `numeric_leaf` (straight-line `(a, b) => a - b` callbacks in `Array.sort`/`map`/`reduce` without frame push), `inline_expr` (ESM bundle export getters), and `NATIVE_NODE_GETTER` → `node_projection` (pure read-only DOM & `TypedArray.length` getters bypassing call-window setup).
  - **Unified flat `Vec<u64>` word heap + sticky-mark-bit non-moving generational GC:** Inline object slots (eliminating per-object `Vec<Value>` mallocs), in-place `copy_within` for dense array `shift`/`splice`, and non-moving sticky-mark-bit minor GC (preserves old mark bits + traces remembered set with zero object movement).
  - **Security & cold-start hardening:** Switch script-controlled key tables (`Object` dictionary mode, `Map`/`Set`, interned atoms) to `std.SecureMap` (prevents HashDoS on unseeded `std.Map`), add **lazy per-function bytecode compilation** (parse to flat resolved AST, compile on first call), **watched prototype transition ICs (`cache_transition`)**, **shape-prefix `for..in` enumeration**, and **prebuilt VM startup heap snapshot** (`bind.Pack`).

---

## Sprint 18 — Whole-Engine Performance, SIMD & Maintainability

### Wave 1 (Completed on `s15-integration`)
- [x] **18A (`s18-simd-html`, `48f83ec`):** Zero-`unsafe` `std.simd` (`u8x32` + `boolx32.bitmask()`) HTML5 tokenizer/scanner + zero-clone tree builder — **1.33×–2.78×** faster (`script_style` **987 MB/s**, `text_heavy` **939 MB/s**, `attr_heavy` **393 MB/s**, `-41%` to `-70%` allocs, `-100%` buffer copies) at **1,792/1,792 (100%)** `html5lib`.
- [x] **18B (`s18-webidl-codegen`, `7b75055`):** Production build-time WebIDL → Blood binding generator (30 interfaces, 303 `HostMemberSpec`s / 196 JIT-direct eligible, packed `sequence<T>`, O(n) `record<K,V>`, zero-alloc `BufferSourceView`, `[CEReactions]`, `[Reflect]`, overload tables — generated 6,349-line module passes `blood check` + `0` lint).
- [x] **18T (`s18-blood-tools`, `1481ea1` + `aec012e`):** 100% pure-Blood `tools/dev/` workspace CLI, reflink worktree seeder, and parallel `PoolTasks` WPT runner (**2.01× faster** than Python `wpt_cli.py`, exact 42/42 & diff parity); retired all Python/Bash scripts under `scripts/`.

### Wave 2 (Completed on `s15-integration`!)
- [x] **18C (`s18-css-parallel`, `752b5ba`):** Zero-`unsafe` `u8x32` SIMD CSS tokenizer (**2.89×**, **318.8 MB/s**), Stylo `InvalidationSet` incremental restyle (**467.8×**, `5.04 µs`), zero-alloc attribute-aware sibling sharing (**2.34×**), full 2,000-node cascade (**1.58×**), and safe parallel restyle (`resolve_styles_parallel(...) needs { std.tasks.Tasks }`).
- [x] **18D (`s18-fragment-tree`, `9ee3684`):** Immutable, damage-tracked `FragmentTree` (`pkg/layout/fragment.blood`) with O(1) subtree reuse (**517.7×** headless geometry query, **118.2×** flex/grid/table incremental relayout, **73.4×** single-subtree relayout, **1.51×** full 500-box layout) + zero-paint `paint.Mode.HeadlessNoPaint` (**`1.34 ns`**, ~90,884× vs Full) & `HitTestOnly` (**2.35×**).

### Wave 3A (3/5 Merged on `s15-integration`, 2 Finalizing)
- [x] **18E (`s19-css-splice`, `6e90fda`):** **In-place CSS `RuleIndex` splicing** (`pkg/css/splice.blood`) — **68.6×–72.8×** faster sheet-mutation restyle (`2,286 µs → 31.4–33.3 µs` on 2,000-node DOM), 80-step randomized splice-vs-full-cascade fuzz parity (`100%` bit-exact), `0` lint, `474/474` `test-fast`.
- [ ] **19-Browser (In Flight — `s19-browser-wiring`):** Wire Sprint 18C `RuleIndex` invalidation + parallel CSS and Sprint 18D `layout.Cache`/`FragmentTree` + `paint.Mode.HeadlessNoPaint` directly into `pkg/browser/`.
- [x] **19-Harness (`s19-harness-wpt-unlock`, `7936890`):** Pure-Blood `tools/dev/` & `tools/wpt-runner/` standard WPT unlocks (`800×600` viewport, `AssertionError`/`fetch_json`, `<meta name="variant">`, `'use strict'`, `<link>`/`@import`/module fixtures) — **+36 official WPT files** (`dom/ranges` **65/65 100%**, `css-nesting` **26/26 100%**, `streams/writable` **15/15 100%**).
- [ ] **19-SIMD-WebCap (In Flight — `s19-simd-webcap`):** Zero-`unsafe` `std.simd` (`u8x32`) acceleration for WHATWG URL parsing, percent-encoding/decoding, and ASCII-fast-path charset/UTF-8 decoding in `pkg/web-cap/` (up to **14.03× / 24.8 GB/s** measured; finishing final WPT gate).

---

## Sprint 19 — Tier 0 + Tier 2: JS → Pure Safe Blood (`caps: []`) → LLVM `-O3` (`pkg/js-blood-aot`)

Primary architecture: **Tier 0** (world-class pure-Blood NaN-boxed Register VM + Lite Loop, 0 ms compile) + **Tier 2** (**JS → Pure Safe Blood (`caps: []`, zero `unsafe`) → LLVM `-O3` `cdylib` with BLAKE3-256 disk cache + static AOT mode**) — delivering full LLVM `-O3` + AVX2/NEON peak throughput with **zero hand-written assembly**, **zero W^X `mprotect` attack surface**, full cross-arch portability (x86-64, ARM64, Wasm), and **compile-time Blood safety/capability verification of every JIT-compiled JS function**:

- [x] **19T2 (`s19-blood-aot`, `0ca5fde`):** Built `pkg/js-blood-aot` — typed RegIR + verifier + structured `while` emitter (100% emitted modules pass `caps: []`, zero `unsafe`, `blood check`, `0` lint), BLAKE3-256 disk cache (**42 µs** lookup + **157 µs** `dlopen` warm reload!), live LLVM `-O3` proofs (`Float64Array` 100k SAXPY **33.9 µs / 5.9 GFLOP/s**, 1M shape-guarded slot loop **3.13 ms / 3.13 ns/iter**, `sum(10M)` **23.15 ms / 10×**, exact `DEOPT_AT(pc)` with preserved registers).
- [x] **19T2-Fast (`s19-tier2-fastcompile`, `8a62aa7`):** Persistent pre-warmed Tier-2 `BLOOD_DB` + `BLOOD_DAEMON=1` (**`754 ms → 152 ms` Dev / `224 ms` Peak** cold compile; `45 µs` warm cache + `155 µs` `dlopen`), `ModuleSpec` multi-fn batching, explicit `std.simd` (`f64x4`/`i32x4`), `RegChunk` lowerer — **beats Node v26.15.0 (V8) & Bun 1.4.4 (JSC) on 5/6 kernels** (`f64-dot-100k` **31.6× vs Node / 4.65× vs Bun**, `fib(35)` **2.21× / 1.16×**, `f64-saxpy-100k` **2.02× / 1.75×**, `loop-arith` **1.47× / 1.49×**, `prop-ic-poly` **1.51× / 1.08×**).
- [ ] **19B (In Flight — `s19-tier0-tier2-wire`):** Wire `pkg/js-blood-aot` onto Sprint 17C's 3-address Register VM IC feedback snapshots with off-thread background compilation, disk cache persistence, OSR loop entry, direct DOM `HostMember` fast-entries (Sprint 18B `HostMemberSpec`), **compiled linear + backtracking RegExp (with hot RegExp → Pure Safe Blood → LLVM `-O3` Tier-2 lowering)**, and continuous **6-mode Tier-0/Tier-2/GC lockstep parity CI** + **differential random-JS & `deep_nesting`/`deep_regexp` stack-overflow fuzzers** across Test262 + WPT + `tools/js-bench`.

---

## Sprint 20 — Unification, Pure-Blood Wasm, Single-Module IR, Headless Automation & Standalone `blood-js` Reorg

- [ ] **20A — Unify CSS & Migrate DOM Bindings to `pkg/webidl`:** Deduplicate `pkg/js/css_*.blood` (`38.7k` LoC) onto `pkg/css/` as single source of truth; expand `.idl` specs and replace hand-written DOM/Web API glue with generated `pkg/webidl` modules; split `vm.blood` & `es_builtins.blood`.
- [ ] **20B (In Flight — `s20-wasm-vm`) — Pure-Blood WebAssembly VM + Wasm SIMD (`pkg/wasm`):** Zero-`unsafe`, `caps: []` WebAssembly validator + interpreter + Wasm SIMD128 (and optional Tier-2 Wasm → Safe Blood → LLVM `-O3` lowering!).
- [ ] **20C (In Flight — `s20-single-module-ir`) — Single-Module LLVM IR + PGO + Linker Ordering + Real-World JS Corpus (`tools/dev` & `tools/js-bench`):**
  - **Single-Module LLVM IR + Tail-Dup + PGO Build Mode (`tools/dev`):** `blood build --emit ir` → `llvm-link` → `clang -O3` + PGO + `-mllvm -tail-dup-*` + `ld.lld --symbol-ordering-file` (`BLOOD_DIRECT_LD=0`). Eliminates Blood's 256-shard / 40-fn cross-shard inlining cap (proven **1.78× free Tier-0 interpreter speedup** in `v8-blood`, matching `node --jitless` at `1.00×`!) while packing hot functions contiguously to halve mapped code pages (`~12 MB → ~6 MB`).
  - **12-Library Real-World npm Benchmark & Differential Fuzzing Suite (`tools/js-bench`):** Track cold + warm throughput against Node/Bun on TypeScript, Acorn, Esprima, Prettier, Lodash, Marked, Immutable, Ramda, Handlebars, YAML, Underscore, and BigNumber, plus `deep_nesting`/`deep_regexp` SIGSEGV guard fuzzers.
- [ ] **20D — Headless Automation & AI-Agent Surface (`pkg/browser` / `tools/`):** Built-in **CDP**, **WebDriver BiDi**, **MCP server**, structured **Markdown/JSON extraction**, pausable/serializable confined VM snapshots, and one-page-per-process worker pooling on top of `paint.Mode.HeadlessNoPaint` + `caps: []` engine isolation.
- [ ] **20E — Decouple `pkg/js` → `pkg/web-runtime` & Extract Standalone `adonm/blood-js` Repo:**
  - **Step 1 (In-Repo Package Split):** Separate the pure ES2025 JS engine (`pkg/js`, ~69k LoC, dep: `regex` only, `caps: []`, zero `unsafe`) + Tier-2 compiler (`pkg/js-blood-aot`) + `tools/js-bench` from the ~100k LoC browser DOM/CSSOM/Web APIs layer (`pkg/web-runtime`), connecting via a clean `HostBridge` / `NativeRegistry` + `pkg/webidl` codegen boundary (zero `html`/`css`/`layout`/`xml` deps in `pkg/js`).
  - **Step 2 (Standalone Ecosystem Repo):** Once Wave 3B (`RegVM` ↔ Tier-2 + Tier-0 Turbo) and `HostBridge` stabilize, extract `pkg/js` + `pkg/js-blood-aot` + `pkg/wasm` + `tools/js-bench` + Test262 runner into standalone **`adonm/blood-js`** (reusable across CLIs, edge workers, plugin/AI sandboxes, and embedded scripting), consumed by `blood-web` as a pinned dependency (mirroring `vixen` → `blood-web`).
