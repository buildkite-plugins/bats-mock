#!/usr/bin/env bats

load '../stub'

@test "Unstub all succeeds when no stubs have been created" {
  unstub_all
  [ ! -d "$BATS_MOCK_BINDIR" ]
}

@test "Unstub all succeeds when the stub directory is empty" {
  stub mycommand
  unstub mycommand

  unstub_all
  unstub_all
}

@test "Unstub all verifies and removes multiple fulfilled stubs" {
  stub first 'foo : :'
  stub second 'bar : :'
  first foo
  second bar

  unstub_all

  [ ! -e "$BATS_MOCK_BINDIR/first" ]
  [ ! -e "$BATS_MOCK_BINDIR/second" ]
  [ ! -e "$BATS_MOCK_TMPDIR/first-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/second-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/first-stub-run" ]
  [ ! -e "$BATS_MOCK_TMPDIR/second-stub-run" ]
}

@test "Unstub all continues after failures and reports every unmet plan" {
  stub first 'foo : :'
  stub middle 'bar : :'
  stub third 'baz : :'
  middle bar

  run unstub_all

  [ "$status" -eq 1 ]
  [ "$output" == "first has failed expectations
third has failed expectations" ]
  [ ! -e "$BATS_MOCK_BINDIR/first" ]
  [ ! -e "$BATS_MOCK_BINDIR/middle" ]
  [ ! -e "$BATS_MOCK_BINDIR/third" ]
  [ ! -e "$BATS_MOCK_TMPDIR/first-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/middle-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/third-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/middle-stub-run" ]
}

@test "Unstub all fails when only a later stub has an unmet plan" {
  stub first 'foo : :'
  stub second 'bar : :'
  first foo

  run unstub_all

  [ "$status" -eq 1 ]
  [ "$output" == "second has failed expectations" ]
  [ ! -e "$BATS_MOCK_BINDIR/first" ]
  [ ! -e "$BATS_MOCK_BINDIR/second" ]
}

@test "Unstub all propagates mismatched call failures" {
  stub mycommand 'foo : :'
  run mycommand bar
  [ "$status" -eq 1 ]

  run unstub_all

  [ "$status" -eq 1 ]
  [ "$output" == "mycommand has failed expectations" ]
  [ ! -e "$BATS_MOCK_BINDIR/mycommand" ]
}

@test "Unstub all handles spaces and hidden program names" {
  stub 'my command' ': :'
  stub .hidden ': :'
  'my command'
  .hidden

  unstub_all

  [ ! -e "$BATS_MOCK_BINDIR/my command" ]
  [ ! -e "$BATS_MOCK_BINDIR/.hidden" ]
}

@test "Unstub all ignores unrelated files and directories" {
  stub mycommand
  touch "$BATS_MOCK_BINDIR/unrelated"
  mkdir "$BATS_MOCK_TMPDIR/unrelated-stub-plan"

  unstub_all

  [ -f "$BATS_MOCK_BINDIR/unrelated" ]
  [ -d "$BATS_MOCK_TMPDIR/unrelated-stub-plan" ]
  [ ! -e "$BATS_MOCK_BINDIR/mycommand" ]
}

@test "Unstub all fails and cleans up when a planned stub executable is missing" {
  stub mycommand 'foo : :'
  rm "$BATS_MOCK_BINDIR/mycommand"

  run unstub_all

  [ "$status" -eq 1 ]
  [ "$output" == "mycommand is not stubbed
mycommand has failed expectations" ]
  [ ! -e "$BATS_MOCK_TMPDIR/mycommand-stub-plan" ]
}

@test "Unstub all verifies plans when pathname expansion is disabled" {
  stub mycommand 'foo : :'
  set -f

  run unstub_all

  [ "$status" -eq 1 ]
  [ "$output" == "mycommand has failed expectations" ]
  [ ! -e "$BATS_MOCK_TMPDIR/mycommand-stub-plan" ]
}

@test "Unstub all succeeds with no stubs when failglob is enabled" {
  shopt -s failglob

  unstub_all
}

@test "Unstub all preserves caller glob settings while cleaning up every plan" {
  stub mycommand ': :'
  stub .hidden ': :'
  mycommand
  .hidden
  set -f
  shopt -s failglob
  GLOBIGNORE='*'

  unstub_all

  [[ "$-" == *f* ]]
  shopt -q failglob
  [ "$GLOBIGNORE" == '*' ]
  [ ! -e "$BATS_MOCK_TMPDIR/mycommand-stub-plan" ]
  [ ! -e "$BATS_MOCK_TMPDIR/.hidden-stub-plan" ]
}
