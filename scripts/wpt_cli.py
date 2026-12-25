#!/usr/bin/env python3
"""Unified fast WPT CLI wrapper for blood-web inner-loop & swarm workflows.

Wraps upstream Vixen WPT runners (`run_wpt_round2.py`, `run_wpt_expanded.py`)
read-only without modifying upstream corpora or scripts.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import importlib
import json
import multiprocessing
import os
import subprocess
import sys
import time
from collections import defaultdict
from pathlib import Path
from typing import Any

sys.dont_write_bytecode = True

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_UPSTREAM_DIR = Path(
    os.environ.get("WPT_UPSTREAM_DIR", "/var/home/adonm/dev/vixen/.tmp/upstream")
)
DEFAULT_CANARY_PATH = REPO_ROOT / "scripts" / "wpt_canary.json"
DEV_BIN = REPO_ROOT / ".tmp" / "wpt-runner-dev"
FAST_BIN = REPO_ROOT / ".tmp" / "wpt-runner-fast"
RELEASE_BIN = REPO_ROOT / ".tmp" / "wpt-runner-release"

_RUNNER_CACHE: dict[str, Any] = {}


def load_upstream_runner(upstream_dir: Path, corpus: str):
    key = f"{upstream_dir}:{corpus}"
    if key in _RUNNER_CACHE:
        return _RUNNER_CACHE[key]
    up_str = str(upstream_dir)
    if up_str not in sys.path:
        sys.path.insert(0, up_str)
    mod_name = "run_wpt_round2" if corpus == "round2" else "run_wpt_expanded"
    mod = importlib.import_module(mod_name)
    _RUNNER_CACHE[key] = mod
    return mod


def corpus_dir_for(upstream_dir: Path, corpus: str) -> Path:
    return upstream_dir / ("wpt_round2" if corpus == "round2" else "wpt_ext")


def load_manifest(upstream_dir: Path, corpus: str) -> dict[str, Any]:
    mpath = corpus_dir_for(upstream_dir, corpus) / "MANIFEST.json"
    if not mpath.is_file():
        raise FileNotFoundError(
            f"WPT manifest not found: {mpath} (set WPT_UPSTREAM_DIR or --upstream-dir)"
        )
    with open(mpath, "r", encoding="utf-8") as f:
        return json.load(f)


def is_all_pass(entry: dict[str, Any]) -> bool:
    subs = entry.get("subtests") or []
    return (
        not entry.get("harness_error")
        and len(subs) > 0
        and all(s.get("status") == "PASS" for s in subs)
    )


def count_subtests(entry: dict[str, Any]) -> tuple[int, int]:
    subs = entry.get("subtests") or []
    passed = sum(1 for s in subs if s.get("status") == "PASS")
    return passed, len(subs)


def first_failure_msg(entry: dict[str, Any]) -> str:
    herr = entry.get("harness_error")
    if herr:
        return f"[harness] {str(herr)[:140]}"
    for s in entry.get("subtests") or []:
        if s.get("status") != "PASS":
            name = (s.get("name") or "")[:60]
            msg = " ".join(str(s.get("message") or "").split())[:100]
            return f"{name} -> {msg}" if msg else f"{name} ({s.get('status')})"
    if not (entry.get("subtests") or []):
        return "0 subtests recorded"
    return "unknown failure"


def match_suite_entry(entry: dict[str, Any], suite_spec: str) -> bool:
    if not suite_spec or suite_spec == "all":
        return True
    tokens = [t.strip() for t in suite_spec.split(",") if t.strip()]
    su = entry.get("suite", "")
    sub = entry.get("subsuite", "")
    cat = entry.get("category", "")
    for tok in tokens:
        if (
            tok == cat
            or tok == su
            or tok == sub
            or su.startswith(tok + "/")
            or su.startswith(tok)
        ):
            return True
    return False


def binary_is_stale(bin_path: Path) -> bool:
    if not bin_path.is_file():
        return True
    bin_mtime = bin_path.stat().st_mtime
    for top_file in (REPO_ROOT / "workspace.blood", REPO_ROOT / "package.lock"):
        if top_file.is_file() and top_file.stat().st_mtime > bin_mtime:
            return True
    for root_dir in (REPO_ROOT / "pkg", REPO_ROOT / "tools" / "wpt-runner"):
        if not root_dir.is_dir():
            continue
        for cur, dirs, files in os.walk(root_dir):
            dirs[:] = [d for d in dirs if d not in (".blood", ".tmp", ".git")]
            for fn in files:
                if fn.endswith(".blood"):
                    p = os.path.join(cur, fn)
                    try:
                        if os.stat(p).st_mtime > bin_mtime:
                            return True
                    except OSError:
                        pass
    return False


def ensure_runner_binary(
    mode: str, bin_override: str | None, no_build: bool
) -> Path:
    if bin_override:
        p = Path(bin_override)
        if not p.is_file():
            sys.exit(f"error: --bin not found: {p}")
        return p
    bin_path = (
        RELEASE_BIN if mode == "release" else (FAST_BIN if mode == "fast" else DEV_BIN)
    )
    if no_build:
        if not bin_path.is_file():
            sys.exit(
                f"error: {bin_path} does not exist (--no-build set). "
                f"Run `./scripts/dev.sh wpt-build --{mode}` first."
            )
        return bin_path
    if binary_is_stale(bin_path):
        print(
            f"[wpt] Building wpt-runner ({mode}) -> {bin_path} ...",
            flush=True,
        )
        subprocess.run(
            [str(REPO_ROOT / "scripts" / "dev.sh"), "wpt-build", f"--{mode}"],
            check=True,
        )
    return bin_path


def _run_task(task: tuple[Any, ...]) -> dict[str, Any]:
    (
        upstream_dir_str,
        corpus,
        rel_path,
        suite,
        subsuite,
        category,
        bin_str,
        timeout_s,
        th_mode,
    ) = task
    upstream_dir = Path(upstream_dir_str)
    runner = load_upstream_runner(upstream_dir, corpus)
    cdir = str(corpus_dir_for(upstream_dir, corpus))
    if corpus == "round2":
        res = runner.run_one_file(
            (rel_path, suite, subsuite, category, cdir, bin_str, timeout_s, th_mode)
        )
    else:
        res = runner.run_one_file(
            (rel_path, suite, subsuite, cdir, bin_str, timeout_s, th_mode)
        )
    res["corpus"] = corpus
    return res


def run_entries(
    entries: list[dict[str, Any]],
    upstream_dir: Path,
    bin_path: Path,
    jobs: int,
    timeout_s: float,
    th_mode: str,
) -> tuple[list[dict[str, Any]], float]:
    if not entries:
        return [], 0.0
    # Preload upstream runner modules before forking workers.
    corpora_needed = {e["corpus"] for e in entries}
    for c in corpora_needed:
        load_upstream_runner(upstream_dir, c)

    tasks = [
        (
            str(upstream_dir),
            e["corpus"],
            e["path"],
            e.get("suite", ""),
            e.get("subsuite", ""),
            e.get("category", ""),
            str(bin_path),
            timeout_s,
            th_mode,
        )
        for e in entries
    ]

    t0 = time.monotonic()
    max_workers = max(1, min(jobs, len(tasks)))
    chunksize = 1 if len(tasks) <= max_workers * 2 else 4
    ctx = None
    if os.name == "posix":
        try:
            ctx = multiprocessing.get_context("fork")
        except ValueError:
            ctx = None

    results: list[dict[str, Any]] = []
    pool_kwargs: dict[str, Any] = {"max_workers": max_workers}
    if ctx is not None:
        pool_kwargs["mp_context"] = ctx
    with concurrent.futures.ProcessPoolExecutor(**pool_kwargs) as ex:
        for res in ex.map(_run_task, tasks, chunksize=chunksize):
            results.append(res)
    return results, time.monotonic() - t0


def build_summary_payload(
    results: list[dict[str, Any]],
    bin_path: Path,
    mode: str,
    corpus_label: str,
    suite_filter: str,
    th_mode: str,
    elapsed_s: float,
    jobs: int,
) -> dict[str, Any]:
    total_files = len(results)
    files_all_pass = 0
    files_partial = 0
    files_all_fail = 0
    files_harness_err = 0
    total_subtests = 0
    sub_pass = 0
    sub_fail = 0
    sub_timeout = 0

    suites: dict[str, dict[str, int]] = defaultdict(
        lambda: {
            "files": 0,
            "files_pass": 0,
            "files_partial": 0,
            "harness_err": 0,
            "sub_total": 0,
            "sub_pass": 0,
            "sub_fail": 0,
        }
    )

    for r in results:
        subs = r.get("subtests") or []
        herr = r.get("harness_error")
        p_cnt = sum(1 for s in subs if s.get("status") == "PASS")
        f_cnt = sum(1 for s in subs if s.get("status") == "FAIL")
        t_cnt = sum(1 for s in subs if s.get("status") == "TIMEOUT")

        total_subtests += len(subs)
        sub_pass += p_cnt
        sub_fail += f_cnt
        sub_timeout += t_cnt

        st = suites[r.get("suite", "unknown")]
        st["files"] += 1
        st["sub_total"] += len(subs)
        st["sub_pass"] += p_cnt
        st["sub_fail"] += f_cnt + t_cnt
        if herr:
            files_harness_err += 1
            st["harness_err"] += 1
        if is_all_pass(r):
            files_all_pass += 1
            st["files_pass"] += 1
        elif p_cnt > 0:
            files_partial += 1
            st["files_partial"] += 1
        else:
            files_all_fail += 1

    return {
        "corpus": corpus_label,
        "build_mode": mode,
        "vixen_bin": str(bin_path),
        "suite_filter": suite_filter,
        "testharness_mode": th_mode,
        "elapsed_s": round(elapsed_s, 2),
        "jobs": jobs,
        "total_files": total_files,
        "files_all_pass": files_all_pass,
        "files_partial": files_partial,
        "files_all_fail": files_all_fail,
        "files_harness_error": files_harness_err,
        "file_pass_pct": round(100.0 * files_all_pass / total_files, 1)
        if total_files
        else 0.0,
        "total_subtests": total_subtests,
        "subtests_pass": sub_pass,
        "subtests_fail": sub_fail,
        "subtests_timeout": sub_timeout,
        "subtest_pass_pct": round(100.0 * sub_pass / total_subtests, 1)
        if total_subtests
        else 0.0,
        "suites": {k: dict(v) for k, v in sorted(suites.items())},
        "files": results,
    }


def print_summary(payload: dict[str, Any], header: str, show_failures: bool = True) -> None:
    print(f"\n=== {header} ===")
    print(
        f"Elapsed:  {payload['elapsed_s']:.2f}s ({payload['jobs']} jobs, "
        f"mode={payload['build_mode']}, th={payload['testharness_mode']})"
    )
    print(
        f"Files:    {payload['files_all_pass']}/{payload['total_files']} all-pass "
        f"({payload['file_pass_pct']}%) | partial={payload['files_partial']} | "
        f"all-fail={payload['files_all_fail']} | harness-err={payload['files_harness_error']}"
    )
    print(
        f"Subtests: {payload['subtests_pass']}/{payload['total_subtests']} pass "
        f"({payload['subtest_pass_pct']}%) | fail={payload['subtests_fail']} | "
        f"timeout={payload['subtests_timeout']}"
    )

    suites = payload["suites"]
    if len(suites) > 1 or payload["total_files"] > 10:
        print(
            f"\n  {'Suite':24s} | {'Files Pass':14s} | {'Herr':4s} | {'Subtests Pass':15s} | {'Sub %':6s}"
        )
        print("  " + "-" * 74)
        for su, st in sorted(suites.items()):
            fpct = round(100.0 * st["files_pass"] / st["files"], 1) if st["files"] else 0.0
            spct = (
                round(100.0 * st["sub_pass"] / st["sub_total"], 1)
                if st["sub_total"]
                else 0.0
            )
            print(
                f"  {su:24s} | {st['files_pass']:3d}/{st['files']:<3d} ({fpct:5.1f}%) | "
                f"{st['harness_err']:4d} | {st['sub_pass']:6d}/{st['sub_total']:<6d}  | {spct:5.1f}%"
            )

    if show_failures:
        failing = [r for r in payload["files"] if not is_all_pass(r)]
        if failing:
            print(f"\nFailing files ({len(failing)}):")
            for r in failing[:30]:
                p_cnt, t_cnt = count_subtests(r)
                print(f"  FAIL {r['path']} ({p_cnt}/{t_cnt}): {first_failure_msg(r)}")
            if len(failing) > 30:
                print(f"  ... and {len(failing) - 30} more failing files")


def print_diff_report(
    results: list[dict[str, Any]],
    baseline_by_path: dict[str, dict[str, Any]],
    baseline_label: str,
) -> tuple[int, int]:
    gained: list[dict[str, Any]] = []
    regressed: list[dict[str, Any]] = []
    partial_improved: list[tuple[dict[str, Any], int, int, int, int]] = []
    partial_regressed: list[tuple[dict[str, Any], int, int, int, int]] = []
    still_pass = 0
    still_fail = 0
    new_files = 0
    sub_delta_pass = 0
    sub_delta_total = 0

    for cur in results:
        path = cur["path"]
        base = baseline_by_path.get(path)
        if base is None:
            new_files += 1
            continue
        bp_flag = is_all_pass(base)
        cp_flag = is_all_pass(cur)
        bp, bt = count_subtests(base)
        cp, ct = count_subtests(cur)
        sub_delta_pass += cp - bp
        sub_delta_total += ct - bt

        if not bp_flag and cp_flag:
            gained.append(cur)
        elif bp_flag and not cp_flag:
            regressed.append(cur)
        elif bp_flag and cp_flag:
            still_pass += 1
        else:
            if cp > bp or (base.get("harness_error") and not cur.get("harness_error")):
                partial_improved.append((cur, bp, bt, cp, ct))
            elif cp < bp or (not base.get("harness_error") and cur.get("harness_error")):
                partial_regressed.append((cur, bp, bt, cp, ct))
            else:
                still_fail += 1

    print(f"\n=== DIFF vs {baseline_label} ({len(results)} files compared) ===")
    print(
        f"Files:    +{len(gained)} gained | -{len(regressed)} regressed | "
        f"improved-partial={len(partial_improved)} | regressed-partial={len(partial_regressed)} | "
        f"unchanged={still_pass} pass / {still_fail} fail"
        + (f" | new={new_files}" if new_files else "")
    )
    print(f"Subtests: {sub_delta_pass:+d} passing (total delta {sub_delta_total:+d})")

    if gained:
        print(f"\nGained ({len(gained)}):")
        for r in gained[:30]:
            cp, ct = count_subtests(r)
            print(f"  + PASS {r['path']} ({cp}/{ct})")
        if len(gained) > 30:
            print(f"  ... and {len(gained) - 30} more gained")

    if regressed:
        print(f"\nRegressed ({len(regressed)}):")
        for r in regressed[:30]:
            cp, ct = count_subtests(r)
            print(f"  - REGR {r['path']} ({cp}/{ct}): {first_failure_msg(r)}")
        if len(regressed) > 30:
            print(f"  ... and {len(regressed) - 30} more regressed")

    if partial_improved:
        print(f"\nImproved (still partial, {len(partial_improved)}):")
        for r, bp, bt, cp, ct in partial_improved[:20]:
            print(f"  ^ {r['path']} ({bp}/{bt} -> {cp}/{ct}, {cp - bp:+d})")

    if partial_regressed:
        print(f"\nRegressed (partial/harness, {len(partial_regressed)}):")
        for r, bp, bt, cp, ct in partial_regressed[:20]:
            print(
                f"  v {r['path']} ({bp}/{bt} -> {cp}/{ct}, {cp - bp:+d}): {first_failure_msg(r)}"
            )

    return len(regressed), len(partial_regressed)


def build_manifest_index(upstream_dir: Path) -> dict[str, dict[str, Any]]:
    idx: dict[str, dict[str, Any]] = {}
    for corpus in ("round2", "expanded"):
        m = load_manifest(upstream_dir, corpus)
        for e in m["tests"]:
            item = dict(e)
            item["corpus"] = corpus
            idx[e["path"]] = item
    return idx


def detect_corpus_for_suite(upstream_dir: Path, suite_spec: str) -> list[str]:
    if not suite_spec or suite_spec == "all":
        return ["round2"]
    r2_m = load_manifest(upstream_dir, "round2")
    ex_m = load_manifest(upstream_dir, "expanded")
    r2_hits = any(match_suite_entry(e, suite_spec) for e in r2_m["tests"])
    ex_hits = any(match_suite_entry(e, suite_spec) for e in ex_m["tests"])
    corpora: list[str] = []
    if r2_hits:
        corpora.append("round2")
    if ex_hits:
        corpora.append("expanded")
    return corpora or ["round2"]


def main() -> int:
    ap = argparse.ArgumentParser(
        prog="./scripts/dev.sh wpt",
        description="Fast unified WPT runner for blood-web (smoke, failing-from, diff, suite).",
    )
    mode_grp = ap.add_mutually_exclusive_group()
    mode_grp.add_argument(
        "--dev",
        action="store_true",
        help="Use fastest --dev wpt-runner binary (default)",
    )
    mode_grp.add_argument(
        "--fast",
        action="store_true",
        help="Use --opt 1 --lto off wpt-runner binary",
    )
    mode_grp.add_argument(
        "--release",
        action="store_true",
        help="Use full --release wpt-runner binary",
    )
    ap.add_argument("--bin", default=None, help="Explicit path to runner binary")
    ap.add_argument(
        "--no-build",
        action="store_true",
        help="Do not auto-build wpt-runner even if missing/stale",
    )
    ap.add_argument(
        "--corpus",
        choices=["auto", "round2", "expanded", "all"],
        default="auto",
        help="WPT corpus selection (default: auto-detect from --suite/--failing-from, else round2)",
    )
    ap.add_argument(
        "--suite",
        default="",
        help="Comma-separated suite/subsuite/category filter (e.g. css-nesting,fetch/request)",
    )
    ap.add_argument(
        "--filter", default="", help="Substring filter on test paths"
    )
    ap.add_argument(
        "--smoke",
        action="store_true",
        help="Run curated cross-track canary suite (scripts/wpt_canary.json)",
    )
    ap.add_argument(
        "--canary",
        default=str(DEFAULT_CANARY_PATH),
        help="Path to canary JSON manifest for --smoke",
    )
    ap.add_argument(
        "--failing-from",
        dest="failing_from",
        default=None,
        help="Run ONLY non-all-pass files from a previous WPT JSON report and print delta",
    )
    ap.add_argument(
        "--diff",
        dest="diff_baseline",
        default=None,
        help="Compare run results against a baseline WPT JSON report",
    )
    ap.add_argument(
        "--fail-on-regression",
        action="store_true",
        help="Exit non-zero if --diff detects any file or subtest regression",
    )
    ap.add_argument(
        "--json",
        "--out",
        dest="json_out",
        default=None,
        help="Optional output JSON report path",
    )
    ap.add_argument(
        "--jobs",
        "--workers",
        dest="jobs",
        type=int,
        default=min(16, os.cpu_count() or 8),
        help="Parallel worker processes (default: min(16, cpu_count))",
    )
    ap.add_argument(
        "--timeout",
        type=float,
        default=8.0,
        help="Per-file timeout in seconds (default: 8.0)",
    )
    ap.add_argument(
        "--testharness",
        choices=["shim", "real"],
        default="shim",
        help="testharness.js mode (default: shim)",
    )
    ap.add_argument(
        "--upstream-dir",
        default=str(DEFAULT_UPSTREAM_DIR),
        help="Path to upstream WPT directory containing wpt_round2/ and wpt_ext/",
    )
    ap.add_argument(
        "--list-suites",
        action="store_true",
        help="List available suites in round2 and expanded corpora and exit",
    )

    args = ap.parse_args()
    upstream_dir = Path(args.upstream_dir)

    if args.list_suites:
        for corpus in ("round2", "expanded"):
            m = load_manifest(upstream_dir, corpus)
            print(
                f"{corpus} ({m['test_count']} files, commit {m['commit'][:10]}):"
            )
            for k, v in sorted(m["suites"].items()):
                print(f"  {k:26s}: {v:4d}")
            print()
        return 0

    mode = "release" if args.release else ("fast" if args.fast else "dev")
    bin_path = ensure_runner_binary(mode, args.bin, args.no_build)

    entries: list[dict[str, Any]] = []
    corpus_label = args.corpus
    header = "WPT RUN"
    prev_by_path: dict[str, dict[str, Any]] | None = None

    if args.smoke:
        canary_path = Path(args.canary)
        with open(canary_path, "r", encoding="utf-8") as f:
            canary = json.load(f)
        manifest_idx = build_manifest_index(upstream_dir)
        for item in canary["tests"]:
            rel = item["path"]
            c = item["corpus"]
            full = corpus_dir_for(upstream_dir, c) / rel
            if not full.is_file():
                sys.exit(f"error: canary file missing on disk: {full}")
            meta = manifest_idx.get(rel, {})
            entries.append(
                {
                    "corpus": c,
                    "path": rel,
                    "suite": item.get("suite") or meta.get("suite", ""),
                    "subsuite": item.get("subsuite") or meta.get("subsuite", ""),
                    "category": item.get("category") or meta.get("category", ""),
                }
            )
        if args.suite:
            entries = [e for e in entries if match_suite_entry(e, args.suite)]
        if args.filter:
            entries = [e for e in entries if args.filter in e["path"]]
        corpus_label = "canary"
        header = f"WPT CROSS-TRACK CANARY SMOKE ({len(entries)} files)"

    elif args.failing_from:
        prev_path = Path(args.failing_from)
        with open(prev_path, "r", encoding="utf-8") as f:
            prev_data = json.load(f)
        prev_files = prev_data.get("files") or []
        prev_by_path = {e["path"]: e for e in prev_files}
        manifest_idx = build_manifest_index(upstream_dir)

        matched_total = 0
        for e in prev_files:
            if args.suite and not match_suite_entry(e, args.suite):
                continue
            if args.filter and args.filter not in e["path"]:
                continue
            meta = manifest_idx.get(e["path"])
            if meta is None:
                continue
            if args.corpus in ("round2", "expanded") and meta["corpus"] != args.corpus:
                continue
            matched_total += 1
            if not is_all_pass(e):
                entries.append(meta)

        if not entries:
            print(
                f"[wpt] 0 failing files to re-run "
                f"(all {matched_total} matching files already passed in {prev_path})."
            )
            return 0
        corpus_label = "failing-from"
        header = (
            f"WPT TARGETED FAILING-FROM ({len(entries)} failing / "
            f"{matched_total} matched in {prev_path.name})"
        )

    else:
        if args.corpus == "auto":
            corpora = detect_corpus_for_suite(upstream_dir, args.suite)
        elif args.corpus == "all":
            corpora = ["round2", "expanded"]
        else:
            corpora = [args.corpus]
        for c in corpora:
            m = load_manifest(upstream_dir, c)
            for e in m["tests"]:
                if args.suite and not match_suite_entry(e, args.suite):
                    continue
                if args.filter and args.filter not in e["path"]:
                    continue
                item = dict(e)
                item["corpus"] = c
                entries.append(item)
        corpus_label = "+".join(corpora)
        header = f"WPT RUN ({corpus_label}, {len(entries)} files)"

    results, elapsed_s = run_entries(
        entries,
        upstream_dir=upstream_dir,
        bin_path=bin_path,
        jobs=args.jobs,
        timeout_s=args.timeout,
        th_mode=args.testharness,
    )

    payload = build_summary_payload(
        results=results,
        bin_path=bin_path,
        mode=mode,
        corpus_label=corpus_label,
        suite_filter=args.suite or "all",
        th_mode=args.testharness,
        elapsed_s=elapsed_s,
        jobs=args.jobs,
    )

    if args.json_out:
        out_p = Path(args.json_out)
        out_p.parent.mkdir(parents=True, exist_ok=True)
        with open(out_p, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=2)

    print_summary(payload, header=header, show_failures=True)

    exit_code = 0

    if args.failing_from and prev_by_path is not None:
        reg_files, reg_partial = print_diff_report(
            results, prev_by_path, str(args.failing_from)
        )
        if args.fail_on_regression and (reg_files > 0 or reg_partial > 0):
            exit_code = 1

    if args.diff_baseline:
        with open(args.diff_baseline, "r", encoding="utf-8") as f:
            base_data = json.load(f)
        base_by_path = {e["path"]: e for e in (base_data.get("files") or [])}
        reg_files, reg_partial = print_diff_report(
            results, base_by_path, str(args.diff_baseline)
        )
        if args.fail_on_regression and (reg_files > 0 or reg_partial > 0):
            exit_code = 1

    if args.smoke and payload["files_all_pass"] < payload["total_files"]:
        print(
            f"\n[wpt] CANARY FAILED: {payload['total_files'] - payload['files_all_pass']} "
            f"of {payload['total_files']} canary files did not pass!"
        )
        return 1

    return exit_code


if __name__ == "__main__":
    sys.exit(main())
