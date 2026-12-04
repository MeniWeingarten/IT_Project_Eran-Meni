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

# --- temporary file in the project root (same disk as raw/) ---
TMP=$(mktemp collect.XXXXXX.tmp)


# --retry: on a temporary error (like 429 Too Many Requests) wait and try again
CURL="curl -sS --fail --max-time 30 --retry 3 --retry-delay 5"
FAIL=0

{
  echo '{"featured":'
  $CURL "https://store.steampowered.com/api/featuredcategories?cc=il" || FAIL=1
  echo ',"prices":'
  $CURL "https://store.steampowered.com/api/appdetails?appids=$APPIDS&cc=il&filters=price_overview" || FAIL=1
  echo ',"players":{'
  first=1
  for id in $(echo "$APPIDS" | tr "," " "); do
    [ $first = 1 ] || echo ','
    first=0
    echo "\"$id\":"
    $CURL "https://api.steampowered.com/ISteamUserStats/GetNumberOfCurrentPlayers/v1/?appid=$id" || FAIL=1
    sleep 0.5   # small pause so Steam does not rate-limit us
  done
  echo '},"discord":{'
  first=1
  for code in $INVITES; do
    [ $first = 1 ] || echo ','
    first=0
    echo "\"$code\":"
    $CURL "https://discord.com/api/v10/invites/$code?with_counts=true" || FAIL=1
    sleep 1     # pause between Discord requests to avoid error 429
  done
  echo '}}'
} > "$TMP"


if [ $FAIL -ne 0 ] || ! jq empty "$TMP" 2>/dev/null; then
    echo "Collection failed, nothing saved to raw/" >&2
    rm -f "$TMP"
    exit 1
fi

mv "$TMP" "$FILE"
echo "Saved $FILE"
exit 0

