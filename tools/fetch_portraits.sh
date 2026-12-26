#!/bin/bash
# Composes the portraits from the Avataaars library through DiceBear's service and
# saves them as pictures. Needs curl and ImageMagick.
# Usage: tools/fetch_portraits.sh [name ...]
cd "$(dirname "$0")/../assets/ui/portraits" || exit 1
COMMON="seed=ptkra&eyes=default&eyebrows=defaultNatural&style=default"
SHIRT="clothing=collarAndSweater"
face() {
	[ -n "$ONLY" ] && [[ " $ONLY " != *" $1 "* ]] && return
	curl -sf -m 30 "https://api.dicebear.com/9.x/avataaars/svg?$COMMON&mouth=${3:-smile}&$2" -o "$1.svg" || { echo "could not fetch $1"; return 1; }
	magick -background none -density 300 "$1.svg" -resize 360x360 "PNG32:$1.png"
	rm "$1.svg"
}
bare="facialHairProbability=0"
clear="accessoriesProbability=0"
hair() { echo "topProbability=100&top=$1&hairColor=$2"; }
beard() { echo "facialHairProbability=100&facialHair=$1&facialHairColor=$2"; }
glasses() { echo "accessoriesProbability=100&accessories=$1&accessoriesColor=262e33"; }
ONLY="$*"
BLACK=2c1b18 GREY=c9c6c0 DARK=4a312c
# Drivers.
face driver_01 "$(hair shortFlat $BLACK)&$(beard moustacheMagnum $BLACK)&skinColor=ae5d29&$clear&$SHIRT&clothesColor=e6e6e6"
face driver_02 "$(hair straight01 $BLACK)&$bare&skinColor=d08b5b&$clear&clothing=shirtVNeck&clothesColor=b5382a" twinkle
face driver_03 "topProbability=100&top=hijab&hatColor=2f8f8b&$bare&skinColor=d08b5b&$clear&clothing=shirtCrewNeck&clothesColor=25557c"
face driver_04 "$(hair shortWaved $BLACK)&$(beard beardLight $BLACK)&skinColor=d08b5b&$clear&clothing=shirtCrewNeck&clothesColor=5199e4" default
face driver_05 "$(hair bun $BLACK)&$bare&skinColor=ae5d29&$clear&clothing=shirtScoopNeck&clothesColor=e2a51a" twinkle
face driver_06 "$(hair shortCurly $BLACK)&$bare&skinColor=ae5d29&$clear&clothing=shirtVNeck&clothesColor=2c5a41"
face driver_07 "$(hair theCaesarAndSidePart $GREY)&$(beard moustacheFancy $GREY)&skinColor=ae5d29&$(glasses prescription02)&$SHIRT&clothesColor=e6e6e6" twinkle
face driver_08 "$(hair curvy $BLACK)&$bare&skinColor=ae5d29&$(glasses round)&clothing=blazerAndShirt&clothesColor=25557c"
face driver_09 "topProbability=100&top=turban&hatColor=c2622d&$(beard beardMedium $BLACK)&skinColor=d08b5b&$clear&clothing=shirtCrewNeck&clothesColor=e6e6e6" twinkle
face driver_10 "$(hair bob $DARK)&$bare&skinColor=edb98a&$clear&clothing=shirtScoopNeck&clothesColor=a786b5"
face driver_11 "$(hair theCaesar $BLACK)&$(beard beardMedium $BLACK)&skinColor=614335&$clear&clothing=shirtCrewNeck&clothesColor=e2a51a" default
face driver_12 "$(hair straightAndStrand $GREY)&$bare&skinColor=d08b5b&$(glasses prescription01)&clothing=shirtVNeck&clothesColor=2f8f8b" twinkle
# The regulars in scenes/world/people.gd.
face leela "$(hair bun $BLACK)&$bare&skinColor=614335&$clear&clothing=shirtVNeck&clothesColor=c2622d" smile
face arjun "$(hair shaggy $BLACK)&$bare&skinColor=d08b5b&$clear&clothing=shirtCrewNeck&clothesColor=ff5c5c" smile
face ammachi "$(hair bun $GREY)&$bare&skinColor=d08b5b&$(glasses round)&clothing=shirtScoopNeck&clothesColor=e6e6e6" twinkle
face nurse "$(hair straight02 $BLACK)&$bare&skinColor=ae5d29&$clear&$SHIRT&clothesColor=65c9ff" twinkle
face coach "$(hair theCaesar $BLACK)&$(beard moustacheMagnum $BLACK)&skinColor=614335&$clear&clothing=shirtVNeck&clothesColor=2c5a41" smile
face raghavan "$(hair shortFlat $GREY)&$(beard moustacheMagnum $GREY)&skinColor=ae5d29&$clear&$SHIRT&clothesColor=e6e6e6" twinkle
