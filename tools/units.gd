class_name UnitModels
## People, riders, engines and vehicles. Everybody faces +Z.

const SKINS := ["e0a77c", "b87850", "8a5636"]
static func C(h: String, t := 0.0) -> Color: return Kit.col(h, t)

## o: skin, tunic, legs, boots, helmet, hat colour, shield, weapon, armour, pack, cape
static func human(k: Kit, o: Dictionary, seated := false) -> void:
	var skin := C(o.get("skin", SKINS[0]))
	var tunic: Color = o.get("tunic", Kit.team()); var legs := C(o.get("legs", "6b5238")); var boots := C(o.get("boots", "3c2c20"))
	if not seated:
		for s in [[-1.0, Kit.LEG_R], [1.0, Kit.LEG_L]]:
			k.limb(s[1], Vector3(.085 * s[0], .4, 0))
			k.box(Vector3(.085 * s[0], .1, 0), Vector3(.13, .32, .15), legs, 1.08)
			k.box(Vector3(.085 * s[0], 0, .03), Vector3(.14, .13, .22), boots, .9)
	else:
		for s in [-1.0, 1.0]:
			k.box(Vector3(.2 * s, .22, .06), Vector3(.12, .24, .15), legs, 1.0, 0, Vector3(-.25, 0, .2 * s))
			k.box(Vector3(.24 * s, .1, .1), Vector3(.11, .13, .2), boots)
	k.body()
	var arm = o.get("armour")
	k.lathe(Vector3(0, .36, 0), [[.17, 0.0], [.185, .06], [.15, .14], [.19, .3], [.16, .4], [.06, .44]], [tunic, C(o.get("belt", "4a3423")), tunic if arm == null else C(arm), tunic if arm == null else C(arm), tunic], 8, true, Vector3.ZERO, Vector2(1.0, .72))
	if o.has("skirt"): k.lathe(Vector3(0, .24, 0), [[.215, 0.0], [.17, .16]], o.skirt, 8, false, Vector3.ZERO, Vector2(1, .8), false)
	if o.has("sash"): k.box(Vector3(0, .42, 0), Vector3(.1, .36, .29), o.sash, 1.0, 0, Vector3(0, 0, .5))
	# head
	k.ball(Vector3(0, .93, .005), Vector3(.135, .15, .14), skin, 10, 6)
	for s in [-1.0, 1.0]: k.box(Vector3(.052 * s, .925, .128), Vector3(.028, .042, .02), C("2a1c16"))
	if o.has("beard"): k.ball(Vector3(0, .855, .06), Vector3(.1, .075, .09), C(o.beard), 7, 4)
	var hk: Color = o.hatk if o.has("hatk") else C(o.get("hat", "3a2a1e"))
	match o.get("helmet", "hair"):
		"hair": k.lathe(Vector3(0, .92, -.02), [[.15, -.02], [.155, .06], [.11, .14], [0.0, .175]], hk, 9)
		"band":
			k.lathe(Vector3(0, .92, -.02), [[.148, 0.0], [.15, .06], [.11, .14], [0.0, .17]], C("2e211a"), 9)
			k.lathe(Vector3(0, .955, 0), [[.152, 0.0], [.152, .045]], hk, 9)
		"cone": k.lathe(Vector3(0, .945, 0), [[.165, 0.0], [.155, .06], [.07, .17], [.01, .26]], hk, 9)
		"crest":
			k.lathe(Vector3(0, .9, 0), [[.165, 0.0], [.165, .08], [.12, .17], [0.0, .21]], hk, 9)
			for s in [-1.0, 1.0]: k.box(Vector3(.125 * s, .82, .05), Vector3(.03, .12, .1), hk)
			for i in 5: k.box(Vector3(0, 1.07 + .05 * sin(i * .8), .13 - i * .075), Vector3(.05, .13, .085), Kit.team())
		"kettle": k.lathe(Vector3(0, .96, 0), [[.235, 0.0], [.225, .025], [.14, .04], [.12, .11], [0.0, .16]], hk, 10)
		"great":
			k.lathe(Vector3(0, .8, .005), [[.15, 0.0], [.168, .06], [.165, .22], [.13, .28], [0.0, .3]], hk, 8, false)
			k.box(Vector3(0, .92, .155), Vector3(.2, .03, .03), C("1c1a1a"))
			k.box(Vector3(0, .84, .16), Vector3(.035, .16, .025), C("d9b45a"))
		"tricorn":
			k.lathe(Vector3(0, .99, 0), [[.24, 0.0], [.235, .05], [.13, .02], [.12, .12], [0.0, .14]], hk, 3, false)
			k.box(Vector3(.1, 1.02, .1), Vector3(.05, .13, .03), Kit.team())
		"shako":
			k.cyl(Vector3(0, .98, 0), .145, .2, hk, 9, .155); k.box(Vector3(0, .975, .13), Vector3(.2, .025, .1), C("15110f"))
			k.box(Vector3(0, 1.12, .14), Vector3(.05, .17, .05), Kit.team())
		"brodie": k.lathe(Vector3(0, .97, 0), [[.23, 0.0], [.21, .03], [.15, .07], [.09, .12], [0.0, .14]], hk, 10)
		"modern":
			k.lathe(Vector3(0, .9, -.01), [[.172, 0.0], [.178, .07], [.14, .16], [0.0, .2]], hk, 9)
			k.box(Vector3(0, .975, .13), Vector3(.22, .06, .07), C("2b2f33")); k.box(Vector3(0, .985, .165), Vector3(.18, .035, .02), C("7fb6c9"))
		"turban":
			k.lathe(Vector3(0, .96, -.005), [[.16, 0.0], [.19, .05], [.17, .12], [.08, .18], [0.0, .19]], hk, 9)
		"straw": k.lathe(Vector3(0, .98, 0), [[.29, 0.0], [.27, .02], [.1, .14], [0.0, .19]], hk, 10)
		"cap":
			k.lathe(Vector3(0, .97, -.01), [[.155, 0.0], [.16, .05], [.12, .11], [0.0, .13]], hk, 9); k.box(Vector3(0, .975, .15), Vector3(.18, .025, .12), hk)
		"officer":
			k.lathe(Vector3(0, .98, 0), [[.15, 0.0], [.15, .05], [.21, .1], [.19, .13], [0.0, .15]], hk, 10); k.box(Vector3(0, .98, .14), Vector3(.2, .02, .1), C("15110f")); k.box(Vector3(0, 1.0, .155), Vector3(.06, .05, .02), C("e8c25a"))
	if o.has("cape"): k.box(Vector3(0, .28, -.15), Vector3(.36, .5, .045), o.cape, .8, 0, Vector3(.12, 0, 0))
	if o.has("pack"): k.box(Vector3(0, .5, -.2), Vector3(.26, .28, .14), C(o.pack), .95, .02)
	if o.has("quiver"):
		k.cyl(Vector3(.07, .5, -.17), .05, .32, C("6b4427"), 6, .06, Vector3(0, 0, -.3))
		for i in 3: k.box(Vector3(.16 + i * .03 - .03, .8, -.17), Vector3(.02, .1, .02), C("f1ead8"))
	# arms
	var sl: Color = o.get("sleeve", tunic); var hand := C(o.gloves) if o.has("gloves") else skin
	for s in [[1.0, Kit.ARM_L], [-1.0, Kit.ARM_R]]:
		k.limb(s[1], Vector3(.2 * s[0], .72, 0))
		if arm != null and o.get("pauldron", true): k.ball(Vector3(.205 * s[0], .73, 0), Vector3(.085, .07, .09), C(arm), 7, 4)
		k.box(Vector3(.215 * s[0], .52, 0), Vector3(.1, .22, .11), sl, 1.05)
		k.box(Vector3(.215 * s[0], .42, .07), Vector3(.085, .19, .09), sl if o.get("long", true) else skin, 1.0, 0, Vector3(.75, 0, 0))
		k.ball(Vector3(.215 * s[0], .47, .2), Vector3(.05, .05, .05), hand, 6, 4)
	k.limb(Kit.ARM_R, Vector3(-.2, .72, 0))
	weapon(k, o.get("weapon", ""), Vector3(-.215, .47, .2))
	if o.has("shield"):
		k.limb(Kit.ARM_L, Vector3(.2, .72, 0))
		shield(k, o.shield, Vector3(.27, .47, .2))
	k.body()

