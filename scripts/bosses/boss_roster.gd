class_name BossRoster
extends RefCounted

# 5 Hand-Crafted Dark Souls × Shadow Fight 2 Bosses with interconnected lore,
# distinct silhouettes, custom destructible palettes, arenas, and Tactical AI archetypes.

const BOSSES: Array[Dictionary] = [
	{
		"index": 0,
		"id": "varek",
		"name": "VAREK, THE RUST GATEKEEPER",
		"short_name": "VAREK",
		"epithet": "The Rust Gatekeeper",
		"sand_name": "Iron Filings",
		"sand_color": Color(0.76, 0.30, 0.18),
		"stage_path": "", # Uses real CC0 Gothicvania Church layered stage
		"portrait_path": "res://assets/bosses/portrait_varek.png",
		"scale_h": 2.72,
		"weapon_len": 38.0,
		"weapon_style": "greatsword",
		"hp_mult": 1.00,
		"dmg_mult": 1.00,
		"speed_mult": 1.00,
		"poise_mult": 1.00,
		"ai_archetype": "knight",
		"helm_style": "knight",
		"aura_reward": 65.0,
		"palette": {
			"outer": Color(0.46, 0.20, 0.15),
			"core": Color(0.24, 0.11, 0.10),
			"trim": Color(0.68, 0.44, 0.28),
			"molten": Color(1.0, 0.56, 0.14),
			"ghost_edge": Color(0.65, 0.34, 0.26, 0.46),
			"blade": Color(0.56, 0.27, 0.19),
			"blade_edge": Color(1.0, 0.62, 0.24),
		},
		"lore_title": "I · Oath of the Rust Gate",
		"lore_summary": "Former sparring master of Kaelen. Sealed himself inside the drowned nave to keep hollow challengers from waking the First Grain.",
		"lore_chronicle": "When the Ash Cathedral burned, Varek refused to drop his blade. Every challenger who dies feeds iron into his cracked ribs—and every grain you shear off remembers the man Kaelen disowned.",
		"interlude": [
			"Varek crumbles into red iron dust.",
			"Above the nave, glass chimes stir in the moonlit spire...",
		],
	},
	{
		"index": 1,
		"id": "sera",
		"name": "SERA OF THE GLASS LOOM",
		"short_name": "SERA",
		"epithet": "Of the Glass Loom",
		"sand_name": "Razor Quartz",
		"sand_color": Color(0.56, 0.88, 0.96),
		"stage_path": "res://assets/stage/stage_spire.png",
		"portrait_path": "res://assets/bosses/portrait_sera.png",
		"scale_h": 2.48,
		"weapon_len": 30.0,
		"weapon_style": "scythes",
		"hp_mult": 2.60,
		"dmg_mult": 1.35,
		"speed_mult": 1.24,
		"poise_mult": 1.45,
		"ai_archetype": "assassin",
		"helm_style": "porcelain",
		"aura_reward": 110.0,
		"palette": {
			"outer": Color(0.68, 0.78, 0.86),
			"core": Color(0.24, 0.30, 0.42),
			"trim": Color(0.88, 0.94, 1.0),
			"molten": Color(0.32, 0.90, 1.0),
			"ghost_edge": Color(0.45, 0.82, 0.96, 0.48),
			"blade": Color(0.72, 0.92, 1.0),
			"blade_edge": Color(0.30, 0.88, 1.0),
		},
		"lore_title": "II · Threads of Shattered Glass",
		"lore_summary": "A porcelain-masked weaver who stole the sovereign's prism eye. Reads panic rolls and counters jump-ins with razor quartz volleys.",
		"lore_chronicle": "Sera spins broken cathedral windows into silk blades. Her mask hides no face—only mirrors reflecting every defeat you brought up the spiral stairs.",
		"interlude": [
			"Sera's mask splits into singing frost shards.",
			"Deep below, a bronze bell tolls twice...",
		],
	},
	{
		"index": 2,
		"id": "bram",
		"name": "BRAM, THE BELL-BEARER",
		"short_name": "BRAM",
		"epithet": "The Bell-Bearer",
		"sand_name": "Tarnished Brass",
		"sand_color": Color(0.92, 0.70, 0.28),
		"stage_path": "res://assets/stage/stage_belfry.png",
		"portrait_path": "res://assets/bosses/portrait_bram.png",
		"scale_h": 2.94,
		"weapon_len": 42.0,
		"weapon_style": "warhammer",
		"hp_mult": 6.80,
		"dmg_mult": 1.85,
		"speed_mult": 0.96,
		"poise_mult": 2.40,
		"ai_archetype": "juggernaut",
		"helm_style": "bell",
		"aura_reward": 170.0,
		"palette": {
			"outer": Color(0.62, 0.46, 0.22),
			"core": Color(0.28, 0.20, 0.12),
			"trim": Color(0.90, 0.72, 0.34),
			"molten": Color(1.0, 0.68, 0.18),
			"ghost_edge": Color(0.88, 0.66, 0.28, 0.46),
			"blade": Color(0.72, 0.56, 0.26),
			"blade_edge": Color(1.0, 0.84, 0.34),
		},
		"lore_title": "III · The Sunken Toll",
		"lore_summary": "Wears the cracked belfry crown forged beside Varek's helm. Every delayed slam catches early rolls and erupts the floor.",
		"lore_chronicle": "Bram hears only the cadence of dying steel. When he raises the great bell, the air itself compresses—roll too soon and the brass shockwave flattens you into dust.",
		"interlude": [
			"The cracked cathedral bell rings out one final note.",
			"White bone ash drifts across the twilight courtyard...",
		],
	},
	{
		"index": 3,
		"id": "kaelen",
		"name": "KAELEN, TWIN-ASH DUELIST",
		"short_name": "KAELEN",
		"epithet": "Twin-Ash Duelist",
		"sand_name": "White Bone Ash",
		"sand_color": Color(0.88, 0.84, 0.78),
		"stage_path": "res://assets/stage/stage_courtyard.png",
		"portrait_path": "res://assets/bosses/portrait_kaelen.png",
		"scale_h": 2.58,
		"weapon_len": 36.0,
		"weapon_style": "spear",
		"hp_mult": 18.00,
		"dmg_mult": 2.45,
		"speed_mult": 1.28,
		"poise_mult": 3.20,
		"ai_archetype": "duelist",
		"helm_style": "ronin",
		"aura_reward": 260.0,
		"palette": {
			"outer": Color(0.82, 0.78, 0.72),
			"core": Color(0.32, 0.28, 0.30),
			"trim": Color(0.95, 0.90, 0.84),
			"molten": Color(1.0, 0.34, 0.34),
			"ghost_edge": Color(0.92, 0.86, 0.78, 0.45),
			"blade": Color(0.88, 0.88, 0.92),
			"blade_edge": Color(1.0, 0.40, 0.32),
		},
		"lore_title": "IV · The Disowned Blade",
		"lore_summary": "The true master who outgrew Varek. Actively guards spam, feints parries, and punishes predictable combo strings.",
		"lore_chronicle": "Kaelen walked out of the nave before the rust took hold. He waits under the crimson twilight gates, measuring your soul with the cold patience of a grandmaster.",
		"interlude": [
			"Kaelen kneels, bowing his pale mask into the wind.",
			"The eclipse splits open—the Obsidian Sovereign awaits.",
		],
	},
	{
		"index": 4,
		"id": "malakor",
		"name": "MALAKOR, HOLLOW SOVEREIGN",
		"short_name": "MALAKOR",
		"epithet": "The Hollow Sovereign",
		"sand_name": "Star-Obsidian",
		"sand_color": Color(0.68, 0.40, 1.0),
		"stage_path": "res://assets/stage/stage_throne.png",
		"portrait_path": "res://assets/bosses/portrait_malakor.png",
		"scale_h": 2.98,
		"weapon_len": 44.0,
		"weapon_style": "greatsword",
		"hp_mult": 48.00,
		"dmg_mult": 3.25,
		"speed_mult": 1.28,
		"poise_mult": 4.80,
		"ai_archetype": "sovereign",
		"helm_style": "crown",
		"aura_reward": 420.0,
		"palette": {
			"outer": Color(0.18, 0.14, 0.26),
			"core": Color(0.09, 0.06, 0.15),
			"trim": Color(0.95, 0.78, 0.32),
			"molten": Color(0.84, 0.38, 1.0),
			"ghost_edge": Color(0.72, 0.44, 1.0, 0.50),
			"blade": Color(0.24, 0.18, 0.36),
			"blade_edge": Color(1.0, 0.80, 0.32),
		},
		"lore_title": "V · Eclipse of the First Grain",
		"lore_summary": "Ruler who cursed the Cathedral into eternal sand. Swaps styles mid-fight, guards spam, baits parries, and rains star-shards.",
		"lore_chronicle": "Every grain inside your Vessel once belonged to Malakor's throne. Defeat him to ignite Endless Ascension—where all five titans rise faster, sharper, and remixed forever.",
		"interlude": [
			"THE SOVEREIGN SHATTERS! Star-obsidian fills the sky!",
			"Ascension Cycle deepens—the titans awaken once more...",
		],
	},
]

