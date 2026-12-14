extends "res://VillageKit.gd"
## Native 24px hand-pixelled Tidal Cavern props (ores, rocks, ladder pit,
## elevator, torch) and cavern creatures (4 coastal slimes, dust sprite, bat,
## rock crab, ghost, shell bug, cinder spark, serpent, abyssal dragon).
## 100% Art.PIXEL_PALETTE + binary alpha + distinct silhouettes.

const PURPLE_DARK := Color("52377c")
const PURPLE_MID := Color("805ac2")
const PURPLE_HI := Color("ba7686")
const BRIGHT_GREEN := Color("6cc438")
const BRIGHT_LIME := Color("9ee34e")
const SKY_BLUE := Color("738fe0")
const ICE_WHITE := Color("d6ebf7")

func prop(index: int) -> Image:
	match index:
		0: _cave_portal_icon()
		1: _elevator()
		2: _ladder_pit()
		3: _ore_boulder(0) # Basalt stone
		4: _ore_boulder(1) # Copper ore
		5: _ore_boulder(2) # Iron ore
		6: _ore_boulder(3) # Gold ore
		7: _ore_boulder(4) # Tide crystal ore
		8: _geode_rock()
		9: _relic_boulder()
		10: _wall_torch()
		11: _prism_boulder()
		_: return null
	return img

func creature(index: int) -> Image:
	match index:
		0: _slime(0) # Emerald kelp slime
		1: _slime(1) # Sea-glass blue slime
		2: _slime(2) # Magma coral red slime
		3: _slime(3) # Abyssal violet slime
		4: _dust_sprite()
		5: _cave_bat()
		6: _rock_crab()
		7: _tide_ghost()
		8: _armored_bug()
		9: _magma_spark()
		10: _cavern_serpent()
		11: _abyssal_dragon()
		_: return null
	return img

# ---------- MINE PROPS (ALL STRICTLY 24px NATIVE HEIGHT) ----------

func _cave_portal_icon() -> void:
	canvas(26, 24, 301)
	oval(13, 14, 11, 9, INK)
	oval(13, 14, 10, 8, STONE)
	oval(12, 13, 8, 6, SLATE)
	r(7, 10, 12, 13, INK)
	r(9, 12, 8, 11, NAVY)
	timber(6, 7, 14, 3)
	timber(6, 9, 3, 14, true)
	timber(17, 9, 3, 14, true)
	r(12, 11, 2, 3, GOLD)
	dot(12, 11, WHITE)

func _elevator() -> void:
	# Riveted iron-and-oak cavern lift cage & pulley frame (28x24)
	canvas(28, 24, 303)
	r(2, 2, 24, 21, INK)
	r(4, 4, 20, 17, NAVY)
	# Vertical lift guide rails & iron cage grate
	for gx: int in [7, 11, 16, 20]:
		r(gx, 6, 1, 14, COAL)
		dot(gx, 8, SLATE)
	# Heavy timber & iron top winch beam
	timber(1, 1, 26, 5)
	for bx: int in [3, 22]:
		r(bx, 1, 3, 5, INK)
		r(bx + 1, 2, 1, 3, SLATE)
		dot(bx + 1, 2, GOLD)
	# Brass pulley wheel & cable
	oval(14, 4, 3, 3, INK)
	oval(14, 4, 2, 2, GOLD)
	dot(13, 3, WHITE)
	r(14, 6, 1, 13, FOG)
	# Side lift posts & glowing amber floor indicator lamp
	for px: int in [2, 23]:
		timber(px, 5, 3, 18, true)
	r(10, 7, 8, 3, INK)
	r(11, 8, 6, 1, EMBER)
	r(12, 8, 4, 1, GOLD)
	# Stone lift landing threshold
	r(1, 20, 26, 4, INK)
	r(2, 21, 24, 2, SILL)
	r(2, 21, 22, 1, SHELL)

