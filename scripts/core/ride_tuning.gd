class_name RideTuning
extends Resource
## Alla känslovärden. Ändras live i debugpanelen (F1) och sparas till user://ride_tuning.tres.

@export_group("Fart")
@export_range(0.5, 2.0, 0.01) var slope_pull := 1.6 ## Hur hårt lutningen drar
@export_range(0.0, 2.0, 0.01) var friction := 0.22
@export_range(0.0, 0.03, 0.0001) var drag := 0.0080
@export_range(0.0, 0.03, 0.0001) var drag_tuck := 0.0052
@export_range(0.0, 20.0, 0.1) var brake_decel := 9.0
@export_range(0.0, 10.0, 0.1) var push_accel := 6.0 ## Hur hårt man skjuter ifrån i starten
@export_range(2.0, 25.0, 0.5) var push_to := 14.0 ## Farten där man slutar skjuta ifrån, m/s
@export_range(0.0, 0.2, 0.001) var powder_drag := 0.03 ## Extra motstånd i djup snö

@export_group("Carve")
@export_range(0.5, 5.0, 0.01) var turn_low := 2.5 ## rad/s i låg fart
@export_range(0.2, 4.0, 0.01) var turn_high := 1.45 ## rad/s i hög fart
@export_range(5.0, 40.0, 0.5) var turn_high_speed := 30.0
@export_range(1.0, 30.0, 0.1) var steer_response := 8.5 ## Hur snabbt kanten läggs på
@export_range(1.0, 3.0, 0.01) var steer_curve := 1.35
@export_range(1.0, 25.0, 0.1) var grip := 10.0 ## Kantgrepp i lugn carve
@export_range(0.5, 25.0, 0.1) var grip_hard := 3.6 ## Grepp i hård sväng i hög fart
@export_range(0.0, 5.0, 0.01) var scrub := 0.9 ## Fart som sladd kostar
@export_range(0.0, 1.0, 0.01) var charge_steer := 0.6 ## Sväng när A hålls
@export_range(0.0, 70.0, 0.5) var lean_max_deg := 46.0
@export_range(0.1, 1.0, 0.01) var revert_time := 0.32

@export_group("Djupsnö") # Berget
@export_range(0.0, 0.42, 0.01) var deep_sink := 0.34 ## Så djupt sjunker brädan i låg fart, meter
@export_range(0.0, 0.42, 0.01) var deep_float := 0.13 ## Och så djupt när den flyter i full fart
@export_range(0.0, 0.3, 0.01) var deep_carve := 0.15 ## Kanten gräver sig så här mycket djupare i en hård sväng
@export_range(0.0, 0.42, 0.01) var deep_lay := 0.06 ## Så djupt ligger brädan i en nerlagd sväng (RB): kroppen glider ovanpå snön
@export_range(0.0, 0.05, 0.0005) var deep_drag := 0.0095 ## Motståndet, i stället för powder_drag
@export_range(0.0, 1.0, 0.01) var deep_grip := 0.5 ## Hur mycket brädan släpper och surfar, lägre = mer
@export_range(0.2, 1.0, 0.01) var deep_steer := 0.62 ## Hur tungt kanten läggs på
@export_range(0.5, 1.5, 0.01) var deep_turn := 1.08 ## Hur tajt man svänger
@export_range(0.8, 1.6, 0.01) var deep_lean := 1.2 ## Hur långt ner man lutar sig
@export_range(0.0, 20.0, 0.5) var deep_nose_deg := 9.0 ## Så mycket lyfter nosen när brädan flyter
@export_range(0.0, 30.0, 1.0) var deep_soft_deg := 14.0 ## Mjukare landning: så mycket snedare får man komma ner

@export_group("Ravin") # Bergets naturliga halfpipe
@export_range(0.0, 1.0, 0.05) var pipe_help := 1.0 ## Bär en tillbaka in på väggen när man åker ut över kanten. 0 = av
@export_range(0.0, 10.0, 0.1) var pipe_min := 2.6 ## Så fort uppåt måste man komma för att få hjälpen, annars rullar man ut
@export_range(0.0, 1.0, 0.05) var pipe_up := 0.45 ## Så mycket av farten utåt blir höjd i stället
@export_range(-1.5, 1.5, 0.05) var plant_height := 0.02 ## Handplant: kroppens höjd över kanten
@export_range(90.0, 200.0, 1.0) var plant_deg := 160.0 ## Hur långt upp och ner man kommer

