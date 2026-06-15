#!/usr/bin/env bats
# Tests for Telegram API response parsing functions

load test_helper

# --- validate_api_response ---

@test "validate_api_response: returns 0 for valid ok:true response" {
	run validate_api_response '{"ok":true,"result":{"id":123}}'
	assert_success
}

@test "validate_api_response: returns 1 for ok:false response" {
	run validate_api_response '{"ok":false,"error_code":401}'
	assert_failure
}

@test "validate_api_response: returns 1 for empty response" {
	run validate_api_response ''
	assert_failure
}

@test "validate_api_response: returns 1 for malformed response" {
	run validate_api_response 'not json at all'
	assert_failure
}

# --- parse_bot_username ---

@test "parse_bot_username: extracts username from getMe response" {
	local response='{"ok":true,"result":{"id":123456,"is_bot":true,"first_name":"TestBot","username":"test_bot"}}'
	run parse_bot_username "$response"
	assert_success
	assert_output "test_bot"
}

@test "parse_bot_username: returns failure for missing username" {
	local response='{"ok":true,"result":{"id":123456,"is_bot":true}}'
	run parse_bot_username "$response"
	assert_failure
}

@test "parse_bot_username: handles underscores in username" {
	local response='{"ok":true,"result":{"username":"my_cool_bot_123"}}'
	run parse_bot_username "$response"
	assert_success
	assert_output "my_cool_bot_123"
}

# --- parse_bot_firstname ---

@test "parse_bot_firstname: extracts first_name from response" {
	local response='{"ok":true,"result":{"id":123,"first_name":"MyBot","username":"mybot"}}'
	run parse_bot_firstname "$response"
	assert_success
	assert_output "MyBot"
}

@test "parse_bot_firstname: returns failure when first_name missing" {
	local response='{"ok":true,"result":{"id":123}}'
	run parse_bot_firstname "$response"
	assert_failure
}

# --- parse_bot_id ---

@test "parse_bot_id: extracts numeric bot id" {
	local response='{"ok":true,"result":{"id":987654321,"is_bot":true,"first_name":"Bot"}}'
	run parse_bot_id "$response"
	assert_success
	assert_output "987654321"
}

@test "parse_bot_id: returns failure for missing id" {
	local response='{"ok":true,"result":{"first_name":"Bot"}}'
	run parse_bot_id "$response"
	assert_failure
}
