# blood-web Roadmap

`blood-web` is a pure-Blood (**zero `unsafe`**, `9/13` core packages strictly `caps: []`, single audited `dl_loader` FFI boundary in `pkg/js-blood-aot`, **`352k` LoC verified `13/13 PASS` by `blood-web-dev audit-safety`**) web-platform engine workspace.

Our twin north stars:
1. **Standards Conformance:** 97%+ WPT Round 2 (**97.1%**, `2,213/2,280`, target 98%+), 99%+ WPT Expanded (currently **98.3%**, `1,126/1,145`, `100.0%` subtests), 99.9%+ TC39 Test262, 100% `html5lib` & WHATWG URL.
2. **Engine Speed & Maintainability:** Become the **fastest pure-safe JS engine on earth** (matching or beating QuickJS, QuickJS-NG, Boa, Nova, Hermes, and V8 `--jitless` at `1.00×` in pure `caps: []` Blood), then rival **V8 / JavaScriptCore / Bun** via **Tier 0 + Tier 2** (`pkg/js` Register VM + `pkg/js-blood-aot` JS → Pure Safe Blood `caps: []` → LLVM `-O3`), backed by SIMD parsers, unified parallel CSS, incremental Fragment-Tree layout, WebIDL-generated bindings, and an agent-native headless automation surface.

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

### Wave 3B & 4B & 5A (Completed on `s15-integration`!)
- [x] **17D-core (`s19-tier0-tier2-wire`, `2a7e7d2`):** Exhaustive 256-arm `u8` threaded opcode dispatch (`op_tags`/`op_data`, zero `_` wildcard), hot-loop `mut [NanVal]` slice window, zero-frame `numeric_leaf`, `@inline(always)` NaN/heap/IC helpers, `MAX_PARSE_DEPTH = 256` `RangeError` guard, and `blood-single-pgo` (`loop-arith` **10.4×**, `proto-method-hot` **21.6×**, `typedarray-math` **6.8×**, `array-push-sum` **5.7×**).
- [x] **17D-v2 (`s17d-tier0-turbo-v2`, `7dff5e9`):** Flat contiguous 8-slot inline word pool (`0` per-object `Vec` mallocs), `std.SecureMap` HashDoS hardening across script-controlled maps, 4-way watched transition ICs + lazy `Shape.enum_keys`, zero-frame `inline_leaf`, dense `Array.copy_within`, `std.simd.u8x32` RegExp scanner, and sticky-mark-bit minor GC (**13/13** interleaved ABBA faster than `2a7e7d2`).
- [x] **17D-String (`s20-js-string-rope-100x`, `da86264`):** Fixed `JumpIfFalseKeep`/`JumpIfTrueKeep` RegVM demotion bug + O(1) ASCII `charCodeAt`/`s[i]`/`slice`/`indexOf`, zero-clone string views, 128-entry ASCII single-char intern table, O(1) in-place rope flattening, `@budget(max_heap_allocs: 0)` hot string lexer — **`rw-template` ~223× (`4,556 → 20.42 ms`)**, **`rw-js-lexer` ~154×**, **`rw-markdown` ~62×**, **`rw-yaml-ini` ~44×** (`ALL_CORRECT=1`).
- [ ] **17D-Remaining:** Lazy per-function bytecode compilation & prebuilt VM startup heap snapshot (`bind.Pack`).

---

## Sprint 18 — Whole-Engine Performance, SIMD & Maintainability (Completed on `s15-integration`!)