@export_group("Hopp")
@export_range(0.0, 10.0, 0.1) var pop_min := 2.75
@export_range(0.0, 12.0, 0.1) var pop_max := 5.4
@export_range(0.1, 2.0, 0.01) var charge_time := 0.55
@export_range(1.0, 2.0, 0.01) var lip_pop := 1.2 ## Extra pop nära kanten
@export_range(0.0, 0.5, 0.01) var lip_window := 0.16
@export_range(0.0, 0.3, 0.01) var input_buffer := 0.1
@export_range(0.0, 0.3, 0.01) var coyote_time := 0.1
@export_range(5.0, 80.0, 0.5) var stick_accel := 24.0 ## Hur hårt brädan följer guppig mark

@export_group("Luft")
@export_range(4.0, 25.0, 0.1) var air_gravity := 14.0
@export_range(1.0, 15.0, 0.1) var spin_max := 7.4
@export_range(1.0, 40.0, 0.1) var spin_accel := 15.0
@export_range(1.0, 15.0, 0.1) var flip_max := 5.6
@export_range(1.0, 40.0, 0.1) var flip_accel := 12.0
@export_range(0.0, 5.0, 0.01) var spin_drag := 1.7
@export_range(1.0, 4.0, 0.01) var spin_brake := 1.9 ## Starkare när man bromsar rotationen
@export_range(0.0, 8.0, 0.1) var prewind := 2.4 ## Spinn direkt ur avstampet
@export_range(0.0, 8.0, 0.05) var windup_power := 3.2 ## Extra spinn när man vridit upp före hoppet
@export_range(0.05, 1.5, 0.01) var windup_time := 0.4 ## Så länge håller man för full uppvridning
@export_range(0.0, 1.5, 0.01) var carry_spin := 1.0 ## Hur mycket av svängen som följer med ut i luften
@export_range(0.0, 1.0, 0.01) var speed_spin := 0.3 ## Snabbare spinn i toppfart (0.3 = 30 %)
@export_range(0.0, 1.0, 0.01) var flip_help := 0.85 ## Hjälper en släppt flip att hinna hela varv
@export_range(0.0, 1.0, 0.01) var spin_help := 0.3 ## Samma för spins, mot närmaste halva varv
@export_range(0.0, 0.9, 0.01) var flip_deadzone := 0.3
@export_range(0.2, 3.0, 0.05) var loosen_time := 1.2 ## Så länge hänger lutningen från avstampet kvar som mest. Kortare hopp: till landningen
@export_range(0.0, 0.8, 0.01) var loosen_from := 0.1 ## Del av flykten innan den börjar släppa
@export_range(0.0, 1.0, 0.05) var loosen_pose := 0.6 ## Så mycket av kroppens hållning i svängen som följer med ut
@export_range(3.0, 14.0, 0.5) var skid_out := 8.0 ## Hur snabbt brädan glider rätt efter en vriden landning, lägre = längre sladd

@export_group("Landning")
@export_range(0.0, 1.5, 0.01) var assist_time := 0.5
@export_range(0.0, 1.0, 0.01) var assist_strength := 0.8
@export_range(0.0, 90.0, 1.0) var assist_window_deg := 70.0
@export_range(0.0, 120.0, 1.0) var keep_angle_deg := 60.0 ## Landar man vriden blir det sladd och inte krasch, så länge man inte snurrat mer än så här
@export_range(0.0, 90.0, 1.0) var coast_deg := 88.0 ## Släppt rotation som är kortare än så här får löpa klart, den vrids aldrig tillbaka mot rakt
@export_range(1.0, 45.0, 1.0) var clean_deg := 20.0
@export_range(20.0, 90.0, 1.0) var bail_deg := 55.0
@export_range(0.0, 3.0, 0.05) var clean_boost := 0.6
@export_range(0.0, 1.0, 0.01) var sloppy_keep := 0.72
@export_range(0.5, 3.0, 0.05) var bail_time := 1.1
@export_range(1.0, 25.0, 0.5) var hard_hit := 7.5 ## m/s rakt in i hinder som ger bail

