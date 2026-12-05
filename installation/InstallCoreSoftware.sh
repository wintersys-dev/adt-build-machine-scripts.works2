#!/bin/sh
#: Name:        InstallCoreSoftware.sh
#: Purpose:     This will install all software on the build machine. If you add new software that
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       InstallCoreSoftware.sh [options]
#:              InstallCoreSoftware.sh [-h|--help]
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
status () {
	${BUILD_HOME}/helpers/services/LogInitialStatusMessages.sh "${1}"
}

BUILD_HOME="$(cat /home/buildhome.dat)"
[ -r "${BUILD_HOME}/helpers/services/Environment.sh" ] && . "${BUILD_HOME}/helpers/services/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
	"${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
	exit 0
fi

buildos="${1}"

if [ "$(${AWK} -F= '/^NAME/{print $2}' /etc/os-release | "${GREP}" "Ubuntu")" != "" ]
then
	if [ ! -f /root/UPDATEDSOFTWARE ]
	then
		status "Performing software update....."
		${BUILD_HOME}/installation/RemoveUnattendedUpgrades.sh "ubuntu"
		${BUILD_HOME}/installation/InitialUpdate.sh "ubuntu"
	else
		${BUILD_HOME}/installation/RemoveUnattendedUpgrades.sh "ubuntu"
		${BUILD_HOME}/installation/UpdateAndUpgrade.sh "ubuntu"
	fi
fi

if [ "$(${AWK} -F= '/^NAME/{print $2}' /etc/os-release | "${GREP}" "Debian")" != "" ]
then
	if [ ! -f /root/UPDATEDSOFTWARE ]
	then
		status "Performing software update....."
		${BUILD_HOME}/installation/InitialUpdate.sh "debian"
	else
		${BUILD_HOME}/installation/UpdateAndUpgrade.sh "debian"
	fi
fi

if [ ! -f /root/DATASTORETOOL_INSTALLED ] &&  [ "${buildos}" = "ubuntu" ]
then
	status "Installing/Updating Datastore tools"
	${BUILD_HOME}/installation/InstallDatastoreTools.sh "ubuntu"
	"${TOUCH}" /root/DATASTORETOOL_INSTALLED
elif [ ! -f /root/DATASTORETOOL_INSTALLED ] && [ "${buildos}" = "debian" ]
then
	status "Installing/Updating Datastore tools"
	${BUILD_HOME}/installation/InstallDatastoreTools.sh "debian"
	"${TOUCH}" /root/DATASTORETOOL_INSTALLED
fi

if [ ! -f /root/UPDATEDSOFTWARE ] || [ "$(${FIND} ~/UPDATEDSOFTWARE -mmin +1440 -print)" != "" ]
then
	if [ ! -d /root/logs ]
	then
		"${MKDIR}" /root/logs
	fi

	upgrade_log="/root/logs/upgrade_out-$(${DATE} | ${SED} 's/ //g')"

	if [ "$(${BUILD_HOME}/helpers/services/IsHardcoreBuild.sh)" != "1" ]
	then
		status "##################################################################################################"
		status "I am about to make software changes on this machine. If you are OK with that, please press <enter>"
		status "##################################################################################################"
		read x
	fi

	if [ "$(${AWK} -F= '/^NAME/{print $2}' /etc/os-release | "${GREP}" "Ubuntu")" != "" ]
	then
		status "Installing Firewall"
		${BUILD_HOME}/installation/InstallFirewall.sh "ubuntu"
		status "Initialising Firewall"
		${BUILD_HOME}/services/security/firewall/InitialiseFirewall.sh "ubuntu"
		status "Installing/Updating Figlet"
		${BUILD_HOME}/installation/InstallFiglet.sh "ubuntu"
		status "Installing/Updating go"
		${BUILD_HOME}/installation/InstallGo.sh "ubuntu"
		status "Installing/Updating curl"
		${BUILD_HOME}/installation/InstallCurl.sh "ubuntu"
		status "Installing/Updating whois"
		${BUILD_HOME}/installation/InstallWhois.sh "ubuntu"
		status "Installing/Updating JQ"
		${BUILD_HOME}/installation/InstallJQ.sh "ubuntu"
		#	status "Installing/Updating Ansible"
		#		${BUILD_HOME}/installation/InstallAnsible.sh "ubuntu" >>${upgrade_log} 2>&1
		status "Installing/Updating Ruby"
		${BUILD_HOME}/installation/InstallRuby.sh "ubuntu"
		status "Installing/Updating SSHPass"
		${BUILD_HOME}/installation/InstallSSHPass.sh "ubuntu"
		status "Installing/Updating Sudo"
		${BUILD_HOME}/installation/InstallSudo.sh "ubuntu"
		status "Installing/Updating Cron"
		${BUILD_HOME}/installation/InstallCron.sh "ubuntu"
		status "Installing/Updating IpCalc"
		${BUILD_HOME}/installation/InstallIPCalc.sh "ubuntu"
		status "Installing/Updating Email Utilities"
		${BUILD_HOME}/installation/InstallEmailUtils.sh "ubuntu"
		status "Installing/Updating Virus Scanner"
		${BUILD_HOME}/installation/InstallVirusScanner.sh "ubuntu"
		status "Installing/Updating Text Browser"
		${BUILD_HOME}/installation/InstallTextBrowser.sh "ubuntu"
		"${TOUCH}" ${BUILD_HOME}/runtime/EXUPDATEDSOFTWARE
	elif [ "$(${AWK} -F= '/^NAME/{print $2}' /etc/os-release | "${GREP}" "Debian")" != "" ]
	then
		status "Installing Firewall"
		${BUILD_HOME}/installation/InstallFirewall.sh "debian"
		status "Initialising Firewall"
		${BUILD_HOME}/services/security/firewall/InitialiseFirewall.sh "debian"
		status "Installing/Updating Figlet"
		${BUILD_HOME}/installation/InstallFiglet.sh "debian"
		status "Installing/Updating go"
		${BUILD_HOME}/installation/InstallGo.sh "debian"
		status "Installing/Updating curl"
		${BUILD_HOME}/installation/InstallCurl.sh "debian"
		status "Installing/Updating whois"
		${BUILD_HOME}/installation/InstallWhois.sh "ubuntu"
		status "Installing/Updating JQ"
		${BUILD_HOME}/installation/InstallJQ.sh "debian"
		#	status "Installing/Updating Ansible"
		#	${BUILD_HOME}/installation/InstallAnsible.sh "debian" >>${upgrade_log} 2>&1
		status "Installing/Updating Ruby"
		${BUILD_HOME}/installation/InstallRuby.sh "debian"
		status "Installing/Updating SSHPass"
		${BUILD_HOME}/installation/InstallSSHPass.sh "debian"
		status "Installing/Updating Sudo"
		${BUILD_HOME}/installation/InstallSudo.sh "debian"
		status "Installing/Updating Cron"
		${BUILD_HOME}/installation/InstallCron.sh "debian"
		status "Installing/Updating IpCalc"
		${BUILD_HOME}/installation/InstallIPCalc.sh "debian"
		status "Installing/Updating Email Utilities"
		${BUILD_HOME}/installation/InstallEmailUtils.sh "debian"
		status "Installing/Updating Virus Scanner"
		${BUILD_HOME}/installation/InstallVirusScanner.sh "debian"
		status "Installing/Updating Text Browser"
		${BUILD_HOME}/installation/InstallTextBrowser.sh "debian"
		"${TOUCH}" ${BUILD_HOME}/runtime/EXUPDATEDSOFTWARE
	fi
	"${TOUCH}" /root/UPDATEDSOFTWARE
fi