### Wave 1–5 (All Completed on `s15-integration`!)
- [x] **18A + 20-HTML (`48f83ec`, `733471e`):** Zero-`unsafe` `std.simd.u8x32` HTML5 tokenizer (**922.6 MB/s** `script_style`, **902.7 MB/s** `text_heavy`, **351.3 MB/s** `attrs_heavy`, **180.0 MB/s** 100KB full parse), incremental chunked `StreamingParser` (**143.0 MB/s**, 1-byte/mid-UTF-8 bit-exact parity), and Declarative Shadow DOM (`ShadowRootMeta`).
- [x] **18B + 20A-WebIDL (`7b75055`, `a32d925`):** Build-time WebIDL → Blood binding generator expanded to **79 interfaces + `WebAssembly` namespace**, **784 `HostBridgeRegistry` members** (**519 JIT-direct**, **320 pure fast getters**, **99 `node_projection`**), `0.80 ms` parse / `2.94 ms` 1 MB zero-lint Blood codegen.
- [x] **18T (`1481ea1`, `aec012e`, `ea0061f`, `4ef4ac8`):** 100% pure-Blood `tools/dev/` CLI (`wpt`, `worktree`, `audit-safety` 13/13 PASS across `339k` LoC, `bench-all`, VM-first `test-changed`, native Blood `pbt` runner with `--all-reaching` & `--skip-tag slow-aot`).
- [x] **18C + 18E + 20A-CSS + 20-CSS-SIMD (`752b5ba`, `6e90fda`, `d3beae1`, `f101616`, `17beedb`):** `std.simd.u8x32` CSS tokenizer (**227.5 MB/s**), single-pass `@layer`/`@media`/`@supports`/`@container`, 256-bit counting `AncestorBloom` (**11.8×** faster descendant restyle), Stylo `InvalidationSet` (**467.8×**), in-place `RuleIndex` splice (**68.6×–72.8×**), canonical CSSOM `DeclBlock`/shorthand/selector serializer & `@property` registry (`908.8 ns`).
- [x] **18D + 20-Layout (`9ee3684`, `3d4761c`):** Immutable `FragmentTree` + O(dirty_path) `IncrementalLayoutState` (**110.1×** faster 1,000-node relayout: `1.32 ms → 12.0 µs`, 0-ULP bit-exact), CSS Grid Subgrid, and CSS Anchor Positioning Level 1 (`~813 ns/anchor`, `flip-block`/`flip-inline`).
- [x] **20-Paint (`bcfec7a`):** Pure-safe `std.simd` RGBA span rasterizer (**21.3 GB/s / 12.61×** blend, **3,657 FPS** 720p full-frame), 64×64 incremental damage-rect `TileCache` (**11.17 µs / 179.3× vs scalar**, `99.2%` tile reuse), and direct `FragmentTree` → `DisplayList` (`@budget(max_heap_allocs: 0)` `HeadlessNoPaint`).
- [x] **19-Browser + 20-Browser/Auto (`01683f2`, `e05aea7`):** Wired `IncrementalLayoutState` + `RuleIndex` splice + `HeadlessNoPaint` end-to-end into `pkg/browser` (**40.1×** 1,000-node inline mutation `25.9 µs`, **30.8×** rule splice `33.7 µs`) & `pkg/automation` (**55.7×** CDP style mutation `56.7 µs`).
- [x] **19-Harness + 20-WPT (`7936890`, `aea7d67`, `7ce525f`, `5aaa200`):** Pure-Blood WPT harness + zero-regression sweeps pushing **WPT Round 2 to `97.1%` (`2,213/2,280`, +54 files in Wave 5E)** and **WPT Expanded to `98.3%` (`1,126/1,145`, `100.0%` subtests)** with `0` regressions (`566/566` workspace tests).
- [x] **19-SIMD-WebCap + 20-URL/Net (`2ae1241`) & 20-Storage/IPC (`bce4814`):** `std.simd.u8x32` WHATWG URL (**666.9 MB/s / 98.9 ns/URL**), percent-encode (**361.8 MB/s**), `UrlPattern` (**249.2 ns/match**), RFC 9111 `HttpCache`, Fetch CORS & CSP3 (`pkg/web-cap`, `caps: []`); cyclic binary structured-clone (**1.56M/s**), IDB `KeyRange`/secondary index (**1.53M/s**), `StorageQuotaManager`, and BLAKE3 constant-time `OriginCapToken` SPSC `IpcRingBuffer` (**6.73M frames/s**).

