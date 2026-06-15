#!/bin/bash

# BaTbot current version
VERSION="1.2"

# default token and chatid
# or run BaTbot with option: -t <token>
TELEGRAMTOKEN="<Your Bot Token>";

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

# ===== Shared Utility Functions =====

# Extract a JSON field value from a string.
# Usage: extract_json_field "$json_string" "field_name"
# Sets EXTRACTED_VALUE on success, returns 1 on failure.
extract_json_field() {
	local json="$1"
	local field="$2"
	if [[ "$json" =~ \"${field}\"\:\"([^\"]+)\" ]]; then
		EXTRACTED_VALUE="${BASH_REMATCH[1]}"
		return 0
	elif [[ "$json" =~ \"${field}\"\:([0-9\-]+) ]]; then
		EXTRACTED_VALUE="${BASH_REMATCH[1]}"
		return 0
	fi
	return 1
}

# Send a Telegram message to a given chat ID.
# Usage: send_message "$chat_id" "$text"
send_message() {
	local chat_id="$1"
	local text="$2"
	curl -s -d "text=${text}&chat_id=${chat_id}" \
		"https://api.telegram.org/bot${TELEGRAMTOKEN}/sendMessage" > /dev/null
}

# Substitute all BaTbot template variables in a command string.
# Usage: substitute_variables "$command"
# Relies on the caller having set: FROMID, USERNAME, FIRSTNAME, LASTNAME,
# CHATID, MSGID, TEXT, and BASH_REMATCH (for @R1, @R2, @R3).
substitute_variables() {
	local cmd="$1"
	cmd=${cmd//@USERID/$FROMID}
	cmd=${cmd//@USERNAME/$USERNAME}
	cmd=${cmd//@FIRSTNAME/$FIRSTNAME}
	cmd=${cmd//@LASTNAME/$LASTNAME}
	cmd=${cmd//@CHATID/$CHATID}
	cmd=${cmd//@MSGID/$MSGID}
	cmd=${cmd//@TEXT/$TEXT}
	cmd=${cmd//@FROMID/$FROMID}
	cmd=${cmd//@R1/$R1}
	cmd=${cmd//@R2/$R2}
	cmd=${cmd//@R3/$R3}
	echo "$cmd"
}

# ===== End Shared Utility Functions =====

FIRSTTIME=0;
BOTPATH="`dirname \"$0\"`";

echo "+"
while getopts :ht:c: OPTION; do
	case $OPTION in
		h)
			echo " BaTbot: Bash Telegram Bot"
			echo "+"
			echo " Usage: ${0} [-t <token>] [-c <seconds>]"
			exit;
		;;
		t)
			echo "Set Token to: ${OPTARG}";
			TELEGRAMTOKEN=$OPTARG;
		;;
		c)
			echo "Check for new messages every: ${OPTARG} seconds";
			CHECKNEWMSG=$OPTARG;
		;;
	esac
done
echo "+"

echo -e "\nInitializing BaTbot v${VERSION}"
ABOUTME=`curl -s "https://api.telegram.org/bot${TELEGRAMTOKEN}/getMe"`
if [[ "$ABOUTME" =~ \"ok\"\:true\, ]]; then
	if extract_json_field "$ABOUTME" "username"; then
		echo "Username: ${EXTRACTED_VALUE}";
	fi

	if extract_json_field "$ABOUTME" "first_name"; then
		echo "First name: ${EXTRACTED_VALUE}";
	fi

	if extract_json_field "$ABOUTME" "id"; then
		echo "Bot ID: ${EXTRACTED_VALUE}";
		BOTID=${EXTRACTED_VALUE};
	fi

else
	echo "Error: maybe wrong token... exit.";
	exit;
fi

if [ -e "${BOTPATH}/${BOTID}.lastmsg" ]; then
	FIRSTTIME=0;
else
	touch ${BOTPATH}/${BOTID}.lastmsg;
	FIRSTTIME=1;
fi

echo -e "Done. Waiting for new messages...\n"

while true; do
	MSGOUTPUT=$(curl -s "https://api.telegram.org/bot${TELEGRAMTOKEN}/getUpdates");
	MSGID=0;
	TEXT=0;
	FIRSTNAME="";
	LASTNAME="";
	echo "${MSGOUTPUT}" | while read -r line ; do
		if [[ "$line" =~ \"chat\"\:\{\"id\"\:([\-0-9]+)\, ]]; then
			CHATID=${BASH_REMATCH[1]};
		fi

		if extract_json_field "$line" "message_id"; then
			MSGID=${EXTRACTED_VALUE};
		fi

		if [[ "$line" =~ \"text\"\:\"(.+)\"\}\} ]]; then
			TEXT=${BASH_REMATCH[1]};
		fi

		if extract_json_field "$line" "username"; then
			USERNAME=${EXTRACTED_VALUE};
		fi

		if extract_json_field "$line" "first_name"; then
			FIRSTNAME=${EXTRACTED_VALUE};
		fi

		if extract_json_field "$line" "last_name"; then
			LASTNAME=${EXTRACTED_VALUE};
		fi

		if [[ "$line" =~ \"from\"\:\{\"id\"\:([0-9\-]+), ]]; then
			FROMID=" ${BASH_REMATCH[1]}";
		fi


		if [[ $MSGID -ne 0 && $CHATID -ne 0 ]]; then
			LASTMSGID=$(cat "${BOTID}.lastmsg");
			if [[ $MSGID -gt $LASTMSGID ]]; then
				echo "[chat ${CHATID}, from ${FROMID}] <${USERNAME} - ${FIRSTNAME} ${LASTNAME}> ${TEXT}";
				echo $MSGID > "${BOTID}.lastmsg";

				for s in "${!botcommands[@]}"; do
					if [[ "$TEXT" =~ \\${s} ]]; then
						R1="${BASH_REMATCH[1]}"
						R2="${BASH_REMATCH[2]}"
						R3="${BASH_REMATCH[3]}"
						CMDORIG=$(substitute_variables "${botcommands["$s"]}")

						echo "Command ${s} received, running cmd: ${CMDORIG}"
						CMDOUTPUT=`$CMDORIG`;

						if [ $FIRSTTIME -eq 1 ]; then
							echo "old message, i will not send any answer to user.";
						else
							send_message "$CHATID" "$CMDOUTPUT"
						fi
					fi
				done
			fi
		fi
	done

	FIRSTTIME=0;

	read -t $CHECKNEWMSG answer;
	if [[ "$answer" =~ ^\.msg[[:space:]]+([\-0-9a-zA-Z]+)[[:space:]]+(.*) ]]; then
		CHATID=${BASH_REMATCH[1]};
		MSGSEND=${BASH_REMATCH[2]};
		if [[ "$CHATID" =~ ^[a-zA-Z] ]]; then
			send_message "@${CHATID}" "$MSGSEND"
		else
			send_message "$CHATID" "$MSGSEND"
		fi
	fi

done

exit 0