@export_group("Smällar") # När kroppen slår i under en bail. Styrkan är i m/s: så mycket fart hela kroppen tappar i smällen
@export_range(0.0, 1.0, 0.01) var slam_trip := 0.42 ## Kanten hugger: så fort slungas kroppen över brädan, rad/s per m/s fart
@export_range(0.2, 4.0, 0.1) var slam_soft := 1.2 ## Lättare än så märks inte
@export_range(3.0, 20.0, 0.5) var slam_hard := 6.0 ## Så här hårt ger full smäll
@export_range(0.0, 1.0, 0.01) var slam_bounce := 0.50 ## Studsen upp ur snön, andel av smällen
@export_range(0.0, 1.0, 0.01) var slam_roll := 0.55 ## Så mycket av farten blir rullning efter en smäll, rad/s per m/s
@export_range(0.0, 1.0, 0.01) var slam_loose := 0.8 ## Hur slapp kroppen blir precis efter en hård smäll
@export_range(0.0, 0.8, 0.05) var slam_rest := 0.2 ## De värsta smällarna: så mycket längre ligger man kvar, sekunder
@export_range(4.0, 20.0, 0.5) var slam_sink := 8.0 ## Fortare än så rakt in i snön tar snön emot hela kroppen på en gång, m/s
@export_range(3.0, 15.0, 0.5) var bail_fall := 7.0 ## Skydd: så länge får ett fall vara innan tiden börjar gå ändå, sekunder
@export_subgroup("Tomahawk") # Riktigt hög fart: hjular runt nerför backen, bräda-huvud-bräda-huvud, tills farten är slut
@export_range(8.0, 40.0, 0.5) var toma_from := 19.5 ## Från den här farten längs snön, m/s
@export_range(10.0, 45.0, 0.5) var toma_full := 25.0 ## Och här är den som längst
@export_range(5.0, 16.0, 0.5) var toma_max := 12.5 ## Men aldrig snabbare än så, rad/s
@export_range(0.5, 5.0, 0.1) var toma_pop := 3.2 ## Så hårt kastas kroppen upp när en ände gräver ner sig, m/s
@export_range(0.0, 0.4, 0.01) var toma_brake := 0.15 ## Andel av farten som varje nedslag kostar
@export_range(0.6, 0.98, 0.01) var toma_keep := 0.82 ## Andel av kraften som är kvar till nästa nedslag. Högre = fler varv
@export_range(1.0, 4.0, 0.1) var toma_time := 2.9 ## Sedan får den inte hålla på längre, sekunder
@export_subgroup("")
@export_range(0.0, 1.0, 0.01) var slam_cam := 0.30 ## Kamerans duns, meter neråt (Settings → Juice)
@export_range(0.0, 8.0, 0.5) var slam_cam_kick := 2.0 ## Och knycken åt smällens håll, grader

@export_group("Grabs")
@export_range(0.1, 0.95, 0.01) var grab_deadzone := 0.55
@export_range(0.1, 0.95, 0.01) var grab_release := 0.38
@export_range(0.0, 20.0, 0.5) var grab_zone_margin_deg := 7.0
@export_range(0.0, 0.2, 0.005) var grab_settle := 0.035 ## Tid i zonen innan graben låses
@export_range(1.0, 30.0, 0.5) var grab_speed := 11.0

@export_group("Rails")
@export_range(0.1, 2.0, 0.01) var snap_side := 0.75
@export_range(0.1, 2.0, 0.01) var snap_height := 0.5
@export_range(0.0, 20.0, 0.1) var magnet_accel := 9.0
@export_range(0.0, 3.0, 0.01) var grind_friction := 0.25
@export_range(0.0, 6.0, 0.01) var balance_fall := 1.1 ## Hur snabbt balansen tippar
@export_range(0.0, 2.0, 0.01) var balance_harder := 0.32 ## Ökning per sekund
@export_range(0.0, 10.0, 0.01) var balance_control := 3.4
@export_range(0.0, 3.0, 0.01) var balance_wobble := 0.55
@export_range(0.5, 5.0, 0.05) var balance_bail_rate := 2.05 ## Tippar man fortare än så blir det bail
@export_range(1.0, 20.0, 0.1) var rail_turn_speed := 9.0

@export_group("Butter")
@export_range(0.0, 100.0, 1.0) var butter_bend := 70.0 ## Hur mycket brädan böjs på fullt tryck, grader
@export_range(3.0, 25.0, 0.5) var butter_press := 11.0 ## Hur snabbt änden trycks ner
@export_range(5.0, 40.0, 0.5) var butter_snap := 19.0 ## Hur snabbt brädan fjädrar tillbaka
@export_range(0.0, 14.0, 0.1) var butter_spin := 6.5 ## Snabbaste snurren kring änden, rad/s
@export_range(2.0, 50.0, 0.5) var butter_spin_accel := 20.0
@export_range(0.0, 5.0, 0.1) var butter_pop := 1.1 ## Extra pop ur en fullt böjd bräda
@export_range(0.0, 5.0, 0.05) var butter_drag := 0.6 ## Fart som en press kostar
@export_range(0.0, 1.0, 0.01) var butter_steer := 0.6 ## Sväng med lite spak under pressen

