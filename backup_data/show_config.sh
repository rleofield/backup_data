#!/bin/bash

# file: show_config.sh
# bk_version  26.11.1


# Copyright (C) 2017-2026 Richard Albrecht
# www.rleofield.de

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <http://www.gnu.org/licenses/>.
#------------------------------------------------------------------------------



. ./cfg.working_folder
. ./cfg.projects


cd $bv_workingfolder
if [ ! -d $bv_workingfolder ] && [ ! $( pwd ) = $bv_workingfolder ]
then
	echo "WD '$bv_workingfolder'"
	echo "WD is wrong"
	exit 1
fi

set -u

lv_backup_source_folder_exists="0"
if [  $# -gt 0 ]
then
	lv_backup_source_folder_exists=$1
	lv_backup_source_folder_exists="1"
fi



log_RSNAPSHOT=""
function dlog1 {
	echo "$log_RSNAPSHOT -->  $1"
}
###### some functions ############
function decode_pdiff_local {
	local _interval=$1
	local _oldifs=$IFS
	IFS=':'
	# split into array
	local _array=(${_interval})
	IFS=$_oldifs
	local _length=${#_array[@]}

	# use num# = use base 10,  to prevent interpretation as octal numbers.

	# mm only
	local _result_minutes=10#${_array[0]}
	local _hours=0
	local _minutes=0
	local _days=0
	if test $_length -eq "2"
	then
		# is hh:mm
		_hours=10#${_array[0]}
		_minutes=10#${_array[1]}
		_result_minutes=$(( ( ${_hours} * 60 ) + ${_minutes} ))
	fi
	if test $_length -eq "3"
	then
		# is dd:hh:mm  - length 3
		_days=10#${_array[0]}
		_hours=10#${_array[1]}
		_minutes=10#${_array[2]}
		_result_minutes=$(( ( ( ${_days} * 24 )  * 60 + ${_hours} * 60  ) + ${_minutes} ))
	fi
	echo $_result_minutes
}

# parameter is key in a_interval array
# return projekt interval in minutes 
function decode_pdiff {
	local _k=$1
	local _interval=${a_interval[${_k}]}
	local _r2=$( decode_pdiff_local ${a_interval[${_k}]} )
	echo $_r2
}

function encode_diff {

        # testday is in minutes
        local testday=$1
        local ret=""
        local negativ="false"


        #dlog1 " encode_diff, testday: $testday"


        if test $testday -lt 0
        then
               # dlog "is negative '$testday'"
                testday=$(( $testday * (-1) ))
                negativ="true"
        fi

        local hour=60
        local day=$(( hour * 24 ))
        local days=$(( testday/day  ))
        local remainder=$(( testday - days*day   ))
        local hours=$(( remainder/hour   ))
        local minutes=$(( remainder - hours*hour  ))

        if test $days -eq 0
        then
                if test $hours -eq 0
                then
                        ret=$( printf "%2d:%02d:%02d"  0 0 $minutes )
                else
                        ret=$( printf "%2d:%02d:%02d"  0 $hours $minutes )
                fi
        else
                ret=$( printf "%02d:%02d:%02d"  $days $hours $minutes )
        fi

        # add minus sign, if negative
        if test "$negativ" = "true"
        then
                ret="-$ret"
        fi
        echo "$ret"
}

function do_label {
	local _disk=$1
	# a_projects is in 'cfg.projects'
	local _project_list=${a_projects[$_disk]}
	for _project in $_project_list
	do
		projects+=(${_disk}_$_project)
	done

}



readonly lv_conffolder="${bv_workingfolder}/conf"
readonly bv_disklist=$DISKLIST

#  collect complete projectnames, label_project, for all disks
for _disk in $bv_disklist
do
#	echo "disk: $_disk"
	do_label $_disk
done

echo "found projects"
echo "${projects[@]}"


function check_backup_line {
	local _conf=$1
	local backupslist=$( cat ${_conf} | grep ^backup )
	local _oldifs=$IFS
IFS='
'
	local backups=($backupslist)
	IFS=$_oldifs
	for i in "${backups[@]}"
	do
		if test $lv_backup_source_folder_exists -eq 1
		then
			local line="$i"
			local _bfolder=$( echo "$line" | awk '{print $2}' )
			if [[ -d $_bfolder ]]
			then
				line="${line} -- local is ok"
			else
				if [[ $_bfolder == *":"* ]]
				then
					local _host=$( echo "$_bfolder" | cut -d':' -f1 )
					local _path=$( echo "$_bfolder" | cut -d':' -f2 )
					# x=ok=99; y=nok=88;
					local sshline="$( cat ${cfg} | grep ^ssh_args )"
					local sshport=$( echo "$sshline" | awk '{print $3}' )
					ssh -p $sshport $_host "if test  -d $_path; then  exit 99; else exit 88; fi" &> /dev/null
					RET=$?
					if test  $RET -eq 99
					then
						# host and backupfolder exists
						line="$line    --  remote is  ok"
					else
						line="$line    --  remote not ok"
					fi
				else
					line="$line    --  local is not ok, maybe is subvol?"
				fi
			fi
			dlog1 "$line"
		else
			dlog1 "$i"
		fi
	done
	return 0
}

for _project in ${projects[@]}
do

	_projekt_conf=${lv_conffolder}/${_project}.conf
	log_RSNAPSHOT=$_project


	if [ -f ${_projekt_conf} ]
	then
		retainslist=$( cat ${_projekt_conf} | grep ^retain )
		backupslist=$( cat ${_projekt_conf} | grep ^backup )
		#echo "$retainslist"
		_oldifs=$IFS
IFS='
'
		retainlines=($retainslist)
		backups=($backupslist)


		echo ""
		echo ""
		dlog1 "Project: == $_project =="
#		cfg="${_projekt_conf}"

		# lookup for backup disk root folder
		_backup_root=$(gawk  '/^snapshot_root/&&!/^'\#'/  {print $2}' ${_projekt_conf})
		echo ""
		dlog1 ""

		dlog1 "root folder: $_backup_root"
		# retainpositions in line:
		# 0 = keyword 'retain', 1 = level= e.g. eins,zwei,drei, 2 = count
		n=0
		IFS=$_oldifs
		ncount=0
		
		declare -A retainscount
		declare -A retains

		for i in "${retainlines[@]}"
		do
			# split to array with ()
			_line=($i)
			# 0 = keyword 'retain', 1 = level= e.g. eins,zwei,drei, 2 = count
			retainscount[$n]=${_line[2]}
			retains[$n]=${_line[1]}
			(( n++ ))
		done

		dlog1 "-----------------"
		_interval=$( cat cfg.projects | grep -v declare | grep -v '#' |  grep $_project | grep a_interval )
		dlog1 "$_interval"

		pdiff=$( decode_pdiff ${_project})
		ncount=$(( retainscount[0] ))
		dlog1 "retain 0 = ${retainscount[0]} times, every $( encode_diff $pdiff), total $( printf '%3d'  $ncount )"
		pdiff=$(( pdiff * retainscount[0] ))
		ncount=$(( ncount * retainscount[1] )) 
		dlog1 "retain 1 = ${retainscount[1]} times, every $( encode_diff $pdiff), total $( printf '%3d'  $ncount )"
		pdiff=$(( pdiff * retainscount[1] ))
		ncount=$(( ncount * retainscount[2] )) 
		dlog1 "retain 2 = ${retainscount[2]} times, every $( encode_diff $pdiff), total $( printf '%3d'  $ncount )"
		pdiff=$(( pdiff * retainscount[2] ))
		ncount=$(( ncount * retainscount[3] )) 
		dlog1 "retain 3 = ${retainscount[3]} times, every $( encode_diff $pdiff), total $( printf '%3d'  $ncount )"
		pdiff=$(( pdiff * retainscount[3] ))
		dlog1 "         last copy after: $( encode_diff $pdiff)"
		dlog1 "-----------------"

		for retainline in "${retainlines[@]}"
		do
			dlog1 "$retainline"
		done
		dlog1 "-----------------"
		cfg="${_projekt_conf}"
		dlog1 "$( cat ${cfg} | grep ^logfile )" 
		dlog1 "$( cat ${cfg} | grep ^rsync_short_args )"
		dlog1 "$( cat ${cfg} | grep ^rsync_long_args )"
		dlog1 "$( cat ${cfg} | grep ^exclude_file )"
		dlog1 "$( cat ${cfg} | grep ^ssh_args )"
		dlog1 "-----------------"
		check_backup_line ${cfg}

		dlog1 "-----------------"
		dlog1 ""
		dlog1 "======"
	else
		dlog1 ""
		dlog1 "======"
		dlog1 "Project: $_project"
		dlog1 "${_project}.conf does not exist, is archive?"
		dlog1 "======"

	fi

done
echo "================="
echo ""

# EOF

