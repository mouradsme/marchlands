class_name Defs
## All rules data. Costs are [food, timber, metal, wealth, knowledge, oil]. Distances are in 1/1024 of a map cell.

const VERSION := 1
const FP := 1024
const TPS := 10
const RES := ["Food", "Timber", "Metal", "Wealth", "Knowledge", "Oil"]
enum {FOOD, TIMBER, METAL, WEALTH, KNOW, OIL}
const AGES := ["Ancient Age", "Classical Age", "Medieval Age", "Gunpowder Age", "Industrial Age", "Modern Age"]
const COLORS := [Color("2f7df0"), Color("e0392f"), Color("f2b21d"), Color("2fae57"), Color("9a55e0"), Color("f27a22"), Color("22b8c4"), Color("e866a8")]

enum {CIT, SCOUT, INF, RNG, CAV, SIEGE, SUPPLY, GENERAL, CARAVAN, U_COUNT}
enum {CITY, FARM, CAMP, MINE, OILWELL, GRANARY, SAWMILL, SMELTER, MARKET, TEMPLE, LIBRARY, UNIV, BARRACKS, STABLE, WORKSHOP, TOWER, FORT, W0, W1, W2, W3, W4, W5, B_COUNT}

## hp, atk, arm, rng, cd (ticks), spd (per tick), sight (cells), r (body radius), pop, time (ticks), at (building)
const UNITS := [
	{name = "Citizen", hp = 60, atk = 3, arm = 0, rng = 900, cd = 15, spd = 225, sight = 7, r = 300, pop = 1, time = 90, at = CITY, cost = [20, 0, 0, 0, 0, 0], key = "cit"},
	{name = "Scout", hp = 70, atk = 4, arm = 0, rng = 900, cd = 15, spd = 420, sight = 12, r = 420, pop = 1, time = 100, at = CITY, cost = [40, 0, 0, 10, 0, 0], key = "scout"},
	{name = "Heavy Infantry", hp = 110, atk = 15, arm = 3, rng = 1000, cd = 14, spd = 220, sight = 8, r = 330, pop = 1, time = 130, at = BARRACKS, cost = [40, 0, 35, 0, 0, 0], key = "inf"},
	{name = "Ranged Infantry", hp = 70, atk = 13, arm = 0, rng = 6000, cd = 17, spd = 230, sight = 9, r = 320, pop = 1, time = 130, at = BARRACKS, cost = [0, 45, 0, 30, 0, 0], key = "rng"},
	{name = "Cavalry", hp = 145, atk = 17, arm = 2, rng = 1200, cd = 14, spd = 360, sight = 9, r = 460, pop = 2, time = 170, at = STABLE, cost = [55, 30, 25, 0, 0, 0], key = "cav"},
	{name = "Siege", hp = 120, atk = 34, arm = 0, rng = 9500, cd = 45, spd = 150, sight = 10, r = 600, pop = 3, time = 260, at = WORKSHOP, cost = [0, 90, 80, 0, 0, 0], key = "siege"},
	{name = "Supply Wagon", hp = 140, atk = 0, arm = 1, rng = 0, cd = 20, spd = 210, sight = 7, r = 560, pop = 1, time = 180, at = WORKSHOP, cost = [0, 60, 0, 50, 0, 0], key = "supply"},
	{name = "General", hp = 260, atk = 16, arm = 4, rng = 1200, cd = 14, spd = 330, sight = 10, r = 460, pop = 1, time = 220, at = FORT, cost = [80, 0, 0, 100, 0, 0], key = "general"},
	{name = "Caravan", hp = 60, atk = 0, arm = 0, rng = 0, cd = 20, spd = 200, sight = 5, r = 420, pop = 1, time = 120, at = MARKET, cost = [0, 45, 0, 10, 0, 0], key = "caravan"},
]
const LINES := [INF, RNG, CAV, SIEGE]
const TIER_NAMES := {
	INF: ["Spearmen", "Hoplites", "Pikemen", "Musketeers", "Riflemen", "Assault Infantry"],
	RNG: ["Bowmen", "Composite Archers", "Crossbowmen", "Grenadiers", "Sharpshooters", "Machine Gunners"],
	CAV: ["Horsemen", "Lancers", "Knights", "Cuirassiers", "Landships", "Battle Tanks"],
	SIEGE: ["", "Catapults", "Trebuchets", "Bombards", "Howitzers", "Rocket Artillery"],
}
const BONUS := { # percent damage, attacker line -> target line; "b" = buildings
	INF: {CAV: 200, INF: 100, RNG: 90, "b": 55},
	RNG: {INF: 160, CAV: 65, "b": 20},
	CAV: {RNG: 190, SIEGE: 220, CIT: 170, SUPPLY: 170, CARAVAN: 170, INF: 80, "b": 30},
	SIEGE: {"b": 520, CAV: 50, INF: 80},
	GENERAL: {"b": 20}, CIT: {"b": 20}, SCOUT: {"b": 10},
}

