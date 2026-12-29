#!/usr/bin/env bash

# The point of this test is to evaluate __gs_fd functionality

tl=$(git rev-parse --show-toplevel)
sources=(${tl}/dev/tests/test-funcs)
sources+=(${tl}/static/engine/streams)
sources+=(${tl}/static/client/functions/{logging,utility})
for s in ${sources[@]}; do source $s; done

echo "Unit test for static/engine/streams started"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/gs-fd-test.XXXXXX") || exit 1
trap 'rm -rf -- "$tmp"' EXIT

_valid_allocated_fd() {
  [[ "$1" =~ ^(0|[1-9][0-9]*)$ ]] || return 1

  if __gs_bash_ver_check 4.1; then
    (( $1 >= 10 ))
  else
    (( $1 >= 3 && $1 <= 9 ))
  fi
}

_write_fd() {
  local target="$1"
  shift
  printf '%s\n' "$@" >&"$target"
}

_stderr_test() (
  local TEST_STDERR_FD

  exec 2>"$tmp/stderr-original" || return 1
  printf 'before\n' >&2 || return 1

  __gs_fd open TEST_STDERR_FD dup 2 || return 1
  _valid_allocated_fd "$TEST_STDERR_FD" || return 1
  __gs_fd is-open "$TEST_STDERR_FD" || return 1

  exec 2>"$tmp/stderr-temporary" || return 1
  printf 'during\n' >&2 || return 1

  exec 2>&"$TEST_STDERR_FD" || return 1
  __gs_fd close "$TEST_STDERR_FD" || return 1
  __gs_fd is-open "$TEST_STDERR_FD"
  [[ $? == 1 ]] || return 1

  printf 'after\n' >&2 || return 1

  [[ $(<"$tmp/stderr-original") == $'before\nafter' && $(<"$tmp/stderr-temporary") == during ]]
)

_closed_standard_fd() (
  case "$1" in
    0) exec 0<&- ;;
    1) exec 1>&- ;;
    2) exec 2>&- ;;
    *) return 2 ;;
  esac
  __gs_fd is-open "$1"
)

_duplicate_closed() (
  __gs_fd open TEST_BADFD dup "$1"
) 2>/dev/null

