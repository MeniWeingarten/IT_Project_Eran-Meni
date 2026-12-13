#!/bin/bash


# --- Game list ---
# Phantom Blade Zero, Cyberpunk 2077, Rust, Stardew Valley, Football Manager 27,
# Dead by Daylight, Fallout 76, The Elder Scrolls Online, RimWorld, DayZ,
# Planet Zoo 2, Final Fantasy XIV Online, Hearts of Iron IV, Hogwarts Legacy,
# Dune: Awakening, Helldivers 2, ARC Raiders, Terraria, Phasmophobia,
# Sea of Thieves, Subnautica, Ready or Not, Satisfactory, Hunt: Showdown 1896,
# Valheim, Enshrouded, No Man's Sky, 7 Days to Die, Factorio, V Rising
APPIDS="4115450,1091500,252490,413150,4530370,381210,1151340,306130,294100,221100,3219030,39210,394360,990080,1172710,553850,1808500,105600,739630,1172620,264710,1144200,526870,594650,892970,1203620,275850,251570,427520,1604030"
INVITES="phantombladezero cyberpunkgame rust stardewvalley footballmanager deadbydaylight fallout76 elderscrollsonline rimworld dayz planetzoo ffxiv hoi4 hogwartslegacy duneawakening helldivers arcraiders terraria phasmophobia seaofthieves subnautica readyornot satisfactory huntshowdown valheim enshrouded nomanssky 7daystodie factorio vrising"

NOW=$(date -u +%Y-%m-%d/%H%M)
FILE="raw/$NOW.json"
DIR="raw/$(echo "$NOW" | cut -d/ -f1)"

if [ -e "$FILE" ]; then
    echo "File already exists: $FILE" >&2
    exit 1
fi
mkdir -p "$DIR"

# --- temporary file in the project root (same disk as raw/), outside raw/ ---
TMP=$(mktemp collect.XXXXXX.tmp)

# --- fetch URL: download one response, print it only if it is valid ---
# (a) --retry / --retry-delay: retry temporary errors, with a pause between tries
# (b) --max-time: stop a request that hangs or is too large
# (c) --user-agent: identify the project to the server's admin
# (d) print the body only if the status code is 200, the body is not empty
#     and it is valid JSON
fetch() {
    local body code
    body=$(mktemp)
    code=$(curl -sS --max-time 60 --retry 3 --retry-delay 5 --retry-all-errors \
                --user-agent "SteamDiscordAnalysis/1.0 (Michel Weingarten & Eran Golani; michel.weingarten@post.runi.ac.il, eran.golani@post.runi.ac.il; +https://github.com/MeniWeingarten/IT_Project_Eran-Meni) curl" \
                -o "$body" -w "%{http_code}" "$1")

    if [ "$code" != "200" ]; then
        echo "HTTP $code from $1" >&2
        rm -f "$body"
        return 1
    fi
    if [ ! -s "$body" ] || ! jq empty "$body" 2>/dev/null; then
        echo "Empty or invalid JSON from $1" >&2
        rm -f "$body"
        return 1
    fi

    cat "$body"
    rm -f "$body"
    return 0
}

FAIL=0

{
  echo '{"featured":'
  fetch "https://store.steampowered.com/api/featuredcategories?cc=il" || FAIL=1
  echo ',"prices":'
  fetch "https://store.steampowered.com/api/appdetails?appids=$APPIDS&cc=il&filters=price_overview" || FAIL=1
  echo ',"players":{'
  first=1
  for id in $(echo "$APPIDS" | tr "," " "); do
    [ $first = 1 ] || echo ','
    first=0
    echo "\"$id\":"
    fetch "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=$id" || FAIL=1
    sleep 0.5   # small pause so Steam does not rate-limit us
  done
  echo '},"discord":{'
  first=1
  for code in $INVITES; do
    [ $first = 1 ] || echo ','
    first=0
    echo "\"$code\":"
    fetch "https://discord.com/api/v10/invites/$code?with_counts=true" || FAIL=1
    sleep 1     # pause between Discord requests to avoid error 429
  done
  echo '}}'
} > "$TMP"


# --- final check of the whole file before it enters raw/ ---
if [ $FAIL -ne 0 ] || [ ! -s "$TMP" ] || ! jq empty "$TMP" 2>/dev/null; then
    echo "Collection failed, nothing saved to raw/" >&2
    rm -f "$TMP"
    exit 1
fi

mv "$TMP" "$FILE"
echo "Saved $FILE"
exit 0