@export_group("Stil")
@export_range(3.0, 25.0, 0.5) var lay_speed := 9.0 ## Så fort måste man åka för att lägga ner svängen
@export_range(0.5, 2.0, 0.01) var lay_steer := 1.15 ## Tätare sväng nerlagd
@export_range(0.0, 8.0, 0.1) var bonk_pop := 3.0 ## Studs från en tunna
@export_range(1.0, 3.0, 0.05) var press_harder := 1.35 ## Svårare balans på änden av brädan

@export_group("Graffiti")
@export_range(1.0, 15.0, 1.0) var graffiti_streak := 5.0 ## Så många tricks i combon innan färgen kommer
@export_range(1.0, 30.0, 0.5) var graffiti_life := 6.0 ## Sekunder innan färgen börjar försvinna
@export_range(0.2, 6.0, 0.1) var graffiti_fade := 2.0 ## Och så lång tid tar det

@export_group("Kamera")
@export_range(2.0, 12.0, 0.1) var cam_distance := 4.7
@export_range(0.3, 5.0, 0.05) var cam_height := 1.55
@export_range(-3.0, 3.0, 0.05) var cam_side := 0.7 ## Positivt = åkaren till höger i bild
@export_range(0.5, 20.0, 0.1) var cam_follow := 5.0
@export_range(0.5, 20.0, 0.1) var cam_vertical := 9.0
@export_range(40.0, 100.0, 0.5) var cam_fov := 66.0
@export_range(0.0, 40.0, 0.5) var cam_fov_speed := 15.0
@export_range(0.0, 6.0, 0.1) var cam_air_back := 1.3
@export_range(0.0, 1.0, 0.01) var cam_shake := 0.35
@export_range(0.0, 1.0, 0.01) var cam_roll := 0.1
@export_subgroup("Juice") # Settings → Juice. Normal = värdena här, Max = gånger cam_juice_max
@export_range(1.0, 2.5, 0.05) var cam_juice_max := 1.6
@export_range(0.0, 1.0, 0.01) var cam_juice_land := 0.5 ## Dunsen i de största landningarna, meter neråt
@export_range(0.0, 8.0, 0.1) var cam_juice_soft := 3.6 ## Smäll i m/s som knappt märks
@export_range(8.0, 25.0, 0.5) var cam_juice_hard := 14.5 ## Smäll i m/s som ger full duns
@export_range(6.0, 30.0, 0.5) var cam_juice_spring := 17.0 ## Fjäderns snabbhet, rad/s. Högre = kortare duns
@export_range(0.2, 0.95, 0.01) var cam_juice_damp := 0.42 ## Lägre = större studs tillbaka
@export_range(0.0, 35.0, 0.5) var cam_juice_nod := 17.0 ## Grader som kameran nickar ner per meter duns
@export_range(0.0, 10.0, 0.5) var cam_juice_jolt := 2.0 ## Knyck i sidled av en slarvig landning, grader
@export_range(0.2, 1.2, 0.01) var cam_juice_cap := 0.7 ## Mer än så här flyttas kameran aldrig, meter
@export_range(0.0, 0.8, 0.01) var cam_juice_load := 0.4 ## Så lågt sjunker den när man laddar
@export_range(0.0, 0.5, 0.01) var cam_juice_pop := 0.22 ## Och så mycket far den upp när man släpper
@export_range(0.0, 3.0, 0.05) var cam_juice_glide := 1.8 ## Glider ut på toppen av stora hopp, meter
@export_range(0.0, 15.0, 0.5) var cam_juice_roll := 7.0 ## Extra lutning i en nerlagd sväng, grader
@export_range(5.0, 25.0, 0.5) var cam_juice_roll_cap := 15.0 ## Horisonten lutar aldrig mer än så här
@export_range(0.0, 0.8, 0.01) var cam_juice_low := 0.5 ## Så mycket lägre i en nerlagd sväng
@export_range(0.0, 1.5, 0.05) var cam_juice_pull := 0.8 ## Och så mycket närmare

@export_group("Kontroll")
@export_range(0.0, 0.5, 0.01) var stick_deadzone := 0.14
@export_range(0.0, 1.0, 0.01) var rumble := 0.8
