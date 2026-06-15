#!/usr/bin/env bats
# Tests for variable substitution in bot commands

load test_helper

# --- substitute_variables ---

@test "substitute_variables: replaces @USERID" {
	run substitute_variables 'echo Your id is: @USERID' "12345" "" "" "" "" "" "" ""
	assert_success
	assert_output "echo Your id is: 12345"
}

@test "substitute_variables: replaces @USERNAME" {
	run substitute_variables 'echo Hello @USERNAME' "" "john_doe" "" "" "" "" "" ""
	assert_success
	assert_output "echo Hello john_doe"
}

@test "substitute_variables: replaces @FIRSTNAME" {
	run substitute_variables 'echo Hi @FIRSTNAME' "" "" "Andrea" "" "" "" "" ""
	assert_success
	assert_output "echo Hi Andrea"
}

@test "substitute_variables: replaces @LASTNAME" {
	run substitute_variables 'echo @LASTNAME' "" "" "" "Menin" "" "" "" ""
	assert_success
	assert_output "echo Menin"
}

@test "substitute_variables: replaces @CHATID" {
	run substitute_variables 'echo chat: @CHATID' "" "" "" "" "110440" "" "" ""
	assert_success
	assert_output "echo chat: 110440"
}

@test "substitute_variables: replaces @MSGID" {
	run substitute_variables 'echo msg: @MSGID' "" "" "" "" "" "42" "" ""
	assert_success
	assert_output "echo msg: 42"
}

@test "substitute_variables: replaces @TEXT" {
	run substitute_variables 'echo got: @TEXT' "" "" "" "" "" "" "/hello world" ""
	assert_success
	assert_output "echo got: /hello world"
}

@test "substitute_variables: replaces @FROMID" {
	run substitute_variables 'echo from: @FROMID' "" "" "" "" "" "" "" "99999"
	assert_success
	assert_output "echo from: 99999"
}

@test "substitute_variables: replaces @R1 regex group" {
	run substitute_variables 'echo Pong: @R1' "" "" "" "" "" "" "" "" "abc123"
	assert_success
	assert_output "echo Pong: abc123"
}

@test "substitute_variables: replaces @R2 regex group" {
	run substitute_variables 'echo @R1 @R2' "" "" "" "" "" "" "" "" "first" "second"
	assert_success
	assert_output "echo first second"
}

@test "substitute_variables: replaces @R3 regex group" {
	run substitute_variables 'echo @R1 @R2 @R3' "" "" "" "" "" "" "" "" "a" "b" "c"
	assert_success
	assert_output "echo a b c"
}

@test "substitute_variables: replaces multiple variables in one command" {
	run substitute_variables 'echo Hi @FIRSTNAME (@USERNAME), your id is @USERID' "777" "jdoe" "John" "" "" "" "" ""
	assert_success
	assert_output "echo Hi John (jdoe), your id is 777"
}

@test "substitute_variables: leaves command unchanged when no variables present" {
	run substitute_variables 'uptime' "" "" "" "" "" "" "" ""
	assert_success
	assert_output "uptime"
}

@test "substitute_variables: handles empty variable values gracefully" {
	run substitute_variables 'echo @FIRSTNAME @LASTNAME' "" "" "" "" "" "" "" ""
	assert_success
	assert_output "echo  "
}
