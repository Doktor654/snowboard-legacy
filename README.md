# Snowboard Legacy

Arkadsnowboard i guldtimme, byggt i Godot 4.8 (GDScript). Allt är gjort från grunden: modeller och
animationer med Python i Blender, texturer, ljud och musik med Python.

## Starta

- **Spelet:** dubbelklicka på `build/SnowboardLegacy.exe` (byggs med `sh tools/export.sh`).
- **I Godot:** öppna `project.godot` och tryck F5.
- **Egna låtar:** lägg mp3, ogg eller wav i mappen `music` bredvid exe-filen (eller i projektets `music`).

## Kontroller (Xbox 360)

| Knapp | På snön | I luften | På rail |
|---|---|---|---|
| Vänster spak | sväng, fram = tuck, bak = broms | spin och flip | balans, fram / bak = vikten på nosen / svansen |
| A | håll och släpp = ollie | | hoppa av |
| Höger spak | titta runt | grab, släpp före landning | |
| LT / RT | butter: tryck ner svansen / nosen, spaken snurrar, A poppar ur | tweaka graben | vrid brädan (boardslide), hållen på väg in: landa på tvären |
| RB | i en sväng: Eurocarve / Layback, med broms: Slash. Håll in över ravinkanten: Handplant | med höger spak: svårare grepp | |
| B | revert till switch | | |
| Back / Y | sätt marker / tillbaka till marker | | |
| Start | paus, utmaningar, garderob, inställningar | | |

Tangentbord: WASD, IJKL (höger spak), Q/E, U (RB), Space, F, T, R, Esc.

**Spöket:** ditt bästa åk från toppen åker med som ett blått spöke. Rutan uppe till vänster visar hur långt före eller efter du ligger. Av och på i Settings → Ghost run.

## Banor

- **The Hill:** backen med park och rails, långa räcken och två megahopp på slutet: Morfar och Gammelmorfar.
- **Slaskköping by Night:** street i stan på natten.
- **Berget:** 1 400 m opistat med djupsnö. Till vänster kommer det kanter, kuddar och stockar hela vägen ner, med två riktigt stora hopp (ungefär 270 och 1 290 m från start). Ravin i mitten, lugnt till höger, sedan klippan, skogen och hoppet över stugan. I slutet av ravinen finns en hemlig snötunnel på höger sida.

## Radio Skavsår 97,4

Ronny Halka, reklam och en lyssnare i liften mellan låtarna, ungefär varannan gång en låt tar slut. Alla pratar svenska. Volym och av
finns i Settings. Nästa låt på styrkorset hoppar över pratet.

- Texten finns i `tools/radio/manus.py`. Bygg om med `python tools/make_radio.py`, eller bara ett klipp: `--bara r_korv`.
- Rösterna är gjorda med VoxCPM2 (Apache 2.0). Modellen, förlagorna och alla repliker ligger utanför git i `snowboard-roster` i hemmappen (eller där `SKAVSAR_ROSTER` pekar). Vem som låter hur står i `tools/radio/roster.py`. Bara nya repliker görs om, och det går att avbryta och fortsätta.
- Egna inspelningar går före datorrösten: `tools/radio/inspelat/r_korv_1.wav` är första repliken i klippet r_korv.
- Reserv: `--rost piper` med modellerna i `.voices/`, eller `--rost windows`. Klipp med rösterna i Windows får inte spridas.

## Boomboxen

Sätt på en högtalare i garderoben (fliken Back) och slå på raden Boombox. Då tystnar spelets musik och radion, och låtarna
kommer ur lådan. Styrkors höger byter låt.

- **Egna låtar:** "Add your own music" öppnar en filväljare och kopierar filerna till mappen `boombox` bredvid exe-filen. Man kan också lägga dem där själv.
- Egna låtar spelas först, sedan lådans egna (`data/boombox.json`, filerna i `assets/music/boombox`), sist spelets vanliga. Lådans egna hörs aldrig i spelets vanliga musik.
- Lådans reggae är instrumental och görs med ACE-Step 1.5: stil och uppbyggnad i `tools/reggae/latar.py`, körningen i `gor.py`, mätning och mastring i `valj.py`.
- Klangen ställs i `TONE` i `scripts/audio/boombox.gd`. Mät med scenen `boomljud` och `python tools/mat_ljud.py`.