---

## Sprint 19 — Tier 0 + Tier 2: JS → Pure Safe Blood (`caps: []`) → LLVM `-O3` (`pkg/js-blood-aot`)

Primary architecture: **Tier 0** (world-class pure-Blood NaN-boxed Register VM + Lite Loop, 0 ms compile) + **Tier 2** (**JS → Pure Safe Blood (`caps: []`, zero `unsafe`) → LLVM `-O3` `cdylib` with BLAKE3-256 disk cache + static AOT mode**) — delivering full LLVM `-O3` + AVX2/NEON peak throughput with **zero hand-written assembly**, **zero W^X `mprotect` attack surface**, full cross-arch portability (x86-64, ARM64, Wasm), and **compile-time Blood safety/capability verification of every JIT-compiled JS function**:

- [x] **19T2 (`0ca5fde`) & 19T2-Fast (`8a62aa7`):** Typed RegIR + verifier + structured `while` emitter (`caps: []`, zero `unsafe`, `0` lint), persistent `BLOOD_DB` + `BLOOD_DAEMON=1` (**152 ms** Dev / **224 ms** Peak cold compile; **45 µs** BLAKE3 disk cache + **155 µs** `dlopen`), `std.simd` (`f64x4`/`i32x4`).
- [x] **19B-1 & 19B-2 & 19B-3 (`2a7e7d2`, `48bc25a`, `29516b6`):** Live inverted-dep Tier-0 RegVM ↔ Tier-2 `Tier2Engine` wired into `pkg/js-blood-aot` and `tools/js-bench --tier2` — **8/8 real-JS kernels promoted with 100% bit-exact parity & live mid-loop deopt** (`fib-rec` **0.40 ms** vs Node `1.02 ms`, `loop-arith` **0.33 ms** vs Node `0.75 ms`, `prop-ic-mono` **0.47 ms** vs Node `0.81 ms`, `prop-ic-poly` **0.47 ms** vs Node `0.88 ms`, `typedarray-math` **0.22 ms**, `proto-method-hot` **0.31 ms**, `array-push-sum` **0.24 ms** beats Node `0.25 ms`, `matrix-dot-simd` **0.28 ms**), plus **50/50** differential fuzzer (`Tier-0 == Tier-2 == Node`, `13` live deopts, `3/3` stack safety).
- [x] **19B-4 (`50afe76`):** Expanded live Tier-2 lowering to 4 real-world kernels with 100% lockstep parity & verified mid-loop live deopts (`Map.prototype.get` mutation & non-ASCII `GuardAscii`): `map-set-heavy` (**0.42 ms** / **9.94×**, **2.5× faster than Node**), `string-concat-rope` (**0.20 ms** / **13.07×**, **3.5× faster than Node**), `rw-matrix-simd` (**0.66 ms** / **49.71×**), and `charcode-scan` (**0.54 ms** / **8.72×** over `17D-String` Tier-0). Remaining: off-thread background compilation & direct `HostMember` Tier-2 fast entries.

---

## Sprint 20 — Pure-Blood Wasm, Single-Module IR, Headless Automation & Core Unification

