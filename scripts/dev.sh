#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Thorn replaces PATH with only its store + runtime bins; append standard host
# compiler/linker directories after Thorn's PATH so Thorn's pinned `blood` wins
# while `clang` and the system linker remain discoverable on Linux and macOS.
for _dir in \
  "${HOME:-}/.local/bin" \
  /home/linuxbrew/.linuxbrew/opt/llvm/bin \
  /home/linuxbrew/.linuxbrew/opt/lld/bin \
  /opt/homebrew/opt/llvm/bin \
  /usr/local/bin \
  /usr/bin \
  /bin
do
  if [ -n "$_dir" ] && [ -d "$_dir" ] && [[ ":${PATH}:" != *":${_dir}:"* ]]; then
    PATH="${PATH}:${_dir}"
  fi
done
export PATH

export BLOOD_DAEMON="${BLOOD_DAEMON:-1}"
export BLOOD_JOBS="${BLOOD_JOBS:-8}"
export PYTHONDONTWRITEBYTECODE=1

# If this worktree has a reflink-seeded external Blood K2 store, use it automatically
# so parallel swarm worktrees share warm caches with zero contention or cold builds.
if [ -z "${BLOOD_DB:-}" ] && [ -f "$ROOT/.tmp/blood-db.path" ]; then
  _seeded_db="$(cat "$ROOT/.tmp/blood-db.path")"
  if [ -n "$_seeded_db" ] && [ -d "$_seeded_db" ]; then
    export BLOOD_DB="$_seeded_db"
  fi
fi

PURE_PKGS=(pkg/html pkg/css pkg/layout pkg/paint pkg/webidl pkg/web-cap pkg/browser-ipc pkg/js)
IO_PKGS=(pkg/web-storage pkg/browser)

usage() {
  cat <<'EOF'
Usage: thorn run -- ./scripts/dev.sh <command> [args...]

Core workspace commands:
  fetch                  Fetch locked Blood workspace packages
  check                  Type-check all workspace packages (blood check --all-errors)
  lint                   Lint all workspace packages (blood lint pkg tools)
  lint-changed [ref]     Lint only workspace packages changed since [ref] (default: working tree / main)
  test-fast              Run all 8 pure packages on the Blood VM lane (BLOOD_TEST_VM=1)
  test-io                Run the 2 I/O packages (web-storage, browser) natively
  test                   Run full 10-package test suite (test-fast + test-io)
  test-native            Run all 10 packages natively (blood test)
  verify                 Full CI gate: version, fetch, check, lint, test

Fast WPT, JS benchmark & swarm commands:
  wpt-build [--dev|--fast|--release|--pgo]
                         Build workspace tools/wpt-runner into .tmp/wpt-runner-{dev,fast,release,pgo}
                         (--dev: --dev fastest inner-loop, default; --fast: --opt 1 --lto off;
                          --release: full LTO; --pgo: 2-stage PGO + Thin-LTO)
  wpt [options]          Unified WPT runner (auto-builds stale runner; see `dev.sh wpt --help`)
                         Supports --smoke, --failing-from <prev.json>, --diff <base.json>,
                         --fail-on-regression, --suite <list>, --filter <substr>, --corpus
  bench-build [--dev|--fast|--release|--pgo]
                         Build workspace tools/js-bench into .tmp/js-bench-{dev,fast,release,pgo}
                         (--release default; --pgo runs 2-stage PGO + Thin-LTO)
  bench-js [options]     Run pure-Blood JS + DOM comparative benchmark suite (`js_bench --compare`)
  worktree <name> [ref]  Create isolated swarm worktree at ../.blood-web-wt/<name> from [ref] (default: main)
                         Reflink-seeds .tmp/blood-db from main workspace cache for instant warm builds
  worktree-clean <name> [--force]
                         Remove swarm worktree ../.blood-web-wt/<name> and delete its branch
EOF
}