func _ladder_pit() -> void:
	# Stone-rimmed vertical cavern shaft & crisp cedar ladder descending (26x24)
	canvas(26, 24, 305)
	# Outer mossy basalt rim pebbles around shaft opening
	oval(13, 14, 12, 8, INK)
	oval(13, 14, 11, 7, STONE)
	oval(13, 13, 10, 6, SLATE)
	for i: int in range(10):
		var a := TAU * float(i) / 10.0
		var rx := 13 + roundi(cos(a) * 9.5)
		var ry := 14 + roundi(sin(a) * 5.5)
		r(rx - 1, ry - 1, 3, 2, FOG if ry < 14 else COAL)
		if ry < 13:
			dot(rx - 1, ry - 1, HAZE)
	# Deep abyssal pit opening
	oval(13, 14, 8, 5, INK)
	oval(13, 15, 7, 4, NAVY)
	oval(13, 16, 5, 3, INK)
	# Crisp angled cedar ladder rails climbing cleanly out of the shaft
	for sx: int in [9, 15]:
		r(sx, 2, 3, 17, LINE)
		r(sx + 1, 3, 1, 15, OAK)
		r(sx + 1, 3, 1, 5, HONEY)
		dot(sx + 1, 2, GOLD)
	# Ladder rungs
	for ry: int in [5, 9, 13, 16]:
		r(10, ry, 6, 2, LINE)
		r(10, ry, 6, 1, HONEY if ry < 12 else OAK)
		r(11, ry, 3, 1, GOLD if ry < 10 else STRAW)

func _ore_boulder(kind: int) -> void:
	# Faceted coastal cavern ore boulder (24x24, distinct profile & mineral veins per ore!)
	canvas(24, 24, 310 + kind * 17)
	# Grounded contact rubble base
	oval(12, 20, 10, 3, INK)
	oval(12, 19, 9, 3, COAL)
	# Distinct rock silhouette profile per kind so every ore reads even in silhouette
	var profiles := [
		[4,6,8,10,12,13,14,14,15,15,15,14,13,12,11,9,7,5],
		[3,5,8,11,13,15,16,15,14,14,15,16,14,12,10,8,6,4],
		[4,7,10,13,15,16,16,15,14,13,13,12,11,10,9,8,6,4],
		[3,6,9,11,12,14,16,17,17,16,15,13,12,10,9,7,5,3],
		[4,7,9,12,14,15,16,16,16,15,16,15,13,11,9,7,5,3],
	]
	var prof: Array = profiles[kind % profiles.size()]
	var base_dark := COAL if kind != 3 else NAVY
	var base_mid := STONE if kind != 4 else DEEP
	var base_lit := SLATE if kind != 4 else TEAL
	var base_hi := FOG if kind != 4 else AIR
	for i: int in range(prof.size()):
		var x := 3 + i
		var h_col: int = prof[i]
		var top := 20 - h_col
		r(x, top, 1, h_col + 1, INK)
		if i == 0 or i == prof.size() - 1:
			continue
		r(x, top + 1, 1, h_col - 1, base_dark)
		r(x, top + 1, 1, maxi(1, h_col - 3), base_mid if i > 10 else base_lit)
		if i < 12:
			r(x, top + 1, 1, mini(3, h_col - 2), base_hi)
		if i < 9 and i % 2 == 1:
			dot(x, top + 1, HAZE if kind != 4 else FOAM)
	# Crisp fracture crevice cutting across boulder face
	line(6, 15, 14, 11, INK, 1)
	line(7, 16, 15, 12, base_hi, 1)
	# Mineral veins by ore tier
	match kind:
		0: # Plain basalt + coastal moss fleck
			r(6, 17, 4, 2, ROOT)
			r(6, 17, 3, 1, GREEN)
			dot(7, 17, SPRIG)
		1: # Copper nuggets (warm vermilion / ember / gold)
			for p: Array in [[7, 11, 4, 3], [14, 9, 4, 3], [11, 15, 4, 3]]:
				r(p[0], p[1], p[2], p[3], INK)
				r(p[0], p[1], p[2] - 1, p[3] - 1, EMBER)
				r(p[0], p[1], 2, 1, GOLD)
				dot(p[0], p[1], WHITE)
		2: # Iron steel-silver plates (cool haze / white / blue-slate)
			for p: Array in [[6, 10, 5, 3], [13, 12, 4, 4], [9, 16, 4, 2]]:
				r(p[0], p[1], p[2], p[3], INK)
				r(p[0], p[1], p[2] - 1, p[3] - 1, FOG)
				r(p[0], p[1], p[2] - 2, 1, ICE_WHITE)
				dot(p[0], p[1], WHITE)
		3: # Rich gold seams (honey / gold / butter / white glint)
			for p: Array in [[8, 8, 4, 4], [14, 13, 4, 3], [6, 15, 4, 3]]:
				r(p[0], p[1], p[2], p[3], LINE)
				r(p[0], p[1], p[2] - 1, p[3] - 1, HONEY)
				r(p[0], p[1], 2, 2, GOLD)
				dot(p[0], p[1], WHITE)
		4: # Protruding turquoise tide-crystal spikes!
			for sp: Array in [[9, 4, 3, 8], [13, 6, 3, 7], [6, 9, 3, 6]]:
				r(sp[0] - 1, sp[1], sp[2] + 1, sp[3], NAVY)
				r(sp[0], sp[1] + 1, sp[2] - 1, sp[3] - 1, SEA)
				r(sp[0], sp[1] + 1, 1, sp[3] - 2, MINT)
				dot(sp[0], sp[1] + 1, WHITE)

