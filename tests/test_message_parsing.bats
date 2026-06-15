#!/usr/bin/env bats
# Tests for message field parsing functions

load test_helper

# --- parse_chat_id ---

@test "parse_chat_id: extracts positive chat id" {
	local line='{"message":{"chat":{"id":110440209,"first_name":"John"}}}'
	run parse_chat_id "$line"
	assert_success
	assert_output "110440209"
}

@test "parse_chat_id: extracts negative group chat id" {
	local line='{"message":{"chat":{"id":-1001234567890,"title":"My Group"}}}'
	run parse_chat_id "$line"
	assert_success
	assert_output "-1001234567890"
}

@test "parse_chat_id: returns failure when no chat id present" {
	local line='{"message":{"text":"hello"}}'
	run parse_chat_id "$line"
	assert_failure
}

# --- parse_message_id ---

@test "parse_message_id: extracts message_id" {
	local line='{"message_id":42,"from":{"id":123}}'
	run parse_message_id "$line"
	assert_success
	assert_output "42"
}

@test "parse_message_id: extracts large message_id" {
	local line='{"message_id":999999,"from":{"id":123}}'
	run parse_message_id "$line"
	assert_success
	assert_output "999999"
}

@test "parse_message_id: returns failure when no message_id" {
	local line='{"from":{"id":123},"text":"hello"}'
	run parse_message_id "$line"
	assert_failure
}

# --- parse_text ---

@test "parse_text: extracts text from message" {
	local line='{"from":{"id":123},"text":"/hello"}}'
	run parse_text "$line"
	assert_success
	assert_output "/hello"
}

@test "parse_text: extracts text with spaces" {
	local line='{"from":{"id":123},"text":"/ping 1234"}}'
	run parse_text "$line"
	assert_success
	assert_output "/ping 1234"
}

@test "parse_text: returns failure when no text field" {
	local line='{"from":{"id":123},"sticker":{"file_id":"abc"}}}'
	run parse_text "$line"
	assert_failure
}

# --- parse_username ---

@test "parse_username: extracts username" {
	local line='{"from":{"id":123,"username":"john_doe","first_name":"John"}}'
	run parse_username "$line"
	assert_success
	assert_output "john_doe"
}

@test "parse_username: returns failure when no username" {
	local line='{"from":{"id":123,"first_name":"John"}}'
	run parse_username "$line"
	assert_failure
}

# --- parse_firstname ---

@test "parse_firstname: extracts first name" {
	local line='{"from":{"id":123,"first_name":"Andrea","username":"theMiddle"}}'
	run parse_firstname "$line"
	assert_success
	assert_output "Andrea"
}

@test "parse_firstname: returns failure when missing" {
	local line='{"from":{"id":123}}'
	run parse_firstname "$line"
	assert_failure
}

# --- parse_lastname ---

@test "parse_lastname: extracts last name" {
	local line='{"from":{"id":123,"first_name":"Andrea","last_name":"Menin"}}'
	run parse_lastname "$line"
	assert_success
	assert_output "Menin"
}

@test "parse_lastname: returns failure when missing" {
	local line='{"from":{"id":123,"first_name":"Andrea"}}'
	run parse_lastname "$line"
	assert_failure
}

# --- parse_from_id ---

@test "parse_from_id: extracts sender id" {
	local line='{"message":{"from":{"id":110440209,"first_name":"John"}}}'
	run parse_from_id "$line"
	assert_success
	assert_output "110440209"
}

@test "parse_from_id: returns failure when missing" {
	local line='{"message":{"text":"hello"}}'
	run parse_from_id "$line"
	assert_failure
}
