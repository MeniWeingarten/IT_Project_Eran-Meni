#!/bin/bash
# normalise.sh - builds data/dataset.csv from all the samples in raw/
# Run from the main project folder: ./bin/normalise.sh

out="data/dataset.csv"

# (a) delete the old table, so running twice gives the same result
rm -f $out

# the first line: the column names, as defined in SOURCE.md
echo "timestamp,app_id,game_name,price_initial,price_final,discount_percent,featured_in,player_count,discord_members,discord_online" > $out

# (b) all the samples, without the 4 manual ones that were named in Israel time
files=$(find raw -name "*.json" | grep -v "2026-11-17" | grep -v "2026-11-18" | grep -v "2026-11-19" | grep -v "2026-11-21")

# the game IDs: column 1 of games.csv, without the header line
ids=$(grep -v "app_id" games.csv | cut -d "," -f 1)

for file in $files
do
    # raw/2026-12-05/0100.json  ->  2026-12-05 01:00
    day=$(echo $file | cut -d "/" -f 2)
    name=$(echo $file | cut -d "/" -f 3)
    hour=$(echo $name | cut -b 1-2)
    minute=$(echo $name | cut -b 3-4)
    timestamp="${day} ${hour}:${minute}"

    # the IDs of all the games in the three front-page lists
    specials=$(jq .featured.specials.items[].id $file)
    top_sellers=$(jq .featured.top_sellers.items[].id $file)
    new_releases=$(jq .featured.new_releases.items[].id $file)

    for id in $ids
    do
        # the line of this game in games.csv: app_id,invite,game_name
        line=$(grep "^${id}," games.csv)
        invite=$(echo "$line" | cut -d "," -f 2)
        game=$(echo "$line" | cut -d "," -f 3)

        # take the values; "grep -v null" turns a missing value into an empty one
        count=$(jq ".players.\"${id}\".response.player_count" $file | grep -v null)
        initial=$(jq ".prices.\"${id}\".data.price_overview.initial" $file | grep -v null)
        final=$(jq ".prices.\"${id}\".data.price_overview.final" $file | grep -v null)
        discount=$(jq ".prices.\"${id}\".data.price_overview.discount_percent" $file | grep -v null)
        members=$(jq ".discord.\"${invite}\".approximate_member_count" $file | grep -v null)
        online=$(jq ".discord.\"${invite}\".approximate_presence_count" $file | grep -v null)

        # write a row if the sample has any data about this game
        # (the sample of 26 Nov has only 5 games, so the other 25 are skipped)
        if [ "${count}${initial}${members}" != "" ]; then

            # agorot -> NIS: 7470 -> 74 and 70 -> 74.70 (and 5 -> 05)
            if [ "$initial" != "" ]; then
                agorot=$(( initial % 100 ))
                if [ "$agorot" -lt 10 ]; then agorot="0${agorot}"; fi
                initial="$(( initial / 100 )).${agorot}"
            fi
            if [ "$final" != "" ]; then
                agorot=$(( final % 100 ))
                if [ "$agorot" -lt 10 ]; then agorot="0${agorot}"; fi
                final="$(( final / 100 )).${agorot}"
            fi

            # in which lists does the game appear? joined with ;
            featured=""
            if [ "$(echo "$specials" | grep -c -w "$id")" -gt 0 ]; then
                featured="${featured};specials"
            fi
            if [ "$(echo "$top_sellers" | grep -c -w "$id")" -gt 0 ]; then
                featured="${featured};top_sellers"
            fi
            if [ "$(echo "$new_releases" | grep -c -w "$id")" -gt 0 ]; then
                featured="${featured};new_releases"
            fi
            # remove the first ;
            featured=$(echo "$featured" | cut -b 2-)

            echo "${timestamp},${id},${game},${initial},${final},${discount},${featured},${count},${members},${online}"
        fi
    done
done | sort >> $out

echo "Finished: $out"