func _geode_rock() -> void:
	# Split rounded tidal geode revealing sparkling sea-glass & amethyst core (24x24)
	canvas(24, 24, 341)
	oval(12, 14, 9, 8, INK)
	oval(12, 14, 8, 7, STONE)
	oval(11, 13, 6, 5, SLATE)
	r(8, 8, 5, 2, FOG)
	# Cracked crystalline hollow center
	oval(12, 14, 5, 4, INK)
	oval(12, 14, 4, 3, PURPLE_DARK)
	oval(12, 14, 3, 2, PURPLE_MID)
	r(10, 12, 2, 2, MINT)
	dot(10, 12, WHITE)
	dot(13, 14, ICE_WHITE)
	dot(12, 15, GOLD)

func _relic_boulder() -> void:
	# Ancient carved sea-tablet boulder with sunken golden rune (24x24)
	canvas(24, 24, 347)
	r(4, 5, 16, 17, INK)
	r(5, 6, 14, 15, STONE)
	r(5, 6, 12, 3, FOG)
	r(5, 6, 3, 14, SLATE)
	r(7, 4, 10, 3, INK)
	r(8, 5, 8, 2, HAZE)
	# Glowing recessed sea-spiral emblem
	r(8, 10, 8, 8, DEEP)
	r(9, 11, 6, 1, GOLD)
	r(9, 11, 1, 6, GOLD)
	r(9, 16, 6, 1, HONEY)
	r(14, 12, 1, 5, HONEY)
	r(11, 13, 2, 2, MINT)
	dot(11, 13, WHITE)

func _wall_torch() -> void:
	# Wrought-iron cavern wall sconce torch with flickering flame (20x24)
	canvas(20, 24, 353)
	# Wall mount bracket & iron cup
	r(7, 13, 6, 10, INK)
	r(8, 14, 4, 8, COAL)
	r(8, 14, 2, 7, SLATE)
	r(6, 11, 8, 4, INK)
	r(7, 12, 6, 2, STONE)
	r(7, 12, 5, 1, HAZE)
	# Layered warm torch flame
	oval(10, 8, 4, 5, RUST)
	oval(10, 8, 3, 4, EMBER)
	oval(10, 9, 2, 3, GOLD)
	r(9, 7, 2, 3, LIME)
	dot(10, 8, WHITE)
	dot(9, 2, GOLD)
	dot(12, 4, EMBER)

