#!/usr/bin/env bats
# Tests for .msg console command parsing

load test_helper

# --- parse_msg_command ---

@test "parse_msg_command: parses numeric chat id message" {
	run parse_msg_command '.msg 110440209 hello there!'
	assert_success
	assert_output "numeric 110440209 hello there!"
}

@test "parse_msg_command: parses negative numeric chat id" {
	run parse_msg_command '.msg -1001234567 group message'
	assert_success
	assert_output "numeric -1001234567 group message"
}

@test "parse_msg_command: parses alphabetic channel name" {
	run parse_msg_command '.msg mychannel hello world'
	assert_success
	assert_output "alpha mychannel hello world"
}

@test "parse_msg_command: returns failure for non-msg input" {
	run parse_msg_command 'hello there'
	assert_failure
}

@test "parse_msg_command: returns failure for empty input" {
	run parse_msg_command ''
	assert_failure
}

@test "parse_msg_command: parses message with special characters" {
	run parse_msg_command '.msg 12345 hey!!! :) how are you?'
	assert_success
	assert_output "numeric 12345 hey!!! :) how are you?"
}

@test "parse_msg_command: parses single-word message" {
	run parse_msg_command '.msg 99999 ok'
	assert_success
	assert_output "numeric 99999 ok"
}