const ENDLESS_MUTATORS: Array[Dictionary] = [
	{"id": "none", "label": "STANDARD", "hp": 1.0, "dmg": 1.0, "spd": 1.0, "aura": 1.0, "color": Color(0.88, 0.80, 0.68)},
	{"id": "frenzied", "label": "FRENZIED", "hp": 0.92, "dmg": 1.12, "spd": 1.26, "aura": 1.35, "color": Color(1.0, 0.42, 0.28)},
	{"id": "ironclad", "label": "IRONCLAD", "hp": 1.35, "dmg": 1.00, "spd": 0.98, "aura": 1.35, "color": Color(0.96, 0.76, 0.30)},
	{"id": "volt_charged", "label": "VOLT-CHARGED", "hp": 1.10, "dmg": 1.22, "spd": 1.12, "aura": 1.45, "color": Color(0.68, 0.48, 1.0)},
	{"id": "blazing", "label": "BLAZING", "hp": 1.12, "dmg": 1.25, "spd": 1.08, "aura": 1.45, "color": Color(1.0, 0.52, 0.14)},
]

static func count() -> int:
	return BOSSES.size()

static func get_boss(idx: int) -> Dictionary:
	var safe_i: int = clampi(idx, 0, BOSSES.size() - 1)
	return BOSSES[safe_i]