func _prism_boulder() -> void:
	# Prismatic reef-shard ore node sparkling with rainbow crystal facets (24x24)
	canvas(24, 24, 359)
	oval(12, 16, 10, 6, INK)
	oval(12, 16, 9, 5, NAVY)
	oval(11, 15, 7, 4, DEEP)
	# Radiant multi-hue crystal crown
	var shards := [
		[7, 7, 3, 9, VERMILION, GOLD],
		[11, 4, 4, 12, SEA, MINT],
		[15, 7, 3, 9, PURPLE_MID, PURPLE_HI],
		[9, 11, 6, 6, BLUE, FOAM],
	]
	for sh: Array in shards:
		r(sh[0] - 1, sh[1], sh[2] + 2, sh[3], INK)
		r(sh[0], sh[1] + 1, sh[2], sh[3] - 1, sh[4])
		r(sh[0], sh[1] + 1, maxi(1, sh[2] / 2), sh[3] - 2, sh[5])
		dot(sh[0], sh[1] + 1, WHITE)

# ---------- MINE CREATURES (ALL STRICTLY 24px NATIVE HEIGHT) ----------

func _slime(variant: int) -> void:
	# Glossy hand-pixelled coastal tidal slime (24x24, distinct accessories per tier!)
	canvas(24, 24, 370 + variant * 13)
	var ramps := [
		[ROOT, LEAF, GREEN, BRIGHT_GREEN, BRIGHT_LIME],      # 0: Emerald kelp
		[NAVY, DEEP, BLUE, AIR, MINT],                       # 1: Sea-glass blue
		[LINE, RUST, VERMILION, EMBER, GOLD],                # 2: Magma coral red
		[INK, PURPLE_DARK, PURPLE_MID, PURPLE_HI, ICE_WHITE],# 3: Abyssal violet
	]
	var c: Array = ramps[variant % 4]
	# Squishy rounded slime dome + scalloped base skirt
	oval(12, 16, 10, 6, INK)
	oval(12, 14, 9, 7, INK)
	oval(12, 15, 9, 5, c[0])
	oval(12, 14, 8, 6, c[1])
	oval(11, 13, 7, 5, c[2])
	oval(10, 12, 5, 3, c[3])
	# Crisp glossy specular highlight bean on top-left
	r(7, 10, 3, 2, c[4])
	r(7, 10, 2, 1, WHITE)
	dot(6, 12, c[4])
	# Distinct silhouette crest per slime tier!
	match variant:
		0: # Little kelp leaf sprout on crown
			r(11, 4, 2, 4, ROOT)
			r(13, 4, 3, 2, BRIGHT_GREEN)
			dot(14, 4, BRIGHT_LIME)
		1: # Sea-foam bubble crest
			oval(14, 6, 3, 2, NAVY)
			oval(14, 6, 2, 1, MINT)
			dot(13, 5, WHITE)
		2: # Two little magma horn spikes
			r(7, 6, 2, 3, INK)
			dot(7, 6, GOLD)
			r(15, 6, 2, 3, INK)
			dot(15, 6, GOLD)
		3: # Floating glowing crystal star crown
			r(11, 4, 3, 4, INK)
			r(12, 5, 1, 2, GOLD)
			dot(12, 4, WHITE)
	# Expressive fierce glowing eyes
	r(7, 15, 3, 3, INK)
	r(14, 15, 3, 3, INK)
	var eye_c := GOLD if variant != 1 else LIME
	r(8, 16, 2, 2, EMBER if variant == 0 else eye_c)
	dot(8, 16, WHITE)
	r(14, 16, 2, 2, EMBER if variant == 0 else eye_c)
	dot(14, 16, WHITE)
	# Scalloped bottom jelly droplets
	for dx: int in [4, 9, 14, 18]:
		r(dx, 20, 3, 2, INK)
		r(dx + 1, 20, 1, 1, c[2])