- [x] **20A-Prep (`a32d925`, `d3beae1`):** Canonical `pkg/css` CSSOM `DeclBlock`/`@property`/`RuleIndex` splice API + 79-interface `pkg/webidl` `HostBridgeRegistry` codegen ready for `pkg/js` deduplication.
- [x] **20B (`580b937`, `d71366b`):** Pure-Blood `caps: []` zero-`unsafe` WebAssembly 1.0 + SIMD128 VM (`pkg/wasm`, ~525M instrs/s) **plus Wasm → Pure Safe Blood (`caps: []`, zero `unsafe`, `0` lint) → LLVM `-O3` AOT compiler (`36.7×–899.8×` speedup: `sum(1M)` 899.8×, `sort256` 173.6×, `simd_dot_100k` 168.1×, `fib(28)` 103.2×)** and `WebAssembly` JS host bridge.
- [x] **20C (`48bc25a`):** Single-module LLVM IR + 2-stage PGO + tail-dup + `ld.lld --symbol-ordering-file` (`--single`, `--single-pgo`), 8 real-world JS app workloads (`--realworld`), and seeded differential random-JS fuzzer (`--fuzz --fuzz-node`).
- [x] **20D (`30e8d5f`, `e05aea7`):** Pure-Blood headless automation (`pkg/automation`: `SessionPool`, CDP, WebDriver BiDi, 11-tool MCP server, Markdown/A11y/JSON extraction on `HeadlessNoPaint` + `FragmentTree` + incremental relayout).
- [x] **20E-Step1 (`e10bd56`, `a40a56b`, `646fcff` + Tier-1 stdlib/cache):** Split pure ES2025 JS engine (`pkg/js`, `caps: []`, `deps: [regex, cache]` only) from ~108.7k LoC DOM/CSSOM/Web APIs layer (`pkg/web-runtime`) across `js.HostBridge`; migrated `pkg/js` onto Blood stdlib/packages (`std.bigint.BigInt`, `std.sort.sort_by_key` + iterative stable merge sort, `std.utf16` SIMD, `std.enc` zero-copy base64/hex, `std.json.Doc`/`push_str`, `cache.Lru` 256-entry pooled RegExp cache) — **123/123 `pkg/js` tests**, `21/21` `js-bench` `ALL_CORRECT=1` (**4.53×** of Node v26 V8 JIT canonical Tier-0; **`json-roundtrip` 2.57 ms beats Node V8 3.10 ms**); integrated `anveld-dev/bandage` (`bandage.toml` + `bandage-baseline.json` + `tools/dev` `quality`/`quality-audit`) enforcing zero `pkg/js` DOM leakage and `new-access = "error"`.
- [ ] **20E-Step2 — Standalone `adonm/blood-js`, `SandboxHost`, Zero-Import `wasm32` & CSSOM/WebIDL Unification (`P10`, `C09`):**
  - **20E-2A (`SandboxHost` & `wasm32`, `P10`):** Add `SandboxHost` (`maxSteps`, `maxMemoryBytes`, `deadline_ms`, virtual clock/PRNG, capability table, structured `SandboxTrap`), split wasm-safe `aot_core` from native `dl_loader` in `pkg/js-blood-aot`, extract `adonm/blood-js` (`pkg/js` + `pkg/js-blood-aot` + `pkg/wasm` + `tools/js-bench` + Test262), and ship zero-import `wasm32-unknown-unknown` `cdylib` (`-z stack-size=8388608`, `wasm-opt -Os --all-features`, `core <= 220 KB` / `standard <= 450 KB` raw) with scalar multi-value + zero-copy linear-memory TypedArray ABI.
  - **20E-2B (Single-Source `pkg/css` Property DB & `tools/webgen` WebIDL Codegen, `C09`):** Move CSS property metadata/shorthands/values/cascade onto `pkg/css` (`properties.json` + `DeclBlock` + `PropertyRegistry`) and wire `pkg/webidl/codegen.blood` via `tools/webgen` for native IDs, per-domain dispatch, prototypes, coercion, and `[Reflect]` — net-reducing **`-30k to -40k` LoC** in `pkg/web-runtime` and cutting `blood check pkg/web-runtime` to `<=35–50s`.

---

## Sprint 21 — Agent-Native Automation, Standalone Headless CLI, VM-First PBT & High-Leverage Acceleration (20-Dossier Synthesis)

Synthesized from 20 practical + academic research dossiers (`/tmp/opencode/ds-research/{P01..P10,C01..C09,Q01}.md`) covering every remaining conformance and performance bottleneck:

