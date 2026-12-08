class_name Biz
extends RefCounted
## Carrière de créateur : directs, commandites (marques fictives), collaborations
## (créateurs fictifs) et employés. Logique pure sur l'état de jeu, testable sans affichage.
## Toutes les valeurs affichées viennent de ces calculs (aucun chiffre décoratif).

const UNLOCK := {"live": 5, "sponsor": 4, "collab": 8, "staff": 10}
const LIVE_COOLDOWN_S := 1200.0
const LIVE_LEN_S := 45.0
const OFFER_EVERY_S := 10800.0

## Marques entièrement fictives.
const BRANDS := [
	{"id": "croquetoile", "name": "Croqu'Étoile", "cat": "cooking", "color": "#FF9F43"},
	{"id": "lumio", "name": "Lumio Lights", "cat": "tech", "color": "#65DDE7"},
	{"id": "pixelpop", "name": "PixelPop", "cat": "gaming", "color": "#7045D6"},
	{"id": "comfysox", "name": "Comfy Sox", "cat": "fashion", "color": "#E05AF0"},
	{"id": "wagwag", "name": "WagWag Treats", "cat": "animals", "color": "#FF8FB1"},
	{"id": "novafit", "name": "NovaFit", "cat": "sport", "color": "#60D85B"},
	{"id": "boombox", "name": "BoomBox Audio", "cat": "music", "color": "#A83CFF"},
	{"id": "globetrot", "name": "GlobeTrot", "cat": "travel", "color": "#4D8BFF"},
]

## Rôles d'employés (salaire en pièces par heure de jeu, jamais de solde négatif).
const ROLES := {
	"editor": {"icon": "edit", "hire": 1800, "salary": 40, "level": 10},
	"camera": {"icon": "eq_camera", "hire": 2600, "salary": 55, "level": 14},
	"community": {"icon": "comment", "hire": 2200, "salary": 45, "level": 18},
	"assistant": {"icon": "coin", "hire": 3500, "salary": 70, "level": 24},
}


static func ensure(state: Dictionary) -> Dictionary:
	if not state.has("biz"):
		state["biz"] = {}
	var b: Dictionary = state.biz
	for k in [["live", {"next": 0.0, "count": 0, "best": 0}], ["offers", []], ["sponsor", {}], ["sponsor_next", 0.0],
			["sponsors_done", 0], ["rel", {}], ["collab_next", {}], ["partner", ""], ["staff", {}], ["salary_t", 0.0]]:
		if not b.has(k[0]):
			b[k[0]] = k[1]
	return b


static func unlocked(state: Dictionary, feature: String) -> bool:
	return int(state.res.level) >= int(UNLOCK.get(feature, 1))


# =================================================================== directs
static func live_ready(state: Dictionary, now: float) -> bool:
	return unlocked(state, "live") and now >= float(ensure(state).live.next)


## Spectateurs simultanés d'après les abonnés, la fidélité et l'ambiance (hype 0..1).
static func live_viewers(state: Dictionary, hype: float, t_frac: float) -> float:
	var subs := float(state.res.subs)
	var loyal := clampf(float(state.res.get("loyalty", 10.0)) / 100.0, 0.05, 1.0)
	var base := 6.0 + subs * 0.018 * (0.6 + loyal)
	var ramp := clampf(t_frac * 3.0, 0.2, 1.0)
	return round(base * ramp * (0.7 + hype * 0.9))


## Fin du direct : récompenses calculées sur le pic, l'ambiance et les dons reçus.
static func live_finish(state: Dictionary, peak: float, hype_avg: float, donations: float, now: float) -> Dictionary:
	var b := ensure(state)
	var lvl := int(state.res.level)
	var new_subs := round(peak * (0.05 + hype_avg * 0.12))
	var xp := round(30.0 + lvl * 4.0 + hype_avg * 40.0)
	var coins := round(donations + peak * 0.4)
	state.res.subs = float(state.res.subs) + new_subs
	state.res.loyalty = minf(100.0, float(state.res.get("loyalty", 10.0)) + 2.0 + hype_avg * 4.0)
	b.live.next = now + LIVE_COOLDOWN_S
	b.live.count = int(b.live.count) + 1
	b.live.best = maxi(int(b.live.best), int(peak))
	return {"peak": peak, "subs": new_subs, "xp": xp, "coins": coins, "donations": donations}


# =================================================================== commandites
static func refresh_offers(state: Dictionary, now: float, rng: RandomNumberGenerator) -> void:
	var b := ensure(state)
	if not unlocked(state, "sponsor"):
		return
	# offres expirées
	var keep: Array = []
	for o in b.offers:
		if float(o.expires) > now:
			keep.append(o)
	b.offers = keep
	if not b.sponsor.is_empty() and float(b.sponsor.deadline) < now:
		state.res.reputation = maxf(0.0, float(state.res.get("reputation", 50.0)) - 3.0)
		b.sponsor = {}
	while b.offers.size() < 3 and now >= float(b.sponsor_next):
		b.offers.append(make_offer(state, now, rng))
		b.sponsor_next = (now if float(b.sponsor_next) <= 0.0 else float(b.sponsor_next)) + OFFER_EVERY_S
		if b.offers.size() >= 2 and float(b.sponsor_next) > now:
			break


