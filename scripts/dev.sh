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

PURE_PKGS=(pkg/html pkg/css pkg/layout pkg/paint pkg/webidl pkg/web-cap pkg/browser-ipc pkg/js)
IO_PKGS=(pkg/web-storage pkg/browser)

usage() {
  cat <<'EOF'
Usage: thorn run -- ./scripts/dev.sh <command>

Commands:
  fetch       Fetch locked Blood workspace packages
  check       Type-check all 10 workspace packages (blood check --all-errors)
  lint        Lint all 10 workspace packages (blood lint pkg)
  test-fast   Run all 8 pure packages on the Blood VM lane (BLOOD_TEST_VM=1)
  test-io     Run the 2 I/O packages (web-storage, browser) natively
  test        Run full 10-package test suite (test-fast + test-io)
  test-native Run all 10 packages natively (blood test)
  verify      Full CI gate: version, fetch, check, lint, test
EOF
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
    blood lint pkg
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
  verify)
    blood --version
    blood pkg fetch
    blood check --all-errors
    blood lint pkg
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
