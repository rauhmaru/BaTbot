#!/bin/bash
# BaTbot Functions Library
# Extracted testable functions from batbot.sh

# Parse bot info from Telegram API JSON response
# Usage: parse_bot_username "<json_response>"
parse_bot_username() {
	local response="$1"
	if [[ "$response" =~ \"username\"\:\"([^\"]+)\" ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_bot_firstname() {
	local response="$1"
	if [[ "$response" =~ \"first_name\"\:\"([^\"]+)\" ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_bot_id() {
	local response="$1"
	if [[ "$response" =~ \"id\"\:([0-9\-]+), ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

# Validate Telegram API response
# Returns 0 if response indicates success, 1 otherwise
validate_api_response() {
	local response="$1"
	if [[ "$response" =~ \"ok\"\:true\, ]]; then
		return 0
	fi
	return 1
}

# Parse message fields from Telegram update JSON
parse_chat_id() {
	local line="$1"
	if [[ "$line" =~ \"chat\"\:\{\"id\"\:([\-0-9]+)\, ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_message_id() {
	local line="$1"
	if [[ "$line" =~ \"message\_id\"\:([0-9]+)\, ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_text() {
	local line="$1"
	if [[ "$line" =~ \"text\"\:\"(.+)\"\}\} ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_username() {
	local line="$1"
	if [[ "$line" =~ \"username\"\:\"([^\"]+)\" ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_firstname() {
	local line="$1"
	if [[ "$line" =~ \"first_name\"\:\"([^\"]+)\" ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_lastname() {
	local line="$1"
	if [[ "$line" =~ \"last_name\"\:\"([^\"]+)\" ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

parse_from_id() {
	local line="$1"
	if [[ "$line" =~ \"from\"\:\{\"id\"\:([0-9\-]+), ]]; then
		echo "${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

# Substitute BaTbot variables in a command string
# Usage: substitute_variables "<cmd>" "<userid>" "<username>" "<firstname>" "<lastname>" "<chatid>" "<msgid>" "<text>" "<fromid>" "<r1>" "<r2>" "<r3>"
substitute_variables() {
	local cmd="$1"
	local userid="$2"
	local username="$3"
	local firstname="$4"
	local lastname="$5"
	local chatid="$6"
	local msgid="$7"
	local text="$8"
	local fromid="$9"
	local r1="${10}"
	local r2="${11}"
	local r3="${12}"

	cmd=${cmd//@USERID/$userid}
	cmd=${cmd//@USERNAME/$username}
	cmd=${cmd//@FIRSTNAME/$firstname}
	cmd=${cmd//@LASTNAME/$lastname}
	cmd=${cmd//@CHATID/$chatid}
	cmd=${cmd//@MSGID/$msgid}
	cmd=${cmd//@TEXT/$text}
	cmd=${cmd//@FROMID/$fromid}
	cmd=${cmd//@R1/$r1}
	cmd=${cmd//@R2/$r2}
	cmd=${cmd//@R3/$r3}

	echo "$cmd"
}

# Parse .msg console command
# Usage: parse_msg_command "<input>"
# Returns: "<chatid> <message>" or empty on failure
parse_msg_command() {
	local answer="$1"
	if [[ "$answer" =~ ^\.msg.([\-0-9]+).(.*) ]]; then
		echo "numeric ${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"
		return 0
	elif [[ "$answer" =~ ^\.msg.([a-zA-Z]+).(.*) ]]; then
		echo "alpha ${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"
		return 0
	fi
	return 1
}

# Match a text against a bot command pattern
# Usage: match_command "<text>" "<pattern>"
# Returns 0 if matched, 1 otherwise; sets BASH_REMATCH
match_command() {
	local text="$1"
	local pattern="$2"
	if [[ "$text" =~ \\${pattern} ]]; then
		return 0
	fi
	return 1
}

# Parse command-line arguments
# Usage: parse_args "$@"
# Sets global variables: TELEGRAMTOKEN, CHECKNEWMSG
parse_args() {
	local OPTIND=1
	while getopts :ht:c: OPTION "$@"; do
		case $OPTION in
			h)
				echo "help"
				return 0
			;;
			t)
				echo "token:${OPTARG}"
			;;
			c)
				echo "check:${OPTARG}"
			;;
		esac
	done
	return 0
}