func _dust_sprite() -> void:
	# Bouncy charcoal soot-fuzzball sprite with gleaming amber eyes (24x24)
	canvas(24, 24, 381)
	oval(12, 14, 8, 7, INK)
	oval(12, 14, 7, 6, COAL)
	oval(11, 12, 5, 4, STONE)
	# Spiky soot tufts around perimeter
	for pt: Vector2i in [Vector2i(5,8),Vector2i(11,5),Vector2i(17,8),Vector2i(3,14),Vector2i(20,14),Vector2i(6,20),Vector2i(17,20)]:
		r(pt.x, pt.y, 2, 2, INK)
		dot(pt.x, pt.y, SLATE if pt.y < 14 else COAL)
	# Wide bright golden eyes
	r(7, 12, 4, 4, WHITE)
	r(13, 12, 4, 4, WHITE)
	r(8, 13, 2, 2, INK)
	r(14, 13, 2, 2, INK)
	dot(8, 13, GOLD)
	dot(14, 13, GOLD)

func _cave_bat() -> void:
	# Spread-winged midnight sea-cave bat (28x24)
	canvas(28, 24, 383)
	# Spread leathery wings
	for side: int in [-1, 1]:
		for i: int in range(10):
			var wx := 14 + side * (3 + i)
			var top_y := 6 + (i / 3) * 2
			var h_w := 9 - i / 2
			r(wx, top_y, 1, h_w, INK)
			if i > 0 and i < 9:
				r(wx, top_y + 1, 1, maxi(1, h_w - 2), PURPLE_DARK if side > 0 else WINE)
				if i < 5:
					dot(wx, top_y + 1, PURPLE_MID)
	# Plump fuzzy body & pointed ears
	oval(14, 13, 4, 5, INK)
	oval(14, 13, 3, 4, COAL)
	r(11, 6, 2, 4, INK)
	r(15, 6, 2, 4, INK)
	dot(11, 7, PURPLE_HI)
	dot(16, 7, PURPLE_HI)
	# Glowing crimson eyes & tiny white fangs
	dot(12, 12, VERMILION)
	dot(15, 12, VERMILION)
	dot(12, 11, GOLD)
	dot(15, 11, GOLD)
	dot(13, 15, WHITE)
	dot(15, 15, WHITE)

func _rock_crab() -> void:
	# Basalt-armored cavern rock crab with crimson pincers (26x24)
	canvas(26, 24, 389)
	# Armored basalt rock shell dome
	oval(13, 11, 9, 6, INK)
	oval(13, 11, 8, 5, STONE)
	oval(12, 10, 6, 3, SLATE)
	r(9, 7, 5, 2, FOG)
	dot(10, 7, HAZE)
	# Peeking underside & crimson legs + claws
	r(6, 15, 14, 5, INK)
	r(7, 16, 12, 3, RUST)
	r(8, 16, 10, 1, VERMILION)
	for lx: int in [4, 7, 17, 20]:
		r(lx, 18, 2, 4, INK)
		dot(lx, 19, VERMILION)
	# Front raised pincers
	for px: int in [2, 20]:
		r(px, 13, 4, 4, INK)
		r(px + 1, 14, 2, 2, VERMILION)
		dot(px + 1, 14, TANGERINE)
	# Glowing eyes under rock brim
	r(9, 15, 2, 2, GOLD)
	r(15, 15, 2, 2, GOLD)
	dot(9, 15, WHITE)
	dot(15, 15, WHITE)

