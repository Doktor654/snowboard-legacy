class_name CameraJuice
extends RefCounted
## Tyngden i kameran: duns i landningen, laddning och släpp i avstampet, svävet på toppen och suget in i svängen.
## Läggs ovanpå FollowCamera och ändrar aldrig dess egna värden, så Off är exakt den gamla kameran.
## Allt är dämpade fjädrar med exakt lösning: samma rörelse i alla bildtakter. Värdena finns i RideTuning, gruppen Kamera.

## Kroken för mer juice (ljud, ring i snön, frysta rutor): kommer vid varje landning som känns, styrka ungefär 0..1.35
signal thumped(strength: float, quality: RiderBody.Landing)

const LEVELS := ["Off", "Normal", "Max"]
const CLEAR := 0.6 ## Så nära snön får kameran komma, samma som i FollowCamera
const WALL := 0.35 ## Och så nära väggar och tak

var rider: RiderBody
var t: RideTuning
var gain := 0.0 ## 0 = av
# fjädrarna: x = läge, y = fart
var dip := Vector2.ZERO ## Dunsen, meter neråt
var charge := Vector2.ZERO ## Laddningen, meter neråt
var glide := Vector2.ZERO ## Svävet, 0..1
var carve := Vector2.ZERO ## Svängen, -1..1, positivt = höger
var jolt := Vector2.ZERO ## Knyck i sidled av en slarvig landning, radianer
var _last := 0.0 ## Styrkan i förra dunsen, klingar av
var _room := 1.0 ## Så stor del av rörelsen som får plats för väggar


func setup(r: RiderBody, tuning: RideTuning) -> void:
	rider = r; t = tuning
	r.landed.connect(_landed)
	r.popped.connect(_popped)
	r.slammed.connect(_slammed)


static func on() -> bool:
	return int(Game.data.juice) > 0


func clear() -> void:
	dip = Vector2.ZERO; charge = Vector2.ZERO; glide = Vector2.ZERO; carve = Vector2.ZERO; jolt = Vector2.ZERO
	_last = 0.0; _room = 1.0


# ---------------------------------------------------------------- händelser

func _landed(q: RiderBody.Landing, impact: float) -> void:
	if q == RiderBody.Landing.BAIL or not on(): return # en krasch har redan sin egen skakning
	var s := strength(impact, rider.air_time)
	var hit := maxf(s - _last * 0.7, 0.0) # tätt mellan gupp: bara det som är större än nyss märks
	_last = maxf(_last, s)
	if hit < 0.02: return
	dip.y = maxf(dip.y, push(t.cam_juice_land * hit))
	if q == RiderBody.Landing.SLOPPY:
		jolt.y += push(deg_to_rad(t.cam_juice_jolt)) * minf(hit, 1.0) * (1.0 if rider.spin >= 0.0 else -1.0)
	thumped.emit(hit, q)


## Kroppen slår i under en bail: kameran duckar med smällen och knycker åt sidan den kom ifrån
func _slammed(h: Dictionary) -> void:
	if not on(): return
	var s: float = h.size
	dip.y = maxf(dip.y, push(t.slam_cam * s))
	var way: float = -(h.v as Vector3).dot(rider.air_right) - (h.n as Vector3).dot(rider.air_right) * 4.0
	jolt.y += push(deg_to_rad(t.slam_cam_kick)) * s * (1.0 if way >= 0.0 else -1.0)


func _popped(power: float, _lip: bool) -> void:
	if on(): charge.y = minf(charge.y, -push(t.cam_juice_pop * power / 6.5))


## Smällen rakt in i snön, plus lite för riktigt lång luft. 0 = ett litet hopp, 1 = de största hoppen
func strength(impact: float, air: float) -> float:
	return pow(clampf((impact + maxf(air - 1.0, 0.0) - t.cam_juice_soft) / (t.cam_juice_hard - t.cam_juice_soft), 0.0, 1.5), 0.75)


## Farten som får fjädern att nå precis så långt
func push(dist: float) -> float:
	var z := t.cam_juice_damp
	return dist * t.cam_juice_spring * exp(z / sqrt(1.0 - z * z) * acos(z))


# ---------------------------------------------------------------- varje bild