run_fd_tests() {
  local TEST_RFD TEST_WFD TEST_RWFD TEST_DUPFD line

  printf '\n--- read and duplicate ---\n'
  printf 'first\nsecond\n' >"$tmp/input" || return 1

  _assert_no_subshell 0 'open read-only descriptor' __gs_fd open TEST_RFD r "$tmp/input" || return 1
  _assert_no_subshell 0 'read descriptor in correct allocation range' _valid_allocated_fd "$TEST_RFD" || return 1
  _assert_no_subshell 0 'read descriptor exists' __gs_fd is-open "$TEST_RFD"
  _assert_no_subshell 0 'duplicate read-only descriptor' __gs_fd open TEST_DUPFD dup "$TEST_RFD" || return 1
  _assert_no_subshell 0 'duplicate in correct allocation range' _valid_allocated_fd "$TEST_DUPFD" || return 1
  _assert_no_subshell 0 'duplicate has a distinct descriptor number' test "$TEST_DUPFD" != "$TEST_RFD" || return 1
  _assert_no_subshell 0 'duplicate exists' __gs_fd is-open "$TEST_DUPFD"
  _assert_no_subshell 0 'read first line from original' read -r -u "$TEST_RFD" line
  _assert_no_subshell 0 'first line matches' test "$line" == first
  _assert_no_subshell 0 'close original read descriptor' __gs_fd close "$TEST_RFD"
  _assert_no_subshell 1 'original read descriptor is closed' __gs_fd is-open "$TEST_RFD"
  _assert_no_subshell 0 'duplicate survived original close' __gs_fd is-open "$TEST_DUPFD"
  _assert_no_subshell 0 'read next line from duplicate' read -r -u "$TEST_DUPFD" line
  _assert_no_subshell 0 'duplicate shares the original file offset' test "$line" == second
  _assert_no_subshell 0 'close read duplicate' __gs_fd close "$TEST_DUPFD"
  _assert_no_subshell 1 'read duplicate is closed' __gs_fd is-open "$TEST_DUPFD"

  printf '\n--- write and duplicate ---\n'
  printf 'old content\n' >"$tmp/output" || return 1

  _assert_no_subshell 0 'open write-only descriptor' __gs_fd open TEST_WFD w "$tmp/output" || return 1
  _assert_no_subshell 0 'write descriptor in correct allocation range' _valid_allocated_fd "$TEST_WFD" || return 1
  _assert_no_subshell 0 'write descriptor exists' __gs_fd is-open "$TEST_WFD"
  _assert_no_subshell 0 'write mode truncates existing file' test ! -s "$tmp/output"
  _assert_no_subshell 0 'duplicate write-only descriptor' __gs_fd open TEST_DUPFD dup "$TEST_WFD" || return 1
  _assert_no_subshell 0 'duplicate has a distinct descriptor number' test "$TEST_DUPFD" != "$TEST_WFD" || return 1
  _assert_no_subshell 0 'write duplicate exists' __gs_fd is-open "$TEST_DUPFD"
  _assert_no_subshell 0 'write through original' _write_fd "$TEST_WFD" alpha
  _assert_no_subshell 0 'write through duplicate' _write_fd "$TEST_DUPFD" beta
  _assert_no_subshell 0 'close write duplicate' __gs_fd close "$TEST_DUPFD"
  _assert_no_subshell 1 'write duplicate is closed' __gs_fd is-open "$TEST_DUPFD"
  _assert_no_subshell 0 'original survived duplicate close' __gs_fd is-open "$TEST_WFD"
  _assert_no_subshell 0 'write again through original' _write_fd "$TEST_WFD" gamma
  _assert_no_subshell 0 'close original write descriptor' __gs_fd close "$TEST_WFD"
  _assert_no_subshell 1 'original write descriptor is closed' __gs_fd is-open "$TEST_WFD"
  _assert_no_subshell 0 'both descriptors wrote to the same file and shared offset' test "$(<"$tmp/output")" == $'alpha\nbeta\ngamma'

  printf '\n--- read/write ---\n'
  printf 'start\n' >"$tmp/rw" || return 1

  _assert_no_subshell 0 'open read/write descriptor' __gs_fd open TEST_RWFD rw "$tmp/rw" || return 1
  _assert_no_subshell 0 'read/write descriptor in correct allocation range' _valid_allocated_fd "$TEST_RWFD" || return 1
  _assert_no_subshell 0 'read/write descriptor exists' __gs_fd is-open "$TEST_RWFD"
  _assert_no_subshell 0 'existing data can be read' read -r -u "$TEST_RWFD" line
  _assert_no_subshell 0 'read/write input matches' test "$line" == start
  _assert_no_subshell 0 'write on same descriptor' _write_fd "$TEST_RWFD" end
  _assert_no_subshell 0 'close read/write descriptor' __gs_fd close "$TEST_RWFD"
  _assert_no_subshell 1 'read/write descriptor is closed' __gs_fd is-open "$TEST_RWFD"
  _assert_no_subshell 0 'read/write preserves original data' test "$(<"$tmp/rw")" == $'start\nend'

  printf '\n--- failure cases and stderr ---\n'
  _assert_no_subshell 1 'cannot duplicate a closed descriptor' _duplicate_closed "$TEST_RWFD"
  _assert_no_subshell 2 'reject invalid descriptor operand' __gs_fd is-open -
  _assert_no_subshell 0 'stdout exists' __gs_fd is-open 1
  _assert_no_subshell 0 'stderr exists' __gs_fd is-open 2
  _assert_no_subshell 1 'closed stdin is not reported as open' _closed_standard_fd 0
  _assert_no_subshell 1 'closed stdout is not reported as open' _closed_standard_fd 1
  _assert_no_subshell 1 'closed stderr is not reported as open' _closed_standard_fd 2
  _assert_no_subshell 0 'stderr can be saved, redirected, restored, and closed' _stderr_test

  return 0
}

run_fd_test() (
  local allocation="$1"
  local total=0 pass=0 fail=0 status=0

  if [[ "$allocation" == legacy ]]; then
    __gs_bash_ver_check() { return 1; }
  fi

  printf '\nAllocation: %s\n' "$allocation"

  run_fd_tests || status=$?

  printf '\nSummary: pass=%d fail=%d total=%d\n' \
    "$pass" "$fail" "$total"

  (( fail == 0 && status == 0 ))
)

status=0
run_fd_test dynamic || status=1
run_fd_test legacy || status=1
exit "$status"