## s = footprint, age = earliest age, lim = most per city (0 = no limit), tot = most per nation
const BLDS := [
	{name = "City", s = 4, hp = 1300, time = 600, age = 0, cost = [100, 120, 40, 0, 0, 0], lim = 0, sight = 13, slots = 0, key = "city", desc = "Expands your borders and supports new farms, camps and mines around it."},
	{name = "Farm", s = 3, hp = 220, time = 120, age = 0, cost = [0, 40, 0, 0, 0, 0], lim = 5, sight = 4, slots = 1, key = "farm", desc = "One citizen grows food here. Five per city."},
	{name = "Lumber Camp", s = 2, hp = 320, time = 140, age = 0, cost = [30, 0, 0, 0, 0, 0], lim = 0, sight = 5, slots = 6, key = "camp", desc = "Place it beside trees. More trees nearby means more jobs."},
	{name = "Mine", s = 2, hp = 340, time = 150, age = 0, cost = [0, 50, 0, 0, 0, 0], lim = 0, sight = 5, slots = 5, key = "mine", desc = "Place it beside mountains to dig metal."},
	{name = "Oil Well", s = 2, hp = 420, time = 200, age = 4, cost = [0, 80, 100, 0, 0, 0], lim = 0, sight = 5, slots = 0, key = "oil", desc = "Place it on an oil seep. Works on its own."},
	{name = "Granary", s = 2, hp = 420, time = 200, age = 1, cost = [0, 100, 0, 0, 0, 0], lim = 1, sight = 5, slots = 0, key = "granary", desc = "Farms of this city give 20% more. Researches farming."},
	{name = "Sawmill", s = 2, hp = 420, time = 200, age = 1, cost = [80, 0, 30, 0, 0, 0], lim = 1, sight = 5, slots = 0, key = "sawmill", desc = "Camps of this city give 20% more. Researches forestry."},
	{name = "Smelter", s = 2, hp = 460, time = 200, age = 2, cost = [60, 80, 0, 0, 0, 0], lim = 1, sight = 5, slots = 0, key = "smelter", desc = "Mines of this city give 20% more. Researches metalwork."},
	{name = "Market", s = 3, hp = 480, time = 220, age = 0, cost = [0, 80, 0, 0, 0, 0], lim = 1, sight = 6, slots = 0, key = "market", desc = "Trains caravans, and buys and sells goods."},
	{name = "Temple", s = 3, hp = 620, time = 260, age = 1, cost = [0, 90, 0, 40, 0, 0], lim = 1, sight = 7, slots = 0, key = "temple", desc = "Widens this city's borders. Researches taxation."},
	{name = "Library", s = 3, hp = 700, time = 240, age = 0, cost = [0, 80, 0, 0, 0, 0], lim = 0, tot = 1, sight = 7, slots = 0, key = "library", desc = "Researches the four sciences and new ages."},
	{name = "University", s = 3, hp = 600, time = 260, age = 1, cost = [0, 90, 0, 60, 0, 0], lim = 1, sight = 6, slots = 6, key = "univ", desc = "Citizens study here and produce knowledge."},
	{name = "Barracks", s = 3, hp = 900, time = 240, age = 0, cost = [0, 100, 0, 0, 0, 0], lim = 0, sight = 7, slots = 0, key = "barracks", mil = 1, desc = "Trains heavy and ranged infantry."},
	{name = "Stable", s = 3, hp = 900, time = 240, age = 0, cost = [0, 110, 0, 0, 0, 0], lim = 0, sight = 7, slots = 0, key = "stable", mil = 1, desc = "Trains cavalry, and tanks from the Industrial Age."},
	{name = "Siege Works", s = 3, hp = 900, time = 260, age = 1, cost = [0, 120, 40, 0, 0, 0], lim = 0, sight = 7, slots = 0, key = "workshop", mil = 1, desc = "Builds siege engines and supply wagons."},
	{name = "Tower", s = 2, hp = 900, time = 200, age = 1, cost = [0, 60, 50, 0, 0, 0], lim = 0, sight = 11, slots = 0, key = "tower", mil = 1, desc = "Shoots at enemies. Researches attrition."},
	{name = "Fort", s = 4, hp = 2400, time = 450, age = 2, cost = [0, 150, 160, 0, 0, 0], lim = 0, sight = 13, slots = 0, key = "fort", mil = 1, desc = "Strong defence that pushes the border. Trains generals."},
	{name = "Great Pyramid", s = 5, hp = 3000, time = 1100, age = 1, cost = [200, 300, 100, 0, 0, 0], lim = 0, tot = 1, sight = 9, slots = 0, key = "w0", desc = "+20% food, and +50 to every income limit."},
	{name = "Terrace Gardens", s = 5, hp = 2600, time = 1100, age = 1, cost = [150, 250, 0, 150, 0, 0], lim = 0, tot = 1, sight = 9, slots = 0, key = "w1", desc = "+30% knowledge, and research is 10% cheaper."},
	{name = "Grand Arena", s = 5, hp = 3200, time = 1300, age = 2, cost = [0, 400, 300, 100, 0, 0], lim = 0, tot = 1, sight = 9, slots = 0, key = "w2", desc = "Borders +2, and attrition you cause +50%."},
	{name = "Great Lighthouse", s = 4, hp = 2800, time = 1400, age = 3, cost = [0, 400, 250, 300, 0, 0], lim = 0, tot = 1, sight = 18, slots = 0, key = "w3", desc = "+30% wealth, and two more caravans."},
	{name = "Domed Palace", s = 5, hp = 3400, time = 1500, age = 4, cost = [300, 0, 450, 400, 200, 0], lim = 0, tot = 1, sight = 10, slots = 0, key = "w4", desc = "Your buildings have 50% more health."},
	{name = "Iron Spire", s = 5, hp = 3400, time = 1600, age = 5, cost = [0, 400, 700, 0, 400, 100], lim = 0, tot = 1, sight = 16, slots = 0, key = "w5", desc = "Borders +4, and oil +50%."},
]
const WONDER_PTS := [1, 1, 2, 3, 4, 6]

