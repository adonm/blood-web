# blood-web Roadmap

`blood-web` is a pure-Blood (**zero `unsafe`, zero FFI**, `caps: []` across 8/10 core packages) web-platform engine workspace.

Our twin north stars:
1. **Standards Conformance:** 90%+ WPT Round 2, 99%+ WPT Expanded, 99.9%+ TC39 Test262, 100% `html5lib` & WHATWG URL.
2. **Engine Speed & Maintainability:** Become the **fastest pure-safe JS engine on earth** (beating QuickJS, QuickJS-NG, Boa, Nova, Hermes, and V8 `--jitless` in pure `caps: []` Blood), then rival **V8 / JavaScriptCore / Zipp** via an **isolated, opt-in native JIT tier** (`pkg/js-jit`), backed by SIMD parsers, unified parallel CSS, incremental Fragment-Tree layout, and WebIDL-generated bindings.

---

## Completed Milestones

- [x] **v0.1–v0.12.0:** 10-package pure-Blood web stack (`html`, `css`, `layout`, `paint`, `js`, `webidl`, `web-cap`, `browser-ipc`, `web-storage`, `browser`), `100%` `html5lib` (`125.6 MB/s`), `100%` WHATWG URL, `99.934%` Test262-full, `97.6%` WPT Expanded (`1,118/1,145`), `83.9%` WPT Round 2 (`1,914/2,280`), `490/490` tests, `0` lint findings, `0` `unsafe`.
- [x] **Sprint 15 (`s15-integration`):**
  - Modularized `pkg/js` into 28 domain files + centralized `native_ids.blood` + promoted hot `Vm` fields.
  - Modularized `pkg/css` (9 files) and `pkg/layout` (11 files) + sparse table span tracks (`span-limits`) + hot-path speedups.
  - Built first-class workspace `tools/wpt-runner`, unified `scripts/wpt_cli.py` (`--smoke`, `--failing-from`, `--diff --fail-on-regression`), and upgraded toolchain to **Blood `0.0.23`** with **btrfs-reflink warm worktree cache seeding** (`2.85s` warm `--dev` builds, `0.18s` incremental no-op).

---

## Sprint 16 (In Flight) — WPT Round 2 90%+ Conformance Swarm

Five file-disjoint parallel tracks targeting **2,052+/2,280 (90%+)** WPT Round 2 with **0 regressions**:

- [ ] **16A (`s16-cssom-cascade`):** `cssom` + `css-cascade` + `css-nesting` (`getComputedStyle-insets-*`, `@scope` + `@import`, `CSSStyleSheet`/constructable/`adoptedStyleSheets`, `CSSStyleDeclaration` shorthands, selector serialization).
- [ ] **16B (`s16-ce-shadow`):** `custom-elements` + `shadow-dom` + Expanded `dom/ranges` (reaction queue & upgrade order, scoped `CustomElementRegistry`, `ElementInternals`, declarative shadow DOM, `slotchange`, geometry/hit-testing across shadow boundaries).
- [ ] **16C (`s16-dom-events-apis`):** `dom/nodes` (`moveBefore/*`, `NodeList`, `characterSet`, `processing-instruction`, `insertion-removing-steps`) + `dom/events` + Web APIs (`WebCrypto`, `Fetch`, `Streams`, `innerText`, `structuredClone`) + Expanded `encoding`/`atob`/`global-attributes`.
- [ ] **16D (`s16-observers-geom`):** `intersection-observer` (`v2/*` occlusion/rootBounds, scroll/rootMargin/zoom/iframe) + `resize-observer` (pushing toward `34/34`).
- [ ] **16E (`s16-anim-layout`):** `css-animations` + `css-transitions` + `css-container-queries` + `css-tables` + `css-position` + Expanded CSS (`css-color`, `css-flexbox`, `css-grid`, `css-values`).

---

## Sprint 17 — Fastest Pure-Safe JS Engine (`pkg/js`, Target: Beat QuickJS & V8 `--jitless`)

Applying lessons from **Zipp**, **Ladybird LibJS**, **QuickJS**, **Nova**, **JavaScriptCore**, and **Blood `0.0.23`** zero-`unsafe` primitives:

### Wave 1 (In Flight — File-Disjoint from Sprint 16)
- [ ] **17A (`s17-bench-pgo`):**
  - Canonical JS + DOM micro/macro benchmark suite (`tools/js-bench/` + `scripts/bench_js.py`) with paired, counterbalanced timing against `node` (V8), `bun` (JSC), `deno`, and `qjs` when installed.
  - `--pgo` (`--pgo-gen` / `--pgo-use`) and `--lto thin` build modes in `scripts/dev.sh` + `blood bench` / `@budget(max_heap_allocs: 0)` regression gates.
- [ ] **17B (`s17-vm-hotpath`):**
  - Outline all `@cold @inline(never)` exception-unwind and slow paths out of `run_chunk_from` in `pkg/js/vm.blood` to shrink loop I-cache footprint and improve register allocation.
  - Apply `@overflow(wrap)` to hot VM dispatch/index/arithmetic helpers; eliminate hidden `.lookup()` / `.get_str()` clones on hot paths using Blood's zero-copy `get_view` / `get_view_str` / `view str`.
  - Compact per-site IC table (allocate IC metadata only for IC-bearing ops instead of 4 `Vec<u32>` entries per instruction) + **polymorphic (2–4 shape)**, **prototype-chain**, and **call/method ICs** with per-prototype watchpoints.
  - Split cold `Object` fields (`url_params`, `date_ms`, `headers_id`, `data_view`, `prop_meta`, exotic proto overrides) out of hot `Object` into keyed side-tables (Nova pattern) + `@derive(std.SoA)` where profitable.
  - **Cons rope strings** (O(1) `+` concat with lazy flatten, killing O(n^2) string building).
  - **Interleaved allocation-triggered GC safepoints** + **non-moving generational nursery** (exploiting stable `u32` handles).

