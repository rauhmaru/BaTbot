#!/bin/bash

set -o pipefail

# BaTbot current version
VERSION="1.2"

# Log an error message to stderr
log_error() {
	echo "[ERROR] $*" >&2
}

# Log a warning message to stderr
log_warn() {
	echo "[WARN] $*" >&2
}

# Send a Telegram API request and check for errors.
# Usage: telegram_api <method> [curl extra args...]
# Returns the response body on success, exits 1 on network failure,
# and prints an error on API-level failure.
telegram_api() {
	local method="$1"; shift
	local response
	response=$(curl -sS "https://api.telegram.org/bot${TELEGRAMTOKEN}/${method}" "$@") || {
		log_error "Network request to Telegram API (${method}) failed (curl exit code: $?)"
		return 1
	}
	if [[ "$response" =~ \"ok\"\:false ]]; then
		local desc="unknown error"
		if [[ "$response" =~ \"description\"\:\"([^\"]+)\" ]]; then
			desc="${BASH_REMATCH[1]}"
		fi
		log_error "Telegram API error (${method}): ${desc}"
		echo "$response"
		return 1
	fi
	echo "$response"
	return 0
}

# default token and chatid
# or run BaTbot with option: -t <token>
TELEGRAMTOKEN="<Your Bot Token>";

# Check for required dependencies
if ! command -v curl &>/dev/null; then
	log_error "curl is required but not found in PATH."
	exit 1
fi

if [[ "${BASH_VERSINFO[0]}" -lt 4 ]]; then
	log_error "Bash 4+ is required for associative arrays. Current version: ${BASH_VERSION}"
	exit 1
fi

# how many seconds between check for new messages
# or run Batbot with option: -c <seconds>
CHECKNEWMSG=5;

# Commands
# you have to use this exactly syntax: ["/mycommand"]='<system command>'
# please, don't forget to remove all example commands!
declare -A botcommands
botcommands=(

	["/myid"]='echo Your user id is: @USERID'

	["/myuser"]='echo Your username is: @USERNAME'

	["/ping ([a-zA-Z0-9]+)"]='echo Pong: @R1'

	["/hello"]='echo Hi @FIRSTNAME, pleased to meet you :)'

	["/uptime"]="uptime"

)

# + end config
# +
# +
# +

FIRSTTIME=0;
BOTPATH="`dirname \"$0\"`";

echo "+"
while getopts :ht:c: OPTION; do
	case $OPTION in
		h)
			echo " BaTbot: Bash Telegram Bot"
			echo "+"
			echo " Usage: ${0} [-t <token>] [-c <seconds>]"
			exit 0;
		;;
		t)
			echo "Set Token to: ${OPTARG}";
			TELEGRAMTOKEN=$OPTARG;
		;;
		c)
			if ! [[ "$OPTARG" =~ ^[0-9]+$ ]] || [[ "$OPTARG" -eq 0 ]]; then
				log_error "Invalid interval '${OPTARG}': must be a positive integer."
				exit 1
			fi
			echo "Check for new messages every: ${OPTARG} seconds";
			CHECKNEWMSG=$OPTARG;
		;;
	esac
done
echo "+"

echo -e "\nInitializing BaTbot v${VERSION}"
ABOUTME=$(telegram_api "getMe")
if [[ $? -ne 0 ]]; then
	log_error "Failed to connect to Telegram API. Check your network connection and bot token."
	exit 1
fi

if [[ "$ABOUTME" =~ \"ok\"\:true\, ]]; then
	if [[ "$ABOUTME" =~ \"username\"\:\"([^\"]+)\" ]]; then
		echo "Username: ${BASH_REMATCH[1]}";
	fi

	if [[ "$ABOUTME" =~ \"first_name\"\:\"([^\"]+)\" ]]; then
		echo "First name: ${BASH_REMATCH[1]}";
	fi

	if [[ "$ABOUTME" =~ \"id\"\:([0-9\-]+), ]]; then
		echo "Bot ID: ${BASH_REMATCH[1]}";
		BOTID=${BASH_REMATCH[1]};
	else
		log_error "Could not parse Bot ID from API response."
		exit 1
	fi
else
	log_error "Telegram API rejected the bot token. Verify the token is correct."
	exit 1
fi

if [ -e "${BOTPATH}/${BOTID}.lastmsg" ]; then
	FIRSTTIME=0;
else
	if ! touch "${BOTPATH}/${BOTID}.lastmsg"; then
		log_error "Cannot create state file '${BOTPATH}/${BOTID}.lastmsg'. Check directory permissions."
		exit 1
	fi
	FIRSTTIME=1;
fi

echo -e "Done. Waiting for new messages...\n"

while true; do
	MSGOUTPUT=$(telegram_api "getUpdates");
	if [[ $? -ne 0 ]]; then
		log_warn "Failed to fetch updates. Retrying in ${CHECKNEWMSG}s..."
		sleep "$CHECKNEWMSG"
		continue
	fi
	MSGID=0;
	TEXT=0;
	FIRSTNAME="";
	LASTNAME="";
	echo "${MSGOUTPUT}" | while read -r line ; do
		if [[ "$line" =~ \"chat\"\:\{\"id\"\:([\-0-9]+)\, ]]; then
			CHATID=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"message\_id\"\:([0-9]+)\, ]]; then
			MSGID=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"text\"\:\"(.+)\"\}\} ]]; then
			TEXT=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"username\"\:\"([^\"]+)\" ]]; then
			USERNAME=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"first_name\"\:\"([^\"]+)\" ]]; then
			FIRSTNAME=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"last_name\"\:\"([^\"]+)\" ]]; then
			LASTNAME=${BASH_REMATCH[1]};
		fi

		if [[ "$line" =~ \"from\"\:\{\"id\"\:([0-9\-]+), ]]; then
			FROMID=" ${BASH_REMATCH[1]}";
		fi


		if [[ $MSGID -ne 0 && $CHATID -ne 0 ]]; then
			LASTMSGID=$(cat "${BOTID}.lastmsg" 2>/dev/null) || LASTMSGID=0
			if ! [[ "$LASTMSGID" =~ ^[0-9]+$ ]]; then
				log_warn "Corrupted state file '${BOTID}.lastmsg' (content: '${LASTMSGID}'). Resetting to 0."
				LASTMSGID=0
			fi
			if [[ $MSGID -gt $LASTMSGID ]]; then
				echo "[chat ${CHATID}, from ${FROMID}] <${USERNAME} - ${FIRSTNAME} ${LASTNAME}> ${TEXT}";
				if ! echo "$MSGID" > "${BOTID}.lastmsg"; then
					log_error "Failed to write message ID to '${BOTID}.lastmsg'."
				fi

				for s in "${!botcommands[@]}"; do
					if [[ "$TEXT" =~ \\${s} ]]; then
						CMDORIG=${botcommands["$s"]};
						CMDORIG=${CMDORIG//@USERID/$FROMID};
						CMDORIG=${CMDORIG//@USERNAME/$USERNAME};
						CMDORIG=${CMDORIG//@FIRSTNAME/$FIRSTNAME};
						CMDORIG=${CMDORIG//@LASTNAME/$LASTNAME};
						CMDORIG=${CMDORIG//@CHATID/$CHATID};
						CMDORIG=${CMDORIG//@MSGID/$MSGID};
						CMDORIG=${CMDORIG//@TEXT/$TEXT};
						CMDORIG=${CMDORIG//@FROMID/$FROMID};
						CMDORIG=${CMDORIG//@R1/${BASH_REMATCH[1]}};
						CMDORIG=${CMDORIG//@R2/${BASH_REMATCH[2]}};
						CMDORIG=${CMDORIG//@R3/${BASH_REMATCH[3]}};

						echo "Command ${s} received, running cmd: ${CMDORIG}"
						CMDOUTPUT=$(eval "$CMDORIG" 2>&1)
						CMDEXIT=$?
						if [[ $CMDEXIT -ne 0 ]]; then
							log_warn "Command '${s}' exited with code ${CMDEXIT}"
						fi

						if [ $FIRSTTIME -eq 1 ]; then
							echo "old message, i will not send any answer to user.";
						else
							SENDRESP=$(telegram_api "sendMessage" -d "text=${CMDOUTPUT}&chat_id=${CHATID}")
							if [[ $? -ne 0 ]]; then
								log_warn "Failed to send reply to chat ${CHATID}"
							fi
						fi
					fi
				done
			fi
		fi
	done

	FIRSTTIME=0;

	read -t $CHECKNEWMSG answer;
	if [[ "$answer" =~ ^\.msg.([\-0-9]+).(.*) ]]; then
		CHATID=${BASH_REMATCH[1]};
		MSGSEND=${BASH_REMATCH[2]};
		SENDRESP=$(telegram_api "sendMessage" -d "text=${MSGSEND}&chat_id=${CHATID}")
		if [[ $? -ne 0 ]]; then
			log_error "Failed to send message to chat ${CHATID}"
		fi
	elif [[ "$answer" =~ ^\.msg.([a-zA-Z]+).(.*) ]]; then
		CHATID=${BASH_REMATCH[1]};
		MSGSEND=${BASH_REMATCH[2]};
		SENDRESP=$(telegram_api "sendMessage" -d "text=${MSGSEND}&chat_id=@${CHATID}")
		if [[ $? -ne 0 ]]; then
			log_error "Failed to send message to chat @${CHATID}"
		fi
	fi

done

exit 0
