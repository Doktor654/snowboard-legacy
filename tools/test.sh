#!/bin/sh
# sh tools/test.sh svit[:del] ...   Utan argument körs allt. Importerar en gång, stannar vid kodfel,
# kör sedan delarna parallellt (högst 6 åt gången).
cd "$(dirname "$0")/.." || exit 1
[ $# -eq 0 ] && set -- poses ride air:a air:b grab rail course:left course:right challenges:run challenges:jumps challenges:chain challenges:rules stuck graffiti rides toon menu menu:front menu:street menu:banor menu:banor_kb contest:rules contest:s_rules contest:menu contest:s_arrive rivals:run1 rivals:s_run1 rivals:free rivals:s_free rivals:queue rivals:bump rivals:crash rivals:s_crash music radio boombox smooth:ride smooth:bail carry:flat carry:kick carry:rail carry:spin angle flow:ride flow:edges butter:still butter:ride butter:spin butter:land butter:pop butter:smooth butter:bail bail:ground bail:air bail:hard bail:grab spliff quality tricks:air tricks:rail tricks:snow tricks:real berget:lugnt berget:mitten berget:galet berget:grottan berget:saker berget:ravin berget:plant berget:tunnel rivals:b_run1 contest:b_rules replay:tape replay:film replay:ghost replay:robe replay:cam replay:s_cam replay:b_cam skor talk:lines talk:pose talk:grudge talk:ride talk:hunt talk:cost juice:av juice:fjader juice:hill juice:street juice:berget juice:galet juice:grottan juice:hart juice:hart_g juice:hart_b klader back:plagg back:poser back:fart back:tyg replay:rygg frilla hopp hopp:andra slam:hits slam:toma slam:berg slam:rival sno:hill sno:berget course:side hill:koll hill:morfar hill:gammelmorfar hill:racken hill:lagom hill:sikt hill:krasch bergny:hopp1 bergny:hopp2 bergny:hopp3 bergny:hopp4 bergny:linje bergny:stock bergny:fritt dygn:natt dygn:gata dygn:svart dygn:lampa dygn:meny
err=$(timeout 100 sh tools/godot.sh --headless --import 2>&1 | grep -E -A1 'SCRIPT ERROR|Parse Error|^ERROR.*res://|WARNING.*GDScript' | head -30)
if [ -n "$err" ]; then echo "KODFEL:"; echo "$err"; exit 1; fi
printf '%s\n' "$@" | xargs -P 6 -I{} sh -c '
  f=shots/test_$(echo {} | tr : _).log; a=$(date +%s)
  timeout 100 sh tools/godot.sh --audio-driver Dummy --headless --fixed-fps $(case {} in *smooth*|flow*) echo 144;; *) echo 120;; esac) res://tests/run.tscn -- --test {} > $f 2>&1
  echo "exit $? ($(( $(date +%s) - a )) s)" >> $f'
for s in "$@"; do
  echo "== $s"; grep -vE '^$|Godot Engine|leaked|Unreferenced|string_name|PagedAlloc|paged_alloc|completion|wait_to_finish|thread.cpp|backtrace' "shots/test_$(echo "$s" | tr : _).log" | head -"${LINES_MAX:-60}"
done
