#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031 # Each test has its own paths and environment.
load '../stub'

# Exercise Windows installation on Unix too; actual native calls have their own file.
setup() {
  OSTYPE=cygwin
  # shellcheck source=windows/stub.bash
  source "$BATS_TEST_DIRNAME/../windows/stub.bash"
}

@test "Windows Bash-only stubs work without BATS_MOCK_SHIM" {
  unset BATS_MOCK_SHIM
  stub mycommand "'a\"b' '' : printf bash-only"
  [ ! -e "$BATS_MOCK_BINDIR/mycommand.shim" ]
  run mycommand 'a"b' ''
  [ "$status" -eq 0 ]
  [ "$output" == bash-only ]
  unstub mycommand
  [ ! -e "$BATS_MOCK_BINDIR/mycommand" ]
}

@test "Windows native stubs require both Git's launcher and its wrapper" {
  # Synthetic installations cover discovery without executing a fake native binary.
  local root=$BATS_TEST_TMPDIR/root layout
  mkdir -p "$root/bin"
  BATS_MOCK_SHIM=$BATS_TEST_TMPDIR/synthetic-shim
  printf synthetic-shim > "$BATS_MOCK_SHIM"
  BATS_MOCK_REAL_cygpath=$BATS_TEST_TMPDIR/synthetic-cygpath
  printf '#!/bin/sh\nprintf "%%s\\n" "%s"\n' "$root" > "$BATS_MOCK_REAL_cygpath"
  chmod +x "$BATS_MOCK_REAL_cygpath"
  for layout in no-wrapper cygwin git; do
    rm -f "$root/git-bash.exe" "$root/bin/bash.exe"
    [[ $layout == cygwin ]] || printf synthetic-launcher > "$root/git-bash.exe"
    [[ $layout == no-wrapper ]] || printf synthetic-wrapper > "$root/bin/bash.exe"
    stub mycommand ': printf bash-call'
    if [[ $layout == git ]]; then
      [ -f "$BATS_MOCK_BINDIR/mycommand.exe" ]
    else
      [ ! -e "$BATS_MOCK_BINDIR/mycommand.exe" ]
    fi
    run mycommand
    [ "$status" -eq 0 ]
    [ "$output" == bash-call ]
    unstub mycommand
  done
}

@test "Windows rejects a configured shim that is missing" {
  BATS_MOCK_SHIM=$BATS_TEST_TMPDIR/missing-shim
  run stub mycommand ': :'
  [ "$status" -eq 1 ]
  [ "$output" == 'BATS_MOCK_SHIM must name a Scoop-compatible shim executable' ]
  [ ! -e "$BATS_MOCK_BINDIR/mycommand" ]
}