static func shield(k: Kit, kind: String, p: Vector3) -> void:
	match kind:
		"round":
			k.lathe(p, [[.27, 0.0], [.26, .03], [.2, .05]], [C("d9b45a"), Kit.team(), Kit.team()], 12, true, Vector3(PI / 2, .5, 0))
			k.ball(p + Vector3(.03, 0, .05), Vector3(.06, .06, .05), C("e8c25a"), 7, 4)
		"small": k.lathe(p, [[.18, 0.0], [.17, .03], [.04, .06]], [C("8a6238"), Kit.team(), C("d9b45a")], 10, true, Vector3(PI / 2, .5, 0))
		"tower":
			k.box(p + Vector3(.02, -.3, .03), Vector3(.36, .6, .06), Kit.team(), 1.0, .02, Vector3(0, .35, 0))
			k.box(p + Vector3(.045, -.29, .055), Vector3(.05, .58, .05), C("e8c25a"), 1.0, 0, Vector3(0, .35, 0))
			k.ball(p + Vector3(.05, 0, .08), Vector3(.07, .07, .05), C("e8c25a"), 7, 4)
		"kite":
			k.lathe(p + Vector3(.02, -.28, .03), [[.02, 0.0], [.17, .3], [.19, .48], [.12, .56]], Kit.team(), 4, false, Vector3(0, .35 + PI / 4, 0), Vector2(1, 1), true)
			k.box(p + Vector3(.06, -.1, .15), Vector3(.05, .3, .03), C("f3ead2"), 1.0, 0, Vector3(0, .35, 0))

