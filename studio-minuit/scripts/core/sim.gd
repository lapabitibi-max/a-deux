class_name Sim
extends RefCounted
## Moteur de simulation de la plateforme vidéo fictive.
## Fonctions pures (état + temps -> résultat) : testables et sans effets de bord.
## Tous les coefficients proviennent de data/progression.json (economy).


static func E(key: String, def := 0.0) -> float:
	return float(DB.economy.get(key, def))


# ------------------------------------------------------------------ bonus
## Agrège les bonus doux issus des choix du joueur et de sa progression.
static func bonuses(state: Dictionary, now: float) -> Dictionary:
	var b := {
		"thumb_bonus": 0.0, "engagement": 0.0, "xp_mult": 0.0, "loyalty_gain": 0.0,
		"views": 0.0, "offline_h": 0.0, "prod_speed": 0.0, "trend_bonus": 0.0,
		"quality": 0.0, "revenue": 0.0,
		"cat_quality": {}, "cat_views": {}, "format_views": {},
	}
	var prof: Dictionary = state.get("profile", {})
	for pid in prof.get("personality", []):
		_merge(b, DB.personality(pid).get("effect", {}))
	_merge(b, DB.style(prof.get("room_style", "")).get("effect", {}))
	_merge(b, DB.age_bracket(int(prof.get("age", 18))).get("effect", {}))
	var active := DB.prop(state.get("properties", {}).get("active", "small_room"))
	var perks: Dictionary = active.get("perks", {})
	b.quality += float(perks.get("quality", 0))
	b.views += float(perks.get("views", 0))
	b.offline_h += float(perks.get("offline_h", 0))
	b.revenue += float(perks.get("revenue", 0))
	var c := DB.city(state.get("city", {}).get("current", "nova_bay"))
	b.views += float(c.get("bonus", {}).get("views", 0))
	if prof.get("toby_adopted", false) and float(state.get("toby", {}).get("boost_until", 0)) > now:
		b.views += E("toby_boost")
	return b


static func _merge(b: Dictionary, eff: Dictionary) -> void:
	for k in eff:
		var v = eff[k]
		if typeof(v) == TYPE_DICTIONARY:
			var sub: Dictionary = b.get(k, {})
			for kk in v:
				sub[kk] = float(sub.get(kk, 0.0)) + float(v[kk])
			b[k] = sub
		else:
			b[k] = float(b.get(k, 0.0)) + float(v)


# --------------------------------------------------------------- matériel
static func gear_level(state: Dictionary, tier_id: String) -> int:
	return int(state.get("gear_levels", {}).get(tier_id, 1))


## Qualité du matériel installé (0..~1.15) et détail par emplacement.
static func gear_quality(state: Dictionary) -> Dictionary:
	var total := 0.0
	var detail := {}
	var bonus := float(DB.equipment.get("upgrade_bonus", 0.035))
	for s in DB.slots:
		var tid: String = state.get("gear", {}).get(s.id, s.tiers[0].id)
		var t := DB.tier(tid)
		var q := float(t.get("quality", 0.1)) + (gear_level(state, tid) - 1) * bonus
		detail[s.id] = q
		total += float(s.weight) * q
	return {"total": total, "detail": detail}


static func prod_speed(state: Dictionary, now: float) -> float:
	var pc := DB.tier(state.get("gear", {}).get("computer", "pc_old_laptop"))
	var lvl := gear_level(state, pc.get("id", ""))
	var speed := float(pc.get("speed", 1.0)) * (1.0 + 0.05 * (lvl - 1))
	return speed * (1.0 + float(bonuses(state, now).prod_speed))


static func upgrade_cost(tier: Dictionary, level: int) -> float:
	var base := maxf(80.0, float(tier.get("price", 0)))
	return round(base * float(DB.equipment.get("upgrade_cost_factor", 0.35)) * pow(float(DB.equipment.get("upgrade_cost_growth", 1.65)), level - 1))


# -------------------------------------------------------------- tendances
static func trend_epoch(now: float) -> int:
	return int(floor(now / E("trend_epoch_s", 21600)))