## De andra åkarna

Alla åtta har sin egen hållning och snackar skit i pratbubblor. Stäng av snacket i Settings → Trash talk. Raderna ligger i
`scripts/rider/rival_lines.gd`, hållningarna i `scripts/rider/rival_manner.gd`. Slår du Slasken i en tävling vill han ha revansch
nästa gång: han åker bättre, hänger i hasorna på dig och har stämpeln REVENGE på tavlan tills han fått slå dig. Hur arg och hur
länge står i `scripts/score/grudges.gd`.

## Om känslan är fel

Tryck **F1** i spelet, dra i värdet och spara. Panelen sparar för dig. Standardvärdena finns i
`scripts/core/ride_tuning.gd` (kör `tools/make_tuning.gd` efter ändring).

| Känns | Ändra |
|---|---|
| För långsamt / för snabbt | `slope_pull` upp / ner, `drag` ner / upp |
| Svänger för trögt | `turn_low`, `turn_high` upp, `steer_response` upp |
| Glider för mycket i svängen | `grip_hard` upp |
| Hoppen för låga / för höga | `pop_max`, `lip_pop` |
| Svävar för länge / faller för fort | `air_gravity` upp / ner |
| Uppvridningen ger för lite / för mycket | `windup_power` upp / ner, `windup_time` = hur länge man håller |
| Carven följer med för lite / för mycket ut i luften | `carry_spin` upp / ner |
| Farten ska påverka spinnet mer / mindre | `speed_spin` upp / ner |
| Snurrar för trögt / för mycket | `spin_max`, `spin_accel` / `spin_drag` upp |
| Vill landa själv, mindre hjälp | `assist_strength`, `spin_help`, `flip_help` ner |
| Kraschar för lätt | `bail_deg` upp |
| Rails för svåra | `balance_fall`, `balance_wobble` ner |
| Ravinen bär tillbaka en för mycket / för lite | `pipe_help` ner (0 = av) / upp (F1 → Ravin) |
| Ligger för djupt / för högt i djupsnön i en eurocarve | `deep_lay` ner / upp |
| Missar rails | `snap_side`, `snap_height` upp |
| Butters för mjuka / för stela | `butter_bend` ner / upp = hur mycket brädan böjs, `butter_press` = hur snabbt |
| Butters snurrar för trögt / för lite pop | `butter_spin`, `butter_spin_accel` / `butter_pop` upp |
| För tecknat / för tjock tusch | av i Settings → Cartoon / `STYLE.ink_width` i `scripts/world/comic.gd` ner |
| Graffitin kommer för sent / försvinner för fort | `graffiti_streak` ner / `graffiti_life` upp (F1 → Graffiti) |
| Kameran för nära / för stel | `cam_distance` upp / `cam_follow` ner |
| Kameran dunsar för mycket / för lite | Settings → Juice, eller `cam_juice_land` och `cam_juice_nod` |

## Verktyg

- `sh tools/test.sh [svit]` kör testerna med simulerad handkontroll (ingen svit = alla)
- `sh tools/shot.sh tour|ui|detail|poses|snow` tar skärmbilder till `shots/`
- `python tools/make_world.py` (snö, sprut, material), `python tools/make_textures.py`, `python tools/make_audio.py sfx|slask|ratta|hagel`
- `tools/blender/rider.py`, `props.py` bygger modellerna
- `tools/make_hill.py` bestämmer The Hills form, hopp och räcken (`data/course.json`). Kör sedan `tools/export_rails.gd` och `tools/blender/hill_rails.py`. `tools/make_mega.py` och `tools/blender/hill_mega.py` gör det som står vid megahoppen. Byggs banan om så att gamla spöken inte passar: höj `layout` i `Course.LIST`.
- `tools/make_back.py`, sedan `tools/blender/back.py` ritar och bygger sakerna på ryggen
- `tools/blender/rides.py` bygger brickan, dörren, strykbrädan och skylten (`rides.glb`), `tools/prints_rides.py` ritar dem, `tools/graffiti_rides.py` ritar deras spår och `tools/make_ride_audio.py` deras grindljud (avslagna, se `scripts/rider/rides.gd`)
- `sh tools/export.sh` bygger exe-filen (kräver exportmallar i `.export_templates/`)