func step(dt: float) -> void:
	gain = [0.0, 1.0, t.cam_juice_max][clampi(int(Game.data.juice), 0, 2)]
	if gain == 0.0:
		clear(); return
	var st := rider.state
	var ground := st == RiderBody.State.GROUND
	_last *= exp(-dt / 0.7)
	_room = move_toward(_room, 1.0, dt * 2.0)
	dip = spring(dip, 0.0, t.cam_juice_spring, t.cam_juice_damp, dt)
	jolt = spring(jolt, 0.0, t.cam_juice_spring, t.cam_juice_damp, dt)
	charge = spring(charge, t.cam_juice_load * rider.crouch if ground or st == RiderBody.State.GRIND else 0.0, t.cam_juice_spring, t.cam_juice_damp, dt)
	# svävet: bara i hopp som är långa nog, som mest när man varken stiger eller faller
	var up := 0.0
	if st == RiderBody.State.AIR and rider.plant <= 0.0:
		up = smoothstep(0.9, 1.9, rider.air_time + minf(rider.land_eta, 3.0)) * (1.0 - smoothstep(1.5, 8.5, absf(rider.velocity.y)))
	glide = spring(glide, up, 4.5, 1.0, dt)
	var side := 0.0
	if ground and not rider.butter:
		side = signf(rider.lean) * maxf(0.4 * smoothstep(0.45, 0.85, absf(rider.lean)), rider.laid) * smoothstep(5.0, 10.0, rider.speed())
	carve = spring(carve, side, 7.0, 1.0, dt)


## Lägger allt ovanpå den vanliga kameran
func place(cam: Camera3D, pos: Vector3, aim: Vector3, roll: float) -> void:
	var c := absf(carve.x)
	var down := _soft((dip.x + charge.x) * gain, t.cam_juice_cap * (0.5 + 0.5 * gain))
	var back := Vector3(pos.x - aim.x, 0, pos.z - aim.z).normalized()
	var out := t.cam_juice_glide * glide.x * minf(gain, 1.25) # Max är till för dunsen, längre bort än så blir åkaren för liten
	var to := pos + back * (out - t.cam_juice_pull * c * gain)
	var low := down + t.cam_juice_low * c * gain - 0.25 * out
	var ground := rider.field.height(to.x, to.z) + CLEAR
	var room := pos.y - ground
	if low > 0.0: low = room * tanh(low / room) if room > 0.001 else 0.0 # bromsar mjukt mot snön
	to.y = maxf(pos.y - low, minf(ground, pos.y + 0.5))
	to = pos + (to - pos) * _fits(cam, pos, to)
	to.y = maxf(to.y, rider.field.height(to.x, to.z) + CLEAR)
	cam.global_position = to
	cam.look_at(aim + Vector3.DOWN * down, Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, _soft(roll - deg_to_rad(t.cam_juice_roll) * carve.x * gain + jolt.x * gain, deg_to_rad(t.cam_juice_roll_cap)))
	cam.rotate_object_local(Vector3.RIGHT, -deg_to_rad(t.cam_juice_nod) * _soft((dip.x + 0.35 * charge.x) * gain, t.cam_juice_cap))


## Hur stor del av vägen som är fri från väggar och tak
func _fits(cam: Camera3D, from: Vector3, to: Vector3) -> float:
	var d := to - from; var n := d.length()
	if n < 0.02: return _room
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to + d / n * WALL, 3))
	if hit: _room = minf(_room, maxf(from.distance_to(hit.position) - WALL, 0.0) / n)
	return _room


## Oförändrat upp till halva taket, sedan mjukt mot taket
static func _soft(x: float, cap: float) -> float:
	var h := cap * 0.5; var a := absf(x)
	return x if a <= h else signf(x) * (h + h * tanh((a - h) / h))


## Dämpad fjäder, exakt löst för ett steg av valfri längd. s = (läge, fart), w = snabbhet i rad/s, z = dämpning (1 = ingen studs)
static func spring(s: Vector2, goal: float, w: float, z: float, dt: float) -> Vector2:
	var y := s.x - goal
	var e := exp(-z * w * dt)
	if z > 0.999:
		var k := s.y + w * y
		return Vector2(goal + e * (y + k * dt), e * (s.y - k * w * dt))
	var wd := w * sqrt(1.0 - z * z)
	var c := cos(wd * dt); var n := sin(wd * dt) / wd
	return Vector2(goal + e * (y * c + (s.y + z * w * y) * n), e * (s.y * c - (z * w * s.y + w * w * y) * n))
