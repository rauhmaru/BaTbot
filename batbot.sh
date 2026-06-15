#!/bin/bash

# BaTbot current version
VERSION="1.2"

# Read token from environment variable, or pass via -t flag.
# Do NOT hardcode real tokens in this script.
TELEGRAMTOKEN="${TELEGRAM_TOKEN:-}";

# how many seconds between check for new messages
# or run Batbot with option: -c <seconds>
CHECKNEWMSG=5;

# Authorized Telegram user IDs (numeric).
# Only these users may trigger bot commands.
# Leave empty to allow all users (NOT recommended).
# Example: AUTHORIZED_USERS=(123456789 987654321)
AUTHORIZED_USERS=()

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

# Escape a string so it is safe to interpolate into a shell command.
# Wraps the value in single quotes, escaping any embedded single quotes.
sanitize_input() {
	local raw="$1"
	printf '%s' "'${raw//\'/\'\\\'\'}'"
}

# Check whether a user ID is in the authorized list.
is_authorized() {
	local uid="$1"
	if [ ${#AUTHORIZED_USERS[@]} -eq 0 ]; then
		return 0
	fi
	for allowed in "${AUTHORIZED_USERS[@]}"; do
		if [[ "$uid" == "$allowed" ]]; then
			return 0
		fi
	done
	return 1
}

FIRSTTIME=0;
BOTPATH="$(dirname "$0")";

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
			echo "Set Token to: ****";
			TELEGRAMTOKEN="$OPTARG";
		;;
		c)
			if ! [[ "$OPTARG" =~ ^[0-9]+$ ]]; then
				echo "Error: -c requires a positive integer (seconds)."
				exit 1
			fi
			echo "Check for new messages every: ${OPTARG} seconds";
			CHECKNEWMSG="$OPTARG";
		;;
		*)
			echo "Unknown option: -${OPTARG}"
		;;
	esac
done
echo "+"

if [ -z "$TELEGRAMTOKEN" ]; then
	echo "Error: no token provided. Set TELEGRAM_TOKEN env var or use -t <token>."
	exit 1
fi

echo -e "\nInitializing BaTbot v${VERSION}"
ABOUTME=$(curl -s "https://api.telegram.org/bot${TELEGRAMTOKEN}/getMe")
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
	fi

else
	echo "Error: maybe wrong token... exit.";
	exit;
fi

if [ -e "${BOTPATH}/${BOTID}.lastmsg" ]; then
	FIRSTTIME=0;
else
	touch "${BOTPATH}/${BOTID}.lastmsg";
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
			LASTMSGID=$(cat "${BOTPATH}/${BOTID}.lastmsg");
			if [[ $MSGID -gt $LASTMSGID ]]; then
				echo "[chat ${CHATID}, from ${FROMID}] <${USERNAME} - ${FIRSTNAME} ${LASTNAME}> ${TEXT}";
				echo "$MSGID" > "${BOTPATH}/${BOTID}.lastmsg";

				FROMID_TRIMMED="${FROMID## }"
				if ! is_authorized "$FROMID_TRIMMED"; then
					echo "Unauthorized user ${FROMID_TRIMMED}, ignoring command."
					continue
				fi

				for s in "${!botcommands[@]}"; do
					if [[ "$TEXT" =~ \\${s} ]]; then
						CMDORIG=${botcommands["$s"]};
						CMDORIG=${CMDORIG//@USERID/$(sanitize_input "$FROMID")};
						CMDORIG=${CMDORIG//@USERNAME/$(sanitize_input "$USERNAME")};
						CMDORIG=${CMDORIG//@FIRSTNAME/$(sanitize_input "$FIRSTNAME")};
						CMDORIG=${CMDORIG//@LASTNAME/$(sanitize_input "$LASTNAME")};
						CMDORIG=${CMDORIG//@CHATID/$(sanitize_input "$CHATID")};
						CMDORIG=${CMDORIG//@MSGID/$(sanitize_input "$MSGID")};
						CMDORIG=${CMDORIG//@TEXT/$(sanitize_input "$TEXT")};
						CMDORIG=${CMDORIG//@FROMID/$(sanitize_input "$FROMID")};
						CMDORIG=${CMDORIG//@R1/$(sanitize_input "${BASH_REMATCH[1]}")};
						CMDORIG=${CMDORIG//@R2/$(sanitize_input "${BASH_REMATCH[2]}")};
						CMDORIG=${CMDORIG//@R3/$(sanitize_input "${BASH_REMATCH[3]}")};

						echo "Command ${s} received, running cmd: ${CMDORIG}"
						CMDOUTPUT=$(eval "$CMDORIG");

						if [ "$FIRSTTIME" -eq 1 ]; then
							echo "old message, i will not send any answer to user.";
						else
							curl -s --data-urlencode "text=${CMDOUTPUT}" -d "chat_id=${CHATID}" "https://api.telegram.org/bot${TELEGRAMTOKEN}/sendMessage" > /dev/null
						fi
					fi
				done
			fi
		fi
	done

	FIRSTTIME=0;

	read -r -t "$CHECKNEWMSG" answer;
	if [[ "$answer" =~ ^\.msg.([\-0-9]+).(.*) ]]; then
		CHATID=${BASH_REMATCH[1]};
		MSGSEND=${BASH_REMATCH[2]};
		curl -s --data-urlencode "text=${MSGSEND}" -d "chat_id=${CHATID}" "https://api.telegram.org/bot${TELEGRAMTOKEN}/sendMessage" > /dev/null;
	elif [[ "$answer" =~ ^\.msg.([a-zA-Z]+).(.*) ]]; then
		CHATID=${BASH_REMATCH[1]};
		MSGSEND=${BASH_REMATCH[2]};
		curl -s --data-urlencode "text=${MSGSEND}" -d "chat_id=@${CHATID}" "https://api.telegram.org/bot${TELEGRAMTOKEN}/sendMessage" > /dev/null;
	fi

done

exit 0