- [x] **21-PBT-Core (`e510efc`, `674fe5e`, `4ef4ac8`):** VM-first `blood-web-dev test-changed` & `blood-web-dev pbt` CLI (`--engine vm --tag pbt`, 7 pure non-JS packages in **22s** warm, `pbt` in **4s**) + **29 Blood-native `@tag("pbt")` `(seed: u64, mut t: std.Tape)` VM-lane oracle suites** across `html`, `css`, `layout`, `paint`, `web-cap`, `wasm`, `webidl`, `browser-ipc`, and `web-storage` (`9,568+` `--fuzz 3s` trials).
- [x] **21-PBT-JS (`e239be5`):** **5 Blood-native `--engine vm` `@tag("pbt")` differential suites** in `pkg/js/pbt_tests.blood` (`34` total workspace-wide).
- [x] **21A (`bd2730d`) — Agent-Native Diff Snapshots, Monotonic Refs, Occlusion Refusal & Visual `browser_audit` (`pkg/automation`).**
- [x] **21B (`4415053`) — Standalone `tools/blood-headless` CLI & Drop-In Playwright/Puppeteer BiDi/CDP/MCP Server.**
- [ ] **21C-1 — Immediate Surgical Acceleration Wave (100.00% Test262 + 2–5× Tier-0 & 5–8× DOM Surge):**
  - **100.00% TC39 Test262 (`C08`, final 15/25,000):** Remove extra `.Await` in async-generator `yield*` (`bytecode.blood:10428-10530`), add `GlobalDeclarationInstantiation` preflight to `Chunk`/`run_chunk` (separating Script `deletable=false` from `eval` `deletable=true`), fast single-pass `uri_decode`, plus Test262 runner fixes (`newline=""`, already-detached `ArrayBuffer` check, real Script `$262.evalScript`, 500M step budget).
  - **Mutator & Microtask Blitz (`P06`, `P01`, `P03`):** Replace O(n²) `try_remove(0)` in `drain_microtasks_es` with O(1) ring queue; share immutable closure templates on `Chunk` (stop cloning `source_text`/`params` per closure & remove `mark_nursery_dirty()` kill switch); use `std.bytes.load_u64_le`/`store_u64_le` for Float64 TypedArray `GetElemR`/`SetElemR`; add `StrId→AtomId` memo, `SetElemR` string fast path, and dictionary mode (~24 keys / 4 deletes) fixing O(k²) shape explosion in `rw-vdom-diff`.
  - **Zero-Park `HostBridge` & Per-Element Computed-Style Cache (`P08`, `C04`):** Add primitive coercion fast paths in `dom_to_string_vm`/`dom_to_number_vm` (eliminating per-call `WebState.empty()` + `Arena.new()`), per-element `(node, pseudo, style_epoch)` computed-style cache + `RuleIndex` bucket lookups, remove O(P²) `css_snapshot_prop_for_transition` from getters, and O(1) bitmask `revert`/`revert-layer` rollback — projected **5–8×** on `dom-create-query` (`7.8 ms → ~1.4–2.5 ms`) and **10–50×** on WPT style suites (clearing 5 WPT timeouts).
  - **Surgical WPT Wins (`C03`, `C04`, `C06`, `C07`):** Remove own `length` from `make_static_node_list` + combined numeric `Array.prototype.indexOf` fast path (+6 WPT), preserve `<script>` attrs in WPT `prepare_html` (+1), reject `opacity: auto` & preserve unclamped `lch`/`oklch` L (+2), `flex: 0` → `0 1 0px` (+1), empty `FormData` `--boundary--\r\n` (+1), `fn_realm_global` `\0ctor_realm` (+2), raise WPT fuel for TurboSHAKE/KT12 (+2).
