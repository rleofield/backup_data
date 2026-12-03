#!/bin/bash

# file: show_times.sh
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

# prefixes of variables in backup:
# bv_*  - global vars, all files
# lv_*  - local vars, global in file
# lc_*  - local constants, global in file
# _*    - local in functions or loops
# BK_*  - exitcodes, upper case, BK_
# cfg_*  - set in cfg.* file_


# set -u, which will exit your script if you try to use an uninitialised variable
set -u


. ./cfg.working_folder
. ./cfg.projects


. ./src_exitcodes.sh
. ./src_filenames.sh

# gawk is used instead of awk
function check_if_gawk_exists {
	which gawk > /dev/null
	local _check_if_gawk_exists_RET=$?
	if [ $_check_if_gawk_exists_RET -ne 0  ]
	then
		echo "'gawk' not found"
		exit 1
	fi
}


check_if_gawk_exists 


use_retains=0

#set +u
#use_retains=0
#set -u

if [  $# -gt 0 ]
then
	use_retains=$1
	use_retains="1"
fi

# from cfg.projects
readonly bv_disklist=$DISKLIST

logname="dst.log"
truncate -s 0  $logname

function log {
	local _msg=$1
	echo -e "$_msg" >> $logname
}



function stdatelog {
	local _msg="$1"
	local _TODAY=`date +%Y%m%d-%H%M`
	log "$_TODAY ==>  $_msg"
}


#dateechostring=""
function dateecho {
	local _TODAY=$( date +%Y%m%d-%H%M )
	#dateechostring="in dateecho $_TODAY ==>  $1" 
	echo "in dateecho $_TODAY ==>  $1" 
}

: << "func_test_ablauf"

lv_func_ret1=""
lv_func_ret2=""
function ttt {
	lv_func_ret1=""
	lv_func_ret2=""
	lv_func_ret1="xxx"
	lv_func_ret2="yyy"
	dateecho "HHH"
	echo "UUU"

	# in retval
	dateecho "ZZZ"
	return 22
}



ttt
ret1=$?
xttt=$( ttt )
ret2=$?
echo "func_ret1: $lv_func_ret1"
echo "func_ret2: $lv_func_ret2"
echo "ret1: $ret1"
echo "ret2: $ret2"

# leer
echo "xttt echo: $xttt"
echo "length echo: ${#xttt}"

func_test_ablauf



cd $bv_workingfolder
if [ ! -d $bv_workingfolder ] && [ ! $( pwd ) = $bv_workingfolder ]
then
	echo "working folder is '$bv_workingfolder'"
	echo "working folder is wrong"
	exit 1
fi

echo  "show times for all disks and all projects"

for _disk in $bv_disklist
do
#	echo "disk: $_disk"

	./disk_show_times.sh "$_disk" "$use_retains"
        times_RET=$?
#	echo "ret $times_RET"
	if [[ $times_RET -eq "$BK_DISKLABELNOTFOUND" ]]
	then
		#stdatelog "HD with label: '$_disk' not found"
		echo "HD with label: '$_disk' not found"
		exit 1
	fi
	if [[ $times_RET -eq "$BK_ARRAYSNOK" ]]
	then
		#stdatelog "arrays in cfg.projects are not ok"
		echo "arrays in cfg.projects are not ok"
		exit 1
	fi
	if [ $times_RET -eq $BK_NOINTERVALSET  ]
	then
		#stdatelog "interval not set in a_interval"
		echo "interval not set in a_interval"
		exit 1
	fi
	if [ $times_RET -gt 0  ]
	then
		#stdatelog "other err"
		echo "other err"
		exit 1
	fi

done


exit 0

# EOF


