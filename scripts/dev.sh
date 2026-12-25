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
export BLOOD_JOBS="${BLOOD_JOBS:-2}"
export PYTHONDONTWRITEBYTECODE=1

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

Fast WPT & swarm commands:
  wpt-build [--fast|--release]
                         Build workspace tools/wpt-runner into .tmp/wpt-runner-{fast,release}
                         (--fast: --opt 1 --lto off, default; --release: full LTO release)
  wpt [options]          Unified WPT runner (auto-builds stale runner; see `dev.sh wpt --help`)
                         Supports --smoke, --failing-from <prev.json>, --diff <base.json>,
                         --fail-on-regression, --suite <list>, --filter <substr>, --corpus
  worktree <name> [ref]  Create isolated swarm worktree at ../.blood-web-wt/<name> from [ref] (default: main)
  worktree-clean <name> [--force]
                         Remove swarm worktree ../.blood-web-wt/<name> and delete its branch
EOF
}

resolve_worktree_base() {
  local common_dir main_root
  common_dir="$(git rev-parse --git-common-dir)"
  if [[ "$common_dir" != /* ]]; then
    common_dir="$ROOT/$common_dir"
  fi
  main_root="$(cd "$common_dir/.." && pwd)"
  printf '%s/.blood-web-wt\n' "$(dirname "$main_root")"
}

cmd_wpt_build() {
  local mode="fast"
  while [ $# -gt 0 ]; do
    case "$1" in
      --fast) mode="fast" ;;
      --release) mode="release" ;;
      -h|--help)
        echo "Usage: thorn run -- ./scripts/dev.sh wpt-build [--fast|--release]"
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
  local out_bin
  local -a build_flags
  if [ "$mode" = "release" ]; then
    out_bin="$ROOT/.tmp/wpt-runner-release"
    build_flags=(--release)
  else
    out_bin="$ROOT/.tmp/wpt-runner-fast"
    build_flags=(--opt 1 --lto off)
  fi

  local t0 t1 elapsed
  t0="$(python3 -c 'import time; print(time.monotonic())')"
  blood build "${build_flags[@]}" wpt_runner.main -o "$out_bin"
  t1="$(python3 -c 'import time; print(time.monotonic())')"
  elapsed="$(python3 -c "print(f'{float(${t1}) - float(${t0}):.2f}s')")"
  echo "[wpt-build] built ($mode: ${build_flags[*]}) -> $out_bin in $elapsed"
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

  cat <<EOF
[worktree] ready: $wt_dir (branch: $name from $base_ref)
Next steps:
  cd "$wt_dir"
  thorn run -- ./scripts/dev.sh wpt --fast --smoke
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

  local wt_base wt_dir
  wt_base="$(resolve_worktree_base)"
  wt_dir="$wt_base/$name"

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