static func weapon(k: Kit, kind: String, p: Vector3) -> void:
	var wood := C("7a5230"); var steel := C("c9d3da"); var iron := C("5a6168"); var gold := C("e8c25a")
	match kind:
		"spear":
			k.cyl(p + Vector3(0, -.45, 0), .02, 1.3, wood, 5); k.lathe(p + Vector3(0, .84, 0), [[.045, 0.0], [.05, .05], [0.0, .22]], C("d99a4e"), 4, false)
		"pike":
			k.cyl(p + Vector3(0, -.45, 0), .022, 1.75, wood, 5); k.lathe(p + Vector3(0, 1.28, 0), [[.035, 0.0], [.055, .06], [0.0, .28]], steel, 4, false)
			k.box(p + Vector3(.07, 1.14, 0), Vector3(.17, .15, .03), steel, .5)
		"sword":
			k.box(p + Vector3(0, .03, .02), Vector3(.05, .55, .022), steel, .75); k.box(p + Vector3(0, .01, .02), Vector3(.17, .035, .05), gold); k.cyl(p + Vector3(0, -.1, .02), .02, .12, wood, 5)
		"lance":
			k.cyl(p + Vector3(0, .1, -.5), .024, 1.75, C("efe6cf"), 6, .014, Vector3(PI / 2 - .12, 0, 0)); k.box(p + Vector3(0, .2, .72), Vector3(.02, .16, .24), Kit.team())
		"bow":
			for s in [-1.0, 1.0]:
				k.box(p + Vector3(0, 0, .05), Vector3(.03, .3 * s, .045), wood, 1.0, 0, Vector3(-.35 * s, 0, 0)); k.box(p + Vector3(0, .28 * s, -.05), Vector3(.025, .16 * s, .04), wood, 1.0, 0, Vector3(-.8 * s, 0, 0))
			k.box(p + Vector3(0, -.4, -.15), Vector3(.008, .8, .008), C("f3ead2"))
		"crossbow":
			k.box(p + Vector3(0, -.03, .12), Vector3(.05, .07, .5), wood); k.box(p + Vector3(0, .02, .32), Vector3(.52, .035, .045), iron); k.box(p + Vector3(0, .035, .17), Vector3(.42, .01, .01), C("f3ead2"))
		"musket":
			k.box(p + Vector3(0, -.03, -.08), Vector3(.05, .09, .36), wood); k.box(p + Vector3(0, .02, .32), Vector3(.036, .04, .62), wood); k.cyl(p + Vector3(0, .07, .05), .017, .68, iron, 5, -1.0, Vector3(PI / 2, 0, 0)); k.box(p + Vector3(0, .05, .8), Vector3(.02, .02, .2), steel)
		"rifle":
			k.box(p + Vector3(0, -.03, -.06), Vector3(.05, .1, .34), C("5e3f26")); k.box(p + Vector3(0, .02, .28), Vector3(.045, .055, .4), C("6b4a2c")); k.cyl(p + Vector3(0, .07, .3), .018, .42, iron, 5, -1.0, Vector3(PI / 2, 0, 0))
		"scoped": weapon(k, "rifle", p); k.cyl(p + Vector3(0, .13, .05), .026, .24, C("23282c"), 6, -1.0, Vector3(PI / 2, 0, 0))
		"assault":
			k.box(p + Vector3(0, -.02, -.05), Vector3(.055, .1, .46), C("2f3439")); k.box(p + Vector3(0, -.15, .08), Vector3(.04, .15, .07), C("23282c"), 1.0, 0, Vector3(-.2, 0, 0)); k.cyl(p + Vector3(0, .04, .18), .016, .3, C("23282c"), 5, -1.0, Vector3(PI / 2, 0, 0))
		"mg":
			k.box(p + Vector3(0, -.03, .02), Vector3(.09, .12, .5), C("2f3439")); k.cyl(p + Vector3(0, .04, .26), .03, .46, C("23282c"), 7, .024, Vector3(PI / 2, 0, 0)); k.box(p + Vector3(.1, -.1, .05), Vector3(.14, .15, .13), C("4b5a3a"))
		"grenade":
			k.ball(p + Vector3(0, .05, .02), Vector3(.075, .075, .075), C("2b2b30"), 8, 5); k.box(p + Vector3(0, .12, .02), Vector3(.015, .05, .015), C("ffb347"))
		"hoe": k.cyl(p + Vector3(0, -.4, 0), .02, .95, wood, 5); k.box(p + Vector3(0, .5, .08), Vector3(.12, .035, .22), iron)
		"pick": k.cyl(p + Vector3(0, -.35, 0), .022, .85, wood, 5); k.box(p + Vector3(0, .46, 0), Vector3(.05, .06, .46), iron, .6)
		"shovel": k.cyl(p + Vector3(0, -.4, 0), .02, .9, wood, 5); k.box(p + Vector3(0, .44, 0), Vector3(.16, .22, .03), steel, .8)
		"sabre": k.box(p + Vector3(0, .03, .02), Vector3(.035, .6, .02), steel, .5, 0, Vector3(.14, 0, 0)); k.ball(p + Vector3(0, 0, .02), Vector3(.05, .05, .07), gold, 6, 4)
		"pistol": k.box(p + Vector3(0, 0, .06), Vector3(.035, .05, .24), iron); k.box(p + Vector3(0, -.08, -.02), Vector3(.035, .11, .06), wood)