### Wave 2 (Immediately After Sprint 16 Merge)
- [ ] **17C (`s17-nanbox-regvm`):**
  - **8-byte NaN-boxed `u64` `Value` + immediate `i32` (SMI)** via zero-`unsafe` `std.f64.to_bits` / `std.f64.from_bits` (cutting `Value` size in half from 16B+ `enum` to 8B across stack, object slots, arrays, and constants).
  - **Interned `AtomId(u32)` property & identifier keys** (QuickJS/Zipp pattern — replacing `Map<str, u32>` hashing in `Shape`, `Env`, and opcodes with `u32` IDs + slot-indexed lexical `Env`s).
  - **Explicit-frame 3-address Register VM** (`Vec<u64>` register file + structured `Instr` enum ready for JIT consumption) + **Zipp-style second "lite" `@overflow(wrap)` hot-loop interpreter** for arithmetic/locals/IC-hit loads/direct calls.
  - **Pre-built VM startup heap snapshot** (`bind.Pack`, Lightpanda/V8 pattern) for near-instant tab & WPT cold start.

---

## Sprint 18 — Whole-Engine Performance, SIMD & Maintainability

### Wave 1 (In Flight — File-Disjoint from Sprint 16)
- [ ] **18A (`s18-simd-html`):** Zero-`unsafe` `std.simd` (`u8x32` + `boolx32.bitmask()`) accelerated HTML5 tokenizer/scanner in `pkg/html/` (pushing throughput well beyond `125.6 MB/s`) with `100%` `html5lib` conformance + `blood bench` proof.
- [ ] **18B (`s18-webidl-codegen`):** Upgrade `pkg/webidl/` (`codegen.blood`, `parser.blood`, `specs.blood`) into a full build-time Blood binding generator: branded receiver checks, fast packed sequence & record conversions (Ladybird `#19912`), overload dispatch, `[CEReactions]` hooks, and `HostMember` fast-entry metadata.
- [ ] **18T (`s18-blood-tools`):** Move ALL workspace scripts and tools (`scripts/dev.sh`, `scripts/wpt_cli.py`, and benchmark orchestration) to 100% pure Blood under `tools/dev/` + `tools/js-bench/` + `tools/wpt-runner/` (parallel `PoolTasks` WPT orchestrator, worktree + btrfs-reflink cache seeder, `--pgo`/`--dev`/`--fast`/`--release` builds, `lint-changed`, `verify`), retiring Python/Bash scripts cleanly once integrated.

### Wave 2 (After Sprint 16 Merge)
- [ ] **18C (`s18-css-unify-parallel`):**
  - Unify `pkg/js/css_*.blood` (`33.8k` LoC) onto `pkg/css/` as the single source of truth for CSS parsing, cascade, values, and computed styles.
  - Add Stylo-style **invalidation sets**, **sibling style sharing**, and **safe parallel restyle** via Blood's `std.tasks.par_for_chunks_mut` + `std.simd` CSS/JS lexers.
- [ ] **18D (`s18-fragment-tree`):**
  - Separate persistent Box Tree from an **immutable, damage-tracked Fragment Tree** (Servo / LayoutNG / Moli pattern) in `pkg/layout/` so DOM reads only re-layout dirty subtrees.
  - Zero-paint headless mode (Lightpanda pattern) + modularize remaining JS monoliths (`vm.blood` and `es_builtins.blood`) and migrate DOM bindings to generated `pkg/webidl` glue.

---

## Sprint 19 — Opt-In Native JIT Tier (`pkg/js-jit`, Target: Rival V8 / JSC / Zipp)

Keeping `pkg/js` **100% pure Blood (`caps: []`, zero `unsafe`, zero FFI)** while enabling V8-class peak speed for native browsers (`vixen`) and benchmarks via a separate opt-in package:

- [ ] **19A — Executable Memory Capability & Assembler (`pkg/js-jit`):** Explicit capability-gated W^X code buffer service + clean x86-64 & ARM64 macro-assembler emitting from Blood.
- [ ] **19B — Single CFG+SSA Optimizing JIT (Ladybird `libjs_jit` + Zipp Design):**
  - No baseline tier and **no Sea of Nodes** (V8 itself replaced Sea of Nodes with CFG+SSA Turboshaft in 2025).
  - Off-thread snapshot compilation driven by Register VM IC feedback vectors: **OSR loop entry**, **int32/f64 unboxing**, **SROA scalar replacement**, **monomorphic/polymorphic inlined property & call guards**, and **exact frame-state deoptimization** back to the explicit register frame.
- [ ] **19C — Direct DOM `HostMember` JIT Entries & Lockstep Parity CI:**
  - Call simple DOM getters/setters/methods directly from JIT code with inline receiver class-ID range checks (Ladybird `#19821`).
  - Continuous lockstep **interpreter-vs-JIT parity gate** across Test262 + WPT + canonical JS/DOM benchmarks (`blood profile --against`).
