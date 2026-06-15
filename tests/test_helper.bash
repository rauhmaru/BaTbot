#!/bin/bash
# Test helper - loads bats libraries and the functions under test

BATS_TEST_DIRNAME="$(cd "$(dirname "$BATS_TEST_FILENAME")" && pwd)"
PROJECT_ROOT="$(cd "${BATS_TEST_DIRNAME}/.." && pwd)"

load "${BATS_TEST_DIRNAME}/test_helper/bats-support/load"
load "${BATS_TEST_DIRNAME}/test_helper/bats-assert/load"

# Source the functions library
source "${PROJECT_ROOT}/lib/batbot_functions.sh"
