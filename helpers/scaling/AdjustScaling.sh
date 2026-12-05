#!/bin/sh
#: Name:        AdjustScaling.sh
#: Purpose:     Wintersys Agile Deployment Toolkit script (AdjustScaling.sh).
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       AdjustScaling.sh [options]
#:              AdjustScaling.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
BUILD_HOME="$(cat /home/buildhome.dat)"
[ -r "${BUILD_HOME}/helpers/services/Environment.sh" ] && . "${BUILD_HOME}/helpers/services/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
	"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
	exit 0
fi

CLOUDHOST="$(${BUILD_HOME}/helpers/services/GetVariableValue.sh CLOUDHOST)"
BUILD_IDENTIFIER="$(${BUILD_HOME}/helpers/services/GetVariableValue.sh BUILD_IDENTIFIER)"
REGION="$(${BUILD_HOME}/helpers/services/GetVariableValue.sh REGION)"

MAX_WEBSERVERS="20"

sourcefile="${BUILD_HOME}/runtime/${CLOUDHOST}/${BUILD_IDENTIFIER}/scaling/scaling.conf"
authorised_to_scale_file="${BUILD_HOME}/runtime/${CLOUDHOST}/${BUILD_IDENTIFIER}/scaling/authorised_to_scale.conf"

machine_type="autoscaler"
machine_type_token="as"

if [ ! -f  ./AdjustScaling.sh ]
then
	"${ECHO}" "Sorry, this script has to be run from the ${BUILD_HOME}/helpers/services subdirectory"
	exit
fi

if [ ! -f ${BUILD_HOME}/runtime/${CLOUDHOST}/${BUILD_IDENTIFIER}/scaling ]
then
	"${MKDIR}" -p ${BUILD_HOME}/runtime/${CLOUDHOST}/${BUILD_IDENTIFIER}/scaling
fi

if [ "$(${BUILD_HOME}/helpers/services/GetVariableValue.sh DEPLOYMENT_MODE)" != "PRODUCTION" ]
then
	"${ECHO}" "You are not in PRODUCTION mode, cannot set scaling parameters"
	exit
fi

"${ECHO}" "Please enter the number of webservers you want to be provisioned and active"
read no_webservers

case "${no_webservers}" in
	# Check if empty or contains anything other than digits
	''|*[!0-9]*)
		"${ECHO}" "Error: Number of webservers must be a positive integer."
		exit
		;;
	*)
		# Check if the no_webservers is within the 0-${MAX_WEBSERVERS} range
		if [ "${no_webservers}" -ge "0" ] && [ "${no_webservers}" -le "${MAX_WEBSERVERS}" ]
		then
			"${ECHO}" "Valid number of webservers set: ${no_webservers}"
		else
			"${ECHO}" "Error: number of webservers must be between 1 and ${MAX_WEBSERVERS}"
			exit
		fi
		;;
esac

if [ -f ${sourcefile} ]
then
	"${RM}" ${sourcefile}
fi

start_index="1"
no_autoscalers="$(${BUILD_HOME}/services/server/NumberOfServers.sh "as-${REGION}-${BUILD_IDENTIFIER}" ${CLOUDHOST})"

span="$(${EXPR} ${no_webservers} - ${start_index} + 1)"
base="$((span / no_autoscalers))"
remainder="$((span % no_autoscalers))"

current_start="${start_index}"
count="0"

while [ "${count}" -lt "${no_autoscalers}" ]
do
	if [ "${count}" -lt "${remainder}" ]
	then
		current_size="$((base + 1))"
	else
		current_size="${base}"
	fi

	if [ "${current_size}" -ge "0" ]
	then
		current_end="$((current_start + current_size))"
		"${ECHO}" "Autoscaler $((count + 1)) is responsible for provisioning $((current_end - current_start)) webservers" >> ${sourcefile}
		current_start="$((current_end + 1))"
	fi

	count="$((count + 1))"
done

token_to_match="${machine_type_token}-$(${BUILD_HOME}/helpers/services/GetVariableValue.sh REGION)-${BUILD_IDENTIFIER}"

if [ -f ${BUILD_HOME}/runtime/${CLOUDHOST}/${BUILD_IDENTIFIER}/VPC-ACTIVE ]
then
	ips="$(${BUILD_HOME}/services/server/GetServerPrivateIPAddresses.sh ${token_to_match} ${CLOUDHOST} ${BUILD_HOME})"
else
	ips="$(${BUILD_HOME}/services/server/GetServerPublicIPAddresses.sh ${token_to_match} ${CLOUDHOST} ${BUILD_HOME})"
fi

"${CP}" /dev/null ${authorised_to_scale_file}

for ip in ${ips}
do
	if [ "$(${BUILD_HOME}/helpers/scaling/TestIfScalingAllowed.sh ${ip})" = "SCALING_ENABLED" ]
	then
		"${ECHO}" "${ip}" >> ${authorised_to_scale_file}
	fi
done

if [ "$(${WC} -l ${authorised_to_scale_file} | ${AWK} '{print $1}')" = "${no_autoscalers}" ]
then
	for ip in $("${CAT}" ${authorised_to_scale_file})
	do
		${BUILD_HOME}/helpers/scaling/UpdateAutoscalersWithScalingConfig.sh ${ip}
	done
else
	"${ECHO}" "Not all your autoscalers are allowing scaling events right now"
fi