## Library lines: levels 1-5. Level L needs age L-1.
const LIB := ["mil", "civ", "com", "sci"]
const TECHS := {
	"mil": {name = "Military", max = 5, at = LIBRARY, time = 280, cost = [50, 0, 0, 0, 0, 0], step = [70, 0, 50, 0, 45, 0], desc = "Raises your population limit and allows better troops."},
	"civ": {name = "Civics", max = 5, at = LIBRARY, time = 300, cost = [50, 0, 0, 0, 0, 0], step = [90, 0, 0, 40, 45, 0], desc = "One more city, and wider borders."},
	"com": {name = "Commerce", max = 5, at = LIBRARY, time = 280, cost = [0, 50, 0, 0, 0, 0], step = [0, 80, 0, 40, 45, 0], desc = "Raises income limits and the number of caravans."},
	"sci": {name = "Science", max = 5, at = LIBRARY, time = 300, cost = [0, 0, 0, 40, 0, 0], step = [0, 0, 0, 80, 70, 0], desc = "Research is 8% cheaper and faster, and you see further."},
	"age": {name = "Advance", max = 5, at = LIBRARY, time = 550, cost = [160, 0, 0, 0, 0, 0], step = [120, 0, 80, 60, 170, 0], desc = "Enter a new age."},
	"inf": {name = "Infantry upgrade", max = 5, at = BARRACKS, time = 220, cost = [60, 40, 0, 0, 0, 0], step = [50, 30, 50, 0, 35, 0], desc = "All your heavy infantry upgrade at once."},
	"rng": {name = "Ranged upgrade", max = 5, at = BARRACKS, time = 220, cost = [0, 60, 0, 40, 0, 0], step = [0, 50, 30, 50, 35, 0], desc = "All your ranged infantry upgrade at once."},
	"cav": {name = "Cavalry upgrade", max = 5, at = STABLE, time = 240, cost = [70, 0, 50, 0, 0, 0], step = [50, 0, 70, 0, 40, 0], desc = "All your cavalry upgrade at once."},
	"siege": {name = "Siege upgrade", max = 5, at = WORKSHOP, time = 260, cost = [0, 0, 0, 0, 0, 0], step = [0, 60, 80, 0, 45, 0], desc = "All your siege engines upgrade at once."},
	"food": {name = "Farming", max = 3, at = GRANARY, time = 260, cost = [0, 80, 0, 40, 0, 0], step = [0, 120, 60, 60, 60, 0], desc = "Farms give 20% more.", ages = [1, 2, 4]},
	"timber": {name = "Forestry", max = 3, at = SAWMILL, time = 260, cost = [80, 0, 40, 0, 0, 0], step = [120, 0, 60, 60, 60, 0], desc = "Lumber camps give 20% more.", ages = [1, 2, 4]},
	"metal": {name = "Metalwork", max = 3, at = SMELTER, time = 260, cost = [80, 80, 0, 0, 0, 0], step = [120, 100, 0, 60, 60, 0], desc = "Mines give 20% more.", ages = [2, 3, 4]},
	"tax": {name = "Taxation", max = 3, at = TEMPLE, time = 260, cost = [80, 60, 0, 0, 0, 0], step = [120, 80, 0, 0, 60, 0], desc = "Your land pays more wealth, and borders widen.", ages = [1, 2, 3]},
	"attr": {name = "Attrition", max = 3, at = TOWER, time = 240, cost = [80, 0, 0, 60, 0, 0], step = [80, 0, 60, 80, 40, 0], desc = "Enemy troops in your land lose health unless a supply wagon is near.", ages = [1, 2, 3]},
}
const AGE_REQ := [0, 2, 5, 8, 12, 15] # library levels needed to enter each age
const POP_PCT := [34, 47, 60, 74, 87, 100]
const COM_CAP := [80, 110, 150, 200, 260, 340]
const CARAVANS := [1, 2, 4, 6, 8, 10]
const MAX_POP := [0, 120, 120, 108, 94, 84, 75, 68, 62] # by number of nations