## Tendances d'une période : catégorie -> variation (ex. 1.4 = +140 %).
static func trends(state: Dictionary, now: float) -> Dictionary:
	var epoch := trend_epoch(now)
	var seed := int(state.get("trend_seed", 7))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [seed, epoch])
	var ids: Array = []
	for c in DB.categories:
		ids.append(c.id)
	var out := {}
	for id in ids:
		out[id] = 0.0
	# mélange déterministe
	for i in range(ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = ids[i]
		ids[i] = ids[j]
		ids[j] = tmp
	out[ids[0]] = snappedf(rng.randf_range(E("trend_hot_min"), E("trend_hot_max")) * 2.0, 0.1)
	out[ids[1]] = snappedf(rng.randf_range(E("trend_hot_min"), E("trend_hot_max")), 0.1)
	out[ids[2]] = snappedf(rng.randf_range(E("trend_hot_min"), E("trend_hot_max")) * 0.6, 0.1)
	out[ids[3]] = E("trend_cold")
	# tendances locales de la ville actuelle
	var c := DB.city(state.get("city", {}).get("current", "nova_bay"))
	for tr in c.get("trends", []):
		out[tr] = float(out.get(tr, 0.0)) + 0.25
	return out


static func top_trend(state: Dictionary, now: float) -> Array:
	var t := trends(state, now)
	var best := ""
	var bv := -1.0
	for k in t:
		if t[k] > bv:
			bv = t[k]
			best = k
	return [best, bv]


static func trend_end(now: float) -> float:
	var ep := E("trend_epoch_s", 21600)
	return (floor(now / ep) + 1.0) * ep


# ---------------------------------------------------------------- qualité
## Qualité d'une vidéo en préparation. draft : {category, format, topic,
## title, thumb:{score}, film_score, edit_score, toby}.
static func quality(state: Dictionary, draft: Dictionary, now: float) -> Dictionary:
	var b := bonuses(state, now)
	var g := gear_quality(state)
	var film := float(draft.get("film_score", 0.6))
	var edit := float(draft.get("edit_score", 0.6))
	var thumb := clampf(float(draft.get("thumb", {}).get("score", 0.6)) + float(b.thumb_bonus), 0.0, 1.0)
	var title_q := title_quality(str(draft.get("title", "")))
	var q := 0.16 + 0.55 * float(g.total) + 0.09 * film + 0.09 * edit + 0.06 * thumb + 0.05 * title_q
	q += float(b.quality) + float(b.cat_quality.get(draft.get("category", ""), 0.0))
	return {"total": clampf(q, 0.05, 1.5), "gear": g.total, "film": film, "edit": edit, "thumb": thumb, "title": title_q}


## Titre clair et lisible : idéalement 12 à 48 caractères. Aucune prime
## pour les titres trompeurs (majuscules excessives pénalisées).
static func title_quality(title: String) -> float:
	var n := title.strip_edges().length()
	if n == 0:
		return 0.2
	var q := 1.0
	if n < 12:
		q = 0.55 + 0.45 * n / 12.0
	elif n > 48:
		q = maxf(0.5, 1.0 - (n - 48) / 60.0)
	var upper := 0
	for ch in title:
		if ch != ch.to_lower():
			upper += 1
	if n > 6 and float(upper) / n > 0.6:
		q *= 0.8
	return q


static func audience_fatigue(state: Dictionary, now: float) -> float:
	var last := float(state.get("last_publish", 0))
	if last <= 0:
		return 1.0
	var mins := (now - last) / 60.0
	return clampf(E("fatigue_min") + (1.0 - E("fatigue_min")) * mins / E("fatigue_minutes", 12), E("fatigue_min"), 1.0)


## Potentiel de vues attendu (sans hasard) et facteurs détaillés.
static func expected(state: Dictionary, draft: Dictionary, now: float) -> Dictionary:
	var b := bonuses(state, now)
	var res: Dictionary = state.get("res", {})
	var cat := DB.cat(draft.get("category", "vlog"))
	var fm := DB.fmt(draft.get("format", "video"))
	var level := int(res.get("level", 1))
	var q: float = quality(state, draft, now).total
	var audience := E("base_audience") * (1.0 + level * E("audience_per_level")) * float(cat.get("audience", 1.0))
	var loyalty := float(res.get("loyalty", 10.0))
	var subs_part := float(res.get("subs", 0.0)) * E("subs_reach") * (0.6 + loyalty / 100.0 * 0.8)
	var trend_v := float(trends(state, now).get(cat.get("id", ""), 0.0))
	var trend := 1.0 + trend_v * (1.0 + float(b.trend_bonus) if trend_v > 0 else 1.0)
	var relevance := 1.0
	if cat.get("id", "") in state.get("profile", {}).get("creator_types", []):
		relevance += E("relevance_creator_type")
	if draft.get("toby", false) and state.get("profile", {}).get("toby_adopted", false):
		relevance += 0.08
	# variété : répéter le même sujet récemment intéresse moins
	var recent: Array = state.get("videos", []).slice(-5)
	for v in recent:
		if v.get("topic", "") == draft.get("topic", "") and draft.get("topic", "") != "":
			relevance -= 0.12
	relevance = maxf(0.6, relevance)
	var qm := 0.35 + 1.3 * pow(q, 1.2)
	var fatigue := audience_fatigue(state, now)
	var boosts: Array = DB.economy.get("new_channel_boost", [])
	var idx := int(state.get("stats", {}).get("counters", {}).get("videos_published", 0))
	var newb := float(boosts[idx]) if idx < boosts.size() else 1.0
	var fmt_views := float(fm.get("views", 1.0)) * (1.0 + float(b.format_views.get(fm.get("id", ""), 0.0)))
	var extra := 1.0 + float(b.views) + float(b.cat_views.get(cat.get("id", ""), 0.0))
	var potential := (audience + subs_part) * qm * trend * relevance * fatigue * fmt_views * extra * newb
	return {
		"potential": potential, "quality": q, "trend": trend_v, "fatigue": fatigue,
		"relevance": relevance, "audience": audience + subs_part, "new_boost": newb,
		# part de spectateurs qui ne sont pas encore abonnés (seuls eux peuvent s'abonner)
		"new_share": clampf(audience / maxf(1.0, audience + subs_part), 0.03, 1.0),
	}


## Crée la vidéo publiée : tire la variation et l'éventuelle viralité.
static func make_video(state: Dictionary, draft: Dictionary, now: float, rng: RandomNumberGenerator) -> Dictionary:
	var ex := expected(state, draft, now)
	var q: float = ex.quality
	var variation := rng.randf_range(E("variation_min"), E("variation_max"))
	var viral := false
	var vm := 1.0
	var chance := E("viral_base_chance") + E("viral_quality_chance") * clampf(q, 0.0, 1.2)
	if float(ex.trend) > 0.0:
		chance *= 1.4
	if rng.randf() < chance and int(state.get("stats", {}).get("counters", {}).get("videos_published", 0)) >= 2:
		viral = true
		vm = rng.randf_range(E("viral_mult_min"), E("viral_mult_max"))
	var b := bonuses(state, now)
	var fm := DB.fmt(draft.get("format", "video"))
	var cat := DB.cat(draft.get("category", "vlog"))
	var conv := E("subs_conversion") * (0.6 + 0.7 * q) * float(fm.get("subs", 1.0)) * float(ex.new_share)
	var rpv := float(cat.get("rpm", 200)) / 1000.0 * float(fm.get("revenue", 1.0)) * (1.0 + float(b.revenue))
	var potential := float(ex.potential) * variation * vm
	return {
		"id": "v%d_%d" % [int(now), rng.randi_range(1000, 9999)],
		"title": draft.get("title", ""),
		"category": cat.get("id", "vlog"),
		"format": fm.get("id", "video"),
		"topic": draft.get("topic", ""),
		"thumb": draft.get("thumb", {}),
		"toby": draft.get("toby", false),
		"city": state.get("city", {}).get("current", "nova_bay"),
		"quality": q,
		"potential": potential,
		"viral": viral,
		"trend": ex.trend,
		"conv": conv,
		"rpv": rpv,
		"engagement": 1.0 + float(b.engagement),
		"published_at": now,
		"views": 0.0, "likes": 0.0, "subs": 0.0, "revenue": 0.0,
		"comments": [], "featured": false, "archived": false,
	}


## Vues cumulées d'une vidéo à l'instant t (modèle analytique :
## lancement immédiat, pic rapide, croissance lente, longue traîne).
static func views_at(video: Dictionary, t: float) -> float:
	var dt := maxf(0.0, t - float(video.get("published_at", t)))
	var p := float(video.get("potential", 0.0))
	var v := E("share_instant") + E("share_fast") * (1.0 - exp(-dt / E("tau_fast_s", 360)))
	v += E("share_slow") * (1.0 - exp(-dt / E("tau_slow_s", 28800)))
	v += E("tail_per_day") * minf(dt / 86400.0, E("tail_max_days", 60))
	return p * v


## Fait avancer toutes les vidéos jusqu'à t. earn : créditer les revenus.
## Retourne les gains de cette avancée.
static func advance(state: Dictionary, t: float, earn: bool) -> Dictionary:
	var out := {"views": 0.0, "subs": 0.0, "coins": 0.0, "likes": 0.0}
	var b := bonuses(state, t)
	var res: Dictionary = state.res
	var loyal_gain := 1.0 + float(b.loyalty_gain)
	for v in state.get("videos", []):
		var nv := views_at(v, t)
		var dv := nv - float(v.views)
		if dv <= 0.0:
			continue
		v.views = nv
		var ds := dv * float(v.get("conv", 0.03))
		var dl := dv * E("like_rate") * float(v.get("engagement", 1.0)) * (0.6 + float(v.get("quality", 0.5)))
		v.subs = float(v.subs) + ds
		v.likes = float(v.likes) + dl
		out.views += dv
		out.subs += ds
		out.likes += dl
		if earn:
			var dc := dv * float(v.get("rpv", 0.2))
			v.revenue = float(v.revenue) + dc
			out.coins += dc
	res.views_total = float(res.get("views_total", 0)) + out.views
	res.subs = float(res.get("subs", 0)) + out.subs
	if earn:
		state.pending_coins = float(state.get("pending_coins", 0.0)) + out.coins
		res.revenue_total = float(res.get("revenue_total", 0)) + out.coins
	# fidélité : grandit doucement avec l'engagement, plafonnée à 100
	res.loyalty = clampf(float(res.get("loyalty", 10)) + out.likes * 0.0004 * loyal_gain, 0.0, 100.0)
	return out


## Calcule le retour après absence (gains hors ligne plafonnés).
static func offline(state: Dictionary, now: float) -> Dictionary:
	var last := float(state.get("last_seen", now))
	var elapsed := now - last
	var summary := {"elapsed": 0.0, "views": 0.0, "subs": 0.0, "coins": 0.0, "capped": false, "cap_h": 0.0, "clock_issue": false}
	if elapsed < 0.0:
		# horloge reculée : aucune pénalité, aucun gain fictif
		summary.clock_issue = true
		return summary
	var cap_h := minf(E("offline_base_h") + float(bonuses(state, now).offline_h), E("offline_max_h", 24))
	var cap_t := last + cap_h * 3600.0
	summary.elapsed = elapsed
	summary.cap_h = cap_h
	var a := advance(state, minf(now, cap_t), true)
	summary.views += a.views
	summary.subs += a.subs
	summary.coins += a.coins
	if now > cap_t:
		summary.capped = true
		var b := advance(state, now, false)
		summary.views += b.views
		summary.subs += b.subs
	return summary


# ------------------------------------------------------------ progression
static func xp_needed(level: int) -> int:
	return int(round(E("xp_base") * pow(level, E("xp_exp", 1.55))))


static func xp_for_video(video: Dictionary, state: Dictionary, now: float) -> int:
	var fm := DB.fmt(video.get("format", "video"))
	var b := bonuses(state, now)
	var base := E("xp_per_video") + E("xp_per_quality") * float(video.get("quality", 0.4))
	# l'XP suit le niveau pour que la fin de carrière (niv. 100) reste atteignable sur le long terme
	var lvl_k := 1.0 + 0.04 * float(state.get("res", {}).get("level", 1))
	return int(round(base * lvl_k * float(fm.get("xp", 1.0)) * (1.0 + float(b.xp_mult))))


## Durées de production (tournage, montage) en secondes.
static func production_times(state: Dictionary, format_id: String, now: float) -> Dictionary:
	var fm := DB.fmt(format_id)
	var tm := float(fm.get("time", 1.0))
	var spd := prod_speed(state, now)
	var st := Biz.effects(state)
	return {"film": maxf(3.0, E("base_film_s") * tm / (1.0 + float(st.film_speed))), "edit": maxf(3.0, E("base_edit_s") * tm / spd / (1.0 + float(st.edit_speed)))}