static func horse(k: Kit, coat: String, mane: String, barding := false, camel := false) -> void:
	var a := C(coat); var m := C(mane); var hoof := C("2b211b")
	for s in [[.13, .32, Kit.LEG_A], [-.13, .32, Kit.LEG_B], [.13, -.34, Kit.LEG_B], [-.13, -.34, Kit.LEG_A]]:
		k.limb(s[2], Vector3(s[0], .55, s[1]))
		k.box(Vector3(s[0], .27, s[1]), Vector3(.13, .34, .15), a, 1.25); k.box(Vector3(s[0], .07, s[1]), Vector3(.09, .22, .1), a, 1.1); k.box(Vector3(s[0], 0, s[1] + .01), Vector3(.11, .08, .13), hoof, .9)
	k.body()
	k.ball(Vector3(0, .7, -.02), Vector3(.215, .22, .5), a, 10, 7)
	k.ball(Vector3(0, .72, -.34), Vector3(.2, .2, .22), a, 8, 5); k.ball(Vector3(0, .72, .32), Vector3(.19, .21, .2), a, 8, 5)
	if camel:
		k.ball(Vector3(0, .95, -.05), Vector3(.14, .2, .2), a, 8, 5)
		k.box(Vector3(0, .72, .45), Vector3(.13, .42, .15), a, .85, 0, Vector3(.65, 0, 0)); k.box(Vector3(0, .95, .62), Vector3(.11, .3, .12), a, .9, 0, Vector3(-.1, 0, 0))
		k.box(Vector3(0, 1.17, .73), Vector3(.13, .14, .34), a, .85)
	else:
		k.box(Vector3(0, .74, .38), Vector3(.16, .5, .25), a, .75, 0, Vector3(.6, 0, 0))
		k.box(Vector3(0, 1.05, .68), Vector3(.14, .17, .22), a, .9, 0, Vector3(.35, 0, 0)); k.box(Vector3(0, .97, .83), Vector3(.115, .13, .22), a, .85, 0, Vector3(.45, 0, 0))
		for s in [-1.0, 1.0]: k.box(Vector3(.05 * s, 1.2, .62), Vector3(.04, .1, .04), a, .3)
		for i in 5: k.box(Vector3(0, .86 + i * .078, .28 + i * .062), Vector3(.05, .13, .12), m, 1.0, 0, Vector3(.6, 0, 0))
	k.limb(Kit.FLAG if false else Kit.BODY, Vector3.ZERO)
	k.box(Vector3(0, .38, -.56), Vector3(.09, .42, .11), m, .8, 0, Vector3(.2, 0, 0))
	if barding:
		k.lathe(Vector3(0, .42, 0), [[.3, 0.0], [.27, .3], [.2, .46]], Kit.team(), 10, true, Vector3.ZERO, Vector2(.88, 1.95), false)
		k.box(Vector3(0, 1.1, .74), Vector3(.15, .13, .2), C("c9d3da"), .85, 0, Vector3(.38, 0, 0))
	else: k.lathe(Vector3(0, .7, -.02), [[.235, 0.0], [.225, .12], [.13, .22]], Kit.team(), 8, true, Vector3.ZERO, Vector2(.95, 1.0), false)
	k.box(Vector3(0, .88, -.03), Vector3(.2, .07, .28), C("5b3a22"), .9)

static func rider(k: Kit, coat: String, mane: String, o: Dictionary, barding := false) -> void:
	horse(k, coat, mane, barding)
	k.at(Vector3(0, .56, -.04)); human(k, o, true); k.pop()

static func wheel(k: Kit, p: Vector3, r: float, spokes := true, w := .07) -> void:
	k.limb(Kit.WHEEL, p)
	var wood := C("6b4427"); var rim := C("3f2d20") if spokes else C("23262a")
	k.lathe(p - Vector3(w / 2, 0, 0), [[r, 0.0], [r, w]], rim, 12, true, Vector3(0, 0, -PI / 2))
	k.lathe(p - Vector3(w / 2 + .012, 0, 0), [[r * .72, 0.0], [r * .72, w + .024]], C("a77b4c") if spokes else C("8b949b"), 12, true, Vector3(0, 0, -PI / 2))
	if spokes:
		for i in 3: k.box(p - Vector3(0, r * .72, 0) if i == 0 else p + Basis(Vector3.RIGHT, i * PI / 3) * Vector3(0, -r * .72, 0), Vector3(w + .035, r * 1.44, .05), wood, 1.0, 0, Vector3(i * PI / 3, 0, 0))
	k.ball(p, Vector3(w * .9, r * .2, r * .2), C("3a2a1e"), 6, 4)
	k.body()

