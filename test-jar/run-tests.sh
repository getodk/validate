#!/bin/bash -eu
set -o pipefail

log() { echo >&2 "[$(basename "$0")] $*"; }

t="$(mktemp --directory)"

jarPath="$(ls -ht build/libs/*.jar | head -n1)"
log "Testing JAR $jarPath ..."

log "Testing zip integrity..."
unzip -t "$jarPath"

assert_result() {
  local testType=$1
  local scenario=$2
  local expectedExitCode=$3
  local stdoutHeader=$4
  local stderrFooter=$5

  if [[ $exitCode != $expectedExitCode ]]; then
    log "[$testType:$scenario] --- stdout ---"
    cat "$t/stdout"
    log "[$testType:$scenario] --- stderr ---"
    cat "$t/stderr"
    log "[$testType:$scenario] !!!"
    log "[$testType:$scenario] !!! Failed: bad exit code"
    log "[$testType:$scenario] !!!"
    log "[$testType:$scenario] !!!   Expected: $expectedExitCode"
    log "[$testType:$scenario] !!!     Actual: $exitCode"
    log "[$testType:$scenario] !!!"
    exit 1
  fi

  xStdout="./test-jar/$scenario/expected.stdout"
  xStderr="./test-jar/$scenario/expected.stderr"
  [[ -f "$xStdout" ]] || (log "!!! expectation file not found: $xStdout" && exit 1)
  [[ -f "$xStderr" ]] || (log "!!! expectation file not found: $xStderr" && exit 1)

  log "[$testType:$scenario] Checking stdout..."
  diff "$t/stdout" <(printf %b "$stdoutHeader" && cat "$xStdout")
  log "[$testType:$scenario] Checking stderr..."
  diff <(sed -E "/\tat [a-zA-Z0-9\.\/]+\([a-zA-Z0-9]+\.java:[0-9]+\)/d" "$t/stderr") \
       <(cat "$xStderr" && printf %b "$stderrFooter")

  log "[$testType:$scenario] Everything looks OK."
}

test_file() {
  local scenario
  scenario="$(basename "$1")"
  local expectedExitCode=$2

  log "[file:$scenario] Testing file for scenario: $scenario ..."

  xmlPath="./test-jar/$scenario/form.xml"

  local exitCode=0
  java -jar "$jarPath" \
      "$xmlPath" \
      >"$t/stdout" \
      2>"$t/stderr" \
  || exitCode=$?

  expectedFooter=""
  if [[ "$expectedExitCode" != 0 ]]; then
    expectedFooter="\nThe following files failed validation:\n$xmlPath\n\nResult: Invalid\n"
  fi

  assert_result file "$scenario" "$expectedExitCode" "Validating: $xmlPath\n" "$expectedFooter"
}

test_stdin() {
  local scenario
  scenario="$(basename "$1")"
  local expectedExitCode=$2

  log "[stdin:$scenario] Testing stdin for scenario: $scenario ..."

  local exitCode=0
  java -jar "$jarPath" - \
      <"./test-jar/$scenario/form.xml" \
      >"$t/stdout" \
      2>"$t/stderr" \
  || exitCode=$?

  assert_result stdin "$scenario" "$expectedExitCode" "" ""
}

log "[file] Testing inputs from files..."
for goodScenario in ./test-jar/good-*/; do test_file "$goodScenario" 0; done
for  badScenario in ./test-jar/bad-*/;  do test_file  "$badScenario" 1; done

log "[stdin] Testing inputs from stdin..."
for goodScenario in ./test-jar/good-*/; do test_stdin "$goodScenario" 0; done
for  badScenario in ./test-jar/bad-*/;  do test_stdin  "$badScenario" 1; done

log "All JAR tests completed OK."