resolve_main_root() {
  local common_dir
  common_dir="$(git rev-parse --git-common-dir)"
  if [[ "$common_dir" != /* ]]; then
    common_dir="$ROOT/$common_dir"
  fi
  (cd "$common_dir/.." && pwd)
}

resolve_worktree_base() {
  local main_root
  main_root="$(resolve_main_root)"
  printf '%s/.blood-web-wt\n' "$(dirname "$main_root")"
}

find_parent_blood_db() {
  local main_root="$1"
  if [ -n "${BLOOD_DB:-}" ] && [ -d "${BLOOD_DB}/k2" ]; then
    printf '%s\n' "$BLOOD_DB"
    return 0
  fi
  if [ -d "$main_root/.tmp/blood-db/k2" ]; then
    printf '%s\n' "$main_root/.tmp/blood-db"
    return 0
  fi
  local cache_root="${XDG_CACHE_HOME:-$HOME/.cache}/blood/v1/ws"
  if [ -d "$cache_root" ]; then
    python3 - "$cache_root" "$main_root" <<'PY'
import json, os, sys
from pathlib import Path
cache_root, main_root = Path(sys.argv[1]), os.path.realpath(sys.argv[2])
best = None
best_mtime = -1.0
for ws in cache_root.iterdir():
    origin = ws / "origin"
    if not origin.is_file():
        continue
    try:
        meta = json.loads(origin.read_text(encoding="utf-8"))
    except Exception:
        continue
    if os.path.realpath(str(meta.get("physical_path", ""))) != main_root:
        continue
    for sub in ws.iterdir():
        if sub.is_dir() and (sub / "k2").is_dir():
            mt = (sub / "k2").stat().st_mtime
            if mt > best_mtime:
                best_mtime = mt
                best = sub
if best is not None:
    print(best)
PY
  fi
}

find_llvm_profdata() {
  if command -v llvm-profdata >/dev/null 2>&1; then
    command -v llvm-profdata
    return 0
  fi
  local cand
  for cand in \
    /home/linuxbrew/.linuxbrew/opt/llvm/bin/llvm-profdata \
    /opt/homebrew/opt/llvm/bin/llvm-profdata \
    /usr/local/bin/llvm-profdata \
    /usr/bin/llvm-profdata
  do
    if [ -x "$cand" ]; then
      printf '%s\n' "$cand"
      return 0
    fi
  done
  return 1
}

merge_pgo_profdata() {
  local pgo_dir="$1"
  local out_profdata="$2"
  local profdata_bin
  if ! profdata_bin="$(find_llvm_profdata)"; then
    echo "[pgo] ERROR: llvm-profdata not found on PATH or standard LLVM paths" >&2
    return 1
  fi
  local -a raws=()
  shopt -s nullglob
  raws=("$pgo_dir"/*.profraw)
  shopt -u nullglob
  if [ "${#raws[@]}" -eq 0 ]; then
    echo "[pgo] ERROR: no .profraw files produced in $pgo_dir" >&2
    return 1
  fi
  "$profdata_bin" merge -output="$out_profdata" "${raws[@]}"
  echo "[pgo] merged ${#raws[@]} profile(s) -> $out_profdata"
}

cmd_wpt_build() {
  local mode="dev"
  while [ $# -gt 0 ]; do
    case "$1" in
      --dev) mode="dev" ;;
      --fast) mode="fast" ;;
      --release) mode="release" ;;
      --pgo) mode="pgo" ;;
      -h|--help)
        echo "Usage: thorn run -- ./scripts/dev.sh wpt-build [--dev|--fast|--release|--pgo]"
        return 0
        ;;
      *)
        echo "wpt-build: unknown option: $1" >&2
        return 2
        ;;
    esac
    shift
  done

  mkdir -p "$ROOT/.tmp"
  local t0 t1 elapsed
  t0="$(python3 -c 'import time; print(time.monotonic())')"

  if [ "$mode" = "pgo" ]; then
    local pgo_dir="$ROOT/.tmp/pgo-wpt"
    local gen_bin="$ROOT/.tmp/wpt-runner-pgo-gen"
    local out_bin="$ROOT/.tmp/wpt-runner-pgo"
    local merged="$pgo_dir/merged.profdata"
    rm -rf "$pgo_dir"
    mkdir -p "$pgo_dir"

    echo "[wpt-build] stage 1/3: building instrumented wpt_runner (--lto thin --pgo generate)"
    blood build --release --lto thin --pgo "generate=$pgo_dir" wpt_runner.main -o "$gen_bin"

    echo "[wpt-build] stage 2/3: running representative JS + DOM + WPT training workload"
    cat > "$pgo_dir/train.js" <<'EOF'
function fib(n) { return n < 2 ? n : fib(n - 1) + fib(n - 2); }
let acc = fib(22);
const objs = [];
for (let i = 0; i < 64; i++) objs.push({ a: i, b: i + 1, c: i + 2 });
for (let r = 0; r < 200; r++) {
  for (let i = 0; i < 64; i++) acc = (acc + objs[i].a + objs[i].b + objs[i].c) | 0;
}
const m = new Map();
for (let i = 0; i < 500; i++) { m.set("k" + (i & 63), i * 3); acc = (acc + m.get("k" + (i & 63))) | 0; }
const parsed = JSON.parse(JSON.stringify({ acc, items: [1, 2, 3, 4] }));
acc + parsed.items.length;
EOF
    cat > "$pgo_dir/train.html" <<'EOF'
<!doctype html>
<html>
<head><style>.card { display: block; color: red; font-size: 14px; } .card.active { color: blue; }</style></head>
<body>
  <div id="root"></div>
  <script>
    const root = document.getElementById("root");
    for (let i = 0; i < 60; i++) {
      const el = document.createElement("div");
      el.setAttribute("data-i", String(i));
      el.className = (i & 1) === 0 ? "card active" : "card";
      el.textContent = "item-" + i;
      root.appendChild(el);
    }
    const cards = document.querySelectorAll(".card");
    getComputedStyle(cards[0]).color;
  </script>
</body>
</html>
EOF
    LLVM_PROFILE_FILE="$pgo_dir/wpt-js-%m-%p.profraw" "$gen_bin" --js-file "$pgo_dir/train.js" >/dev/null || true
    LLVM_PROFILE_FILE="$pgo_dir/wpt-dom-%m-%p.profraw" "$gen_bin" --dump json "$pgo_dir/train.html" >/dev/null || true
    LLVM_PROFILE_FILE="$pgo_dir/wpt-paint-%m-%p.profraw" "$gen_bin" --paint "$pgo_dir/train.html" >/dev/null || true

    local upstream_dir="${WPT_UPSTREAM_DIR:-/var/home/adonm/dev/vixen/.tmp/upstream}"
    local canary_file="$ROOT/scripts/wpt_canary.json"
    if [ -f "$canary_file" ] && [ -d "$upstream_dir/wpt_round2" ]; then
      python3 - "$canary_file" "$upstream_dir/wpt_round2" <<'PY' | while IFS= read -r wpt_file; do
import json, sys
from pathlib import Path
canary = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
base = Path(sys.argv[2])
count = 0
for rel in canary.get("tests", []):
    p = base / rel
    if p.is_file():
        print(p)
        count += 1
        if count >= 12:
            break
PY
        LLVM_PROFILE_FILE="$pgo_dir/wpt-smoke-%m-%p.profraw" "$gen_bin" --dump json "$wpt_file" >/dev/null 2>&1 || true
      done
    fi

    merge_pgo_profdata "$pgo_dir" "$merged"

    echo "[wpt-build] stage 3/3: building PGO + Thin-LTO wpt_runner"
    blood build --release --lto thin --pgo "use=$merged" wpt_runner.main -o "$out_bin"
    t1="$(python3 -c 'import time; print(time.monotonic())')"
    elapsed="$(python3 -c "print(f'{float(${t1}) - float(${t0}):.2f}s')")"
    echo "[wpt-build] built (pgo: --release --lto thin --pgo use=...) -> $out_bin in $elapsed"
    return 0
  fi

  local out_bin
  local -a build_flags
  if [ "$mode" = "release" ]; then
    out_bin="$ROOT/.tmp/wpt-runner-release"
    build_flags=(--release)
  elif [ "$mode" = "fast" ]; then
    out_bin="$ROOT/.tmp/wpt-runner-fast"
    build_flags=(--opt 1 --lto off)
  else
    out_bin="$ROOT/.tmp/wpt-runner-dev"
    build_flags=(--dev)
  fi

  blood build "${build_flags[@]}" wpt_runner.main -o "$out_bin"
  t1="$(python3 -c 'import time; print(time.monotonic())')"
  elapsed="$(python3 -c "print(f'{float(${t1}) - float(${t0}):.2f}s')")"
  echo "[wpt-build] built ($mode: ${build_flags[*]}) -> $out_bin in $elapsed"
}

cmd_bench_build() {
  local mode="release"
  while [ $# -gt 0 ]; do
    case "$1" in
      --dev) mode="dev" ;;
      --fast) mode="fast" ;;
      --release) mode="release" ;;
      --pgo) mode="pgo" ;;
      -h|--help)
        echo "Usage: thorn run -- ./scripts/dev.sh bench-build [--dev|--fast|--release|--pgo]"
        return 0
        ;;
      *)
        echo "bench-build: unknown option: $1" >&2
        return 2
        ;;
    esac
    shift
  done

  mkdir -p "$ROOT/.tmp"
  local t0 t1 elapsed
  t0="$(python3 -c 'import time; print(time.monotonic())')"

  if [ "$mode" = "pgo" ]; then
    local pgo_dir="$ROOT/.tmp/pgo-js-bench"
    local gen_bin="$ROOT/.tmp/js-bench-pgo-gen"
    local out_bin="$ROOT/.tmp/js-bench-pgo"
    local merged="$pgo_dir/merged.profdata"
    rm -rf "$pgo_dir"
    mkdir -p "$pgo_dir"

    echo "[bench-build] stage 1/3: building instrumented js_bench (--lto thin --pgo generate)"
    blood build --release --lto thin --pgo "generate=$pgo_dir" js_bench.main -o "$gen_bin"

    echo "[bench-build] stage 2/3: running built-in --suite PGO training workload"
    LLVM_PROFILE_FILE="$pgo_dir/js-bench-%m-%p.profraw" "$gen_bin" --suite --iters 3 --warmup 1 >/dev/null

    merge_pgo_profdata "$pgo_dir" "$merged"

    echo "[bench-build] stage 3/3: building PGO + Thin-LTO js_bench"
    blood build --release --lto thin --pgo "use=$merged" js_bench.main -o "$out_bin"
    t1="$(python3 -c 'import time; print(time.monotonic())')"
    elapsed="$(python3 -c "print(f'{float(${t1}) - float(${t0}):.2f}s')")"
    echo "[bench-build] built (pgo: --release --lto thin --pgo use=...) -> $out_bin in $elapsed"
    return 0
  fi

  local out_bin
  local -a build_flags
  if [ "$mode" = "release" ]; then
    out_bin="$ROOT/.tmp/js-bench-release"
    build_flags=(--release)
  elif [ "$mode" = "fast" ]; then
    out_bin="$ROOT/.tmp/js-bench-fast"
    build_flags=(--opt 1 --lto off)
  else
    out_bin="$ROOT/.tmp/js-bench-dev"
    build_flags=(--dev)
  fi

  blood build "${build_flags[@]}" js_bench.main -o "$out_bin"
  t1="$(python3 -c 'import time; print(time.monotonic())')"
  elapsed="$(python3 -c "print(f'{float(${t1}) - float(${t0}):.2f}s')")"
  echo "[bench-build] built ($mode: ${build_flags[*]}) -> $out_bin in $elapsed"
}

cmd_lint_changed() {
  local base_ref="${1:-}"
  local -a changed_files=()
  local label

  if [ -n "$base_ref" ]; then
    label="$base_ref"
    mapfile -t changed_files < <(
      {
        git diff --name-only "${base_ref}...HEAD" 2>/dev/null || git diff --name-only "$base_ref"
        git diff --name-only
        git diff --cached --name-only
        git ls-files --others --exclude-standard
      } | sort -u
    )
  else
    label="working-tree"
    mapfile -t changed_files < <(
      {
        git diff --name-only
        git diff --cached --name-only
        git ls-files --others --exclude-standard
      } | sort -u
    )
    if [ "${#changed_files[@]}" -eq 0 ] && git rev-parse --verify main >/dev/null 2>&1; then
      label="main...HEAD"
      mapfile -t changed_files < <(git diff --name-only main...HEAD | sort -u)
    fi
  fi

  local -A pkg_seen=()
  local -a target_pkgs=()
  local f p
  for f in "${changed_files[@]}"; do
    case "$f" in
      pkg/*/*)
        p="$(echo "$f" | cut -d/ -f1-2)"
        if [ -f "$ROOT/$p/package.blood" ] && [ -z "${pkg_seen[$p]+x}" ]; then
          pkg_seen[$p]=1
          target_pkgs+=("$p")
        fi
        ;;
      tools/*/*)
        p="$(echo "$f" | cut -d/ -f1-2)"
        if [ -f "$ROOT/$p/package.blood" ] && [ -z "${pkg_seen[$p]+x}" ]; then
          pkg_seen[$p]=1
          target_pkgs+=("$p")
        fi
        ;;
    esac
  done

  if [ "${#target_pkgs[@]}" -eq 0 ]; then
    echo "[lint-changed] no Blood packages changed ($label); skipping blood lint."
    return 0
  fi

  echo "[lint-changed] ($label) blood lint ${target_pkgs[*]}"
  blood lint "${target_pkgs[@]}"
}

cmd_worktree() {
  local name="${1:-}"
  local base_ref="${2:-main}"
  if [ -z "$name" ] || [ "$name" = "-h" ] || [ "$name" = "--help" ]; then
    echo "Usage: ./scripts/dev.sh worktree <name> [base_ref]" >&2
    [ -n "$name" ] && return 0 || return 2
  fi
  if [[ ! "$name" =~ ^[A-Za-z0-9._/-]+$ ]] || [[ "$name" == *".."* ]]; then
    echo "worktree: invalid name '$name'" >&2
    return 2
  fi

  local wt_base wt_dir
  wt_base="$(resolve_worktree_base)"
  wt_dir="$wt_base/$name"
  mkdir -p "$wt_base"

  git worktree add -b "$name" "$wt_dir" "$base_ref"
  mkdir -p "$wt_dir/.tmp"

  local main_root parent_db db_dir safe_name seeded_note="cold (no parent cache found)"
  main_root="$(resolve_main_root)"
  parent_db="$(find_parent_blood_db "$main_root" || true)"
  safe_name="${name//\//__}"
  db_dir="$wt_base/.blood-db/$safe_name"
  if [ -n "$parent_db" ] && [ -d "$parent_db" ]; then
    mkdir -p "$wt_base/.blood-db"
    rm -rf "$db_dir"
    cp -a --reflink=auto "$parent_db" "$db_dir"
    rm -f "$db_dir/"*.lock "$db_dir/"*.sock "$db_dir/daemon."* 2>/dev/null || true
    printf '%s\n' "$db_dir" > "$wt_dir/.tmp/blood-db.path"
    seeded_note="warm (reflink-seeded $db_dir from $parent_db)"
  fi

  cat <<EOF
[worktree] ready: $wt_dir (branch: $name from $base_ref)
[worktree] cache: $seeded_note
Next steps:
  cd "$wt_dir"
  thorn run -- ./scripts/dev.sh wpt --dev --smoke
  thorn run -- ./scripts/dev.sh lint-changed "$base_ref"
  ./scripts/dev.sh worktree-clean "$name"
EOF
}

cmd_worktree_clean() {
  local name=""
  local force=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --force|-f) force=1 ;;
      -h|--help)
        echo "Usage: ./scripts/dev.sh worktree-clean <name> [--force]"
        return 0
        ;;
      *)
        if [ -z "$name" ]; then
          name="$1"
        else
          echo "worktree-clean: unexpected argument: $1" >&2
          return 2
        fi
        ;;
    esac
    shift
  done

  if [ -z "$name" ]; then
    echo "Usage: ./scripts/dev.sh worktree-clean <name> [--force]" >&2
    return 2
  fi

  local wt_base wt_dir safe_name db_dir
  wt_base="$(resolve_worktree_base)"
  wt_dir="$wt_base/$name"
  safe_name="${name//\//__}"
  db_dir="$wt_base/.blood-db/$safe_name"

  if [ "$wt_dir" = "$ROOT" ]; then
    echo "worktree-clean: refusing to remove active worktree '$wt_dir'" >&2
    return 2
  fi

  if [ -e "$wt_dir" ]; then
    if [ "$force" -eq 1 ]; then
      git worktree remove --force "$wt_dir"
    else
      git worktree remove "$wt_dir"
    fi
  else
    git worktree prune
  fi

  rm -rf "$db_dir"

  if git show-ref --verify --quiet "refs/heads/$name"; then
    if [ "$force" -eq 1 ]; then
      git branch -D "$name"
    else
      git branch -d "$name"
    fi
  fi
  echo "[worktree-clean] removed $wt_dir and branch $name"
}

cmd="${1:-verify}"
shift || true

case "$cmd" in
  fetch)
    blood pkg fetch
    ;;
  check)
    blood check --all-errors
    ;;
  lint)
    blood lint pkg tools
    ;;
  lint-changed)
    cmd_lint_changed "$@"
    ;;
  test-fast)
    BLOOD_TEST_VM=1 blood test "${PURE_PKGS[@]}"
    ;;
  test-io)
    blood test "${IO_PKGS[@]}"
    ;;
  test)
    BLOOD_TEST_VM=1 blood test "${PURE_PKGS[@]}"
    blood test "${IO_PKGS[@]}"
    ;;
  test-native)
    blood test
    ;;
  wpt-build)
    cmd_wpt_build "$@"
    ;;
  wpt)
    python3 "$ROOT/scripts/wpt_cli.py" "$@"
    ;;
  bench-build)
    cmd_bench_build "$@"
    ;;
  bench-js)
    if [ ! -x "$ROOT/.tmp/js-bench-release" ]; then
      cmd_bench_build --release
    fi
    "$ROOT/.tmp/js-bench-release" --compare "$@"
    ;;
  worktree)
    cmd_worktree "$@"
    ;;
  worktree-clean)
    cmd_worktree_clean "$@"
    ;;
  verify)
    blood --version
    blood pkg fetch
    blood check --all-errors
    blood lint pkg tools
    BLOOD_TEST_VM=1 blood test "${PURE_PKGS[@]}"
    blood test "${IO_PKGS[@]}"
    ;;
  -h|--help|help)
    usage
    ;;
  *)
    echo "unknown command: $cmd" >&2
    usage >&2
    exit 2
    ;;
esac
