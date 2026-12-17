#!/bin/bash
first_day="2026-12-04"
start=2026120414
now=$(date -u +%Y%m%d%H)
days=$(( ( $(date -u +%s) - $(date -u -d "$first_day" +%s) ) / 86400 ))

for i in $(seq 0 $days)
do
    day=$(date -u -d "$first_day + $i days" +%F)

    for hour in $(seq -w 0 23)
    do
        moment=$(echo "${day}${hour}" | tr -d "-")
        file="raw/${day}/${hour}00.json"

        if [[ ( $moment -ge $start && $moment -lt $now ) ]]; then
            if [ ! -e "$file" ]; then
                echo "${day} ${hour}:00"
            fi
        fi
    done
done
