#!/bin/bash


# file: show_disks.sh
# bk_version 26.09.1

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

lv_cc_logname="show_disks"

#. ./src_filenames.sh
. ./src_exitcodes.sh
. ./src_log.sh
. ./src_folders.sh


# set -u, which will exit your script if you try to use an uninitialised variable.
# = set -o unset·
set -u


cd $bv_workingfolder
if [ ! -d $bv_workingfolder ] && [ ! $( pwd ) = $bv_workingfolder ]
then
	echo "WD '$bv_workingfolder'"
	echo "WD is wrong"
	exit 1
fi

SHOW_DISKS_LOGFILE="list_disks_log.log"
test_normal_file $SHOW_DISKS_LOGFILE
RET=$?
if test $RET -eq 0
then
	rm $SHOW_DISKS_LOGFILE 
fi
 

#bv_disklist is from cfg.projects
readonly bv_disklist=$DISKLIST



function log {
   local msg=$1
   #echo -e "$msg" >> $SHOW_DISKS_LOGFILE
   echo -e "$msg"
}


function sddatelog {
        local _TODAY=`date +%Y%m%d-%H%M`
        log "${_TODAY} -> ${lv_cc_logname}: $1"
}





function check_disk_label {
        local _LABEL=$1
        # 0 = success
        # 1 = error
	targetdisk1 "$_LABEL" 
	local _targetdisk=${targetdisk1returnvalue}

        local uuid=$( cat "uuid.txt" | gawk 'sub(/^ */, "")' | grep -w "^$_targetdisk" | gawk '{print $2}' )
#	local uuid=$( gawk -v pattern="$_LABEL" '$1 ~ pattern  {print $NF}' uuid.txt )
        local disklink="/dev/disk/by-uuid/$uuid"
        # test, if symbolic link
        if test -L ${disklink} 
        then
             return 0
        fi
        return 1
}
lv_diskfreespace_with_unit="5T"
lv_diskfreespace="5"
lv_usedspacepercent="5"


# reads
#  lv_diskfreespace_with_unit
#  lv_diskfreespace
#  lv_usedspacepercent
function refresh_free_space {
	local _mountpoint=$1
	lv_diskfreespace_with_unit=$(  findmnt -D -M $_mountpoint  -nl |  gawk '{print $5}' )
	# result
	# 1                 2            3     4     5      6
	# /dev/mapper/gruen /mnt/gruen   3.7T  293G  3.4T   8%
        #                                            ^
	lv_diskfreespace=$( echo "$lv_diskfreespace_with_unit" | sed 's/.\{1\}$//' )
	lv_usedspacepercent=$( findmnt  -lo use% --mountpoint $_mountpoint -nl | sed 's/.\{1\}$//' )
}



sddatelog ""
sddatelog "== Liste der verbundenen Disks == "
sddatelog "= Disks: '$bv_disklist' = "
for _disk in $bv_disklist
do
        #LABEL=$_disk
        check_disk_label $_disk
        goodlink=$?
	_targetdisk_display_name="${_disk}"
	targetdisk1returnvalue=$_targetdisk_display_name
	targetdisk1 "$_disk" 
	_targetdisk=${targetdisk1returnvalue}
	if [ $_targetdisk != $_disk ]
	then
		_targetdisk_display_name="${_disk}(${_targetdisk})"
	fi
        RET="disk: '$_targetdisk_display_name' "
        if [ $goodlink -ne 0 ]
        then
		
                RET="${RET} ist nicht verbunden"
		#aw="awk '{ print $1 }'"
#echo "find $bv_oldlogsfolder -name 'cc_log*' | grep -v save | xargs grep $_disk | grep 'is mounted' | sort | gawk '{ print \$1 }'| cut -d '/' -f 3 | tail -f -n1" 
		F=$( find $bv_oldlogsfolder -name "cc_log*" | grep -v save | xargs grep $_disk | grep 'is mounted' | sort | gawk '{ print $1 }'| cut -d '/' -f 3 | tail -f -n1 )
        	sddatelog "$RET, letztes Backup war: $F "
        else
                RET="${RET} ist verbunden"
#		df1=$( df  --output=source,target,size,used,avail,pcent  -h)
#		echo $df1
#		echo $df1 | grep $_targetdisk | tr -s ' ' | cut -d' ' -f3,4,5
        	sddatelog "$RET"
		
        fi
done

#tail  list_disks_log.log -n 12


exit 0


# EOF