static func track(k: Kit, x: float, l: float, h: float, w: float) -> void:
	k.push(Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
	k.box(Vector3(0, .02, 0), Vector3(w, h, l * .82), C("2c2f31"), 1.0)
	for s in [-1.0, 1.0]: k.lathe(Vector3(-w / 2, h * .5 + .02, l * .41 * s), [[h * .5, 0.0], [h * .5, w]], C("2c2f31"), 10, true, Vector3(0, 0, -PI / 2))
	for i in 5:
		k.limb(Kit.WHEEL, Vector3(0, h * .42, (i - 2) * l * .19))
		k.lathe(Vector3(-w / 2 - .02, h * .42, (i - 2) * l * .19), [[h * .32, 0.0], [h * .32, w + .04]], C("767f7a"), 6, false, Vector3(0, 0, -PI / 2))
	k.body()
	for i in 9: k.box(Vector3(0, h + .01, (i - 4) * l * .1), Vector3(w + .01, .03, .05), C("4a4f50"))
	k.pop()

static func tank(k: Kit, modern: bool) -> void:
	if modern:
		var g := C("7d8565"); var g2 := C("68704f")
		for s in [-1.0, 1.0]: track(k, .46 * s, 1.75, .36, .24); k.box(Vector3(.46 * s, .37, 0), Vector3(.3, .08, 1.75), g2, 1.0, .02)
		k.box(Vector3(0, .24, 0), Vector3(.72, .3, 1.7), g, .95, .05); k.box(Vector3(0, .3, .82), Vector3(.7, .2, .22), g2, .6)
		k.box(Vector3(0, .5, -.62), Vector3(.55, .06, .4), g2)
		k.limb(Kit.GUN, Vector3(0, .6, 0))
		k.lathe(Vector3(0, .53, -.08), [[.44, 0.0], [.46, .1], [.32, .27]], g, 8, false, Vector3.ZERO, Vector2(.92, 1.2), true, PI / 8)
		k.lathe(Vector3(.13, .8, -.16), [[.12, 0.0], [.12, .06]], g2, 8); k.box(Vector3(0, .82, -.22), Vector3(.5, .03, .28), Kit.team())
		k.box(Vector3(0, .58, .44), Vector3(.22, .16, .16), g2); k.cyl(Vector3(0, .67, .45), .055, .95, C("5b6347"), 8, .045, Vector3(PI / 2, 0, 0)); k.cyl(Vector3(0, .67, 1.32), .07, .16, C("3b4032"), 8, -1.0, Vector3(PI / 2, 0, 0))
		k.box(Vector3(-.4, .6, -.1), Vector3(.03, .16, .4), Kit.team()); k.box(Vector3(.4, .6, -.1), Vector3(.03, .16, .4), Kit.team())
		k.cyl(Vector3(-.2, .78, -.4), .008, .6, C("23282c"), 4)
	else:
		var g := C("8c8663"); var r := C("6e6a4e")
		for s in [-1.0, 1.0]:
			k.push(Transform3D(Basis.IDENTITY, Vector3(.42 * s, 0, 0)))
			var pr := [Vector2(-.8, .1), Vector2(-.55, 0), Vector2(.45, 0), Vector2(.95, .42), Vector2(.8, .68), Vector2(-.5, .62)]
			for i in 6:
				var a: Vector2 = pr[i]; var b: Vector2 = pr[(i + 1) % 6]; var nn := (b - a).orthogonal()
				k.quad(Vector3(-.13, a.y, a.x), Vector3(-.13, b.y, b.x), Vector3(.13, b.y, b.x), Vector3(.13, a.y, a.x), Vector3(0, -nn.y if false else (a.y + b.y) / 2 - .33, (a.x + b.x) / 2 - .05), C("2f3230"))
			for sd in [-1.0, 1.0]:
				for i in range(1, 5): k.tri(Vector3(.13 * sd, pr[0].y, pr[0].x), Vector3(.13 * sd, pr[i].y, pr[i].x), Vector3(.13 * sd, pr[i + 1].y, pr[i + 1].x), Vector3(sd, 0, 0), g if sd == s else r)
			for i in 7: k.box(Vector3(.135 * s, .1, -.5 + i * .16), Vector3(.02, .35, .03), r)
			k.pop()
		k.box(Vector3(0, .2, 0), Vector3(.6, .42, 1.3), g, 1.0, .03); k.box(Vector3(0, .6, .28), Vector3(.5, .2, .42), r, .9, .03); k.box(Vector3(0, .8, .28), Vector3(.36, .03, .3), Kit.team())
		for s in [-1.0, 1.0]:
			k.limb(Kit.GUN, Vector3(.6 * s, .4, .1)); k.box(Vector3(.6 * s, .28, .12), Vector3(.22, .26, .36), g, .85); k.cyl(Vector3(.62 * s, .41, .28), .04, .5, C("3b3f38"), 7, -1.0, Vector3(PI / 2, 0, 0)); k.box(Vector3(.715 * s, .3, .12), Vector3(.02, .2, .28), Kit.team())
			k.body()

static func truck(k: Kit, cargo: String) -> void:
	var g := C("7b8460") if cargo == "supply" else C("b8894f")
	for z in [-.5, .52]:
		for s in [-1.0, 1.0]: wheel(k, Vector3(.33 * s, .19, z), .19, false, .13)
	k.box(Vector3(0, .24, 0), Vector3(.56, .1, 1.5), C("3a3d3a"))
	k.box(Vector3(0, .32, .62), Vector3(.52, .24, .32), g, .92, .04); k.box(Vector3(0, .32, .3), Vector3(.6, .52, .38), g, .88, .04); k.box(Vector3(0, .6, .45), Vector3(.48, .18, .1), C("8fc4d6"))
	for s in [-1.0, 1.0]: k.ball(Vector3(.17 * s, .43, .79), Vector3(.05, .05, .03), C("fff2c0"), 6, 4)
	k.box(Vector3(0, .34, -.36), Vector3(.66, .16, .84), g)
	k.lathe(Vector3(0, .48, -.77), [[.34, 0.0], [.34, .82]], Kit.team(), 10, true, Vector3(PI / 2, 0, 0), Vector2(.95, 1.0))
	for i in 3: k.lathe(Vector3(0, .48, -.72 + i * .34), [[.352, 0.0], [.352, .05]], C("d8cdae"), 10, true, Vector3(PI / 2, 0, 0), Vector2(.95, 1.0))

static func cart(k: Kit) -> void:
	k.at(Vector3(0, 0, .62), 0, .8); horse(k, "8a6a4c", "4c3827"); k.pop()
	for z in [-.75, -.12]:
		for s in [-1.0, 1.0]: wheel(k, Vector3(.34 * s, .22, z), .22)
	k.box(Vector3(0, .3, -.44), Vector3(.56, .2, 1.0), C("8a6238"), 1.05, .02)
	for s in [-1.0, 1.0]: k.box(Vector3(.12 * s, .34, .3), Vector3(.04, .04, .8), C("6b4427"))
	k.lathe(Vector3(0, .48, -.92), [[.33, 0.0], [.33, .92]], C("f0e6cd"), 10, true, Vector3(PI / 2, 0, 0), Vector2(.9, 1.15))
	for z in [-.93, -.5, -.06]: k.lathe(Vector3(0, .48, z), [[.345, 0.0], [.345, .07]], Kit.team(), 10, true, Vector3(PI / 2, 0, 0), Vector2(.9, 1.15))

static func gun_carriage(k: Kit, barrel: Color, r: float, l: float, shield_: bool, wr := .3) -> void:
	for s in [-1.0, 1.0]: wheel(k, Vector3(.36 * s, wr, 0), wr, not shield_, .1)
	k.cyl(Vector3(-.36, wr, 0), .04, .72, C("3a2a1e"), 6, -1.0, Vector3(0, 0, -PI / 2))
	for s in [-1.0, 1.0]: k.box(Vector3(.12 * s, wr * .5, -.42), Vector3(.09, .15, 1.0), C("7a5230") if not shield_ else C("68704f"), 1.0, .01, Vector3(-.22, .1 * -s, 0))
	k.limb(Kit.GUN, Vector3(0, wr + .14, 0))
	k.lathe(Vector3(0, wr + .13, -.32), [[r * .6, -.08], [r * 1.25, 0.0], [r * 1.2, .3], [r, .34], [r * .82, l - .1], [r * 1.05, l - .08], [r * 1.05, l], [r * .6, l], [r * .55, l - .15]], barrel, 10, true, Vector3(PI / 2 - .2, 0, 0))
	k.body()
	if shield_: k.box(Vector3(0, wr * .7, .12), Vector3(.82, .55, .04), C("7d8565"), .85, .01, Vector3(-.15, 0, 0)); k.box(Vector3(-.26, wr + .12, .15), Vector3(.2, .2, .03), Kit.team(), 1.0, 0, Vector3(-.15, 0, 0))

static func siege(k: Kit, t: int) -> void:
	var w := C("8a6238"); var d := C("5e4027"); var iron := C("5a6168")
	match t:
		1:
			for z in [-.45, .45]:
				for s in [-1.0, 1.0]: wheel(k, Vector3(.4 * s, .2, z), .2)
			for s in [-1.0, 1.0]:
				k.box(Vector3(.29 * s, .22, 0), Vector3(.12, .15, 1.35), w, 1.0, .02); k.box(Vector3(.29 * s, .34, .12), Vector3(.11, .62, .14), w, .9); k.box(Vector3(.29 * s, .34, -.12), Vector3(.08, .6, .08), d, 1.0, 0, Vector3(.45, 0, 0))
			k.box(Vector3(0, .24, .55), Vector3(.6, .12, .12), d); k.box(Vector3(0, .24, -.55), Vector3(.6, .12, .12), d); k.box(Vector3(0, .84, .13), Vector3(.72, .12, .15), d); k.box(Vector3(0, .84, .215), Vector3(.5, .12, .03), Kit.team())
			k.cyl(Vector3(-.3, .36, .0), .08, .6, C("cbb68a"), 8, -1.0, Vector3(0, 0, -PI / 2))
			k.limb(Kit.GUN, Vector3(0, .36, 0)); k.box(Vector3(0, .36, 0), Vector3(.09, .95, .09), w, .8, 0, Vector3(-.9, 0, 0)); k.lathe(Vector3(0, .9, -.76), [[.05, 0.0], [.15, .08], [.16, .12]], d, 8, true, Vector3(-.4, 0, 0)); k.ball(Vector3(0, 1.0, -.78), Vector3(.11, .11, .11), C("9a958c"), 7, 5)
		2:
			for z in [-.5, .5]:
				for s in [-1.0, 1.0]: wheel(k, Vector3(.42 * s, .17, z), .17)
			for s in [-1.0, 1.0]:
				k.box(Vector3(.32 * s, .18, 0), Vector3(.12, .13, 1.5), w)
				k.box(Vector3(.3 * s, .28, .38), Vector3(.1, 1.15, .1), w, .9, 0, Vector3(-.32, 0, 0)); k.box(Vector3(.3 * s, .28, -.38), Vector3(.1, 1.15, .1), w, .9, 0, Vector3(.32, 0, 0))
			k.cyl(Vector3(-.36, 1.33, 0), .05, .72, iron, 7, -1.0, Vector3(0, 0, -PI / 2)); k.box(Vector3(0, .19, .62), Vector3(.7, .1, .12), d); k.box(Vector3(0, .19, -.62), Vector3(.7, .1, .12), d)
			k.limb(Kit.GUN, Vector3(0, 1.33, 0)); k.box(Vector3(0, 1.33 - .38, .3), Vector3(.1, 1.75, .1), w, .6, 0, Vector3(-.75, 0, 0)); k.box(Vector3(0, .72, .42), Vector3(.4, .42, .36), C("77706a"), .9, .03); k.box(Vector3(0, .84, .61), Vector3(.24, .22, .02), Kit.team())
		3: gun_carriage(k, C("b0863e"), .15, 1.15, false, .33); k.box(Vector3(0, .5, -.12), Vector3(.34, .05, .1), Kit.team()); for i in 3: k.ball(Vector3(.5 + (i % 2) * .13, .08 + (.12 if i == 2 else 0.0), -.35 - i * .06), Vector3(.075, .075, .075), C("2b2b30"), 7, 5)
		4: gun_carriage(k, C("4f5a48"), .1, 1.55, true, .3)
		5:
			for z in [-.6, .1, .62]:
				for s in [-1.0, 1.0]: wheel(k, Vector3(.37 * s, .21, z), .21, false, .15)
			var g := C("7d8565")
			k.box(Vector3(0, .26, 0), Vector3(.62, .16, 1.75), g, 1.0, .02); k.box(Vector3(0, .4, .62), Vector3(.64, .4, .46), g, .9, .05); k.box(Vector3(0, .58, .8), Vector3(.52, .16, .1), C("8fc4d6")); k.box(Vector3(0, .8, .6), Vector3(.4, .02, .3), Kit.team())
			k.limb(Kit.GUN, Vector3(0, .5, -.5)); k.box(Vector3(0, .5, -.4), Vector3(.62, .34, 1.0), C("68704f"), 1.0, .02, Vector3(-.4, 0, 0))
			for y in 2:
				for x in 4: k.cyl(Vector3(-.21 + x * .14, .73 + y * .14 - .05, .02 + y * .05), .055, .1, C("2b2f2c") if x % 2 == 0 else C("3a3f3a"), 7, -1.0, Vector3(PI / 2 - .4, 0, 0))
			for s in [-1.0, 1.0]: k.box(Vector3(.32 * s, .56, -.4), Vector3(.02, .2, .6), Kit.team(), 1.0, 0, Vector3(-.4, 0, 0))
	k.body()

static func build(kind: String, t: int) -> Kit:
	var k := Kit.new(); k.rng.seed = hash(kind) + t
	var T := Kit.team()
	match kind:
		"cit":
			match t:
				0: human(k, {skin = SKINS[1], tunic = T, legs = "a5764c", boots = "7a5230", helmet = "band", hatk = T, weapon = "hoe", skirt = C("efe3c6"), long = false})
				1: human(k, {skin = SKINS[0], tunic = C("d9c79a"), sash = T, legs = "6b5238", helmet = "straw", hat = "e3c777", weapon = "pick", skirt = T})
				2: human(k, {skin = SKINS[1], tunic = T, legs = "3f5876", boots = "2b2522", helmet = "brodie", hat = "f2c230", weapon = "shovel", armour = "f08a2a", pauldron = false, sleeve = C("e9e2d0")})
		"scout":
			if t == 0: rider(k, "c9a06a", "f1e3c0", {skin = SKINS[1], tunic = C("e9ddbd"), sash = T, helmet = "turban", hatk = T, weapon = "spear", cape = T})
			else:
				for z in [-.42, .44]:
					for s in [-1.0, 1.0]: wheel(k, Vector3(.33 * s, .2, z), .2, false, .13)
				k.box(Vector3(0, .2, 0), Vector3(.58, .2, 1.3), C("7d8565"), .97, .03); k.box(Vector3(0, .4, .42), Vector3(.52, .1, .42), C("68704f"), .9, .02); k.box(Vector3(0, .42, .2), Vector3(.5, .24, .03), C("8fc4d6"), 1, 0, Vector3(-.3, 0, 0)); k.box(Vector3(0, .505, .43), Vector3(.24, .01, .26), T)
				k.at(Vector3(.13, .1, -.12), 0, .85); human(k, {tunic = C("68704f"), helmet = "cap", hatk = T, weapon = ""}, true); k.pop(); k.cyl(Vector3(-.22, .4, -.55), .01, .8, C("23282c"), 4); k.box(Vector3(-.15, 1.02, -.55), Vector3(.16, .12, .01), T)
		"inf":
			match t:
				0: human(k, {skin = SKINS[1], tunic = T, legs = "b98d5c", boots = "7a5230", helmet = "band", hatk = C("d9b45a"), weapon = "spear", shield = "small", skirt = C("efe3c6"), long = false})
				1: human(k, {skin = SKINS[0], tunic = T, legs = "c99b6b", boots = "b07a3a", helmet = "crest", hat = "d9a23e", armour = "d9a23e", weapon = "spear", shield = "round", skirt = T, cape = T, long = false})
				2: human(k, {tunic = T, legs = "7d868d", boots = "5a6168", helmet = "kettle", hat = "aab4bb", armour = "9aa5ad", weapon = "pike", skirt = T})
				3: human(k, {tunic = T, legs = "efe9da", boots = "2b2522", helmet = "tricorn", hat = "2a2a33", weapon = "musket", sash = C("f3efe2"), pack = "7a5230"})
				4: human(k, {tunic = C("8a8560"), legs = "76714f", boots = "3c2c20", helmet = "brodie", hatk = T, weapon = "rifle", sash = C("5b4a2f"), pack = "6b6446", sleeve = T})
				5: human(k, {tunic = C("6f7855"), legs = "5e664a", boots = "2b2522", helmet = "modern", hatk = T, weapon = "assault", armour = "4b523c", pack = "4b523c", gloves = "2b2522", sleeve = T})
		"rng":
			match t:
				0: human(k, {skin = SKINS[2], tunic = C("e9ddbd"), legs = "8a5636", boots = "7a5230", helmet = "band", hatk = T, weapon = "bow", quiver = 1, skirt = T, sash = T, long = false})
				1: human(k, {skin = SKINS[1], tunic = T, legs = "8a6a4c", helmet = "cone", hat = "c98a3d", weapon = "bow", quiver = 1, skirt = C("8a5a34"), armour = "8a5a34", pauldron = false})
				2: human(k, {tunic = T, legs = "5b4632", helmet = "cone", hat = "9aa5ad", weapon = "crossbow", quiver = 1, skirt = T, armour = "7a5230", pauldron = false})
				3: human(k, {tunic = T, legs = "efe9da", boots = "2b2522", helmet = "shako", hat = "23232b", weapon = "grenade", sash = C("f3efe2"), pack = "3a2a1e"})
				4: human(k, {tunic = C("7f8a5c"), legs = "6b6446", helmet = "cap", hatk = T, weapon = "scoped", cape = C("66724a"), sleeve = T})
				5: human(k, {tunic = C("6f7855"), legs = "5e664a", boots = "2b2522", helmet = "modern", hatk = T, weapon = "mg", armour = "5e664a", pack = "3d4433", sleeve = T})
		"cav":
			match t:
				0: rider(k, "9c6b43", "3d2a1d", {skin = SKINS[1], tunic = C("efe3c6"), helmet = "turban", hatk = T, weapon = "spear", shield = "small", sash = T, long = false})
				1: rider(k, "6e4a32", "241a14", {tunic = T, helmet = "crest", hat = "d9a23e", armour = "d9a23e", weapon = "lance", cape = T})
				2: rider(k, "d9d2c4", "8d8577", {tunic = T, helmet = "great", hat = "aab4bb", armour = "aab4bb", weapon = "lance", shield = "kite"}, true)
				3: rider(k, "3b2b22", "17110e", {tunic = T, legs = "efe9da", boots = "1c1a1a", helmet = "crest", hat = "c9d3da", armour = "c9d3da", weapon = "sabre", pauldron = false})
				4: tank(k, false)
				5: tank(k, true)
		"siege": siege(k, t)
		"supply":
			if t == 0: cart(k)
			else: truck(k, "supply")
		"general":
			if t < 2:
				rider(k, "f1ece0", "d9c8a0", {tunic = T, helmet = "crest" if t == 0 else "officer", hat = "e8c25a" if t == 0 else "23232b", armour = "e8c25a" if t == 0 else null, weapon = "sword" if t == 0 else "sabre", cape = T, beard = "4c3827", legs = "efe9da"} if t == 0 else {tunic = T, helmet = "officer", hat = "23232b", weapon = "sabre", cape = T, beard = "8d8577", legs = "efe9da", sash = C("e8c25a")}, t == 0)
				k.flag(Vector3(.16, .9, -.3), 1.15, .55)
			else:
				for z in [-.5, .52]:
					for s in [-1.0, 1.0]: wheel(k, Vector3(.35 * s, .2, z), .2, false, .12)
				k.box(Vector3(0, .2, 0), Vector3(.62, .22, 1.6), C("4b523c"), .97, .04); k.box(Vector3(0, .42, .5), Vector3(.5, .12, .5), C("5e664a"), .92, .03); k.box(Vector3(0, .42, .2), Vector3(.52, .26, .03), C("8fc4d6"), 1, 0, Vector3(-.3, 0, 0))
				k.at(Vector3(0, .12, -.3), 0, .9); human(k, {tunic = T, helmet = "officer", hatk = T, sash = C("e8c25a"), weapon = "pistol"}, true); k.pop()
				k.flag(Vector3(-.26, .4, -.7), 1.1, .5)
		"caravan":
			if t == 0:
				horse(k, "d2a96c", "a57c48", false, true)
				for s in [-1.0, 1.0]: k.box(Vector3(.27 * s, .5, -.08), Vector3(.18, .34, .4), C("b5713a"), .9, .03); k.box(Vector3(.37 * s, .55, -.08), Vector3(.02, .22, .28), T)
				k.lathe(Vector3(-.2, 1.02, -.1), [[.09, 0.0], [.09, .4]], T, 8, true, Vector3(0, 0, -PI / 2)); k.lathe(Vector3(-.2, 1.0, .1), [[.08, 0.0], [.08, .4]], C("efe3c6"), 8, true, Vector3(0, 0, -PI / 2))
			else: truck(k, "trade")
	return k

const LIST := {"cit": 3, "scout": 2, "inf": 6, "rng": 6, "cav": 6, "siege": 6, "supply": 2, "general": 3, "caravan": 2}