func _tide_ghost() -> void:
	# Lantern-lit coastal mist specter (24x24)
	canvas(24, 24, 391)
	oval(12, 10, 7, 7, NAVY)
	r(5, 10, 14, 11, NAVY)
	oval(12, 10, 6, 6, AIR)
	r(6, 10, 12, 9, AIR)
	oval(11, 9, 4, 4, FOAM)
	r(8, 8, 3, 2, WHITE)
	# Tattered misty hem
	for tx: int in [5, 9, 13, 17]:
		r(tx, 19, 2, 4, NAVY)
		r(tx, 19, 1, 3, FOAM)
	# Hollow glowing sea-green eyes
	r(8, 10, 3, 3, INK)
	r(13, 10, 3, 3, INK)
	dot(9, 11, MINT)
	dot(14, 11, MINT)

func _armored_bug() -> void:
	# Iridescent sea-shell cavern beetle (24x24)
	canvas(24, 24, 397)
	oval(12, 14, 8, 6, INK)
	oval(12, 14, 7, 5, TEAL)
	oval(11, 12, 5, 3, SEA)
	r(8, 10, 5, 2, MINT)
	r(11, 9, 2, 10, NAVY)
	for lx: int in [4, 18]:
		for ly: int in [11, 15, 18]:
			r(lx, ly, 2, 2, INK)
	r(9, 6, 2, 3, INK)
	r(13, 6, 2, 3, INK)
	dot(9, 6, GOLD)
	dot(14, 6, GOLD)

func _magma_spark() -> void:
	# Floating volcanic ember sprite (24x24)
	canvas(24, 24, 401)
	oval(12, 14, 7, 7, LINE)
	oval(12, 13, 6, 6, VERMILION)
	oval(12, 13, 5, 4, EMBER)
	oval(12, 12, 3, 3, GOLD)
	r(10, 4, 4, 5, EMBER)
	r(11, 2, 2, 5, GOLD)
	dot(11, 2, WHITE)
	r(8, 13, 2, 2, INK)
	r(14, 13, 2, 2, INK)
	dot(8, 13, WHITE)
	dot(14, 13, WHITE)

func _cavern_serpent() -> void:
	# Winged jade cavern serpent (28x24)
	canvas(28, 24, 409)
	# Undulating coiled emerald body
	for i: int in range(18):
		var sx := 5 + i
		var sy := 13 + roundi(sin(float(i) * 0.45) * 4.0)
		oval(sx, sy, 3, 3, INK)
		oval(sx, sy, 2, 2, LEAF if i > 10 else GREEN)
		dot(sx, sy - 1, BRIGHT_LIME)
	# Finned wings
	r(11, 4, 6, 6, INK)
	r(12, 5, 4, 4, SEA)
	r(12, 5, 2, 3, MINT)
	# Horned serpent head facing left
	oval(6, 11, 4, 4, INK)
	oval(6, 11, 3, 3, BRIGHT_GREEN)
	dot(4, 10, GOLD)
	dot(4, 11, VERMILION)
	r(3, 13, 2, 1, WHITE)

func _abyssal_dragon() -> void:
	# Horned crimson-and-gold deep tide dragon (28x24)
	canvas(28, 24, 419)
	# Swept crimson bat-wings
	for side: int in [-1, 1]:
		r(14 + side * 6 - 3, 4, 7, 10, INK)
		r(14 + side * 6 - 2, 5, 5, 8, RUST)
		r(14 + side * 6 - 2, 5, 3, 5, VERMILION)
	# Armored torso & belly scales
	oval(14, 15, 6, 6, INK)
	oval(14, 15, 5, 5, RUST)
	oval(14, 16, 3, 4, GOLD)
	r(12, 14, 4, 1, HONEY)
	r(12, 17, 4, 1, HONEY)
	# Horned dragon head & fiery eye
	oval(14, 8, 5, 4, INK)
	oval(14, 8, 4, 3, VERMILION)
	r(10, 3, 2, 4, GOLD)
	r(16, 3, 2, 4, GOLD)
	dot(12, 8, LIME)
	dot(16, 8, LIME)
	# Tail tip
	r(20, 18, 5, 3, INK)
	r(21, 19, 3, 1, EMBER)