static func make_offer(state: Dictionary, now: float, rng: RandomNumberGenerator) -> Dictionary:
	var br: Dictionary = BRANDS[rng.randi() % BRANDS.size()]
	var lvl := int(state.res.level)
	var n := 1 + rng.randi() % 3
	var min_q := snappedf(clampf(0.35 + lvl * 0.004 + rng.randf() * 0.15, 0.35, 0.8), 0.05)
	var reward := round((250.0 + lvl * 90.0) * n * (0.8 + min_q))
	return {"id": "%s_%d" % [br.id, int(now) % 100000 + rng.randi() % 1000], "brand": br.id, "cat": br.cat, "count": n,
		"min_q": min_q, "reward": reward, "xp": 20 + lvl * 3, "hours": 12 + n * 12, "expires": now + 6.0 * 3600.0}


static func brand(id: String) -> Dictionary:
	for br in BRANDS:
		if br.id == id:
			return br
	return BRANDS[0]


static func accept_offer(state: Dictionary, offer_id: String, now: float) -> bool:
	var b := ensure(state)
	if not b.sponsor.is_empty():
		return false
	for o in b.offers:
		if o.id == offer_id:
			b.sponsor = o.duplicate()
			b.sponsor.progress = 0
			b.sponsor.deadline = now + float(o.hours) * 3600.0
			b.offers.erase(o)
			return true
	return false


static func refuse_offer(state: Dictionary, offer_id: String) -> void:
	var b := ensure(state)
	for o in b.offers:
		if o.id == offer_id:
			b.offers.erase(o)
			return


# =================================================================== collaborations
static func relationship(state: Dictionary, creator_id: String) -> float:
	return float(ensure(state).rel.get(creator_id, 20.0))


static func collab_cost(state: Dictionary, cr: Dictionary) -> float:
	return round(float(cr.get("subs", 10000)) * 0.02 + int(state.res.level) * 40.0)


## Chance d'accepter : relation, écart d'audience et niveau.
static func collab_chance(state: Dictionary, cr: Dictionary) -> float:
	var ratio := float(state.res.subs) / maxf(1.0, float(cr.get("subs", 10000)))
	return clampf(0.25 + relationship(state, str(cr.id)) / 200.0 + ratio * 0.6, 0.1, 0.95)


static func collab_ready(state: Dictionary, creator_id: String, now: float) -> bool:
	return unlocked(state, "collab") and now >= float(ensure(state).collab_next.get(creator_id, 0.0)) and str(ensure(state).partner) == ""


## Proposer une collab : paie la préparation ; si accepté, la prochaine vidéo est commune.
static func propose_collab(state: Dictionary, cr: Dictionary, now: float, roll: float) -> Dictionary:
	var b := ensure(state)
	var id := str(cr.id)
	b.collab_next[id] = now + 4.0 * 3600.0
	var ok := roll < collab_chance(state, cr)
	b.rel[id] = clampf(relationship(state, id) + (6.0 if ok else 3.0), 0.0, 100.0)
	if ok:
		b.partner = id
	return {"ok": ok}


# =================================================================== employés
static func staff_level(state: Dictionary, role: String) -> int:
	return int(ensure(state).staff.get(role, {}).get("lvl", 0))


static func active(state: Dictionary, role: String) -> bool:
	var s: Dictionary = ensure(state).staff.get(role, {})
	return not s.is_empty() and not s.get("paused", false)


static func salary_per_hour(state: Dictionary) -> float:
	var tot := 0.0
	for r in ensure(state).staff:
		if not ensure(state).staff[r].get("paused", false):
			tot += float(ROLES[r].salary) * (1.0 + 0.25 * (staff_level(state, r) - 1))
	return tot


static func upgrade_cost(role: String, lvl: int) -> float:
	return round(float(ROLES[role].hire) * 0.6 * lvl)


## Effets des employés sur la production et l'automatisation.
static func effects(state: Dictionary) -> Dictionary:
	var e := {"film_speed": 0.0, "edit_speed": 0.0, "auto_reply": false, "auto_collect": false}
	if active(state, "editor"):
		e.edit_speed = 0.15 + 0.07 * staff_level(state, "editor")
	if active(state, "camera"):
		e.film_speed = 0.12 + 0.06 * staff_level(state, "camera")
	e.auto_reply = active(state, "community")
	e.auto_collect = active(state, "assistant")
	return e


## Payer les salaires écoulés : jamais de solde négatif, l'équipe se met en pause sinon.
static func pay_salaries(state: Dictionary, now: float) -> float:
	var b := ensure(state)
	if b.staff.is_empty():
		b.salary_t = now
		return 0.0
	if float(b.salary_t) <= 0.0:
		b.salary_t = now
	var hours := clampf((now - float(b.salary_t)) / 3600.0, 0.0, 48.0)
	if hours < 0.05:
		return 0.0
	var due := round(salary_per_hour(state) * hours)
	b.salary_t = now
	if due <= 0.0:
		return 0.0
	if float(state.res.coins) >= due:
		state.res.coins = float(state.res.coins) - due
		return due
	for r in b.staff:
		b.staff[r].paused = true
	return 0.0