- [ ] **21C-2 — Pure-Safe JS Tier-0.5, Inline/Sliced Strings, `ChainIc`, Snapshots & General Tier-2 AOT (`P01`–`P07`):**
  - **`num_loop` & `RecLeaf` (`P01`):** Stack `[i64; 64]`/`[f64; 64]` micro-op sub-interpreter with `std.mem.take`-borrowed TypedArray slices, `i64 → f64` widening, exact-PC bailout (3–8× on numeric/TypedArray loops), plus `RecLeaf` zero-frame small-int recursion (5–8× on `fib-rec`).
  - **`cb_fast` & Powersort (`P02`):** Shared `<=32`-op `CbFastPlan` on `[u64; 16]` with 2-shape local PIC wired into Array HOFs & `CallVar1SubRI` object-arg sites + decorate-sort-undecorate Powersort (**2–4×** on `rw-lodash-pipe`).
  - **Unified `ChainIc`, `EnumCache` & Bulk Spread (`P03`):** Per-way 4-way property IC + 64→4,096-entry 2-way `ChainCache` + `CHAIN_MISSING` (removing global `proto_epoch` thrash) + `EnumCache` + plain-shape bulk `{...obj}` copy.
  - **Inline-6B & `SlicedString`, Direct JSON & RegExp Prefilters (`P07`):** NaN-boxed `<=6B` immediate ASCII strings + zero-copy `SlicedString`, shape-predictive direct `JsonParser` + SWAR/SIMD stringify, required-literal `std.simd.u8x32` RegExp prefilters + lazy match metadata (**2–3.5×** on `rw-js-lexer`/`rw-yaml-ini`/`rw-template`/`regex-scan`).
  - **Watermark Bump Nursery & Linear Ephemerons (`P06`):** Uniform young-generation flags & write barriers across objects/arrays/promises/maps/sets, O(1) nursery reset, inline first-reaction `Promise` arena, Hayes/sfink linear ephemeron table + budgeted incremental `gc_step`.
  - **`BJSS` v1 / `bind.Pack` Snapshots, Lazy PreParser & `fdlibm` (`P05`):** Checksummed 64-byte header + CRC32C section container for ≥10× faster VM startup (`bind.Pack`) and quiescent resumable execution snapshots; conservative PreParser lazy compilation; pure-Blood `fdlibm` cross-arch `Math.*`.
  - **General CFG-SSA Tier-2 AOT (`pkg/js-blood-aot`, `P04`):** Immutable Tier-0 IC feedback snapshot → CFG-SSA `T2IR` with `deopt_id` frame states → `AV` widening/narrowing range analysis → Partial Escape Analysis (PEA) scalar replacement → loop/SLP `std.simd.{f64x4, i32x4, u8x32}` vectorization → off-thread compilation & canonical-header OSR.
- [ ] **21D — Kernel-Sealed Per-Document Process Sandboxing & Sealed `memfd` IPC (`P09`, `pkg/browser` + `pkg/browser-ipc`):**
  - Pure `browser-ipc` contracts (`sandbox.blood` `SandboxPlan` + seccomp-BPF builder, `shm_ring.blood` authenticated binary SPSC ring with monotonic seq/nonce/epoch BLAKE3 `OriginCapToken`); fail-closed `PR_SET_NO_NEW_PRIVS` → Landlock empty FS/TCP + ABI-6 IPC → cgroup v2 → ~40-syscall `seccomp-bpf` allowlist → `close_range`; sealed `memfd` SPSC rings over `std.SharedRwPin` + `eventfd` + `F_SEAL_WRITE` display-list/RGBA blobs; move SOP/CORS/CSP3/cookies/storage authority exclusively into broker.
  - **Hemoglobin-Informed Architecture Principles:** Keep the entire page engine strictly `caps: []` (bytes in, typed protocol messages out); browser process trusts no page message and validates every origin/CORS/cookie/storage boundary; enforce strict *never-trap-on-input* bounds across HTML/CSS/JS/Wasm/font/image/PDF parsers; use `std.mem.replace` zero-copy lending across engine↔Wasm↔paint↔storage boundaries; version every on-disk binary format with backward-compatibility fixture tests (`kept_tests`).