static func get_mutator(wave: int) -> Dictionary:
	if wave <= 1:
		return ENDLESS_MUTATORS[0]
	var i: int = ((wave * 7 + 3) % (ENDLESS_MUTATORS.size() - 1)) + 1
	return ENDLESS_MUTATORS[i]

static func get_clash_lines(boss_idx: int, attempts: int, boss_name_override: String = "") -> Array[String]:
	var b: Dictionary = get_boss(boss_idx)
	var bn: String = boss_name_override if boss_name_override != "" else String(b["short_name"])
	match boss_idx:
		0:
			if attempts <= 1:
				return ["%s: Another hollow blade at my threshold?" % bn, "ASHBORN: I only need what breaks off you."]
			elif attempts <= 4:
				return ["%s: Dust returns to dust, ashborn." % bn, "ASHBORN: Not until I fill this vessel."]
			elif attempts <= 9:
				return ["%s: Eight graves? Or just one long lesson?" % bn, "ASHBORN: One lesson. Every grain sticks."]
			return ["%s: You stopped rolling on the third swing..." % bn, "ASHBORN: Now bleed iron."]
		1:
			if attempts <= 2:
				return ["%s: Look closely—you're fighting your own reflection." % bn, "ASHBORN: Good. I know where it cracks."]
			return ["%s: Panic jumps make pretty quartz chimes." % bn, "ASHBORN: Your mask's already splintering."]
		2:
			if attempts <= 2:
				return ["%s: Hear that toll? Your armor already lost." % bn, "ASHBORN: Then I'll crack the bell myself."]
			return ["%s: Still standing under the bronze weight?" % bn, "ASHBORN: My timing learned your swing."]
		3:
			if attempts <= 2:
				return ["%s: Varek taught you brute force. I teach silence." % bn, "ASHBORN: Let's see whose blade remembers."]
			return ["%s: Spam again and I'll take your wrist." % bn, "ASHBORN: Try to guard this."]
		_:
			if attempts <= 2:
				return ["%s: Every grain in your pouch belongs to my throne." % bn, "ASHBORN: Come pry it off me."]
			return ["%s: The eclipse bows to no wanderer!" % bn, "ASHBORN: Watch a shadow break a god."]
