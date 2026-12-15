#!/usr/bin/env bats
# shellcheck disable=SC2030,SC2031
# Bats runs each test in its own subshell.

load '../stub'

bats_require_minimum_version 1.5.0

function teardown() {
  unstub --allow-missing mycommand
}

@test "Report mismatched arguments and the expected plan" {
  stub mycommand 'foo : echo OK' 'bar : echo second' 'baz : echo third'
  mycommand foo
  run mycommand wrong
  [ "$status" -eq 1 ]
  [ "$output" == '' ]
  mycommand baz

  run --separate-stderr unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == '' ]
  [ "$stderr" == 'Unexpected call 2: mycommand wrong
Expected plan 2: bar : echo second' ]
  [ ! -e "${BATS_MOCK_BINDIR}/mycommand" ]
  [ ! -e "${BATS_MOCK_TMPDIR}/mycommand-stub-plan" ]
  [ ! -e "${BATS_MOCK_TMPDIR}/mycommand-stub-run" ]
}

@test "Report every extra call including calls without arguments" {
  stub mycommand ': :'
  mycommand
  run mycommand
  [ "$status" -eq 1 ]
  run mycommand extra
  [ "$status" -eq 1 ]

  run unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == 'Unexpected call 2: mycommand
Unexpected call 3: mycommand extra' ]
}

@test "Report missing calls after a successful call" {
  stub mycommand 'foo : :' 'bar : :' 'echo anything' '::echo hello : world' ': :'
  mycommand foo

  run unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == 'Missing call 2 for mycommand: bar : :
Missing call 3 for mycommand: echo anything
Missing call 4 for mycommand: ::echo hello : world
Missing call 5 for mycommand: : :' ]
}

@test "Report a plan that was never called with debugging enabled" {
  export MYCOMMAND_STUB_DEBUG=3
  stub mycommand 'foo : :'

  run unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == 'Missing call 1 for mycommand: foo : :' ]
}

@test "Report unexpected and missing calls together" {
  stub mycommand 'foo : :' 'bar : :'
  run mycommand wrong
  [ "$status" -eq 1 ]

  run unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == 'Unexpected call 1: mycommand wrong
Expected plan 1: foo : :
Missing call 2 for mycommand: bar : :' ]
}

@test "Quote unexpected arguments without evaluating them" {
  cd "$BATS_TEST_TMPDIR"
  stub mycommand
  # shellcheck disable=SC2016 # Literal shell syntax is the argument under test.
  run mycommand '' 'two words' '"quoted"' '$HOME' '$(touch unwanted)' $'line\nbreak'
  [ "$status" -eq 1 ]
  [ "$output" == '' ]

  run unstub mycommand
  [ "$status" -eq 1 ]
  # shellcheck disable=SC2016 # The report preserves literal shell syntax.
  [ "$output" == 'Unexpected call 1: mycommand '\'\'' two\ words \"quoted\" \$HOME \$\(touch\ unwanted\) $'\''line\nbreak'\' ]
  [ ! -e unwanted ]
}

@test "A new stub does not inherit earlier failure reports" {
  stub mycommand
  run mycommand wrong
  [ "$status" -eq 1 ]
  run unstub mycommand
  [ "$status" -eq 1 ]

  stub mycommand 'foo : :'
  mycommand foo
  run unstub mycommand
  [ "$status" -eq 0 ]
  [ "$output" == '' ]
}

@test "Incremental stubbing preserves earlier failure reports" {
  stub mycommand 'foo : :'
  run mycommand wrong
  [ "$status" -eq 1 ]
  stub mycommand 'bar : :'
  mycommand bar

  run unstub mycommand
  [ "$status" -eq 1 ]
  [ "$output" == 'Unexpected call 1: mycommand wrong
Expected plan 1: foo : :' ]
}

@test "An empty plan succeeds quietly with debugging enabled" {
  export MYCOMMAND_STUB_DEBUG=3
  stub mycommand

  run unstub mycommand
  [ "$status" -eq 0 ]
  [ "$output" == '' ]
}