- [ ] **21E — `adonm/blood-js` Engine Cutover (Waves 1–3 Shipped, Wave 4 In Progress):**
  - `adonm/blood-js` (`pkg/web_js`, `pkg/wasm`, `pkg/wasm_js`, `pkg/js_blood_aot`) is extracted and has shipped **40,839/40,839 (100%)** ES2025-core, **4,628/4,628 (100%)** TC39 Temporal, **1,296/1,296 (100%)** non-Temporal ECMA-402 Intl, **64/64 (100%)** ShadowRealm, **511/511 (100%)** Atomics/SAB, **1,757/1,760** ES Modules + TLA + import attributes, Wasm tail calls / extended-const / multi-memory, and live `wasm_js` re-entrancy.
  - Wave 4 in `blood-js` adds Intl↔Temporal integration, real `.stack` + `Error.prepareStackTrace`, zero-copy Wasm memory lending, `HostBridge` GC/zero-park overhaul, and Annex B closure — preparing `blood-web`'s `pkg/web-runtime` for a clean zero-park cutover onto `adonm/blood-js`.

---

## Sprint 22 — 99%+ WPT Round 2 & 99.5%+ WPT Expanded Conformance Push (`C01`–`C07`)

- [ ] **22A — Resumable `pkg/html` `ParseSession` + `dom_parser_driver` (`C01` + `C02`, +23 WPT Round 2):**
  - Pure pull-based `ParseSession` (`ParseStep::{NeedElement, RunScript, Done}` + `ParseEffect` tape, keeping `pkg/html` `caps: []` zero-dep) driving synchronous parser Custom Element construction (attrs *after* constructor, fallback `HTMLUnknownElement`, microtask checkpoints at `vm.call_depth == 0`), start-tag Declarative Shadow DOM, re-entrant `document.write`, dynamic `window.customElements` per-document registries, `referenceTarget` events/labels, `currentScript`, and flat-tree `caretPositionFromPoint`.
- [ ] **22B — Layout & Sizing Precision (`C05`, +19 WPT: 6 Round 2 + 13 Expanded):**
  - TablesNG 2-pass percentage cell sizing, unified rowspan/table-height redistribution, and inline-table baseline alignment; nested inline-size container queries + collapsed-text abspos relayout + `SVGLength`/SMIL; Flexbox replaced-image stretch + CSS Align 3 `flow-start`/`flow-end` computed serialization; Grid 3 §3.1.1/§3.3.1 intrinsic `repeat(auto-fit, ...)` serialization; root scrollbar gutter deduction for `vw`/`dvw`.
- [ ] **22C — IOv2, DOM `moveBefore`, HTML Processing Instructions, Encoding & Platform Completeness (`C03`, `C04`, `C06`, `C07`, +25 WPT):**
  - IOv2 effective-transform + animated-occluder + Gap Decorations geometry; composed-path single-activation-behavior & recursive fully-active iframe navigation; generation-based `HTMLLinkElement` loader; `@position-try` after-change transitions & offscreen iframe animations; `moveBefore` form-owner & minimal Navigation API; HTML tokenizer PI states + XML Char validation; WHATWG Encoding canonical label table & HTTP `Content-Language`; `[SecureContext]` gating & complete Structured Clone registry (`FileList`, `ImageData`, `ImageBitmap`, `OffscreenCanvas`).
- [ ] **22D — Cross-Repo `anveld-dev/bandage` Governance (`Q01`):**
  - Roll out `bandage.toml` + `bandage-baseline.json` + CI `quality`/`audit` gate across `blood-web`, `vixen`, `duckblood`, `bloodgate`, and all related Blood packages under `/var/home/adonm/dev/`, ratcheting dead code, complexity, and duplication down every sprint.

---

## Sprint 23 — Optional Desktop Shell, Accessibility & Pure-Blood Typography/Media (Future)

- [ ] Isolated window-host process model (Linux Wayland/X11 via `blood-wayland-shm` with engine-rendered chrome, D-Bus screen-reader accessibility bridge, and zero-trust window protocol).
- [ ] Pure-Blood OpenType font shaper/rasterizer (`blood-woff`, `blood-font-raster`), PDF viewer/exporter, and optional WebRTC media/data-channel stack.
