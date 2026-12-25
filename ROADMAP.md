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

### Wave 2 (In Flight — `s17-nanbox-regvm`)
- [ ] **17C (`s17-nanbox-regvm`):**
  - **8-byte NaN-boxed `u64` `Value` + immediate `i32` (SMI)** via zero-`unsafe` `std.f64.to_bits` / `std.f64.from_bits` (cutting `Value` size in half from 16B+ `enum` to 8B across stack, object slots, arrays, and constants).
  - **Interned `AtomId(u32)` property & identifier keys** (QuickJS/Zipp pattern — replacing `Map<str, u32>` hashing in `Shape`, `Env`, and opcodes with `u32` IDs + slot-indexed lexical `Env`s).
  - **Explicit-frame 3-address Register VM** (`Vec<u64>` register file + structured `Instr` enum ready for JIT consumption) + **Zipp-style second "lite" `@overflow(wrap)` hot-loop interpreter** for arithmetic/locals/IC-hit loads/direct calls.
  - **Pre-built VM startup heap snapshot** (`bind.Pack`, Lightpanda/V8 pattern) for near-instant tab & WPT cold start.

---

## Sprint 18 — Whole-Engine Performance, SIMD & Maintainability

### Wave 1 (Completed on `s15-integration`)
- [x] **18A (`s18-simd-html`, `48f83ec`):** Zero-`unsafe` `std.simd` (`u8x32` + `boolx32.bitmask()`) HTML5 tokenizer/scanner + zero-clone tree builder — **1.33×–2.78×** faster (`script_style` **987 MB/s**, `text_heavy` **939 MB/s**, `attr_heavy` **393 MB/s**, `-41%` to `-70%` allocs, `-100%` buffer copies) at **1,792/1,792 (100%)** `html5lib`.
- [x] **18B (`s18-webidl-codegen`, `7b75055`):** Production build-time WebIDL → Blood binding generator (30 interfaces, 303 `HostMemberSpec`s / 196 JIT-direct eligible, packed `sequence<T>`, O(n) `record<K,V>`, zero-alloc `BufferSourceView`, `[CEReactions]`, `[Reflect]`, overload tables — generated 6,349-line module passes `blood check` + `0` lint).
- [x] **18T (`s18-blood-tools`, `1481ea1`):** 100% pure-Blood `tools/dev/` workspace CLI, reflink worktree seeder, and parallel `PoolTasks` WPT runner (**2.01× faster** than Python `wpt_cli.py`, exact 42/42 & diff parity); retired all Python/Bash scripts under `scripts/`.

### Wave 2 (In Flight — File-Disjoint Tracks)
- [ ] **18C (`s18-css-parallel`):** Stylo-style **invalidation sets**, **sibling style sharing**, **safe parallel restyle** via Blood's `std.tasks.par_for_chunks_mut`, and zero-`unsafe` `std.simd` (`u8x32`) CSS tokenizer/scanner in `pkg/css/`. (Followed in Wave 3 by unifying `pkg/js/css_*.blood` onto `pkg/css/` + migrating DOM bindings to `pkg/webidl` codegen.)
- [ ] **18D (`s18-fragment-tree`):** Separate persistent Box Tree from an **immutable, damage-tracked Fragment Tree** (Servo / LayoutNG / Moli pattern) in `pkg/layout/` + **zero-paint headless mode** in `pkg/paint/` so DOM reads only re-layout dirty subtrees.

---

## Sprint 19 — Tier 0 + Tier 2: JS → Pure Safe Blood (`caps: []`) → LLVM `-O3` (`pkg/js-blood-aot`)

Primary architecture: **Tier 0** (world-class pure-Blood NaN-boxed Register VM + Lite Loop, 0 ms compile) + **Tier 2** (**JS → Pure Safe Blood (`caps: []`, zero `unsafe`) → LLVM `-O3` `cdylib` with content-addressed disk cache + AOT mode**) — delivering full LLVM `-O3` + AVX2/NEON peak throughput with **zero hand-written assembly**, **zero W^X `mprotect` attack surface**, full cross-arch portability (x86-64, ARM64, Wasm), and **compile-time Blood safety/capability verification of every JIT-compiled JS function**:

- [ ] **19T2 (In Flight — `s19-blood-aot`):** Build `pkg/js-blood-aot` — typed JS/RegIR + IC-snapshot → pure safe Blood (`caps: []`) emitter (unboxed `i32`/`f64`, `@overflow(wrap)`, `std.simd` hints, NaN-boxed guards returning exact `DEOPT_AT(pc)` exits, shape-guarded slot loads, direct `HostMember` DOM calls), content-addressed disk cache (`blood build --emit cdylib --opt 3`, `< 1 ms` warm reload), minimal `dlopen` loader, AOT static-module mode, and end-to-end native execution + benchmark proofs vs Node/Bun.
- [ ] **19B (Wave 3):** Wire `pkg/js-blood-aot` onto Sprint 17C's 3-address Register VM IC feedback snapshots with off-thread background compilation, disk cache persistence, OSR loop entry, direct DOM `HostMember` fast-entries (Sprint 18B `HostMemberSpec`), and continuous lockstep **Tier-0 vs Tier-2 parity CI** across Test262 + WPT + `tools/js-bench`.
- [ ] **19A (Experimental Reference — `s19-jit-core`):** Isolated optional `pkg/js-jit` in-process CFG+SSA x86-64/ARM64 JIT retained purely as an experimental A/B benchmark reference against the primary Tier 0 + Tier 2 pipeline.