## Rare goods: a bonus for whoever's borders contain them
const GOODS := [
	{name = "Horses", res = FOOD, amt = 10, key = "horses", desc = "cavalry costs 15% less"},
	{name = "Marble", res = WEALTH, amt = 10, key = "marble", desc = "wonders cost 20% less"},
	{name = "Spices", res = WEALTH, amt = 20, key = "spices", desc = "a rich trade good"},
	{name = "Iron", res = METAL, amt = 15, key = "iron", desc = "infantry armour +1"},
	{name = "Dates", res = FOOD, amt = 20, key = "dates", desc = "a rich harvest"},
	{name = "Papyrus", res = KNOW, amt = 10, key = "papyrus", desc = "research costs 5% less"},
]
enum {G_HORSES, G_MARBLE, G_SPICES, G_IRON, G_DATES, G_PAPYRUS}

const NATIONS := [
	{name = "Numidia", desc = "Cavalry is 12% faster and trains 25% quicker. Starts with two Horsemen.", b = {cavspd = 12, cavtime = 25}},
	{name = "Rome", desc = "Infantry costs 12% less. Borders reach further.", b = {infcost = 12, border = 1}},
	{name = "Egypt", desc = "Farms give 15% more. Wonders cost 20% less.", b = {food = 15, wonder = 20}},
	{name = "Greece", desc = "Research costs 12% less. Knowledge +20%.", b = {tech = 12, know = 20}},
	{name = "China", desc = "Citizens train 40% quicker. Buildings go up 20% faster.", b = {cittime = 40, build = 20}},
	{name = "Mongolia", desc = "Cavalry costs 15% less. Suffers half attrition.", b = {cavcost = 15, attrres = 50}},
	{name = "Persia", desc = "One extra caravan. Income limits +25.", b = {caravan = 1, cap = 25}},
	{name = "Mali", desc = "Wealth +20%. Ranged infantry costs 10% less.", b = {wealth = 20, rngcost = 10}},
]
const MAPS := ["Open Plains", "Twin Fords", "High Passes", "Great Lake"]
const BIOMES := ["Meadow", "Desert", "Snow"]
const MODES := ["Free-for-all", "Tag teams", "Diplomacy"]
const DIFFS := ["Easy", "Normal", "Hard", "Brutal"]
const SIZES := [0, 84, 84, 96, 108, 116, 124, 132, 140]

static func is_wonder(t: int) -> bool: return t >= W0
static func unit_name(k: int, tier: int) -> String:
	return TIER_NAMES[k][tier] if TIER_NAMES.has(k) and TIER_NAMES[k][tier] != "" else UNITS[k].name
