#!/usr/bin/env bats
# Tests for command-line argument parsing

load test_helper

# --- parse_args ---

@test "parse_args: -h flag outputs help" {
	run parse_args -h
	assert_success
	assert_output "help"
}

@test "parse_args: -t flag outputs token" {
	run parse_args -t "mytoken123"
	assert_success
	assert_output "token:mytoken123"
}

@test "parse_args: -c flag outputs check interval" {
	run parse_args -c 10
	assert_success
	assert_output "check:10"
}

@test "parse_args: multiple flags output all values" {
	run parse_args -t "abc" -c 5
	assert_success
	assert_line "token:abc"
	assert_line "check:5"
}

@test "parse_args: no arguments produces no output" {
	run parse_args
	assert_success
	assert_output ""
}
