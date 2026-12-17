#!/bin/bash
# gaps.sh - checks every hour since 4 Dec 2026 and prints the ones with no sample in raw/
# Run from the main project folder: ./bin/gaps.sh
#
# cron runs collect.sh every hour (0 * * * *), as written in SOURCE.md,
# so every hour should have a file: raw/YYYY-MM-DD/HH00.json (in UTC)
#
# Use of AI tools: we used Claude (Anthropic) to help write this script.
# It explained the steps, gave hints, completed the code and wrote the comments.
# Prompts we used:
#   "we already did normalise ... lets move straight to gaps"
#   "please complite the code and lets go over it once you are done"
#   "add in gaps some notaions thats exlpain the code and a note that we used ai"

# the day cron started, and its first run: 4 Dec 2026 at 14:00 UTC
first_day="2026-12-04"
start=2026120414

# the current hour in UTC, in the same format (year, month, day, hour)
now=$(date -u +%Y%m%d%H)

# how many days passed since the first day
# date +%s gives the time in seconds, and a day has 86400 seconds
days=$(( ( $(date -u +%s) - $(date -u -d "$first_day" +%s) ) / 86400 ))

# go over all the days. We count the days ourselves and don't use "ls raw",
# because a day that is completely missing has no folder
for i in $(seq 0 $days)
do
    # the first day + i days, for example 2026-12-09
    day=$(date -u -d "$first_day + $i days" +%F)

    # go over the hours 00, 01, ... 23 (-w keeps the zero in front)
    for hour in $(seq -w 0 23)
    do
        # the day and hour as one number, so we can compare times:
        # 2026-12-09 and 10 -> 2026120910
        moment=$(echo "${day}${hour}" | tr -d "-")

        # the file that should exist for this hour
        file="raw/${day}/${hour}00.json"

        # check only hours from the first run until now. The current hour is
        # not checked, because collect.sh may still be running
        if [[ ( $moment -ge $start && $moment -lt $now ) ]]; then

            # -e means "exists" and ! means "not": print the hour if the file is missing
            if [ ! -e "$file" ]; then
                echo "${day} ${hour}:00"
            fi
        fi
    done
done
