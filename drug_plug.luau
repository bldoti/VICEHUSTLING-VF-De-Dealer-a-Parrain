-- Drug Dealer: the Plug (VISE Luau script, GTA VI 1.0.2.1).
--
-- The Plug sells the game's own drug items for cash, at Miami's wholesale prices, but only a few of each per
-- in-game day. What you buy lands in your inventory like any other item, ready for the
-- kitchen (bin\scripts\drug_dealer.luau).
--
-- The game only lets you carry these drugs inside a Stash Bag, and it takes the bag away
-- as soon as it is empty. So when you have none, the Plug hands you one with the deal.
--
-- To buy, lock on to him (hold the left trigger) and press Triangle / Y: his own menu opens.
-- What he says is shown by drug_ui.luau; this file draws nothing. His body (a ped the helper
-- plugin makes when you come near, his car behind him, trunk open): spawn_ped / car below.
--
-- The helper plugin drug-inv.asi takes the cash and gives the item ("drug_dealer: INV B ..."
-- in vise.log); the carried count shows the deal went through. More stock with reputation:
-- STOCK_TIMES below.
--
-- Edit CONFIG and STOCK below and save: the file reloads live. Today's stock and the Plug's
-- spot are kept.

local CONFIG = {
	enabled = true,
	range = 4.0,         -- metres from the Plug's spot that count as "next to him"
	spawn_ped = true,    -- give the Plug a body
	ped_model = "9cdafed8c987ad1a", -- the game's "Drug Supply" ped (16 hex digits)
	ped_range = 80.0,    -- he is created when you come this close to his spot
	calm_range = 30.0,   -- set 221: this near his spot he is looked at three times a second: a fight with you is stopped
	place_ahead = 1.5,   -- metres in front of you where "put the Plug here" puts him
	-- His spot for everyone who installs the mod: x, y, z and the way he faces (degrees). With
	-- home_fixed he always stands there and the app cannot move him; without it this is only
	-- where he is until you put him somewhere else. "" = no spot of the mod's own.
	home = "-836.34,1442.23,3.94,0",
	home_fixed = true,
	-- His car, behind him with its rear towards him (needs drug-inv.asi 0.11). It needs about
	-- six metres of free ground behind the spot you put him at.
	car = true,
	car_model = "ac66da55bed1eb5f", -- the Gallivanter Baller ("baller2"); the Baller ST-D is "40992ee4e6b8203d"
	car_back = 3.5,      -- metres behind him where its middle goes
	car_door = 11,       -- the door that stands open: 11 the trunk, 10 the hood, -1 none
	-- Dealing by locking on. The helper plugin answers these two key codes: lock_alive is "down"
	-- while it can tell a lock-on to him; lock_key, asked while you stand with him, puts the
	-- prompt on him while you are locked on and is "down" once when you press it. 0 = the old
	-- way: buy from the O menu.
	lock_key = 0x96,
	lock_alive = 0x95,
	lock_text = "Le Fournisseur",  -- what the prompt says (14 letters at most); set 141: his name when you lock on (was "Deal")
	tag_name = "",   -- set 141 ("there was a weird name ... just floating"): none over his head; set 138 had "The Plug"
	unit_grams = 28,     -- set 189z23: one of what he sells is an ounce (the size of the package he hands you)
	hand_over = 9,       -- he hands you what you bought (1 to 5 are ways of doing it, 9 tries them in turn, 0 = none)
	-- Set 68: kitchen raids, and ways to cool off. The heat itself is drug_dealer.luau's
	-- (CONFIG.heat there); cool = false switches all of this off.
	-- A raid: while your heat is at raid_level (4 = BURNING) and drugs are stashed in a kitchen,
	-- the police may plan one: raid_chance percent every raid_check_seconds. The Plug hears of
	-- it and tells you. raid_warn_seconds later they come, unless your heat is below raid_still
	-- (3 = HOT) by then or you paid them off. What is stashed is seized; if you are in the
	-- kitchen the game puts raid_stars wanted stars on you. raid_heat is what a raid that found
	-- drugs does to your heat while you were away, raid_empty_heat one that found nothing.
	-- No other raid for raid_gap_minutes.
	-- Cooling off, from the app's first page: the lawyer costs lawyer dollars (from the cash you
	-- carry): your heat is gone (set 76), and the next time you are arrested you keep your drugs. (Set 73, "remove paying
	-- off police": there is no pay-off any more.)
	cool = {
		ticks_per_second = 43,
		raid = true, raid_level = 4, raid_still = 3, raid_check_seconds = 60, raid_chance = 25,
		raid_plant = 2,      -- set 135: each weed plant growing at a kitchen (drug_grow.luau) adds this to raid_chance
		raid_warn_seconds = 180, raid_stars = 3, raid_heat = -30, raid_empty_heat = -15, raid_gap_minutes = 20,
		test_key = false,      -- ajout local : true remet F6 (descente de test)
		lawyer = 15000,
	},
	-- Ajout local : ton dossier de police (0 à 100, page principale de l'appli). Il se remplit :
	-- la pression gagnée (act_rate par point), une poursuite (stars), une descente qui saisit (raid),
	-- tes dealers arrêtés ou tombés (crew), un gérant arrêté (mgr), un témoin qui parle (witness).
	-- Un gérant arrêté parle à witness_chance %, un dealer à crew_chance % : tu as witness_minutes
	-- pour payer shush $ et le faire taire. Sans rien de neuf pendant quiet min, -1 point toutes
	-- les fade min. Niveaux (levels) : surveillé (tes coins chauffent plus vite), enquête (un
	-- versement d'un gérant dès freeze_from $ peut être gelé : freeze_chance %, freeze_cut % saisis),
	-- mandat (toute la région de police du coin concerné est en alerte, Vice City, Hamlet, etc. : dès
	-- que tu y entres, la police te reconnaît, warrant_stars étoiles ; ailleurs, tu es tranquille. Sur la
	-- carte, un grand cercle rouge couvre la région (mesurée au début du mandat ; warrant_radius m
	-- autour du coin si elle ne peut pas l'être). Jusqu'à l'avocat du
	-- mandat : warrant_lawyer $ ; le dossier redescend alors à warrant_after). L'avocat anti-pression retire `lawyer` points.
	-- Corrompre un flic : bribe $, retire bribe_off points, rate à bribe_fail % (+bribe_back), une fois
	-- toutes les bribe_gap min. dossier = false : rien de tout ça.
	dossier = { act_rate = 0.15, stars = 3, raid = 8, crew = 6, mgr = 5, witness = 20,
		witness_chance = 30, crew_chance = 20, witness_minutes = 10, shush = 10000,
		quiet = 10, fade = 3, levels = { 30, 60, 85 },
		freeze_from = 5000, freeze_chance = 25, freeze_cut = 30,
		warrant_stars = 4, warrant_radius = 600, warrant_lawyer = 250000, warrant_after = 40,
		lawyer = 25, bribe = 25000, bribe_off = 40, bribe_fail = 25, bribe_back = 15, bribe_gap = 20,
		test = false },      -- les lignes « Test » de l'appli (page principale) : false quand tu as fini de tester
	-- Set 210 ("i want to add a fronting system where the plugs can front you ... but if you dont
	-- pay back there are reprocussions"; the user chose: drugs on credit, one in-game day to pay,
	-- warnings first, then shooters and his men taking it back). In a plug's list the row
	-- "Paying cash" turns into "Taking it on the front": what you pick then costs nothing now and
	-- goes on what you owe him, with `fee` percent on top. From reputation level `tier`; at most
	-- limit[level] dollars of drugs (before the fee) owed at a time, to one plug at a time.
	-- "Pay back what you owe" in his list takes the cash you carry, up to what you owe.
	-- `minutes` of the game's clock to pay (1440 = one in-game day, 48 minutes of play); he
	-- warns you when warn[1] and warn[2] minutes are left. After that, until it is paid or taken
	-- back: every gap[1] to gap[2] game minutes (the first `first` minutes after the deadline)
	-- his men either clean out a corner or a stash of yours that you are not at, or come for you
	-- in a car (`models`; lib\drug_turf.luau drives it). Killed while they are after you: the
	-- cash and the drugs you carried count against what you owe. What they take is counted at
	-- the street price. Nothing happens during a story mission. The numbers are my picks.
	-- front = false switches all of this off.
	front = {
		enabled = true, tier = 2, limit = { 0, 3000, 10000, 30000 }, fee = 20,
		minutes = 1440, warn = { 720, 120 }, first = 30, gap = { 90, 180 },
		models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6" },
	},
	-- Sets 71 and 73: corner crews that sell for you.
	-- From reputation tier 3 (weight mover: you sell pounds) the app's first page offers "Hire a
	-- corner here": `fee` dollars from the cash you carry, and a crew works the spot you stand
	-- on (outdoors, on foot, `apart` metres or more from your other corners). count[tier] is how
	-- many corners you may have. Within `range` metres of one the app has rows to hand its crew
	-- drugs from what you carry, to collect, and to close it (stock and cash come back to you,
	-- the fee does not). While the game runs each crew sells `sale_grams` every `sale_seconds`,
	-- at the street price of a gram below, and keeps `cut` percent.
	-- The crew you see (needs drug-inv.asi 0.18.0; five and their idle clips 0.20.0): crew_size
	-- people of crew_models (set 78: hood gang characters) while you are within crew_range
	-- metres. crew_spots: where each stands from the spot (metres east, north; whom he faces,
	-- 0 = away from the spot; his idle clip: 1 arms crossed, 2 on his phone, 3 arms crossed).
	-- Heat: every heat_grams your corners sell is one point of heat.
	-- A police raid on a corner: while your heat is at raid_level (3 = HOT) or more and a corner
	-- holds drugs or cash, raid_chance percent every check_seconds. The Plug tells you;
	-- raid_warn_seconds later they come, unless your heat is below raid_level by then. What the
	-- corner holds is seized (the cash too, if you did not collect it); if you stand there the
	-- game puts raid_stars wanted stars on you. raid_heat is what a raid does to your heat. No
	-- other raid on that corner for raid_gap_minutes.
	-- A rival crew: a corner you are not at that holds hit_from dollars or more (cash and what
	-- its drugs will bring), hit_chance percent every check_seconds. Your crew tells you; show
	-- your face there within hit_warn_seconds and the rivals back off, else they take the cash
	-- and the drugs. No other try on that corner for hit_gap_minutes.
	-- raid = false / hit = false: none of that. corner = false switches all of this off.
	corner = {
		remote_cut = 10,      -- "Encaisser a distance" (appli, ZONES) : la commission, en pour cent
		-- Ajout local : un gérant par coin (appli, sur le coin : « Engager un gerant »).
		-- Toutes les `every` minutes il verse le cash sur BuckMe moins sa part (`cut`, selon son rang).
		-- Un versement au-dessus de `loud` $ fait monter la tension du coin (+`loud_info` par tranche).
		-- Sous `low` g il va à ta trap house la plus proche : `load` s pour charger, plus le trajet
		-- (`speed` m par minute), `carry` g au plus par voyage, jusqu'à `refill` g.
		-- Dossier de police : il le repère à `spot` % (patrouille, perquisition, opération), puis met
		-- la came à l'abri en `hide` s (mini, maxi). Si la police arrive avant : pris avec la came
		-- (`caught` % d'arrestation). Une descente normale : `arrest` %.
		-- En route : `rob` % de braquage par km, `control` % de contrôle par tranche de 10 de tension ;
		-- braqué en allant déposer le cash : `rob_cash` % à chaque versement.
		-- Rangs : débutant, confirmé dès `ranks[2]` missions, expert dès `ranks[3]` (plus rapide,
		-- repère mieux, moins de risques en route, mais il prend une plus grosse part).
		manager = { cut = { 10, 15, 20 }, every = 5, low = 50, refill = 250, carry = 100, load = 120, speed = 500,
			spot = { 70, 50, 30 }, hide = { 120, 240 }, arrest = 50, caught = 75, rob = 4, rob_cash = 1, control = 1,
			loud = 5000, loud_info = 3, ranks = { 0, 10, 30 } },
		count = { 0, 0, 1, 3 }, fee = 15000, range = 25, apart = 150, cut = 30, sale_seconds = 15, sale_grams = 2,
		icon = "blip_location_drugs",      -- its picture on the map
		crew_size = 5, crew_range = 90,
		-- Trap House, Bayview Gang 1 and 2, Gang Intimidation 1 and 2, Gang Encounter 3 and 4,
		-- M7 Mara 1 and 2. Set 80: who it is in the end you choose by eye: the crew menu's
		-- "Swap him out" (plugin 0.21.0) sends one away for good; the others stay as they are.
		crew_models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6", "7ac80b661528f312", "e536778459b4f7d7",
			"909b55a2813e2660", "35bf247557b3778b", "738d7dea1347ccc9", "704825b738d59ad6",
			-- set 82, more to choose from: FAP 1-3, San 4 San, Polilla Negra 1-3, Street Bandit
			"db2b16ea614df668", "206af37d527cb3e0", "344fa2b9a6aea164", "bc50b64d025b33b9", "b71ca950f8eadfe5",
			"99aab817c549b47e", "a7612a347c55134d", "2f222615661d4881" },
		crew_spots = { { 1.5, 0.8, 2, 1 }, { 1.7, -0.9, 1, 3 }, { -13, 8, 0, 2 }, { 9, -14, 0, 0, 1 }, { 17, 9, 0, 0, 1 },
			{ -5, -11, 7, 2 }, { -6.5, -12, 6, 1 }, { 14, 3, 0, 0, 1 } }, roam = 30,      -- 6-8: "More men"
		-- Set 100 (phase 4b): every in-game day each corner adds protection dollars to its cash,
		-- and neighbour dollars more for each other corner of yours within near metres. Upgrades,
		-- bought in the app (TURF WARS) while you stand on the corner, from the cash you carry:
		-- men (crew of 8, needs drug-inv.asi 0.27.0), guns (they shoot straighter), armour.
		protection = 300, neighbour = 100, near = 600, upgrades = { men = 5000, guns = 3000, armour = 4000 },
		heat_grams = 28, check_seconds = 60,
		-- Ajout local : la police apprend par les ventes, coin par coin (0 a 100). Chaque transaction
		-- ajoute info_sale, on retire 1 toutes les info_fade secondes ; a partir de raid_info elle
		-- peut venir. La chaleur generale (bagarres, fusillades ailleurs) ne compte plus pour les coins.
		info_sale = 2, info_fade = 20, raid_info = 40,
		-- Les trois niveaux : patrouille (40), perquisition (60), operation elimination (85).
		levels = {
			{ name = "patrouille", from = 40, chance = 5, warn = 180, search = 60, stars = 2 },
			{ name = "perquisition", from = 60, chance = 8, warn = 180, search = 90, stars = 3 },
			{ name = "opération élimination", from = 85, chance = 25, warn = 120, search = 150, stars = 5 },
		},
		raid = true, raid_level = 3, raid_chance = 15, raid_warn_seconds = 180, raid_stars = 2, raid_heat = -15,
		raid_gap_minutes = 5,
		-- Set 191 ("slow retaliation ... no countdown attack"): hit is off. A gang you have a beef
		-- with now robs a corner or shoots at its crew at odd times (lib\drug_turf.luau, "drug_corner_fx").
		hit = false, hit_from = 1000, hit_chance = 6, hit_warn_seconds = 240, hit_gap_minutes = 30,
	},
	-- Set 74 ("now build step 3"): bodyguards. Stand with the crew of one of your corners,
	-- lock on to one of them (L2) and press Triangle (set 78: the crew's menu opens: bodyguard,
	-- give them drugs, collect): for `fee` from the cash you carry he is yours. He walks with you, gets into your car and fights those who attack you (helper
	-- plugin 0.19.0 on; he is in your own group, as the game's own companions are). count: how
	-- many by dealer level. Each costs `wage` at the start of every new day, from the cash you
	-- carry: if you cannot pay, they all go. One who is killed is gone. "Send bodyguards home"
	-- on the app's first page lets them all go. In a fight of this mod (a stick-up, a rival
	-- gang, a customer's guards) the crew of a corner you stand near joins in too.
	-- key / alive / dead: the plugin's key codes. guard = false: no bodyguards.
	guard = {
		count = { 0, 0, 10, 10 }, fee = 3000, wage = 1000,      -- set 95: five ("hire five bodyguards")
		key = 0x9A, alive = 0x9B, dead = 0xE9,
		models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6" },
	},
}

-- ---- Set 220 (performance): saves ------------------------------------------------------------
-- vise.storage.set rewrites this script's whole save file each time (1 to 3 ms measured, more on
-- a slow disk or under a virus scanner), and several in one tick made a frame stutter. Saves go
-- through here now: a value that has not changed is not written again, at most one is written a
-- tick (the first at once, the rest on the ticks after), and what still waits is written out
-- when the script unloads. Reads see a value that is still waiting.
do
	local Q = { n = 0, i = 0, t = 0, w = -1 }
	local wait, known, val = {}, {}, {}
	local put, get = vise.storage.set, vise.storage.get
	function CONFIG.sv_get(k)
		if wait[k] then
			return val[k]
		end
		return get(k)
	end
	function CONFIG.sv_set(k, v)
		if type(v) ~= "table" and v ~= nil then
			if not known[k] then
				local ok, old = pcall(get, k)
				known[k] = ok
				val[k] = old
			end
			if known[k] and val[k] == v then
				return true      -- as it is saved already (or waits to be)
			end
		end
		known[k], val[k] = true, v
		if wait[k] then
			return true          -- waits already: the newer value goes out in its turn
		end
		if Q.w ~= Q.t and Q.i >= Q.n then
			Q.w = Q.t
			return put(k, v)     -- nothing written this tick: at once, as before
		end
		wait[k] = true
		Q.n += 1
		Q[Q.n] = k
		return true
	end
	function CONFIG.sv_step(all)     -- every tick; all: write everything that waits (unload)
		Q.t += 1
		while Q.i < Q.n do
			Q.i += 1
			local k = Q[Q.i]
			Q[Q.i] = nil
			wait[k] = nil
			Q.w = Q.t
			pcall(put, k, val[k])
			if not all then
				break
			end
		end
		if Q.i >= Q.n and Q.n > 0 then
			Q.n, Q.i = 0, 0
		end
	end
	pcall(vise.on_unload, function()
		CONFIG.sv_step(true)
	end)
end

-- What a corner sells, by drug_dealer.luau's names, and a gram's street price (a vape's for
-- THC Vapes): the first number of each drug in DRUGS in drug_orders.luau.
local CORNER_DRUGS = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank",
	"THC Vapes", "Steroids", "Crack" }
local CORNER_PRICE = { 10, 80, 10, 30, 60, 9, 30, 200, 30, 50, 90 }      -- set 213: real street prices a gram (was 32, 86, 40, 59, 120, 32, 56, 90, 92, 49, 71)

-- What the Plug sells and how many he has per in-game day. Item hashes are from the game's
-- item table. The price is for one item (an ounce; Cannabis Vape Oil makes 5 vapes, a Molly is
-- a gram) and is the game's dealer price of that item (set 104: its "sell_fence_dealer" price,
-- 5 times the shop value; "cocaine is around 1000", "WEED IS 450").
-- What customers pay is worked out from it (DRUGS in drug_orders.luau).
-- Set 213 ("i want it top mimick real life profit margins", answered "Real prices everywhere"):
-- the prices are no longer the game's own values but rough real street prices of a dealer's
-- ounce in the United States (my figures, from memory): Weed $150 (was 450), Shrooms $130
-- (450), Cocaine $1,100 (1,200), Crack $1,000, Crystal $250 (830), Ecstasy $800 (980), a pint
-- of Purple Drank $1,000 (150), Percocets $500 for 28 (790), Acid $85 for 28 tabs (560),
-- Anabolics $560 (680), Cannabis Vape Oil $60 for 5 vapes (230), a single Molly $40 (60).
-- Set 217 (the user, on set 216: "this is not what i meant", "keep the realistic pricing but
-- change how the ingame drugs act instead of one ounce equals one ingame of that item ... make
-- the maths work ... so the pricing adds up per ounce"): he sells by the ounce at the real
-- prices of set 213 again (`u`: what one sale holds where it is not 28: a pint is 8 deuces, the
-- vape oil 5 vapes, a Molly a gram). What you carry off is that amount as the game's items for
-- as far as it fills whole ones, and the rest as grams in the stash on you: an item holds `g`
-- units, its own game price's worth (drug_dealer.luau's DRUGS: a Weed is 3 oz, a Cocaine 31 g).
-- `to`: the stash's name for it. So an item costs what the game's dealers pay for it.
local STOCK = {
	{ name = "Weed", hash = 0xbefb879f, price = 150, daily = 5, g = 84 },
	{ name = "Purple Drank", hash = 0x2344ad8c, price = 1000, daily = 3, u = 8, g = 2 },
	{ name = "Cannabis Vape Oil", hash = 0xb09043fb, price = 60, daily = 3, u = 5, g = 20, to = "THC Vapes" },
	{ name = "Shrooms", hash = 0x849efa14, price = 130, daily = 3, g = 97 },
	{ name = "Percocets", hash = 0x8f9d8cfa, price = 500, daily = 3, g = 45 },   -- the game's item "Pills"
	{ name = "Acid", hash = 0x1447376b, price = 85, daily = 3, g = 185 },
	{ name = "Ecstasy", hash = 0xed5fee9f, price = 800, daily = 3, g = 35, to = "MDMA" },
	{ name = "Anabolics", hash = 0xb86e6a13, price = 560, daily = 2, g = 34, to = "Steroids" },
	{ name = "Molly", hash = 0xf7e34c21, price = 40, daily = 3, u = 1, g = 2, to = "MDMA" },
	{ name = "Crystal", hash = 0x446b2ffd, price = 250, daily = 2, g = 93 },
	{ name = "Cocaine", hash = 0xe60d02f5, price = 1100, daily = 2, g = 31 },
	-- Set 206 ("the plugs dont sell crack"): the game has no item for Crack, so it is not bought
	-- as an item: the cash you carry is taken (as the Cook takes it) and an ounce of grams goes
	-- straight into your stash, the way a cook's Crack does. The Plug, the Dock Worker and the
	-- Cartel Man sell it (drug_plugs.luau). Set 212 ("why is an ounce of crack more expensive
	-- than cocaine is that realistic", "crack should beat cocaine in profit if you make it
	-- yourself balance that"): his ounce is under Cocaine's now (was $1,450). Set 213 (real
	-- prices): a gram of it sells for $90, above Cocaine's $80, as rocks do on a real street.
	{ name = "Crack", price = 1000, daily = 2 },
}
-- Set 206 ("when it says bought 1 of weed or something make it 1 oz"): how much of an item, in
-- words. An item is an ounce, but Purple Drank is a pint, a Molly a gram, and the vape oil a
-- thing of its own (five vapes).
local function amount(item, n)
	if item.name == "Purple Drank" then
		return n .. (n == 1 and " pinte" or " pintes") .. " de Purple Drank"
	elseif item.name == "Molly" then
		return n .. " g de Molly"
	elseif item.name == "Cannabis Vape Oil" then
		return n .. " Cannabis Vape Oil"
	end
	local g = n * 28      -- (version française : en grammes, en kilos dès 1000 g)
	return (g >= 1000 and (string.gsub(string.format("%.1f", g / 1000), "%.0$", "")) .. " kg" or g .. " g") .. " de " .. item.name
end

-- How many times the daily numbers above the Plug stocks at each reputation tier
-- (corner dealer, ounce dealer, weight mover, kingpin).
local STOCK_TIMES = { 1, 3, 8, 20 }

local STASH_BAG = 0x8c703474 -- the game's "Stash Bag" item: what loose drugs are carried in

local TAG = "drug_plug: "
local REQUEST = "drug_dealer: INV "   -- what the helper plugin listens for
local PED_REQUEST = "drug_dealer: PLUG "

if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; mod idle")
	return
end

local N = vise.native.call
-- Set 176m ("the map markers keep duplicating"): MAP::DOES_BLIP_EXIST answers only for markers the
-- running game script made, and ticks run under more than one, so a live marker could read as gone
-- and be made again on top of itself. GET_BLIP_COORDS finds a marker under any script: only when it
-- gives 0,0,0 is DOES_BLIP_EXIST asked. Returns (ok, there) like the pcall it replaces.
local function blip_there(id)
	local found, x, y, z = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", id)
	if found and type(x) == "number" and (x ~= 0 or y ~= 0 or z ~= 0) then
		return true, true
	end
	return pcall(N, "MAP::DOES_BLIP_EXIST", "i32->b", id)
end
local QUANTITY = "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID"

local tick = 0
local left = {}            -- what the Plug still has today, by STOCK index
local day = -1             -- the in-game day the stock belongs to
local plug_x, plug_y, plug_z, plug_h = 0, 0, 0, 0
-- Set 182 (several plugs, drug_plugs.luau): the one whose body stands now. The starter, "a",
-- is this file's own Plug; another one ("drug_plug_at") sells some drugs only, at his own
-- prices and amounts. home_*: the starter's spot, where his map marker and route stay.
local PLUG = { id = "a", name = "Le Fournisseur", model = nil, car = true, price = 100, daily = 100, sells = nil, tier = 1, heat = 0, open = true }
local home_x, home_y, home_z, home_h = 0, 0, 0, 0
local left_by, said_no = {}, 0
local far_m, far_dir = -1, 0   -- distance to the Plug in tens of metres, compass index
local placed = false
local px, py, pz = 0, 0, 0
local have_pos = false
local near = false
local lock = false         -- the helper plugin tells a lock-on to him: buying is done that way
local ped_at = -1          -- the tick his body (and car) is asked for once more, soon after he was put
local route = false        -- the route to the Plug is on
local op = nil             -- the purchase the helper plugin is working on
local want = nil           -- what the menu asked for: "p|place", "p|way", "p|buy|<STOCK index>|<how many>"
local times = 1            -- how many times the daily stock he carries: STOCK_TIMES at your tier
local rep_note = nil       -- the tier drug_orders.luau sent, until the tick reads it
local rep_known = false
local dirty = true         -- where the Plug is needs telling to the screen scripts
local stock_news = true    -- and so does what he has left
local reported = false

-- ---- Saved state -------------------------------------------------------------------
local function save_stock()
	stock_news = true
	if PLUG.id ~= "a" then     -- set 182: another plug's stock, with the day it is for
		return pcall(CONFIG.sv_set, "stock_" .. PLUG.id, day .. ":" .. table.concat(left, ","))
	end
	pcall(CONFIG.sv_set, "stock", table.concat(left, ","))
	pcall(CONFIG.sv_set, "day", day)
end

local function sold_here(i)
	return PLUG.sells == nil or string.find(PLUG.sells, "," .. i .. ",", 1, true) ~= nil
end
local function price_of(i)
	return math.max(1, math.floor(STOCK[i].price * PLUG.price / 100 + 0.5))
end
local function restock()
	for i, item in STOCK do
		left[i] = sold_here(i) and math.max(1, math.floor(item.daily * times * PLUG.daily / 100 + 0.5)) or 0
	end
end

pcall(vise.events.on, "drug_rep", function(text)
	rep_note = text
end)

local function load_state()
	local ok0, t = pcall(CONFIG.sv_get, "tier")
	if ok0 and type(t) == "number" and STOCK_TIMES[t] ~= nil then
		times = STOCK_TIMES[t]
	end
	restock()
	local ok, value = pcall(CONFIG.sv_get, "day")
	if ok and type(value) == "number" then
		day = value
		local ok2, text = pcall(CONFIG.sv_get, "stock")
		if ok2 and type(text) == "string" then
			local i = 0
			for number in string.gmatch(text, "%d+") do
				i += 1
				if STOCK[i] ~= nil then
					left[i] = math.min(STOCK[i].daily * times, tonumber(number) or 0)
				end
			end
		end
	end
	local ok3, spot = pcall(CONFIG.sv_get, "plug")
	if ok3 and type(spot) == "string" then
		local parts = {}
		for number in string.gmatch(spot, "[-%d%.]+") do
			table.insert(parts, tonumber(number) or 0)
		end
		if #parts >= 3 then
			plug_x, plug_y, plug_z, plug_h, placed = parts[1], parts[2], parts[3], parts[4] or 0, true
		end
	end
	-- The mod's own spot: always, or when you have not put him anywhere.
	local home = {}
	for number in string.gmatch(CONFIG.home, "[-%d%.]+") do
		table.insert(home, tonumber(number) or 0)
	end
	if #home >= 3 and (CONFIG.home_fixed or not placed) then
		plug_x, plug_y, plug_z, plug_h, placed = home[1], home[2], home[3], home[4] or 0, true
	end
	home_x, home_y, home_z, home_h = plug_x, plug_y, plug_z, plug_h
end

local function say(text)
	vise.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

-- ---- Sets 71 and 73: your corners -------------------------------------------------------
-- CORNERS[i]: { x, y, z, cash (what the crew owes you), stock (of each of CORNER_DRUGS), sum and
-- worth (the grams held and what they will bring you), near, far (metres, in tens), blip, crew
-- (its people are asked of the plugin), check, raid / raid_next, hit / hit_next (ticks) }.
-- CORNER: at = the corner you stand on; notes = drugs drug_dealer.luau took out of your stash
-- for it ("drug_corner", "<name>=<n>"); get = a payout under way; sold = grams since the last
-- point of heat.
local CORNERS = {}
local CORNER = { tier = 1, at = nil, next = 0, notes = {}, get = nil, close = 0, sold = 0, loaded = false }
-- Set 75: dollars put aside for you (drug_dropoff.luau keeps them), and the tick until which
-- money is on its way to your wallet: no payment is started meanwhile.
local ASIDE, cash_busy, WAL = 0, 0, 0     -- set 116: WAL, the wallet's cash
-- Set 74: your bodyguards. on[k]: bodyguard k is hired; day: the day they were last paid for.
local GUARD = { on = { false, false, false, false, false, false, false, false, false, false }, n = 0, day = nil, ask = 0, crew = false, told = false, sure = 0, quiet = 0,
	free = { false, false, false, false, false, false, false, false, false, false }, homies = false }
-- Set 177: your gang's men in a territory of yours (lib\drug_turf.luau, "drug_homies" "1" while you
-- stand with them): lock on to one + Triangle recruits him, free (no fee, no wage).
pcall(vise.events.on, "drug_homies", function(text)
	GUARD.homies = text == "1"
end)

pcall(vise.events.on, "drug_mine_ask", function()       -- set 200
	CORNER.ask = true
end)
local function corner_count(c)
	local sum, worth = 0, 0
	for i, n in c.stock do
		sum += n
		worth += n * CORNER_PRICE[i] * (100 - CONFIG.corner.cut) / 100
	end
	c.sum, c.worth = sum, math.floor(worth + 0.5)
end

-- "x,y,z|cash|n,n,...;..." (vise.storage "corners").
-- Ajout local : le rang du gérant d'un coin (1 débutant, 2 confirmé, 3 expert).
local MGR_RANKS = { "debutant", "confirme", "expert" }
local function mgr_rank(c)
	local M = CONFIG.corner.manager
	local xp = c.mgr_xp or 0
	return xp >= M.ranks[3] and 3 or xp >= M.ranks[2] and 2 or 1
end
local function corner_save()
	local parts = table.create(#CORNERS)
	for i, c in CORNERS do
		corner_count(c)
		parts[i] = string.format("%.2f,%.2f,%.2f|%d|", c.x, c.y, c.z, c.cash) .. table.concat(c.stock, ",") .. "|" .. c.up
	end
	pcall(CONFIG.sv_set, "corners", table.concat(parts, ";"))
	local infos = table.create(#CORNERS)
	for i, c in CORNERS do
		infos[i] = c.info
	end
	pcall(CONFIG.sv_set, "cinfo", table.concat(infos, ","))
	local mgrs = table.create(#CORNERS)     -- ajout local : les gérants
	for i, c in CORNERS do
		mgrs[i] = c.mgr and tostring(1 + (c.mgr_xp or 0)) or "0"     -- 0 : pas de gérant, sinon 1 + ses missions
	end
	pcall(CONFIG.sv_set, "cmgr", table.concat(mgrs, ","))
	pcall(CONFIG.sv_set, "cday", CORNER.day or -1)
	pcall(vise.events.emit, "drug_mine", table.concat(parts, ";"))
end

local function corner_new(x, y, z, cash, stock, up)
	local c = { x = x, y = y, z = z, cash = cash, stock = table.create(#CORNER_DRUGS, 0), sum = 0, worth = 0, near = false, up = up or 0,
		far = 0, blip = nil, crew = false, check = tick + 600, raid = 0, raid_next = 0, hit = 0, hit_next = 0, info = 0 }
	local i = 0
	for n in string.gmatch(stock, "%d+") do
		i += 1
		if c.stock[i] ~= nil then
			c.stock[i] = tonumber(n)
		end
	end
	corner_count(c)
	table.insert(CORNERS, c)
	return c
end

local function corner_load()
	local ok0, t = pcall(CONFIG.sv_get, "tier")
	CORNER.tier = ok0 and type(t) == "number" and t or 1
	if type(CONFIG.corner) ~= "table" then
		return
	end
	CORNER.next = CONFIG.corner.sale_seconds * 43
	local ok, text = pcall(CONFIG.sv_get, "corners")
	if ok and type(text) == "string" then
		for x, y, z, cash, stock, up in string.gmatch(text, "([-%d%.]+),([-%d%.]+),([-%d%.]+)|(%d+)|([%d,]*)|?(%d*)") do
			corner_new(tonumber(x), tonumber(y), tonumber(z), tonumber(cash), stock, tonumber(up))
		end
		local oki, infos = pcall(CONFIG.sv_get, "cinfo")
		if oki and type(infos) == "string" then
			local i = 0
			for v in string.gmatch(infos, "%d+") do
				i += 1
				if CORNERS[i] ~= nil then
					CORNERS[i].info = math.min(100, tonumber(v) or 0)
				end
			end
		end
		local okm, mgrs = pcall(CONFIG.sv_get, "cmgr")       -- ajout local : les gérants
		if okm and type(mgrs) == "string" then
			local i = 0
			for v in string.gmatch(mgrs, "%d+") do
				i += 1
				local n = tonumber(v) or 0
				if CORNERS[i] ~= nil then
					CORNERS[i].mgr = n > 0
					CORNERS[i].mgr_xp = math.max(0, n - 1)
				end
			end
		end
		local ok2, d = pcall(CONFIG.sv_get, "cday")
		CORNER.day = ok2 and type(d) == "number" and d or nil
		return
	end
	-- Set 71's one corner ("corner", "corner_stock", "corner_cash").
	local ok1, spot = pcall(CONFIG.sv_get, "corner")
	local x, y, z = string.match(ok1 and type(spot) == "string" and spot or "", "^([-%d%.]+),([-%d%.]+),([-%d%.]+)$")
	if x ~= nil then
		local ok2, stock = pcall(CONFIG.sv_get, "corner_stock")
		local ok3, cash = pcall(CONFIG.sv_get, "corner_cash")
		corner_new(tonumber(x), tonumber(y), tonumber(z), ok3 and type(cash) == "number" and cash or 0,
			ok2 and type(stock) == "string" and stock or "")
		corner_save()
	end
end

-- "28 g of Weed", "5 THC Vapes".
local function corner_amount(i, n)
	if CORNER_DRUGS[i] == "Purple Drank" then      -- set 166
		return n .. " g de Purple Drank"
	end
	return CORNER_DRUGS[i] == "THC Vapes" and (n .. " THC Vapes") or (n .. " g de " .. CORNER_DRUGS[i])
end

-- Set 92 ("I DONT WANT MARKERS ... NO PINK MARKER"): a corner has no marker of its own; drug_ui
-- draws its turf ring from the note sent every few seconds (below). c.blip only says it is on.
local function corner_mark(c, on)
	c.blip = on and 1 or nil
end

-- The crew you see: asked of the helper plugin ("CUST K <n> <x> <y> <z> <heading> <model> <clip>",
-- kept when asked again; "CUST L <n>": he walks off). Corner i has the plugin's people (i - 1) *
-- 5 + 1 and on. Set 78: scattered about the spot (crew_spots), on ground the game calls
-- walkable, two of them talking, each in an idle clip.
local function corner_crew(i, c, on)
	local C = CONFIG.corner
	if on and c.grp == nil then     -- set 98: no cap on corners: the plugin's five places a corner
		local used = {}             -- uses (of three) are given while you are near it
		for _, o in CORNERS do
			if o.grp then
				used[o.grp] = true
			end
		end
		c.grp = not used[1] and 1 or not used[2] and 2 or not used[3] and 3 or nil
		if c.grp == nil then
			return
		end
		pcall(vise.events.emit, "drug_crew_grp", c.grp .. "|1")      -- lib\drug_turf.luau : tes hommes du bloc rendent ces places
	elseif c.grp == nil then
		c.crew = false
		return
	end
	i = c.grp
	local seed = math.floor(math.abs(c.x) * 7 + math.abs(c.y) * 13)
	local r = math.rad(seed % 360)
	local at = {}
	for k = 1, 8 do     -- set 100: places (i - 1) * 8 + 1..8 (plugin 0.27.0); 6-8 with "More men"
		local n = (i - 1) * 8 + k
		if on and k > math.min(c.up % 2 == 1 and 8 or C.crew_size, #C.crew_spots) then
			-- not his
		elseif on and c.men and c.men[k] then
			at[k] = c.men[k]    -- set 82: where he stood on the ground is kept (a new place made him anew)
		elseif on then
			local p = C.crew_spots[k]
			local x, y, z = c.x + math.cos(r) * p[1] - math.sin(r) * p[2], c.y + math.sin(r) * p[1] + math.cos(r) * p[2], c.z
			local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 6.0, 3)
			at[k] = { x, y, z }
			if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and gx ~= 0
				and (gx - x) ^ 2 + (gy - y) ^ 2 < 16 and math.abs(gz - z) < 3 then
				c.men = c.men or {}
				c.men[k] = { gx, gy, gz + 1 }   -- set 83: the ground is a metre under a ped's own height
				at[k] = c.men[k]
			end
		else
			vise.log("drug_dealer: CUST L " .. n)
		end
	end
	if on and not CORNER.pool then      -- set 82: the plugin is told everybody "Swap him out" may bring
		CORNER.pool = true
		for j = 1, #C.crew_models, 10 do
			vise.log("drug_dealer: CUST N " .. table.concat(C.crew_models, " ", j, math.min(j + 9, #C.crew_models)))
		end
	end
	for k, a in at do
		local p = C.crew_spots[k]
		local to = at[p[3]]
		-- Facing the one he talks to, or away from the spot (heading 0 is north, turning left).
		local dx, dy = to and to[1] - a[1] or a[1] - c.x, to and to[2] - a[2] or a[2] - c.y
		local police = (c.search or 0) > 0  -- ajout local : pendant une descente, ni animation ni promenade
		vise.log(string.format("drug_dealer: CUST K %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d %d", (i - 1) * 8 + k, a[1], a[2], a[3],
			math.floor(math.deg(math.atan2(-dx, dy))) % 360, C.crew_models[(seed + k) % #C.crew_models + 1], if police then 0 else p[4], if police then 0 else p[5] or 0,
			c.x, c.y, c.z + 1, C.roam, (c.up // 2) % 4))    -- set 95: job (1 walks about); set 100: kit (1 guns, 2 armour)
	end
	c.crew = on
	local spots = {}
	for _, a in on and at or {} do
		spots[#spots + 1] = string.format("%.1f,%.1f,%.1f", a[1], a[2], a[3])
	end
	pcall(vise.events.emit, "drug_men", "c" .. i .. "|" .. table.concat(spots, ";"))      -- drug_journal.luau
	if not on then
		pcall(vise.events.emit, "drug_crew_grp", c.grp .. "|0")
		c.grp = nil
	end
end

-- How many corners your reputation allows.
local function corner_max()
	return CONFIG.corner.count[CORNER.tier] or 0
end

-- The app's rows for your corners (page TURF WARS: "#"). Standing on one: its three rows.
-- The others: one row each. And the hire, while you have none.
local function owed()     -- set 87: all your corners' cash
	local n = 0
	for _, c in CORNERS do
		n += c.cash
	end
	return n
end
local function corner_rows()
	local C = CONFIG.corner
	if type(C) ~= "table" then
		return ""
	end
	local rows, at = "", CORNER.at
	if at ~= nil then
		rows = "|#Encaisser le coin:" .. owed() .. (owed() > 0 and ":1" or ":0") .. ":collect"
			.. "|#Remplir le coin:" .. at.worth .. ":1:stock|#Fermer le coin:" .. at.cash .. ":1:close"
		if type(C.manager) == "table" then      -- ajout local
			rows ..= at.mgr and ("|#Renvoyer le gerant (" .. MGR_RANKS[mgr_rank(at)] .. " " .. C.manager.cut[mgr_rank(at)] .. "%):0:1:mgr")
				or ("|#Engager un gerant (" .. C.manager.cut[1] .. "%):0:1:mgr")
		end
		for b, u in { { 1, "8 gars dans l'equipe:", C.upgrades.men, "upa" }, { 2, "Meilleures armes:", C.upgrades.guns, "upb" },
			{ 4, "Gilets pour l'equipe:", C.upgrades.armour, "upc" } } do
			if (at.up // u[1]) % 2 == 0 then
				rows ..= "|#" .. u[2] .. u[3] .. ":1:" .. u[4]
			end
		end
	elseif #CORNERS < 10 and corner_max() > 0 then   -- set 87: the first only
		rows = "|#Equipe de coin ici:" .. C.fee .. ":1:hire"
	end
	if at == nil and owed() > 0 then
		local all = owed()
		rows ..= "|#Encaisser a distance:" .. all - math.floor(all * (C.remote_cut or 10) / 100 + 0.5) .. ":1:remote"
	end
	for i, c in CORNERS do
		if c ~= at then
			rows ..= "|#Coin " .. i .. ", " .. c.sum .. " g:" .. c.cash .. ":1:corner"
		end
	end
	if GUARD.n > 0 then
		rows ..= "|Renvoyer les gardes:0:1:guards"
	end
	return rows
end

-- The cash for the crew went: they work the spot you stood on when you asked.
local function corner_hired(p)
	local c = corner_new(p.x, p.y, p.z, 0, "")
	c.near, CORNER.at = true, c
	corner_save()
	corner_mark(c, true)
	say("Payé $" .. p.price .. " : une équipe tient ce coin. Fournis-la depuis l'appli ici ; elle garde " .. CONFIG.corner.cut .. "%.")
end

-- The crew is paid off: what they hold comes back to you (drug_dealer.luau puts it in your stash).
local function corner_closed(c, lost)
	for i, n in c.stock do
		if n > 0 and not lost then
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. CORNER_DRUGS[i])
		end
	end
	corner_mark(c, false)
	if c.crew then      -- set 98: its people go (the others keep theirs)
		corner_crew(0, c, false)
	end
	table.remove(CORNERS, table.find(CORNERS, c))
	CORNER.at, CORNER.close = nil, 0
	corner_save()
	say(lost or "Le coin est fermé. Ce que l'équipe avait encore est de retour sur toi.")
end
pcall(vise.events.on, "drug_corner", function(text)
	if type(text) == "string" and #CORNER.notes < 20 then
		table.insert(CORNER.notes, text)
	end
end)
corner_load()

-- ---- Set 68: kitchen raids, and ways to cool off ------------------------------------------
-- What drug_dealer.luau says is noted here: your heat and whether the lawyer is paid ("H|"),
-- whether you are in a kitchen and how much is stashed ("K|"); and whether you deal ("D|").
local COOL = { known = false, v = 0, t = 1, lawyer = false, here = false, kept = 0, duty = false,
	raid = 0, raid_next = 0, check = 0, rows = "", hint = 0, plants = 0 }
local pay = nil     -- a payment under way: { what, price, before, wait }
-- Set 210, fronting: owed (dollars, the fee in it), base (the drugs' price), id and name (the
-- plug you owe), age (game minutes since the first front), last (the clock at the last look),
-- warned (0, 1, 2 his warnings; 3 the deadline was told), next (the age of his men's next
-- move), turn (how many moves), hit (the age the shooters' car set out, while it is out),
-- lost ("killed": drug_dealer.luau said so), held (what the drugs on you would bring, and
-- before they went), note (answers kept for the tick). Saved as "front".
local FRONT = { owed = 0, base = 0, id = "", name = "", age = 0, last = nil, warned = 0, next = 0, turn = 0, hit = nil,
	lost = nil, held = 0, was = 0, note = nil, ended = nil, news = true, unsaved = 0, sent = "" }
pcall(vise.events.on, "drug_grow_n", function(text)      -- set 135: weed plants growing at your kitchens
	COOL.plants = tonumber(text) or 0
end)
pcall(vise.events.on, "drug_state", function(text)
	if type(text) ~= "string" then
		return
	end
	local kind = string.sub(text, 1, 2)
	if kind == "H|" then
		local v, t, law = string.match(text, "^H|(%d+)|(%d)|[^|]*|?(%d?)")
		if v ~= nil then
			COOL.known, COOL.v, COOL.t, COOL.lawyer = true, tonumber(v), tonumber(t), law == "1"
		end
	elseif kind == "K|" then
		local here, list, house = string.match(text, "^K|(%d)|%d+|[^|]*|([^|]*)|?(%d*)")
		if here ~= nil and house ~= "" then
			COOL.here = false       -- set 121: in a trap house: its stash is not the kitchens'
		elseif here ~= nil then
			local sum = 0
			for n in string.gmatch(list, "%d+") do
				sum += tonumber(n)
			end
			COOL.here, COOL.kept = here == "1", sum
		end
	elseif kind == "D|" then
		local duty = string.sub(text, 3, 3) == "1"
		if COOL.duty and not duty and COOL.t >= 2 and COOL.hint == 0 then
			COOL.hint = 1       -- said from the tick
		end
		COOL.duty = duty
	end
end)

-- ---- Ajout local : ton dossier de police (0 à 100), sur la page principale de l'appli ----------
-- pts : le dossier ; act, raids, wit : ce que la police sait (activité, descentes et arrestations,
-- témoins) ; warrant : le mandat d'arrêt, levé seulement par l'avocat du mandat. Sauvé : "dossier".
local DOS = { pts = 0, act = 0, raids = 0, wit = 0, warrant = false, last = 0, fade = 0,
	witness = nil, who = "", bribe_next = 0, heat = nil, stars = 0, lost_at = nil,
	zx = nil, zy = nil, zz = nil, zj = nil, zc = nil, wc = nil, inside = false, ring = 0, look = 0 }
-- Les régions de police du jeu (LAW::_GET_JURISDICTION_AT_COORDS ; relevées par Cops Control Overhaul).
local DOS_AREA = {
	[0x53D45990] = "Vice City", [0xDB11C23A] = "Vice Beach", [0x47BB00B2] = "Vice Beach", [0x9AAAA694] = "Vice Beach",
	[0xDAD12E19] = "la périphérie de Vice City", [0xDA5E32BB] = "la périphérie de Vice City",
	[0x57F0D646] = "Hamlet", [0x8DFE5035] = "Hamlet", [0x439D2706] = "Key Lento", [0x73D3DF94] = "Ambrosia",
	[0x93F4EB89] = "Port Gellhorn", [0x14B57221] = "Capri",
	[0x0812EE80] = "Kelly County", [0x821D7253] = "Kelly County", [0x95A35AF4] = "Kelly County",
	[0x78A5CFCD] = "Leonard County", [0x593A247C] = "Leonard County", [0x4D3B385A] = "Leonard County", [0x4F04612E] = "Leonard County",
	[0x3241908D] = "Lummox County", [0x85B035DD] = "Lummox County", [0x1D77E76C] = "Lummox County",
	[0x6ECDB4D4] = "Mariana County", [0xC327C530] = "Mariana County", [0xFF5B0FFF] = "Mariana County",
}
local function dos_jur(x, y, z)
	local ok, j = pcall(N, "LAW::_GET_JURISDICTION_AT_COORDS", "v3->u32", x, y, z)
	return ok and type(j) == "number" and j ~= 0 and j or nil
end
-- Les voitures de police à moins de 80 m qui te prennent en chasse allument gyrophares et sirène
-- (la recherche des véhicules proches vient de drug_descente.luau, la reconnaissance d'une voiture de
-- police de Real Garages).
local DOS_NONE = string.rep("\0", 16)
local function dos_lights()
	if not have_pos then
		return
	end
	local ok, set = pcall(N, "ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if not ok or type(set) ~= "number" or set < 0 then
		return
	end
	local ok2, n = pcall(N, "ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", px, py, pz, 80.0, set, 2)
	if ok2 and type(n) == "number" then
		for i = 0, math.min(n, 40) - 1 do
			local ok3, item = pcall(N, "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, set)
			if ok3 and type(item) == "number" then
				local ok4, v = pcall(N, "MISC::_GET_VEHICLE_FROM_INDEXED_ITEM", "i32->h", item)
				if ok4 and type(v) == "string" and v ~= DOS_NONE then
					local okl, law = pcall(N, "VEHICLE::_IS_LAW_ENFORCEMENT_VEHICLE", "h->b", v)
					local oks, on = pcall(N, "VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", v)
					if okl and law == true and oks and on == false then
						pcall(N, "VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", v, true)
						pcall(N, "VEHICLE::SET_VEHICLE_SIREN", "h,b->", v, true)
					end
				end
			end
		end
	end
	pcall(N, "ITEMSETS::DESTROY_ITEMSET", "i32->", set)
end
local function dos_region(j)       -- le nom de la région, ou son numéro si elle n'est pas connue
	return j ~= nil and (DOS_AREA[j] or tostring(j)) or nil
end
-- Le cercle rouge du mandat sur la carte (comme les territoires disputés de drug_ui.luau).
local function dos_ring_drop()
	if DOS.blip ~= nil then
		local b = buffer.fromstring(string.pack("<i4", DOS.blip))
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then      -- le plugin l'enlève
			vise.log("drug_dealer: UNBL " .. DOS.blip)
		end
	end
	DOS.blip = nil
end
-- La région sur la carte : le jeu n'en donne pas le contour, alors on la mesure (sa carte de police
-- lue tous les `step` m autour du coin, quelques points par image) ; le cercle rouge a son centre et sa surface.
local function dos_scan_start()
	DOS.scan = { i = 0, n = 41, step = 300, sx = 0, sy = 0, cnt = 0 }
	DOS.rx, DOS.ry, DOS.rr = nil, nil, nil
end
local function dos_scan()
	local S = DOS.scan
	if S == nil or DOS.zx == nil or DOS.zj == nil then
		return
	end
	local want = dos_region(DOS.zj)
	for _ = 1, 30 do
		if S.i >= S.n * S.n then
			if S.cnt > 0 then
				DOS.rx, DOS.ry = S.sx / S.cnt, S.sy / S.cnt
				DOS.rr = math.clamp(math.sqrt(S.cnt * S.step * S.step / math.pi), 300, 7000)
				vise.log(TAG .. string.format("dossier: region %s measured, %d points, circle %.0f m at %.0f %.0f", want, S.cnt, DOS.rr, DOS.rx, DOS.ry))
			end
			DOS.scan = nil
			dos_ring_drop()      -- redessiné à sa taille
			DOS.ring = 0
			return
		end
		local gx, gy = S.i % S.n, S.i // S.n
		local x = DOS.zx + (gx - (S.n - 1) / 2) * S.step
		local y = DOS.zy + (gy - (S.n - 1) / 2) * S.step
		if dos_region(dos_jur(x, y, DOS.zz)) == want then
			S.sx += x
			S.sy += y
			S.cnt += 1
		end
		S.i += 1
	end
end
local function dos_ring(radius)
	if DOS.blip ~= nil then
		local ok, there = pcall(N, "MAP::DOES_BLIP_EXIST", "i32->b", DOS.blip)
		if ok and there ~= false then
			return
		end
		DOS.blip = nil      -- le jeu l'a enlevé (à ta mort par exemple) : refait
	end
	local cx, cy = DOS.rx or DOS.zx, DOS.ry or DOS.zy
	radius = DOS.rr or radius
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_RADIUS", "u32,v3,f32,b->i32", vise.joaat("blip_style_radius_flash"), cx, cy, DOS.zz, radius, false)
	if ok and type(id) == "number" and id ~= 0 then
		DOS.blip = id
		pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat("blip_modifier_enemy"))
		pcall(N, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", id, true, vise.joaat("color_red"))
	end
end
pcall(vise.on_unload, dos_ring_drop)
local DOS_NAME = { "aucun", "surveille", "enquete", "mandat d'arret" }
local DOS_SAY = { "plus rien", "surveillé", "en enquête", "mandat d'arrêt" }      -- pour les messages
local function dos_save()
	pcall(CONFIG.sv_set, "dossier", string.format("%.1f,%.1f,%.1f,%.1f,%d", DOS.pts, DOS.act, DOS.raids, DOS.wit, DOS.warrant and 1 or 0)
		.. (DOS.zx ~= nil and string.format(",%.1f,%.1f,%.1f,%d", DOS.zx, DOS.zy or 0, DOS.zz or 0, DOS.zj or 0) or ""))
end
do
	local ok, v = pcall(CONFIG.sv_get, "dossier")
	if ok and type(v) == "string" then
		local t = {}
		for n in string.gmatch(v, "-?[%d%.]+") do
			table.insert(t, tonumber(n) or 0)
		end
		DOS.pts, DOS.act, DOS.raids, DOS.wit = t[1] or 0, t[2] or 0, t[3] or 0, t[4] or 0
		DOS.warrant = t[5] == 1
		if t[8] ~= nil then      -- la zone rouge du mandat
			DOS.zx, DOS.zy, DOS.zz = t[6], t[7], t[8]
			DOS.zj = (t[9] or 0) ~= 0 and t[9] or nil
		end
	end
end
local function dos_level()
	local D = CONFIG.dossier
	if type(D) ~= "table" then
		return 1
	elseif DOS.warrant then
		return 4
	end
	return DOS.pts >= D.levels[3] and 4 or DOS.pts >= D.levels[2] and 3 or DOS.pts >= D.levels[1] and 2 or 1
end
-- Des points au dossier ; kind : "act", "raids" ou "wit" ; c : le coin en cause, s'il y en a un.
local function dos_add(n, kind, why, c)
	local D = CONFIG.dossier
	if type(D) ~= "table" or n <= 0 then
		return
	end
	local before = dos_level()
	DOS.pts = math.min(100, DOS.pts + n)
	DOS[kind] = (DOS[kind] or 0) + n
	DOS.last, DOS.fade = tick, 0
	if c ~= nil then
		DOS.zc = c
	end
	vise.log(TAG .. string.format("dossier: +%.1f (%s): now %.1f", n, tostring(why), DOS.pts))
	local now = dos_level()
	if now == 4 and not DOS.warrant then
		-- la zone rouge : le coin en cause, sinon le plus chaud de tes coins, sinon là où tu es
		local z = (DOS.zc ~= nil and table.find(CORNERS, DOS.zc)) and DOS.zc or nil
		for _, o in CORNERS do
			if z == nil or o.info > z.info and z ~= DOS.zc then
				z = o
			end
		end
		if z ~= nil then
			DOS.zx, DOS.zy, DOS.zz = z.x, z.y, z.z
		else
			DOS.zx, DOS.zy, DOS.zz = px, py, pz
		end
		DOS.warrant, DOS.lost_at, DOS.inside = true, nil, false
		DOS.zj = dos_jur(DOS.zx, DOS.zy, DOS.zz)
		dos_scan_start()
		say("MANDAT D'ARRÊT : la police a assez sur toi. Toute la région " .. (DOS.zj ~= nil and ("de " .. dos_region(DOS.zj)) or "autour de ton coin")
			.. " est en alerte (le grand cercle rouge sur la carte) : tant que tu n'as pas payé l'avocat du mandat ($" .. D.warrant_lawyer .. "), la police t'y reconnaît.")
	elseif now > before and now == 3 then
		say("Ton dossier de police passe en enquête : les versements de tes gérants sur BuckMe sont surveillés.")
	elseif now > before and now == 2 then
		say("La police a ouvert un dossier sur toi : tu es surveillé. Tes coins vont chauffer plus vite.")
	end
	dos_save()
end
-- Un de tes gars arrêté : il peut parler, sauf si tu le fais taire à temps.
local function dos_witness(who, chance, c)
	local D = CONFIG.dossier
	if type(D) ~= "table" or DOS.witness ~= nil or math.random(100) > chance then
		return
	end
	DOS.witness, DOS.who, DOS.wc = tick + D.witness_minutes * 60 * 43, who, c
	say(who .. " risque de parler à la police. Tu as " .. D.witness_minutes .. " min pour le faire taire ($" .. D.shush
		.. ", page principale de l'appli).")
end
local function dos_step(ped)
	local D = CONFIG.dossier
	if type(D) ~= "table" then
		return
	end
	if COOL.known then      -- la pression gagnée (ventes, bagarres...) remplit le dossier, un peu
		if DOS.heat ~= nil and COOL.v > DOS.heat then
			dos_add((COOL.v - DOS.heat) * D.act_rate, "act", "pressure")
		end
		DOS.heat = COOL.v
	end
	local stars = CORNER.stars or 0
	if stars > 0 and DOS.stars == 0 and not DOS.warrant then
		dos_add(D.stars, "act", "wanted")
	end
	DOS.stars = stars
	if DOS.witness ~= nil and tick >= DOS.witness then
		DOS.witness = nil
		say(DOS.who .. " a parlé à la police : ton dossier s'alourdit.")
		dos_add(D.witness, "wit", "a witness talked", DOS.wc)
	end
	if DOS.warrant and DOS.zx == nil and have_pos then      -- un mandat sans zone (ancienne sauvegarde) : ton coin le plus chaud
		local z = nil
		for _, o in CORNERS do
			if z == nil or o.info > z.info then
				z = o
			end
		end
		DOS.zx, DOS.zy, DOS.zz = z ~= nil and z.x or px, z ~= nil and z.y or py, z ~= nil and z.z or pz
		DOS.zj = dos_jur(DOS.zx, DOS.zy, DOS.zz)
		dos_save()
	end
	if DOS.warrant and DOS.zx ~= nil then      -- le mandat : la zone rouge, en alerte jusqu'à l'avocat du mandat
		if DOS.rr == nil and DOS.scan == nil and DOS.zj ~= nil then      -- la région pas encore mesurée (après un chargement)
			dos_scan_start()
		end
		if tick >= DOS.ring and DOS.scan == nil then      -- le cercle rouge, refait si le jeu l'a enlevé
			DOS.ring = tick + 10 * 43
			dos_ring(D.warrant_radius)
		end
		if DOS.zj == nil and tick >= DOS.look then      -- la région du coin (le jeu n'avait peut-être pas fini de charger)
			DOS.look = tick + 10 * 43
			DOS.zj = dos_jur(DOS.zx, DOS.zy, DOS.zz)
			if DOS.zj ~= nil then
				dos_save()
			end
		end
		local inside = false
		if have_pos and DOS.zj ~= nil then      -- toute la région de police du coin
			inside = dos_region(dos_jur(px, py, pz)) == dos_region(DOS.zj)
		elseif have_pos then      -- la région inconnue : le cercle autour du coin
			inside = (px - DOS.zx) ^ 2 + (py - DOS.zy) ^ 2 < D.warrant_radius ^ 2
		end
		if inside and not DOS.inside then
			say("Tu entres dans la zone rouge" .. (DOS.zj ~= nil and (" (" .. dos_region(DOS.zj) .. ")") or "") .. " : la police y a ton signalement.")
			DOS.lost_at = tick + 5 * 43
		elseif not inside and DOS.inside then
			say("Tu sors de la zone rouge.")
		end
		DOS.inside = inside
		if DOS.hold ~= nil and tick >= DOS.hold.t then      -- les étoiles n'ont pas tenu (le jeu les enlève quand
			DOS.hold.t = tick + 3 * 43      -- aucun policier ne te voit) : redemandées, comme Cops Control Overhaul
			if stars == 0 and inside and DOS.hold.tries < 3 and tick < DOS.hold.stop then
				DOS.hold.tries += 1
				pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, D.warrant_stars)
				vise.log(TAG .. "dossier: the stars did not hold, asked again (" .. DOS.hold.tries .. ")")
				stars = D.warrant_stars
			elseif tick >= DOS.hold.stop or not inside then
				DOS.hold = nil
			end
		end
		if stars > 0 and tick % (2 * 43) < 43 then      -- tous les 2 s : gyrophares des voitures qui te suivent
			dos_lights()
		end
		if not inside or stars > 0 then
			if stars > 0 then
				DOS.lost_at = nil
			end
		elseif DOS.lost_at == nil then      -- tu les as semés mais tu es encore dans la zone
			DOS.lost_at = tick + 45 * 43
		elseif tick >= DOS.lost_at then
			DOS.lost_at = nil
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, D.warrant_stars)
			DOS.hold = { t = tick + 2 * 43, stop = tick + 20 * 43, tries = 0 }
			vise.log(TAG .. "dossier: warrant, spotted in the red zone")
			say("Une patrouille t'a reconnu dans la zone rouge !")
		end
		return
	end
	if DOS.pts > 0 and tick - DOS.last >= D.quiet * 60 * 43 then      -- profil bas : il retombe
		if DOS.fade == 0 then
			DOS.fade = tick + D.fade * 60 * 43
		elseif tick >= DOS.fade then
			local before = dos_level()
			DOS.pts = math.max(0, DOS.pts - 1)
			DOS.fade = tick + D.fade * 60 * 43
			if dos_level() < before then
				say("Ton dossier de police retombe : " .. DOS_SAY[dos_level()] .. ".")
			end
			dos_save()
		end
	end
end
local function dos_rows()
	local D = CONFIG.dossier
	if type(D) ~= "table" then
		return ""
	end
	local lvl = dos_level()
	local rows = "|Mon dossier, " .. (DOS.warrant and DOS.inside and "zone rouge, recherche" or DOS.warrant and DOS.zj ~= nil and ("mandat, " .. string.gsub(dos_region(DOS.zj), "[:|]", "")) or DOS_NAME[lvl]) .. ":" .. math.floor(DOS.pts) .. ":4:none"
		.. "|Police, activite " .. math.floor(DOS.act) .. " descentes " .. math.floor(DOS.raids) .. " temoins " .. math.floor(DOS.wit) .. ":0:6:none"
	if D.test then      -- les commandes de test
		rows ..= "|Test, dossier +20:0:7:xdos|Test, mandat d'arret:0:7:xwar|Test, temoin:0:7:xwit|Test, tout effacer:0:7:xclr"
			.. "|Test, gerants en route:0:7:xgo|Test, gerants +10 missions:0:7:xxp|Test, gerants reperent la police:0:7:xspot"
			.. "|Test, gerant arrete:0:7:xbust"
	end
	if DOS.witness ~= nil then
		rows ..= "|Faire taire, " .. string.gsub(DOS.who, "[:|]", "") .. " (" .. math.max(1, math.ceil((DOS.witness - tick) / (60 * 43))) .. " min):" .. D.shush .. ":1:shush"
	end
	if DOS.warrant then
		rows ..= "|Avocat, lever le mandat:" .. D.warrant_lawyer .. ":1:warrant"
	else
		if DOS.pts >= 1 then
			local floor_at = lvl >= 2 and D.levels[lvl - 1] or 0
			local quiet = math.max(0, D.quiet * 60 * 43 - (tick - DOS.last)) / (60 * 43)
			local mins = math.ceil(quiet + (math.floor(DOS.pts) - floor_at + (lvl >= 2 and 1 or 0)) * D.fade)
			rows ..= "|" .. (lvl >= 2 and "Retombe d'un niveau dans" or "Efface dans") .. ":" .. mins .. ":5:none"
		end
		if DOS.pts >= 10 then
			rows ..= "|Corrompre un flic:" .. D.bribe .. (tick >= DOS.bribe_next and ":1:bribe" or ":0:bribe")
		end
	end
	return rows
end
-- L'appli : "shush" (faire taire un témoin), "bribe" (corrompre un flic), "warrant" (l'avocat du mandat).
local function dos_ask(act)
	local D = CONFIG.dossier
	if act == "shush" and DOS.witness == nil then
		say("Plus personne ne menace de parler.")
		return nil
	elseif act == "bribe" and DOS.warrant then
		say("Un flic ne peut rien contre un mandat d'arrêt : il faut l'avocat du mandat.")
		return nil
	elseif act == "bribe" and tick < DOS.bribe_next then
		say("Tu viens déjà de graisser une patte. Attends un peu avant de recommencer.")
		return nil
	elseif act == "warrant" and not DOS.warrant then
		say("Il n'y a pas de mandat d'arrêt contre toi.")
		return nil
	end
	return act == "shush" and D.shush or act == "bribe" and D.bribe or D.warrant_lawyer
end
local function dos_paid(what, price)
	local D = CONFIG.dossier
	if what == "shush" then
		say("Payé $" .. price .. " : " .. (DOS.who ~= "" and DOS.who or "ton gars") .. " ne dira rien.")
		DOS.witness = nil
	elseif what == "bribe" then
		DOS.bribe_next = tick + D.bribe_gap * 60 * 43
		if math.random(100) <= D.bribe_fail then
			say("Payé $" .. price .. ", mais le flic a tout signalé : ton dossier s'alourdit.")
			dos_add(D.bribe_back, "act", "a bribe went wrong")
		else
			DOS.pts = math.max(0, DOS.pts - D.bribe_off)
			dos_save()
			say("Payé $" .. price .. " : un flic a fait disparaître une partie de ton dossier. Il est maintenant : " .. DOS_SAY[dos_level()] .. ".")
		end
	elseif what == "warrant" then
		DOS.warrant, DOS.lost_at, DOS.inside = false, nil, false
		dos_ring_drop()
		DOS.scan, DOS.rx, DOS.ry, DOS.rr = nil, nil, nil, nil
		DOS.zx, DOS.zy, DOS.zz, DOS.zj = nil, nil, nil, nil      -- la zone rouge s'efface d'elle-même (plus redessinée)
		DOS.pts = math.min(DOS.pts, D.warrant_after)
		DOS.last, DOS.fade = tick, 0
		dos_save()
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, 0)
		end
		say("Payé $" .. price .. " : ton avocat a fait lever le mandat d'arrêt. La zone rouge est levée, mais ton dossier reste ouvert : "
			.. DOS_SAY[dos_level()] .. ".")
	end
end

-- The app's rows for cooling off: "C|<name>:<dollars>:<can be had now 0/1>:<word>|...".
-- Set 84, rival corners (drug_dropoff.luau): its rows for the app; one taken over is yours.
local RIVAL
pcall(vise.events.on, "drug_rival", function(t)
	local w, x, y, z, cash, stock = string.match(tostring(t), "^(%a+)|(.-)|(.-)|(.-)|(%d+)|(.*)$")
	if t == "?" then
		corner_save()
	elseif not w then
		RIVAL = t
	elseif w == "lose" then     -- set 86: the gang (z) took it back
		for _, c in CORNERS do
			if (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
				corner_closed(c, "Les " .. z .. " ont repris le coin. Ce que ton équipe avait est à eux.")
				break
			end
		end
	elseif corner_max() == 0 then      -- set 148 ("make getting corners unlocked at a level aswell")
		say("Les coins se débloquent au niveau Grossiste ($25,000 gagnés).")
	else        -- set 98: as many as you take
		corner_mark(corner_new(tonumber(x), tonumber(y), tonumber(z), tonumber(cash), stock), true)
		corner_save()
		pcall(vise.events.emit, "drug_rival_took", "1")
	end
end)
pcall(vise.events.on, "drug_set", function(text)      -- version française : « Cash vers BuckMe » (Réglages)
	local v = string.match(tostring(text), "^bank|(%d)")
	if v ~= nil then
		COOL.bank = v == "1"
	end
end)
pcall(vise.events.on, "drug_trap_rows", function(t)     -- set 121: drug_trap.luau's rows (page SPOTS)
	COOL.trap = tostring(t)
end)
pcall(vise.events.on, "drug_work_rows", function(t)     -- set 148: drug_cook.luau's hiring rows (page SPOTS)
	COOL.work = tostring(t)
end)
local function cool_rows()
	local C = CONFIG.cool
	-- Set 148: below the corner level, TURF WARS says when corners unlock. Set 177: the gang wars'
	-- rows (lib\drug_turf.luau) are there at any level.
	local rival = (corner_max() > 0 and "" or ("|#Coins, des Grossiste:" .. CONFIG.corner.fee .. ":0:none")) .. (RIVAL or "")
	local rows = dos_rows() .. (FRONT.owed > 0 and ("|Dette, " .. string.gsub(FRONT.name, "[:|]", "") .. ":" .. FRONT.owed .. ":0:none") or "")
		.. corner_rows() .. rival .. (COOL.trap or "") .. (COOL.plugs or "") .. (COOL.work or "") .. (COOL.bank and ("|Cash vers BuckMe:" .. ASIDE + WAL .. (ASIDE + WAL > 0 and ":1:aside" or ":0:aside")) or "")
	if type(C) ~= "table" or not COOL.known then
		return "C|" .. rows
	end
	return "C|Avocat anti-pression:" .. C.lawyer .. ((COOL.lawyer and COOL.v < 1) and ":0:lawyer" or ":1:lawyer") .. rows
end

-- Set 182: drug_plugs.luau says which plug stands where you are:
-- "id|name|x|y|z|heading|model|car 0/1|price %|daily %|sells (,1,4,) or *|tier|open 0/1",
-- and sends its rows for the app's SPOTS page.
local plug_next = nil
pcall(vise.events.on, "drug_plug_at", function(text)
	plug_next = tostring(text)
end)
pcall(vise.events.on, "drug_plug_home", function()      -- back to the starter
	plug_next = table.concat({ "a", "Le Fournisseur", home_x, home_y, home_z, home_h, CONFIG.ped_model, "1", 100, 100, "*", 1, "1" }, "|")
end)
pcall(vise.events.on, "drug_plugs_rows", function(t)
	COOL.plugs = tostring(t)
	stock_news = true
end)
local function plug_switch()
	local p = string.split(plug_next, "|")
	plug_next = nil
	local x, y, z = tonumber(p[3]), tonumber(p[4]), tonumber(p[5])
	if #p < 13 or x == nil or y == nil or z == nil or op ~= nil then
		return
	end
	local same = p[1] == PLUG.id and math.abs(x - plug_x) < 0.5 and math.abs(y - plug_y) < 0.5
	local was_open = PLUG.open
	left_by[PLUG.id] = table.clone(left)
	PLUG = { id = p[1], name = p[2], model = p[7] ~= "" and p[7] or nil, car = p[8] == "1", price = tonumber(p[9]) or 100,
		daily = tonumber(p[10]) or 100, sells = p[11] ~= "*" and p[11] or nil, tier = tonumber(p[12]) or 1, open = p[13] == "1" }
	if same and was_open == PLUG.open then
		stock_news = true      -- (a price that changed, his hours)
		return
	end
	plug_x, plug_y, plug_z, plug_h = x, y, z, tonumber(p[6]) or 0
	if left_by[PLUG.id] ~= nil then
		left = left_by[PLUG.id]
	else
		restock()
		local ok, t = pcall(CONFIG.sv_get, PLUG.id == "a" and "stock" or "stock_" .. PLUG.id)
		local d, list = string.match(tostring(t), "^(%d+):(.*)$")
		if PLUG.id == "a" then
			local _, dd = pcall(CONFIG.sv_get, "day")
			d, list = tostring(dd), ok and t or nil
		end
		if tonumber(d) == day and type(list) == "string" then
			local k = 0
			for n in string.gmatch(list, "%d+") do
				k += 1
				if left[k] ~= nil then
					left[k] = math.min(left[k], tonumber(n) or 0)
				end
			end
		end
	end
	near, far_m, dirty, stock_news = false, -1, true, true
	if CONFIG.spawn_ped then
		vise.log(PED_REQUEST .. "D")
		vise.log(PED_REQUEST .. "T " .. string.sub(PLUG.name, 1, 14))
		ped_at = tick + 20
	end
	vise.log(TAG .. "now at " .. PLUG.name .. string.format(" (%.0f %.0f), ", plug_x, plug_y) .. (PLUG.open and "open" or "closed"))
end

-- The screen: drug_ui.luau and drug_menu.luau show what "drug_state" says, the menu sends
-- what you picked as "drug_cmd", and a screen script that has just loaded asks for everything.
pcall(vise.events.on, "drug_cmd", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "p|" then
		want = text
	end
end)
pcall(vise.events.on, "drug_ui", function(text)
	if type(text) == "string" and string.sub(text, 1, 3) == "ask" then
		dirty, stock_news = true, true
		FRONT.news = true
	end
end)
pcall(vise.events.on, "drug_cash_busy", function(text)
	cash_busy = text == "1" and tick + 300 or 0
end)
pcall(vise.events.on, "drug_aside_now", function(text)
	-- set 116 ("now i dont even see the option to pay my money into buckme"): "<put aside>|<wallet>";
	-- the row stays, for the wallet's cash too
	local a, w = string.match(tostring(text), "^(%d+)|?(%d*)")
	local n, m = tonumber(a) or 0, tonumber(w) or WAL
	if n ~= ASIDE or m ~= WAL then
		ASIDE, WAL, stock_news = n, m, true
	end
end)

-- "P|<has a spot 0/1>|<you are with him 0/1>|<metres away>|<compass 1-8>|<buying is by locking on 0/1>|
-- <the route to him is on 0/1>" and
-- "S|Weed:81:5,Purple Drank:27:3,..." (name, price, how many left today).
local function tell()
	if dirty then
		dirty = false
		-- (2 for "has a spot": the mod's fixed one, which the app cannot move)
		pcall(vise.events.emit, "drug_state", "P|" .. (placed and (CONFIG.home_fixed and CONFIG.home ~= "" and "2|" or "1|") or "0|")
			.. (near and "1|" or "0|")
			.. math.max(0, far_m) * 10 .. "|" .. math.max(1, far_dir) .. (lock and "|1" or "|0") .. (route and "|1" or "|0"))
	end
	if stock_news then
		stock_news = false
		local parts = table.create(#STOCK)
		for i, item in STOCK do      -- set 182: price 0 = he does not sell it (the app leaves it out)
			parts[i] = item.name .. ":" .. (sold_here(i) and price_of(i) or 0) .. ":" .. left[i]
		end
		pcall(vise.events.emit, "drug_state", "S|@" .. PLUG.name .. "," .. table.concat(parts, ","))
		COOL.rows = cool_rows()
		pcall(vise.events.emit, "drug_state", COOL.rows)
		FRONT.news = true
	end
	if FRONT.news then
		FRONT.news = false
		pcall(vise.events.emit, "drug_state", FRONT.state())
	end
end

-- Your reputation changed (or was told for the first time): the Plug carries more, from
-- today on.
local function read_rep(text)
	local t = tonumber(text)
	local now = t ~= nil and STOCK_TIMES[t] or nil
	rep_known = true
	local C = CONFIG.corner
	if now ~= nil and type(C) == "table" then
		CORNER.tier = t
	end
	if now == nil or now == times then
		return
	end
	for i, item in STOCK do
		left[i] = math.max(0, left[i] + item.daily * (now - times))
	end
	local more = now > times
	times = now
	pcall(CONFIG.sv_set, "tier", t)
	save_stock()
	-- (set 148: what a new level unlocks is said once, by drug_orders.luau)
end

-- ---- Reading the game ---------------------------------------------------------------
local function inventory_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	-- The player's inventory number is a large negative one; only -1 and 0 mean "none".
	if ok and type(inv) == "number" and inv ~= -1 and inv ~= 0 then
		return inv
	end
	return nil
end

local function quantity(inv, hash)
	local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, hash, false)
	if ok and type(n) == "number" and n > 0 and n < 1000000 then
		return n
	end
	return 0
end

local function clock(name)
	local ok, n = pcall(N, "CLOCK::" .. name, "->i32")
	if ok and type(n) == "number" and n >= 0 then
		return n
	end
	return nil
end

-- A number that changes when the in-game date does; nil while the clock cannot be read.
local function today()
	local y, m, d = clock("GET_CLOCK_YEAR"), clock("GET_CLOCK_MONTH"), clock("GET_CLOCK_DAY_OF_MONTH")
	if y == nil or m == nil or d == nil then
		return nil
	end
	return y * 10000 + m * 100 + d
end

-- Set 100: once an in-game day, each corner's protection money goes into its cash (collect it
-- from the app); more where your corners are next to each other.
local function protection()
	local C = CONFIG.corner
	if type(C) ~= "table" or day == -1 or CORNER.day == day then
		return
	end
	local first = CORNER.day == nil
	CORNER.day = day
	local n = 0
	for _, c in CORNERS do
		local m = C.protection
		for _, o in CORNERS do
			m += (o ~= c and (o.x - c.x) ^ 2 + (o.y - c.y) ^ 2 < C.near ^ 2) and C.neighbour or 0
		end
		c.cash += first and 0 or m
		n += first and 0 or m
	end
	corner_save()
	if n > 0 then
		say("Argent de la protection : tes coins (" .. #CORNERS .. ") ont pris $" .. n
			.. " aujourd'hui. Encaisse dans l'appli (ZONES).")
	end
end

local function check_day()
	local now = today()
	if now ~= nil and now ~= day then
		local first = day == -1
		day = now
		left_by = {}       -- set 182: every plug restocks
		restock()
		save_stock()
		if not first then
			say("Nouveau jour : le Fournisseur s'est réapprovisionné.")
		end
	end
	protection()
end

local function update_position(ped)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	local readable = ok and type(x) == "number" and type(y) == "number" and type(z) == "number"
	have_pos = readable
	if not have_pos then
		return
	end
	px, py, pz = x, y, z
	local inside = false
	if placed then
		local dx, dy, dz = plug_x - px, plug_y - py, plug_z - pz
		local d2 = dx * dx + dy * dy + dz * dz
		inside = d2 <= CONFIG.range * CONFIG.range
		-- For the "how far, which way" line: x runs east, y runs north.
		local m = math.floor(math.sqrt(d2) / 10)
		local dir = math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1
		if m ~= far_m or dir ~= far_dir then
			far_m, far_dir, dirty = m, dir, true
		end
	end
	if inside ~= near then
		near, dirty = inside, true
	end
end

-- Asks the helper plugin to stand the Plug's ped at his spot, and his car behind him. It does
-- nothing if they are there.
local function ask_for_ped()
	if CONFIG.spawn_ped and placed and PLUG.open then
		vise.log(PED_REQUEST .. string.format("S %.2f %.2f %.2f %.1f ", plug_x, plug_y, plug_z, plug_h) .. (PLUG.model or CONFIG.ped_model))
		if CONFIG.car and PLUG.car then
			vise.log(PED_REQUEST .. string.format("C %s %.1f %d", CONFIG.car_model, CONFIG.car_back, CONFIG.car_door))
		end
	end
end

-- Set 218 ("the plug just walked off", "thats not supposed to happen"; the log: you had two,
-- then three stars as he went): he was only told to stand still, so trouble around him sent him
-- off, and the plugin puts him at his spot only while he has no body at all. Every two seconds
-- while you are within sight of his spot: the nearest person there with his model is him, and
-- what goes on around him no longer moves him (the game's own blocking of events). Once he
-- has been seen that way and then nobody of his model is there for ten seconds (no purchase
-- or hand-over under way), his body is asked for anew at the spot; 45 seconds between two.
-- (PLUG is a new table whenever you go to another plug: this is kept apart from it.)
local function plug_stay(ped)
	local K = CONFIG.keep
	if K == nil then
		K = { gone = 0, last = -100000, hold = 0, calm = nil, seen = false, fights = 0 }
		CONFIG.keep = K
	end
	if op ~= nil or pay ~= nil then
		K.hold = tick + 600
	end
	if not (CONFIG.spawn_ped and placed and PLUG.open and have_pos) then
		return
	end
	local dx, dy = plug_x - px, plug_y - py
	local slow = tick % 60 == 33
	-- Set 221 ("stop plugs from getting aggro after dealing": the Plug himself, with his fists):
	-- blocking his events did not keep him out of a fight with you. Three times a second while
	-- you are within CONFIG.calm_range m of his spot: is he in a fight with you, or in a fist
	-- fight at all? Then his tasks are cleared at once, he stands again and is deaf to what goes
	-- on around him as before. (The first time he is seen he is also put on your side, below.)
	if K.calm ~= nil and (slow or tick % 10 == 3) and dx * dx + dy * dy < CONFIG.calm_range * CONFIG.calm_range then
		local h = K.calm
		if not vise.native.handle_valid(h) then
			K.calm = nil
		else
			local ok1, c = pcall(N, "PED::IS_PED_IN_COMBAT", "h,h->b", h, ped)
			local ok2, m = pcall(N, "PED::IS_PED_IN_MELEE_COMBAT", "h->b", h)
			if (ok1 and c == true) or (ok2 and m == true) then
				pcall(N, "TASK::CLEAR_PED_TASKS_IMMEDIATELY", "h->", h)
				pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, -1)
				pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
				pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
				K.fights += 1
				if K.fights <= 8 then
					vise.log(TAG .. "the Plug was coming for you (" .. ((ok1 and c == true) and "in a fight with you" or "in a fist fight")
						.. "): stopped, he stands again (" .. K.fights .. ")")
				end
			end
		end
	end
	if not slow then
		return
	end
	if dx * dx + dy * dy > CONFIG.ped_range * CONFIG.ped_range then
		K.gone = 0
		return
	end
	local out = buffer.create(16)
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", plug_x, plug_y, plug_z + 1.0, 5.0,
		true, true, out, false, true, true, true)
	local h = buffer.tostring(out)
	if not ok then
		return
	end
	if found == true and vise.native.handle_valid(h) then
		if h == ped then
			return      -- you stand closest to his spot: no telling
		end
		local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
		m = (okm and m ~= nil) and string.lower(string.gsub(tostring(m), "^0[xX]", "")) or ""
		m = string.rep("0", math.max(0, 16 - #m)) .. m
		if m ~= string.lower(PLUG.model or CONFIG.ped_model) then
			return      -- somebody else is closer to it
		end
		K.gone, K.seen = 0, true
		if K.calm ~= h then
			K.calm = h
			local okb = pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
			-- set 221: on your side, as a hired cook is (the game's relationship group of yours):
			-- the game has no reason to send him at you
			local okr, rel = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", ped)
			local oks = okr and type(rel) == "number" and rel ~= 0
				and pcall(N, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", h, rel)
			vise.log(TAG .. "the Plug stays put: what goes on around him no longer moves him" .. (okb and "" or " (the call failed)")
				.. (oks and ", and he is on your side" or ", not put on your side"))
		end
		return
	end
	K.gone += 1
	if K.seen and K.gone >= 5 and tick > K.hold and tick - K.last > 1350 then
		K.gone, K.last, K.calm = 0, tick, nil
		vise.log(TAG .. "the Plug is not at his spot: his body is asked for there again")
		vise.log(PED_REQUEST .. "D")
		ped_at = tick + 20
	end
end

local function down(key)
	local ok, value = pcall(vise.input.is_key_down, key)
	return ok and value == true
end

-- Does the helper plugin tell a lock-on to him (he has a body, and the plugin is the right one)?
local function lock_look()
	local alive = CONFIG.lock_key ~= 0 and down(CONFIG.lock_alive)
	if alive ~= lock then
		lock, dirty = alive, true
	end
end

-- With him, locked on, and the prompt pressed: his menu opens (drug_menu.luau).
local function deal_look()
	if near and lock and down(CONFIG.lock_key) then
		local no = not PLUG.open and (PLUG.name .. " ne deale que la nuit, de 20 h à 5 h.")
			or (PLUG.tier or 1) > CORNER.tier and (PLUG.name .. " ne deale pas avec les petits joueurs. Reviens quand tu bougeras du poids.")
		if no then      -- set 182: his hours, or the cartel's man with weight movers only
			if tick > said_no then
				said_no = tick + 430
				say(no)
			end
			return
		end
		pcall(vise.events.emit, "drug_menu_open", "plug")
	end
end

local function handle_hex(ped)
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(ped, 1, 16))
end

-- ---- The Plug -----------------------------------------------------------------------
local function place(ped)
	if CONFIG.home_fixed and CONFIG.home ~= "" then
		say("Le Fournisseur deale toujours au même endroit : il est sur ta carte.")
		return
	end
	if not have_pos then
		say("Impossible de lire ta position.")
		return
	end
	-- He goes a step in front of you, facing you.
	local ok, heading = pcall(N, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
	if not ok or type(heading) ~= "number" or heading ~= heading then
		heading = 0
	end
	local rad = math.rad(heading)
	plug_x = px - math.sin(rad) * CONFIG.place_ahead
	plug_y = py + math.cos(rad) * CONFIG.place_ahead
	plug_z = pz
	plug_h = (heading + 180) % 360
	placed, near, far_m, dirty = true, true, 0, true
	pcall(CONFIG.sv_set, "plug", string.format("%.2f,%.2f,%.2f,%.1f", plug_x, plug_y, plug_z, plug_h))
	if CONFIG.spawn_ped then
		vise.log(PED_REQUEST .. "D")
		ask_for_ped()
		ped_at = tick + 90       -- his car can only come once he stands there
	end
	say("Le Fournisseur deale ici maintenant.")
end

-- The route to the Plug: a path on the satnav (ROUT, asked of the plugin), never your map
-- waypoint; it goes within 20 m of him or when asked again. Set 91: his marker (the game's,
-- charger-and-plug picture) stays on the map and drug_ui names it "Plug"; MARK asks the
-- plugin's plain marker when the game gives none. A marker that is there is kept.
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local blip, blip_x, blip_y = nil, 0, 0
local function plug_blip()
	if placed and not blip and (not DM_ok or DMAP.ready(tick)) then      -- (set 196: once the styles are known)
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("plug", "blip_style_objective") or vise.joaat("blip_style_objective"), home_x, home_y, home_z)
		if ok and type(id) == "number" and id ~= 0 then
			blip, blip_x, blip_y = id, home_x, home_y
			if not (DM_ok and DMAP.own("plug")) then      -- (set 196c: the style has its own picture)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat("blip_vehicle_battery"), true)
			end
			vise.log("drug_dealer: MARK 2 off")
		end
	end
end
local function mark(on, gone)
	dirty = true      -- the screen says how far he is while the route is on
	if blip and (gone or blip_x ~= home_x or blip_y ~= home_y) then
		local b = buffer.create(4)
		buffer.writei32(b, 0, blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then vise.log("drug_dealer: UNBL " .. blip) end
		blip = nil
	end
	local at = string.format(" %.2f %.2f %.2f", home_x, home_y, home_z)
	vise.log("drug_dealer: ROUT 2" .. (on and at or " off"))
	if gone or not placed then
		vise.log("drug_dealer: MARK 2 off")
	else
		plug_blip()
		if not blip then
			vise.log("drug_dealer: MARK 2" .. at)
		end
	end
end
local function route_end(text)
	route = false
	mark(false)
	say(text)
end

local function waypoint()
	if not placed then
		say("Place d'abord le Fournisseur quelque part.")
	elseif route then
		route_end("L'itinéraire vers le Fournisseur est coupé.")
	else
		route = true
		mark(true)
		say("Itinéraire vers le Fournisseur tracé. Redemande pour le couper.")
	end
end

-- Every two seconds while the route is on: there yet?
local function keep_route()
	local dx, dy = home_x - px, home_y - py
	if have_pos and dx * dx + dy * dy < 400 then
		route_end("Tu es chez le Fournisseur : l'itinéraire est coupé.")
	end
end

local function cash(inv)
	local best = 0
	for _, flag in { false, true } do
		local ok, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, flag)
		if ok and type(n) == "number" and n > best then
			best = n
		end
	end
	return best
end

-- Asks the helper plugin for the deal itself: the item in, the cash out.
-- (set 210: `front`: on credit; the plugin's purchase with a price of 0 puts the item in
-- your inventory and takes no cash)
local function ask_for_item(i, n, inv, ped, front)
	local item = STOCK[i]
	-- set 217: `n` sales come as whole items of the game (act_on sends none here that fill no item)
	local units, holds = n * (item.u or CONFIG.unit_grams), item.g or CONFIG.unit_grams
	local items = math.max(1, units // holds)
	pcall(vise.events.emit, "drug_cash_hold", "")
	op = { i = i, n = n, before = quantity(inv, item.hash), wait = 40, front = front, items = items, loose = math.max(0, units - items * holds) }
	vise.log(REQUEST .. "B " .. string.format("%08x", item.hash) .. " " .. items .. " " .. handle_hex(ped) .. " "
		.. (front and 0 or price_of(i) * n) .. " " .. cash(inv))
end

-- Buys `n` of a drug, or all the Plug has left of it if that is fewer.
local function buy(i, n, inv, ped, front)
	local item = STOCK[i]
	n = math.max(1, math.min(n, left[i]))
	if not placed then
		say("Place d'abord le Fournisseur quelque part.")
	elseif not near then
		say("Va voir le Fournisseur pour acheter.")
	elseif op ~= nil or tick < cash_busy then
		say("Le dernier deal est encore en cours de comptage...")
	elseif inv == nil then
		say("Impossible de lire ton inventaire.")
	elseif not PLUG.open then
		say(PLUG.name .. " ne deale que la nuit, de 20 h à 5 h.")
	elseif not sold_here(i) then
		say(PLUG.name .. " ne vend pas de " .. item.name .. ".")
	elseif left[i] < 1 then
		say(PLUG.name .. " n'a plus de " .. item.name .. " jusqu'à demain.")
	elseif quantity(inv, STASH_BAG) < 1 then
		-- No bag, no room: the bag comes first, the deal follows when it shows up.
		op = { i = i, n = n, bag = true, wait = 40, front = front }
		vise.log(REQUEST .. "A " .. string.format("%08x", STASH_BAG) .. " 1 " .. handle_hex(ped) .. " 0")
	else
		ask_for_item(i, n, inv, ped, front)
	end
end

-- Watches the carried count until the bought item shows up.
-- (step, and the tick further down, are cut into small functions on purpose: a function's
-- size decides which kind of memory page it lands in, and a lone big one costs this script a
-- 32 KB page of its 1 MiB. mods/drug_dealer/offline-test/who.sh shows what costs what.)
-- Waiting for the stash bag the drugs go in; then the drug itself is asked for.
local function wait_for_bag(inv, ped)
	if quantity(inv, STASH_BAG) > 0 then
		ask_for_item(op.i, op.n, inv, ped, op.front)
	else
		op.wait -= 1
		if op.wait <= 0 then
			local name = STOCK[op.i].name
			op = nil
			say("Pas de deal : le jeu n'a pas voulu te donner de Stash Bag pour porter ceci : " .. name .. ".")
		end
	end
end

local function step(inv, ped)
	local item = STOCK[op.i]
	if op.bag then
		wait_for_bag(inv, ped)
	elseif quantity(inv, item.hash) > op.before and op.front then      -- set 210: on the front
		local i, n, loose = op.i, op.n, op.loose or 0
		op = nil
		left[i] = math.max(0, left[i] - n)
		save_stock()
		if loose > 0 then      -- set 217: what fills no whole item
			pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. loose)
		end
		FRONT.got(i, n)
		FRONT.hand(ped, item.name, n * (item.u or CONFIG.unit_grams))
	elseif quantity(inv, item.hash) > op.before then
		left[op.i] = math.max(0, left[op.i] - op.n)
		save_stock()
		if (op.loose or 0) > 0 then      -- set 217: what fills no whole item goes into the stash on you
			pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. op.loose)
		end
		say("Acheté : " .. amount(item, op.n) .. " pour $" .. price_of(op.i) * op.n .. " : " .. (op.items or op.n) .. " " .. item.name .. " dans ton inventaire"
			.. ((op.loose or 0) > 0 and ", le reste dans le stock sur toi" or "") .. ". " .. PLUG.name .. " en a encore " .. left[op.i] .. " aujourd'hui.")
		pcall(vise.events.emit, "drug_plug_spent", PLUG.id .. "|" .. price_of(op.i) * op.n)     -- set 182: drug_plugs.luau
		local n, paid = op.n, price_of(op.i) * op.n
		op = nil
		if CONFIG.hand_over ~= 0 then
			-- set 189z23 ("give the plugs handover animations aswell"): drug_orders.luau runs the
			-- hand-over with the clips (cash from you, the drugs from him); it falls back on the
			-- plugin's gesture, as do we when nobody listens
			local old = PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over
			local ok, heard = pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
				plug_x, plug_y, plug_z, item.name, n * (item.u or CONFIG.unit_grams), paid, old))
			if not ok or heard == false or heard == 0 then
				vise.log(old)
			end
		end
	else
		op.wait -= 1
		if op.wait <= 0 then
			-- Set 190 (a player: "says I need $1200 and room in stash bag", with nothing on him):
			-- the one message for two causes told nobody which it was. It is the cash carried
			-- nearly every time: the Plug takes cash in hand, money in BuckMe does not count.
			local n, pi, front = op.n, op.i, op.front
			op = nil
			local need, got = price_of(pi) * n, cash(inv)
			if front then
				say("Pas de crédit sur " .. amount(item, n) .. " : le jeu ne te laisse pas le porter (pas de place)."
					.. (n > 1 and " Essaie un par un." or ""))
			elseif got < need then
				say("Pas de deal sur " .. amount(item, n) .. " : ça coûte $" .. need .. " en cash et tu portes $" .. got
					.. ". " .. PLUG.name .. " ne prend que le cash en main : l'argent sur BuckMe ne compte pas.")
			else
				say("Pas de deal sur " .. amount(item, n) .. " : tu as les $" .. need .. ", mais le jeu ne te laisse pas le porter (pas de place)."
					.. (n > 1 and " Essaie un par un." or ""))
			end
			vise.log(TAG .. "no deal on " .. n .. " " .. item.name .. ": $" .. need .. " asked, $" .. got .. " carried")
		end
	end
end

load_state()
vise.log(TAG .. "loaded: the Plug " .. (placed and "has a spot" or "has no spot yet"))
mark(false)   -- a marker or a satnav path an earlier load of this script left
pcall(vise.on_unload, function()
	mark(false, true)
	for i, c in CORNERS do      -- (they stay yours: only their markers and people go)
		corner_mark(c, false)
		if c.crew then
			corner_crew(i, c, false)
		end
	end
end)

-- Set 138 ("name the plug npc the plug"): while he has a body, drug_ui.luau is told where his
-- name goes ("drug_tag" "plug|The Plug|x|y|z"; "plug|" takes it away).
local tag_sent = nil
local function tag_send()
	local t = (lock and CONFIG.tag_name ~= "") and string.format("plug|%s|%.2f|%.2f|%.2f", CONFIG.tag_name, plug_x, plug_y, plug_z) or "plug|"
	if t ~= tag_sent or tick % 300 == 1 then
		tag_sent = t
		pcall(vise.events.emit, "drug_tag", t)
	end
end

-- Where you are, the day, your reputation, and the Plug's body when you are near.
local function upkeep(ped)
	if tick % 15 == 1 then
		update_position(ped)
		lock_look()
		tag_send()
	end
	if tick % 120 == 5 then
		check_day()
	end
	if route and tick % 86 == 9 then
		keep_route()
	end
	if rep_note ~= nil then
		local note = rep_note
		rep_note = nil
		read_rep(note)
	elseif not rep_known and tick % 215 == 40 then
		pcall(vise.events.emit, "drug_rep_ask", "")
	end
	if (tick % 300 == 20 or tick == ped_at) and have_pos and placed then
		local dx, dy = plug_x - px, plug_y - py
		if dx * dx + dy * dy <= CONFIG.ped_range * CONFIG.ped_range then
			ask_for_ped()
		end
	end
end

local function report(inv, ped)
	if not reported and tick >= 300 then
		reported = true
		vise.log(TAG .. "status: day " .. tostring(today()) .. ", inventory " .. tostring(inv)
			.. ", position " .. (have_pos and "ok" or "unreadable"))
		-- Asks the helper plugin to write your cash to the log, as a check that it finds it.
		vise.log(REQUEST .. "Q 7c407083 1 " .. handle_hex(ped) .. " 0 " .. cash(inv))
		vise.log(PED_REQUEST .. "T " .. CONFIG.lock_text)
	end
end

-- ---- Set 68: paying (the lawyer, a corner's crew) -----------------------------------------------------------
-- Cash for something you cannot carry: asked of the helper plugin ("INV P", 0.17.9 on: such
-- a plugin holds key code 0x86 down), which takes it from the cash you carry, all or nothing.
-- Your cash going down is the answer.

-- Set 149 ("everything paid for on the app should be paid from buckme"): bank = true pays out
-- of BuckMe (plugin 0.45.0, "INV Y"; key 0x0B: it can, 0xE0: paid, 0xE5: not). An older
-- plugin pays from your cash as before.
local pay_quiet = false      -- set 157: a worker's restock is being paid (no words from here)
local function pay_for(what, price, inv, ped, bank)
	local ok, new = pcall(vise.input.is_key_down, 0x86)
	local okb, can = pcall(vise.input.is_key_down, 0x0B)
	if bank and okb and can == true and op == nil and pay == nil then
		pay = { what = what, price = price, bank = true, t = 0 }
		vise.log(REQUEST .. "Y 7c407083 " .. price .. " " .. handle_hex(ped) .. " 0")
		return
	end
	if op ~= nil or pay ~= nil or tick < cash_busy then
		if not pay_quiet then
			say("Le dernier deal est encore en cours de comptage...")
		end
	elseif inv == nil then
		say("Impossible de lire ton inventaire.")
	elseif not ok or new ~= true then
		say("Il faut le nouveau plugin du mod : ferme le jeu et relance-le une fois.")
	else
		pcall(vise.events.emit, "drug_cash_hold", "")
		pay = { what = what, price = price, before = cash(inv), wait = 40 }
		vise.log(REQUEST .. "P 7c407083 " .. price .. " " .. handle_hex(ped) .. " 0 " .. cash(inv))
	end
end

-- Set 206 ("the plugs dont sell crack"): Crack has no game item, so nothing is asked of the
-- game's inventory: the cash you carry is taken, and when it has gone the grams come (paid()).
local function buy_crack(i, n, inv, ped)
	local item = STOCK[i]
	n = math.max(1, math.min(n, left[i]))
	if not placed then
		say("Place d'abord le Fournisseur quelque part.")
	elseif not near then
		say("Va voir le Fournisseur pour acheter.")
	elseif not PLUG.open then
		say(PLUG.name .. " ne deale que la nuit, de 20 h à 5 h.")
	elseif not sold_here(i) then
		say(PLUG.name .. " ne vend pas de " .. item.name .. ".")
	elseif left[i] < 1 then
		say(PLUG.name .. " n'a plus de " .. item.name .. " jusqu'à demain.")
	else
		pay_for("crack", price_of(i) * n, inv, ped, false)
		if pay ~= nil and pay.what == "crack" and pay.i == nil then
			pay.i, pay.n = i, n
			pay.old = CONFIG.hand_over ~= 0 and (PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over) or ""
		end
	end
end

-- Set 76 ("make the lawyer clear heat"): paying him also takes your heat to nothing, so he
-- can be paid again whenever you have heat; not while the police are after you.
local function lawyer(inv, ped)
	local ok, stars = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
	if COOL.lawyer and COOL.v < 1 then
		say("L'avocat est déjà payé et tu n'as aucune pression : il interviendra à ta prochaine arrestation.")
	elseif ok and type(stars) == "number" and stars > 0 then
		say("L'avocat ne peut rien faire tant que la police te poursuit. Sème-la d'abord.")
	else
		pay_for("lawyer", CONFIG.cool.lawyer, inv, ped, true)
	end
end

-- The cash went: the lawyer is told to drug_dealer.luau, which keeps your drugs for you at the
-- next arrest; a corner's crew starts work.
local function paid()
	local C, what, price = CONFIG.cool, pay.what, pay.price
	if what == "corner" then
		local p = pay
		pay = nil
		return corner_hired(p)
	elseif what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" then      -- set 121: drug_trap.luau makes the house; set 128: drug_cook.luau's supplies; set 180: drug_turf.luau's tip and truce
		pay = nil
		return pcall(vise.events.emit, "drug_" .. what .. "_paid", "1")
	elseif what == "up" then
		local c, b = pay.c, pay.b
		pay = nil
		if table.find(CORNERS, c) and (c.up // b) % 2 == 0 then
			c.up += b
			corner_save()
			if c.crew then
				corner_crew(nil, c, true)   -- the plugin hears his kit; three more men stand there
			end
		end
		return say("Payé $" .. price .. ". " .. (b == 1 and "Trois hommes de plus tiennent ce coin." or b == 2
			and "L'équipe a de meilleures armes : elle tire plus juste." or "L'équipe porte des gilets maintenant."))
	elseif what == "guard" or what == "wage" then
		pay = nil
		return GUARD.paid(what, price)
	elseif what == "front" or what == "fronttake" then      -- set 210: what you owe a plug
		pay = nil
		return FRONT.paid(price, what == "fronttake")
	elseif what == "crack" then         -- set 206: the cash went: the grams come
		local i, n, old = pay.i or #STOCK, pay.n or 1, pay.old or ""
		pay = nil
		left[i] = math.max(0, left[i] - n)
		save_stock()
		local units = n * (STOCK[i].u or CONFIG.unit_grams)      -- (set 217: any drug that fills no whole item comes this way)
		pcall(vise.events.emit, "drug_give", (STOCK[i].to or STOCK[i].name) .. "=" .. units)
		say("Acheté : " .. amount(STOCK[i], n) .. " pour $" .. price .. (STOCK[i].hash ~= nil and " : c'est dans le stock sur toi. " or ". ") .. PLUG.name .. " en a encore " .. left[i] .. " aujourd'hui.")
		pcall(vise.events.emit, "drug_plug_spent", PLUG.id .. "|" .. price)
		stock_news = true
		if CONFIG.hand_over ~= 0 then       -- the hand-over with the clips; nothing happens when nobody listens
			pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
				plug_x, plug_y, plug_z, STOCK[i].name, units, price, old))
		end
		return
	end
	if what == "shush" or what == "bribe" or what == "warrant" then      -- ajout local : ton dossier
		pay = nil
		return dos_paid(what, price)
	end
	pay = nil
	pcall(vise.events.emit, "drug_heat", "lawyer|1|")
	local D = CONFIG.dossier      -- ajout local : l'avocat allège aussi ton dossier
	if type(D) == "table" and DOS.pts > 0 and not DOS.warrant then
		DOS.pts = math.max(0, DOS.pts - D.lawyer)
		dos_save()
		return say("Payé $" .. price .. " : pression effacée et dossier allégé (" .. DOS_SAY[dos_level()] .. "). Ton avocat te sortira de ta prochaine arrestation.")
	end
	say("Payé $" .. price .. " : pression effacée. Ton avocat te sortira de ta prochaine arrestation.")
end

local function pay_step(inv)
	if pay.bank then
		pay.t += 1
		local ok1, yes = pcall(vise.input.is_key_down, 0xE0)
		local ok2, no = pcall(vise.input.is_key_down, 0xE5)
		if pay.t >= 4 and ok1 and yes == true then
			return paid()
		elseif pay.t < 40 and not (pay.t >= 4 and ok2 and no == true) then
			return
		end
		local price, what = pay.price, pay.what
		pay = nil
		if what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" then
			pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
		end
		return (pay_quiet ~= true) and say("Pas de deal : BuckMe n'a pas $" .. price .. ".") or nil      -- (set 157: a worker's restock says it itself)
	end
	if cash(inv) < pay.before then
		paid()
	else
		pay.wait -= 1
		if pay.wait <= 0 then
			local price, what = pay.price, pay.what
			pay = nil
			if what == "trap" or what == "cook" or what == "tip" or what == "truce" or what == "ptip" then
				pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
			end
			if what == "wage" then
				GUARD.home("Tes gardes du corps se sont barrés : tu n'avais pas leurs $" .. price .. " du jour sur toi.")
			else
				say("Pas de deal : il te faut $" .. price .. " en cash sur toi.")
			end
		end
	end
end

-- ---- Set 68: kitchen raids ----------------------------------------------------------------
-- The police come. What is stashed is seized by drug_dealer.luau ("drug_heat" "raid"), which
-- also asks the game for the wanted stars when you are there.
local function raid_now()
	local C = CONFIG.cool
	COOL.raid, COOL.raid_next = 0, tick + C.raid_gap_minutes * 60 * C.ticks_per_second
	if COOL.t < C.raid_still then
		say("Le Fournisseur : la descente sur ton labo est annulée. Tu t'es calmé à temps.")
	elseif COOL.here then
		pcall(vise.events.emit, "drug_heat", "raid|" .. C.raid_stars .. "|" .. COOL.kept .. " stashed, you were there")
		say("DESCENTE DE POLICE ! Ils sont à ton labo et tu es dedans. " .. (COOL.kept > 0 and "La réserve est perdue. " or "") .. "Sors de là.")
	elseif COOL.kept > 0 or COOL.plants > 0 then      -- (the plants: drug_grow.luau hears the raid)
		pcall(vise.events.emit, "drug_heat", "raid|0|" .. COOL.kept .. " stashed, " .. COOL.plants .. " plants, you were away")
		pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_heat .. "|the drug lab raided")
		say(COOL.kept > 0 and "La police a fait une descente dans ton labo : toute la réserve est perdue." or "La police a fait une descente dans ton labo.")
	else
		pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_empty_heat .. "|the drug lab raided, nothing found")
		say("La police a fait une descente dans ton labo et n'a rien trouvé. Elle se calme un peu.")
	end
end

-- Once a second: the app's rows, laying low, and the raid: planned, on its way, or here.
local function cool_step()
	local C = CONFIG.cool
	if cool_rows() ~= COOL.rows then
		stock_news = true
	end
	if COOL.hint == 1 then
		COOL.hint = 2
		say("Profil bas : sans dealer, ta pression baisse plus vite.")
	end
	if not C.raid or not COOL.known then
		return
	end
	if COOL.raid > 0 then
		if tick >= COOL.raid then
			raid_now()
		end
	elseif tick >= COOL.check then
		COOL.check = tick + C.raid_check_seconds * C.ticks_per_second
		if tick >= COOL.raid_next and COOL.t >= C.raid_level and (COOL.kept > 0 or COOL.plants > 0)
			and math.random(100) <= C.raid_chance + COOL.plants * (C.raid_plant or 0) then
			COOL.raid = tick + C.raid_warn_seconds * C.ticks_per_second
			vise.log(TAG .. "raid: planned, " .. C.raid_warn_seconds .. " s from now (" .. COOL.kept .. " stashed, " .. COOL.plants .. " plants)")
			say("Le Fournisseur : descente de police sur ton labo dans " .. math.ceil(C.raid_warn_seconds / 60)
				.. " min. Déplace la réserve ou calme-toi." .. (COOL.plants > 0 and " Ils vont arracher tes plantes." or ""))
		end
	end
end

-- ---- Sets 71 and 73: your corners, what you do with them ----------------------------------
-- The crew hands you what it owes: asked of the helper plugin as a sale's money is ("INV A");
-- your cash going up is the answer. `closing`: the corner is closed once it is paid.
-- Set 75: a corner pays you through drug_dropoff.luau ("drug_aside"): into your wallet within
-- seconds, or put aside until the wallet has room (it holds $20,000).
-- `cut` : encaissé à distance depuis l'appli : la part du coursier, en pour cent.
local function corner_pay(inv, ped, c, closing, cut)
	local all = closing and c.cash or owed()
	local n = all - math.floor(all * (cut or 0) / 100 + 0.5)
	local ok, heard = pcall(vise.events.emit, "drug_aside", tostring(n))
	if not ok or type(heard) ~= "number" or heard < 1 then
		return say("drug_dropoff.luau is not running: the crew keeps your cash for now.")
	end
	for _, o in CORNERS do
		o.cash = (closing and o ~= c) and o.cash or 0
	end
	corner_save()
	say((cut and "Encaissé à distance : $" .. all .. ", moins " .. cut .. "% pour le coursier. " or "") .. "Le coin t'a rapporté $" .. n .. ". C'est dans ton portefeuille dans un instant, ou mis de côté en attendant de la place.")
	if closing and table.find(CORNERS, c) then
		corner_closed(c)
	end
end

-- Set 77 ("i cant start a corner anywhere it says its indoors"): the interior you are IN, as
-- the game has it for your ped. The lookup by place (GET_INTERIOR_AT_COORDS) named an interior
-- out on the street too. The log notes both.
local function indoors(ped, why)
	local ok, inside = pcall(N, "INTERIOR::GET_INTERIOR_FROM_ENTITY", "h->i32", ped)
	local _, at = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", px, py, pz)
	vise.log(TAG .. string.format("corner: %s at %.1f %.1f %.1f: interior of your ped %s, by place %s", why, px, py, pz, tostring(inside), tostring(at)))
	return ok, inside
end
local function corner_hire(inv, ped)
	local C = CONFIG.corner
	local ok, inside = indoors(ped, "asked for")
	local ok2, car = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	local close = false
	for _, c in CORNERS do
		close = close or (c.x - px) ^ 2 + (c.y - py) ^ 2 < C.apart ^ 2
	end
	if corner_max() < 1 then
		say("Aucune équipe ne bosse encore pour toi : bouge d'abord des livres.")
	elseif #CORNERS >= 10 then
		say("Les autres coins se prennent, ils ne s'achètent pas : tue une équipe rivale et son coin est à toi.")
	elseif not have_pos or (ok2 and car == true) then
		say("Mets-toi à pied sur le coin que tu veux.")
	elseif ok and type(inside) == "number" and inside ~= 0 then
		say("Pas à l'intérieur : un coin, c'est dans la rue.")
	elseif close then
		say("Trop près d'un de tes coins : il faut " .. C.apart .. " m d'écart ou plus.")
	else
		pay_for("corner", C.fee, inv, ped, true)
		if pay ~= nil and pay.what == "corner" then
			pay.x, pay.y, pay.z = px, py, pz
		end
	end
end

local function corner_act(act, inv, ped)
	local at = CORNER.at
	if act == "hire" then
		corner_hire(inv, ped)
	elseif #CORNERS == 0 then
		return
	elseif act == "mgr" and at ~= nil and type(CONFIG.corner.manager) == "table" then     -- ajout local : le gérant
		local M = CONFIG.corner.manager
		at.mgr = not at.mgr
		at.mgr_xp, at.job, at.mgr_caught, at.mgr_spot, at.mgr_road = 0, nil, false, nil, nil
		at.mgr_next, at.mgr_wait, at.mgr_dry = tick + 60 * 43, 0, false
		corner_save()
		local i = table.find(CORNERS, at) or 0
		say(at.mgr and ("Un gérant débutant tient maintenant ton coin " .. i .. ". Il garde " .. M.cut[1] .. " % du cash, va chercher la came à ta trap house par "
			.. M.carry .. " g et cache tout s'il repère la police. Avec l'expérience il ira plus vite, mais il prendra une plus grosse part.")
			or ("Tu as renvoyé le gérant du coin " .. i .. "."))
	elseif act == "remote" then      -- tous les coins, à distance, contre une commission
		if owed() < 1 then
			say("Rien à encaisser pour l'instant.")
		else
			corner_pay(inv, ped, nil, false, CONFIG.corner.remote_cut or 10)
		end
	elseif act == "corner" or at == nil then
		local parts = table.create(#CORNERS)
		for i, c in CORNERS do
			parts[i] = "Coin " .. i .. " : " .. c.sum .. " g restants, $" .. c.cash .. " en attente, police informée " .. c.info .. "/100, " .. ((c.off ~= nil and tick < c.off) and ("sans ventes encore " .. math.ceil((c.off - tick) / (60 * 43)) .. " min, ") or "") .. (c.near and "ici" or (c.far .. " m"))
		end
		say(table.concat(parts, ". ") .. ". Va sur l'un d'eux pour encaisser ou le remplir.")
	elseif string.sub(act, 1, 2) == "up" then     -- set 100: an upgrade for the corner you stand on
		local b = act == "upa" and 1 or act == "upb" and 2 or 4
		if (at.up // b) % 2 == 0 then
			pay_for("up", b == 1 and CONFIG.corner.upgrades.men or b == 2 and CONFIG.corner.upgrades.guns or CONFIG.corner.upgrades.armour, inv, ped, true)
			if pay ~= nil and pay.what == "up" then
				pay.c, pay.b = at, b
			end
		end
	elseif act == "collect" then
		if owed() < 1 then
			say(at.sum > 0 and "Rien à encaisser pour l'instant : l'équipe vend encore." or "Rien à encaisser : ce coin n'a rien à vendre.")
		else
			corner_pay(inv, ped, at, false)
		end
	elseif act == "stock" then
		local ok, heard = pcall(vise.events.emit, "drug_list", "5")
		if not ok or type(heard) ~= "number" or heard < 1 then
			say("drug_dealer.luau is not running.")
		end
	elseif tick > CORNER.close then
		CORNER.close = tick + 430
		say("Fermer ce coin ? L'équipe s'en va, ton cash et sa came te reviennent, les $" .. CONFIG.corner.fee
			.. " sont perdus. Choisis encore pour fermer.")
	elseif at.cash > 0 then
		corner_pay(inv, ped, at, true)
	else
		corner_closed(at)
	end
end

-- What a corner holds is gone (a raid, a rival crew): the dollars and the grams that went.
local function corner_lose(c)
	local cash, sum = c.cash, c.sum
	c.cash = 0
	for i in c.stock do
		c.stock[i] = 0
	end
	corner_save()
	return "$" .. cash .. " et " .. sum .. " g"
end

-- Set 191: what the gangs' turf does to a corner (lib\drug_turf.luau), "x|y|what|number|gang":
-- "cash": that many dollars more for its last sale (your turf) or less (a gang's tax); "rob": the
-- gang took what it held; "off": the gang shot at its crew, no sales for that many minutes.
-- Kept here; corner_fx (once a second, from corner_step) does it.
local CORNER_FX = {}
pcall(vise.events.on, "drug_corner_fx", function(text)
	if #CORNER_FX < 40 then
		table.insert(CORNER_FX, tostring(text))
	end
end)
local function corner_fx()
	while #CORNER_FX > 0 do
		local x, y, what, n, gang = string.match(table.remove(CORNER_FX, 1), "^(-?[%d.]+)|(-?[%d.]+)|(%a+)|(-?%d+)|(.*)$")
		x, y, n = tonumber(x), tonumber(y), tonumber(n)
		for i, c in CORNERS do
			if x and y and n and (c.x - x) ^ 2 + (c.y - y) ^ 2 < 25 then
				if what == "cash" then
					c.cash = math.max(0, c.cash + n)
				elseif what == "rob" then
					say("Les " .. gang .. " ont attaqué ton coin " .. i .. " : " .. corner_lose(c) .. " perdus. Représailles.")
				elseif what == "off" then
					c.off = tick + n * 60 * 43
					say("Les " .. gang .. " ont tiré sur ton équipe au coin " .. i .. ". Plus personne n'y vend pendant " .. n .. " minutes.")
				end
				break
			end
		end
	end
end

-- Ajout local : les gérants de coin. Tes trap houses (drug_trap.luau, "nom|x,y,z|réserve;...").
local MGR_HOUSES = {}
local MGR_GOT = {}
local MGR_SPEED = { 1, 0.8, 0.6 }      -- le temps de ses missions, selon son rang
local MGR_SAFE = { 1, 0.85, 0.7 }      -- ses risques en route, selon son rang
pcall(vise.events.on, "drug_traps_own", function(text)
	local t = {}
	for x, y, id in string.gmatch(tostring(text), "|([-%d%.]+),([-%d%.]+),[-%d%.]+|(%d+)") do
		local h = { id = tonumber(id), x = tonumber(x), y = tonumber(y) }
		if h.id ~= nil and h.x ~= nil and h.y ~= nil then
			table.insert(t, h)
		end
	end
	MGR_HOUSES = t
end)
pcall(vise.events.on, "drug_mgr_got", function(text)     -- drug_dealer.luau : "<coin>|Weed=12,Cocaine=5"
	if #MGR_GOT < 20 then
		table.insert(MGR_GOT, tostring(text))
	end
end)
-- Tes trap houses, la plus proche du coin d'abord : { id, d (mètres) }.
local function mgr_houses(c)
	local list = {}
	for _, h in MGR_HOUSES do
		table.insert(list, { id = h.id, d = math.sqrt((h.x - c.x) ^ 2 + (h.y - c.y) ^ 2) })
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	return list
end
-- Un trajet tourne mal ? "rob" (braqué), "control" (contrôle de police) ou nil.
local function mgr_road(c, M, d)
	local f = MGR_SAFE[mgr_rank(c)]
	local rob = math.min(20, M.rob * d / 1000) * f
	local ctl = M.control * (c.info // 10) * f
	local r = math.random() * 100
	if r < rob then
		return "rob"
	elseif r < rob + ctl then
		return "control"
	end
	return nil
end
local function mgr_fire(i, c, text)      -- il est arrêté
	c.mgr, c.mgr_xp, c.job, c.mgr_caught, c.mgr_road = false, 0, nil, false, nil
	corner_save()
	say(text)
	if type(CONFIG.dossier) == "table" then
		dos_add(CONFIG.dossier.mgr, "raids", "manager arrested", c)
		dos_witness("Ton gérant du coin " .. i, CONFIG.dossier.witness_chance, c)
	end
end
-- Une mission réussie : il prend de l'expérience.
local function mgr_done(i, c)
	local M = CONFIG.corner.manager
	local before = mgr_rank(c)
	c.mgr_xp = (c.mgr_xp or 0) + 1
	local now = mgr_rank(c)
	if now > before then
		say("Ton gérant du coin " .. i .. " devient " .. (now == 3 and "expert" or "confirmé")
			.. " : plus rapide, plus prudent, il repère mieux la police. Il prend maintenant " .. M.cut[now] .. " % du cash.")
	end
end
-- Un contrôle de police en route : la charge est perdue, la tension monte, et il peut tomber.
local function mgr_control(i, c, M, what)
	c.info = math.min(100, c.info + 5)
	if math.random(100) <= M.arrest then
		mgr_fire(i, c, "Ton gérant du coin " .. i .. " s'est fait contrôler avec " .. what .. " : il est arrêté. Engage-en un autre.")
	else
		say("Ton gérant du coin " .. i .. " s'est fait contrôler : il a jeté " .. what .. " et s'en est tiré.")
	end
end
-- La police est venue sur un coin tenu par un gérant : `arrest` % de risque qu'il tombe,
-- `caught` % si elle l'a trouvé en train de sortir la came.
local function mgr_raided(i, c)
	local M = type(CONFIG.corner) == "table" and CONFIG.corner.manager
	if not c.mgr or c.test or type(M) ~= "table" then
		c.mgr_caught = false
		return
	end
	local chance = c.mgr_caught and M.caught or M.arrest
	c.mgr_caught = false
	if math.random(100) <= chance then
		mgr_fire(i, c, "Ton gérant du coin " .. i .. " s'est fait arrêter pendant la descente. Engage-en un autre.")
	else
		say("Ton gérant du coin " .. i .. " a filé à temps : la police ne l'a pas eu.")
	end
end
-- Le cash d'un coin sur BuckMe, moins la part du gérant ; vrai si la banque a été appelée.
local function mgr_bank(i, c, M)
	if c.cash < 100 then
		return false
	end
	local cut = M.cut[mgr_rank(c)]
	if math.random() * 100 < (M.rob_cash or M.rob) * MGR_SAFE[mgr_rank(c)] then      -- il se fait braquer en allant déposer
		say("Ton gérant du coin " .. i .. " s'est fait braquer en allant déposer le cash : $" .. c.cash .. " perdus.")
		c.cash = 0
		corner_save()
		return false
	end
	local net = c.cash - math.floor(c.cash * cut / 100 + 0.5)
	local D, seized = CONFIG.dossier, 0
	if type(D) == "table" and dos_level() >= 3 and net >= D.freeze_from and math.random(100) <= D.freeze_chance then
		seized = math.floor(net * D.freeze_cut / 100)      -- ton dossier est en enquête : une partie est gelée
		net -= seized
		c.cash = math.max(0, c.cash - seized)
		say("La police a gelé une partie du versement du coin " .. i .. " : $" .. seized .. " saisis.")
	end
	local ok, got = pcall(N, "VISE::_BANK_CREDIT", "i64->i64", net)
	if not ok or type(got) ~= "number" or got <= 0 then
		vise.log(TAG .. "manager " .. i .. ": BuckMe took nothing (" .. tostring(got) .. "), next time")
		return true
	end
	got = math.min(got, net)
	local taken = got >= net and c.cash or math.ceil(got * 100 / (100 - cut))
	c.cash = math.max(0, c.cash - taken)
	local loud = got // M.loud
	local text = "Gérant du coin " .. i .. " : $" .. got .. " versés sur BuckMe (sa part : $" .. (taken - got) .. ")."
	if loud > 0 then      -- un gros versement se remarque
		c.info = math.min(100, c.info + loud * M.loud_info)
		text ..= " Un si gros versement se remarque : tension " .. c.info .. "/100."
	end
	mgr_done(i, c)
	corner_save()
	say(text)
	return true
end
local function manager_step()
	local M = type(CONFIG.corner) == "table" and CONFIG.corner.manager
	if type(M) ~= "table" then
		return
	end
	while #MGR_GOT > 0 do      -- il revient de la trap house
		local ci, list = string.match(table.remove(MGR_GOT, 1), "^(%d+)|(.*)$")
		local i = tonumber(ci) or 0
		local c = CORNERS[i]
		local road = c ~= nil and c.mgr_road or nil
		local got = 0
		for name, n in string.gmatch(list or "", "([^=,]+)=(%d+)") do
			local k, g = table.find(CORNER_DRUGS, name), tonumber(n) or 0
			if c ~= nil and k ~= nil and g > 0 then
				if road == nil then
					c.stock[k] += g
				end
				got += g
			elseif g > 0 then
				pcall(vise.events.emit, "drug_heat", "back|" .. g .. "|" .. name)     -- plus de coin : sur toi
			end
		end
		if c ~= nil then
			c.mgr_road = nil
			corner_count(c)
			c.mgr_wait = tick + 60 * 43
			if got > 0 and road == "rob" then
				corner_save()
				say("Ton gérant du coin " .. i .. " s'est fait braquer en revenant de ta trap house : " .. got .. " g perdus.")
			elseif got > 0 and road == "control" then
				corner_save()
				mgr_control(i, c, M, got .. " g")
			elseif got > 0 then
				c.mgr_dry = false
				mgr_done(i, c)
				corner_save()
				say("Le gérant du coin " .. i .. " a ramené " .. got .. " g de ta trap house. Le coin a maintenant " .. c.sum .. " g.")
			else
				c.mgr_wait = tick + 3 * 60 * 43
				if not c.mgr_dry then
					c.mgr_dry = true
					say("Le gérant du coin " .. i .. " n'a plus rien à prendre dans tes trap houses.")
				end
			end
		end
	end
	local banked = false
	for i, c in CORNERS do
		if c.mgr then
			local police = (c.search or 0) > 0
			local f = MGR_SPEED[mgr_rank(c)]
			if police and c.job ~= nil then      -- la police est là : il laisse tout
				if c.job.kind == "hide" then
					c.mgr_caught = true
					say("La police est arrivée au coin " .. i .. " avant que ton gérant ait fini de tout sortir : elle le trouve avec la came.")
				else
					say("La police est au coin " .. i .. " : ton gérant fait demi-tour.")
				end
				c.job = nil
			end
			if not c.dossier then
				c.mgr_spot = nil      -- un nouveau dossier, un nouveau coup d'œil
			elseif c.mgr_spot == nil then      -- la police monte un dossier : le repère-t-il ?
				local chance = M.spot[c.level or 1] + (mgr_rank(c) - 1) * 15
				if math.random(100) <= chance then
					c.mgr_spot = tick + math.floor(math.random(30, 90) * f) * 43      -- le temps que ça lui revienne aux oreilles
				else
					c.mgr_spot = false
					vise.log(TAG .. "manager " .. i .. ": did not spot the police file")
				end
			elseif c.mgr_spot ~= false and c.mgr_spot ~= true and tick >= c.mgr_spot then
				c.mgr_spot = true
				if not banked then
					banked = mgr_bank(i, c, M)
				end
				local houses = mgr_houses(c)
				if c.sum > 0 and #houses > 0 then
					local secs = math.floor(math.random(M.hide[1], M.hide[2]) * f)
					c.job = { kind = "hide", done = tick + secs * 43, d = houses[1].d, id = houses[1].id }
					say("Ton gérant du coin " .. i .. " a eu vent du dossier de police : il sort la came, il lui faut environ "
						.. math.ceil(secs / 60) .. " min.")
				elseif c.sum > 0 then
					say("Ton gérant du coin " .. i .. " a eu vent du dossier de police, mais tu n'as pas de trap house où cacher la came.")
				else
					say("Ton gérant du coin " .. i .. " a eu vent du dossier de police : il ne remet plus de came au coin pour l'instant.")
				end
				if c.job == nil and c.test_dossier then      -- test : rien à cacher, le faux dossier s'arrête
					if (c.raid or 0) == 0 then
						c.dossier = nil
					end
					c.test_dossier = nil
				end
			end
			if c.job ~= nil and tick >= c.job.done then      -- une mission se termine
				local job = c.job
				c.job = nil
				if job.kind == "hide" and c.test_dossier then      -- le faux dossier du test s'arrête là
					if (c.raid or 0) == 0 then
						c.dossier = nil
					end
					c.test_dossier = nil
				end
				local road = mgr_road(c, M, job.d)
				if job.kind == "hide" then
					local parts, got = {}, 0
					for k, n in c.stock do
						if n > 0 then
							table.insert(parts, CORNER_DRUGS[k] .. "=" .. n)
							got += n
							c.stock[k] = 0
						end
					end
					corner_count(c)
					corner_save()
					if got == 0 then
						say("Ton gérant du coin " .. i .. " n'avait plus rien à cacher : tout a été vendu.")
					elseif road == "rob" then
						say("Ton gérant du coin " .. i .. " s'est fait braquer en route vers ta trap house : " .. got .. " g perdus.")
					elseif road == "control" then
						mgr_control(i, c, M, got .. " g")
					else
						pcall(vise.events.emit, "drug_mgr", "put|" .. job.id .. "|" .. table.concat(parts, ","))
						mgr_done(i, c)
						say("Le gérant du coin " .. i .. " a mis " .. got .. " g à l'abri dans ta trap house : la police ne trouvera rien.")
					end
				else
					c.mgr_road = road
					c.mgr_wait = tick + 30 * 43      -- le temps de décharger avant de repartir
					pcall(vise.events.emit, "drug_mgr", "take|" .. i .. "|" .. job.n .. "|" .. job.ids)
				end
			end
			if c.mgr and not banked and not police and c.job == nil and tick >= (c.mgr_next or 0) then
				c.mgr_next = tick + M.every * 60 * 43
				banked = mgr_bank(i, c, M)
			end
			local knows = c.dossier and c.mgr_spot == true
			if c.mgr and not police and not knows and c.job == nil and (c.sum < M.low or c.mgr_force)
					and tick >= (c.mgr_wait or 0) and not (c.off ~= nil and tick < c.off) then
				c.mgr_force = nil
				local houses = mgr_houses(c)
				if #houses > 0 then
					local ids = {}
					for _, h in houses do
						table.insert(ids, tostring(h.id))
					end
					local secs = math.floor((M.load + houses[1].d * 2 * 60 / M.speed) * f)
					c.job = { kind = "take", done = tick + secs * 43, d = houses[1].d, n = math.max(10, math.min(M.carry, M.refill - c.sum)),
						ids = table.concat(ids, ",") }
					c.mgr_wait = tick + 60 * 43
					vise.log(TAG .. "manager " .. i .. ": off to the trap house, " .. secs .. " s, " .. math.floor(houses[1].d) .. " m")
				end
			end
		end
	end
end

-- Once a minute for each corner: the police (a raid planned, on its way, here) and a rival crew.
local function corner_trouble(i, c)
	local C = CONFIG.corner
	local T = 43
	if c.calm ~= nil and tick >= c.calm then
		c.calm = nil
		say("La tension est retombée au coin " .. i .. " : les ventes reprennent.")
	end
	if tick >= (c.fade or 0) then
		local vend = c.sum > 0 and not (c.off ~= nil and tick < c.off)
		c.fade = tick + (vend and C.info_fade or 6) * T      -- coin vide : la tension retombe vite
		c.info = math.max(0, c.info - 1)
	end
	-- ajout local : ce que tu fais près du coin attire la police
	if (c.search or 0) == 0 and not c.test and (c.far or 999) <= 60 then
		if CORNER.shot ~= nil and tick - CORNER.shot < 86 and tick >= (c.bruit or 0) then
			c.bruit = tick + 30 * T
			c.info = math.min(100, c.info + 15)
			say("Des coups de feu près du coin " .. i .. " : la tension grimpe (" .. c.info .. "/100).")
		end
		if (CORNER.stars or 0) > 0 and tick >= (c.flic or 0) and tick >= (c.raid_next or 0) then      -- pas les étoiles de la descente elle-même
			c.flic = tick + 30 * T
			c.info = math.min(100, c.info + 10)
			say("Tu ramènes la police vers le coin " .. i .. " : la tension grimpe (" .. c.info .. "/100).")
		end
	end
	if c.info >= 25 and not c.murmure and c.raid == 0 and (c.search or 0) == 0 then
		c.murmure = true
		c.dit = tick + 120 * T
		say("Des voisins commencent à parler du coin " .. i .. " (" .. c.info .. "/100).")
	elseif c.info < 15 then
		c.murmure = false
	end
	-- ajout local : des nouvelles de chaque coin à l'écran, sans rien ajouter au téléphone
	if (c.search or 0) == 0 and not c.test and tick >= (c.dit or 0) then
		if c.raid > 0 and c.dossier and c.raid - tick > 75 * T then
			c.dit = tick + 60 * T
			say("Coin " .. i .. " : tension " .. c.info .. "/100. " .. C.levels[c.level or 1].name .. " dans "
				.. math.ceil((c.raid - tick) / (60 * T)) .. " min.")
		elseif c.raid == 0 and c.info >= 25 then
			c.dit = tick + 120 * T
			say("Coin " .. i .. " : tension " .. c.info .. "/100.")
		end
	end
	if (c.search or 0) > 0 then      -- ajout local : les policiers fouillent le coin
		if tick >= c.search then
			c.search = 0
			corner_count(c)
			if c.cash < 1 and c.sum < 1 then
				c.info = c.info // 2
				say("La police a fouillé ton coin " .. i .. " et n'a rien trouvé.")
			else
				if c.near then
					pcall(vise.events.emit, "drug_heat", "stars|" .. C.levels[c.level or 1].stars .. "|corner " .. i .. " raided, you were there")
				end
				if not c.test then
					pcall(vise.events.emit, "drug_heat", "add|" .. C.raid_heat .. "|corner " .. i .. " raided")
				end
				c.info = 0
				if c.level == 3 and not c.test then      -- le coin est grillé un moment : la tension doit retomber
					c.off = tick + 15 * 60 * T
					c.calm = c.off
				end
				say("La police a fouillé ton coin " .. i .. " : " .. corner_lose(c) .. " saisis.")
				if not c.test and type(CONFIG.dossier) == "table" then      -- ajout local : ton dossier
					dos_add(CONFIG.dossier.raid, "raids", "corner raided", c)
				end
			end
			mgr_raided(i, c)        -- ajout local
			c.test = false
		end
	elseif c.raid > 0 then
		local monte = c.info >= C.levels[3].from and 3 or c.info >= C.levels[2].from and 2 or 1
		if c.dossier and monte < (c.level or 1) and c.info >= C.levels[c.level or 1].from - 3 then
			monte = c.level      -- marge : pas de va-et-vient autour d'un seuil
		end
		local occupe = false      -- une seule descente à la fois : la seconde attend
		for _, autre in CORNERS do
			if autre ~= c and (autre.search or 0) > 0 then
				occupe = true
			end
		end
		if c.dossier and c.info < C.raid_info - 5 then
			c.raid, c.dossier = 0, nil
			say("La police lâche l'affaire au coin " .. i .. " : tu as fait profil bas.")
		elseif tick >= c.raid and occupe then
			c.raid = tick + 30 * T
		elseif tick >= c.raid then
			c.dossier = nil
			c.raid, c.raid_next = 0, tick + C.raid_gap_minutes * 60 * T
			local L = C.levels[c.level or 1]
			local total = if c.level == 3 then 900 else L.search + 30  -- niveau 3 : jusqu'à ce que vous la semiez      -- le temps de la route, puis la fouille
			c.search, c.assaut = tick + (total + 240) * T, nil   -- filet : la descente annonce elle-même la fin
			c.crew = false   -- les hommes sont prévenus tout de suite (animations coupées)
			pcall(vise.events.emit, "drug_search", string.format("%.2f|%.2f|%.2f|%d|%d|", c.x, c.y, c.z, total, c.level or 1)
				.. table.concat(C.crew_models, ","))
			if c.level == 3 then
				say("OPÉRATION ÉLIMINATION au coin " .. i .. " : ils arrivent. Impossible de gagner : pars avec la marchandise et reviens quand la tension sera retombée.")
			else
				say("La police arrive à ton coin " .. i .. " : " .. L.name .. ".")
			end
		elseif c.dossier and monte ~= c.level then
			c.level = monte
			say("Coin " .. i .. " : tension " .. c.info .. "/100, la police prépare maintenant : " .. C.levels[monte].name .. ".")
		elseif c.dossier and (c.remind or 0) > 0 and c.raid - tick <= c.remind * T then
			say("Coin " .. i .. " : " .. C.levels[c.level].name .. " dans une minute. Dernière chance de faire profil bas.")
			c.remind = 0
		end
	elseif c.hit > 0 then
		if c.near then
			c.hit, c.hit_next = 0, tick + C.hit_gap_minutes * 60 * T
			say("L'équipe rivale t'a vu au coin " .. i .. " et a reculé.")
		elseif tick >= c.hit then
			c.hit, c.hit_next = 0, tick + C.hit_gap_minutes * 60 * T
			say("Une équipe rivale a chassé tes gars du coin " .. i .. " : " .. corner_lose(c) .. " perdus. Ton équipe y est de retour.")
		end
	elseif tick >= c.check then
		c.check = tick + 5 * T
		local level = c.info >= C.levels[3].from and 3 or c.info >= C.levels[2].from and 2 or 1
		if C.raid and c.info >= C.raid_info and (c.cash > 0 or c.sum > 0) and tick >= c.raid_next then
			c.level, c.remind, c.dossier = level, 60, true
			c.raid = tick + 4 * 60 * T
			c.dit = tick + 60 * T
			vise.log(TAG .. "corner " .. i .. ": a police file is open, tension " .. c.info)
			say("Le Fournisseur : la police monte un dossier sur ton coin " .. i .. " (" .. C.levels[level].name
				.. "). Tu as 4 min pour faire redescendre la tension sous " .. (C.raid_info - 5) .. " : reprends la came et le cash.")
		elseif C.hit and not c.near and c.cash + c.worth >= C.hit_from and tick >= c.hit_next and math.random(100) <= C.hit_chance then
			c.hit = tick + C.hit_warn_seconds * T
			vise.log(TAG .. "corner " .. i .. ": a rival crew is coming, " .. C.hit_warn_seconds .. " s from now")
			say("Coin " .. i .. " : des rivaux rôdent. Vas-y sous " .. math.ceil(C.hit_warn_seconds / 60) .. " min ou tu perds le stock.")
		end
	end
end

-- A corner's sale: some of one drug they hold.
local function corner_sale(i, c)
	local C = CONFIG.corner
	local have = {}
	for k, n in c.stock do
		if n > 0 then
			table.insert(have, k)
		end
	end
	if #have == 0 then
		return false
	end
	if c.off ~= nil and tick < c.off then      -- set 191: its crew was shot at: nobody sells for a while
		return false
	end
	local k = have[math.random(#have)]
	local n = math.min(C.sale_grams, c.stock[k])
	local got = math.max(1, math.floor(n * CORNER_PRICE[k] * (100 - C.cut) / 100 + 0.5))
	c.stock[k] -= n
	c.cash += got
	CORNER.sold += n
	-- la police apprend selon ce que tu as choisi de laisser : came posée et cash non encaissé
	local bruit = (c.sum <= 1000 and 1 or c.sum < 5000 and 2 or 3) + (c.cash > 10000 and 1 or 0)
	c.info = math.min(100, c.info + bruit + (dos_level() >= 2 and 1 or 0))      -- ajout local : surveillé, ça chauffe plus vite
	-- set 191: lib\drug_turf.luau hears of every sale (your pull on the block, a gang's tax, more on your turf)
	pcall(vise.events.emit, "drug_corner_sold", string.format("%.2f|%.2f|%d", c.x, c.y, got))
	corner_count(c)
	if c.sum == 0 then
		say("Ton coin " .. i .. " a tout vendu : $" .. c.cash .. " t'attendent là-bas.")
	end
	return true
end

-- Every tick: drugs handed to the crew. Once a second: how far each corner is, its people, the
-- sales, the heat they make, and trouble.
local function corner_step()
	local C = CONFIG.corner
	if CORNER.ask then          -- set 200: drug_orders.luau asks where your corners are (nothing is saved)
		CORNER.ask = nil
		local parts = table.create(#CORNERS)
		for i, c in CORNERS do
			parts[i] = string.format("%.2f,%.2f,%.2f|%d|", c.x, c.y, c.z, c.cash) .. table.concat(c.stock, ",") .. "|" .. c.up
		end
		pcall(vise.events.emit, "drug_mine", table.concat(parts, ";"))
	end
	while #CORNER.notes > 0 do
		local name, n = string.match(table.remove(CORNER.notes, 1), "^(.-)=(%d+)$")
		local i = name ~= nil and table.find(CORNER_DRUGS, name) or nil
		local at = CORNER.at
		n = tonumber(n) or 0
		if i == nil or n < 1 or at == nil then
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. tostring(name))     -- not theirs to take
		else
			at.stock[i] += n
			corner_save()
			say("L'équipe a pris " .. corner_amount(i, n) .. ". Ce coin a maintenant " .. at.sum .. " g, soit $" .. at.worth .. " pour toi.")
		end
	end
	if tick % 43 ~= 29 or tick < 60 then
		return
	end
	corner_fx()         -- set 191
	manager_step()      -- ajout local : les gérants
	local at, sold = nil, false
	if tick % 430 == 29 then     -- set 91: the Plug's marker made (again) if need be; drug_ui names it
		local ok, there = blip_there(blip or 0)
		if not blip or ok and there == false then
			blip = nil
			plug_blip()
		end
		if blip then
			pcall(vise.events.emit, "drug_map", "p|" .. blip)
		end
	end
	for i, c in CORNERS do
		if c.blip and tick % 430 == 29 then     -- set 92: drug_ui rings the corner (id: its place)
			pcall(vise.events.emit, "drug_map", table.concat({ "c", math.floor(c.x) * 100000 + math.floor(c.y), c.x, c.y, c.z, 1 }, "|"))
		end
		if c.blip == nil then
			corner_mark(c, true)
		end
		if have_pos then
			local d = math.sqrt((c.x - px) ^ 2 + (c.y - py) ^ 2)
			c.near, c.far = d <= C.range and math.abs(c.z - pz) < 6, math.floor(d / 10) * 10
			at = at or (c.near and c or nil)
			-- Its people: asked for again every ten seconds while you are near (one who is there is kept).
			local siege = c.assaut and (c.search or 0) > 0   -- assaut : les morts ne sont pas remplacés
			if siege then
			elseif d <= C.crew_range and C.crew_size > 0 and not (c.taken and tick < c.taken) then      -- (embarqués : un moment sans équipe)
				if not c.crew or tick % 430 == 29 then
					corner_crew(i, c, true)
				end
			elseif c.crew and d > C.crew_range + 20 then
				corner_crew(i, c, false)
			end
		end
		if tick >= CORNER.next then
			sold = corner_sale(i, c) or sold
		end
		corner_trouble(i, c)
	end
	CORNER.at = at
	if tick >= CORNER.next then
		CORNER.next = tick + C.sale_seconds * 43
		if sold then
			corner_save()
		end
		while CORNER.sold >= C.heat_grams and C.heat_grams > 0 do
			CORNER.sold -= C.heat_grams
			pcall(vise.events.emit, "drug_heat", "add|1|your corners selling")
		end
	end
	if cool_rows() ~= COOL.rows then
		stock_news = true
	end
end

-- ---- Set 74: bodyguards -------------------------------------------------------------------
-- The plugin owns their bodies: "CUST J k" makes the crew man you lock on to bodyguard k;
-- "CUST G k x y z heading model" (5 s, on foot) keeps him; "CUST U k": he goes (0: all).
-- Key code dead + k - 1 is down while he is dead.
local function guard_save()
	local t, n = {}, 0
	for k = 1, 10 do
		t[k] = GUARD.on[k] and "1" or "0"
		n += GUARD.on[k] and 1 or 0
	end
	GUARD.n = n
	pcall(CONFIG.sv_set, "guards", table.concat(t, ","))
	local f = {}
	for k = 1, 10 do
		GUARD.free[k] = GUARD.on[k] and GUARD.free[k] or false
		f[k] = GUARD.free[k] and "1" or "0"
	end
	pcall(CONFIG.sv_set, "guard_free", table.concat(f, ","))
	pcall(CONFIG.sv_set, "guard_day", tostring(GUARD.day or -1))
	stock_news = true
end

GUARD.home = function(text)
	for k = 1, 10 do
		GUARD.on[k] = false
	end
	guard_save()
	vise.log("drug_dealer: CUST U 0")
	say(text)
end

GUARD.paid = function(what, price)
	if what == "wage" then
		GUARD.day = day
		guard_save()
		return say("Payé : garde" .. (GUARD.n > 1 and "s" or "") .. " $" .. price .. " pour la journée.")
	end
	for k = 1, 10 do
		if not GUARD.on[k] then
			GUARD.on[k], GUARD.day, GUARD.ask = true, GUARD.day or day, tick + 86
			guard_save()
			vise.log("drug_dealer: CUST U " .. k)
			vise.log("drug_dealer: CUST J " .. k)
			return say("Payé $" .. price .. " : c'est ton garde du corps. $" .. CONFIG.guard.wage .. " par jour en cash, ou il s'en va.")
		end
	end
end

do
	local ok, text = pcall(CONFIG.sv_get, "guards")
	local ok2, d = pcall(CONFIG.sv_get, "guard_day")
	if ok and type(text) == "string" and type(CONFIG.guard) == "table" then
		local k = 0
		for v in string.gmatch(text, "%d") do
			k += 1
			if k <= 10 and v == "1" then
				GUARD.on[k], GUARD.n = true, GUARD.n + 1
			end
		end
	end
	d = ok2 and tonumber(d) or nil
	GUARD.day = d ~= -1 and d or nil
	local ok3, f = pcall(CONFIG.sv_get, "guard_free")
	local k = 0
	for v in string.gmatch(ok3 and type(f) == "string" and f or "", "%d") do
		k += 1
		GUARD.free[k] = k <= 10 and GUARD.on[k] and v == "1"
	end
end

local function guard_step(inv, ped)
	local G = CONFIG.guard
	local n = GUARD.n
	-- Set 78: with a crew of yours, locking on to one of them + Triangle opens the crew's menu
	-- (the game's list, drug_dealer.luau; picks come back as "p|crew|<row>").
	if GUARD.crew and pay == nil and op == nil then
		if not GUARD.told then
			GUARD.told = true
			say(GUARD.at == "turf" and "Tes hommes : verrouilles-en un et appuie sur Triangle pour le recruter." or "Ton équipe : verrouille un gars et appuie sur Triangle (garde du corps, drogue, cash).")
		end
		if down(G.key) and tick >= GUARD.quiet then
			GUARD.quiet = tick + 65         -- one press counts once
			local ok, heard
			if GUARD.at == "turf" then      -- set 177: one of your gang's men on your turf
				ok, heard = pcall(vise.events.emit, "drug_list", "6|Le recruter, gratuit|Le remplacer")
			else
				ok, heard = pcall(vise.events.emit, "drug_list", "6|Sois mon garde du corps $" .. G.fee .. "|Leur donner de la drogue|Encaisser $"
					.. (GUARD.at and owed() or 0) .. "|Le remplacer|Reprendre la came et le cash")
			end
			if not ok or type(heard) ~= "number" or heard < 1 then
				want = "p|crew|1"
			end
		end
	end
	if tick % 43 ~= 35 then
		return
	end
	GUARD.crew = false
	if GUARD.homies then
		GUARD.crew, GUARD.at = true, "turf"
	end
	if down(G.alive) and not GUARD.crew then
		for _, c in CORNERS do
			if not GUARD.crew and c.crew == true and c.far ~= nil and c.far <= 30 then
				GUARD.crew, GUARD.at = true, c
			end
		end
	end
	-- The day's wage, when the day turns.
	if day ~= -1 and GUARD.day ~= day then
		if n == 0 or GUARD.day == nil then
			GUARD.day = day
		elseif pay == nil and op == nil and inv ~= nil and down(0x86) then
			local paid = 0
			for k = 1, 10 do
				paid += (GUARD.on[k] and not GUARD.free[k]) and 1 or 0
			end
			if paid == 0 then
				GUARD.day = day
			else
				pay_for("wage", G.wage * paid, inv, ped)
			end
		end
	end
	local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	for k = 1, 10 do
		if GUARD.on[k] then
			if down(({ 0x9C, 0xF6, 0xF7, 0xF8, 0xF9, 0xFA, 0xFB, 0xFC, 0xFD, 0xFE })[k]) then
				GUARD.on[k] = false
				guard_save()
				vise.log("drug_dealer: CUST U " .. k)
				say("Ton garde du corps est mort." .. (GUARD.n > 0 and (" " .. GUARD.n .. " restants.") or ""))
			elseif tick >= GUARD.ask and have_pos and okf and foot == true then
				local a = k * 2.1
				vise.log(string.format("drug_dealer: CUST G %d %.2f %.2f %.2f 0 %s", k, px + math.cos(a) * 2.5, py + math.sin(a) * 2.5, pz,
					G.models[k] or G.models[1]))
			end
		end
	end
	if tick >= GUARD.ask then
		GUARD.ask = tick + 215
	end
end

-- What the menu asked for ("p|<what>|<item>|<how many>").
-- ---- Set 210: fronting ------------------------------------------------------------------
-- A plug gives you drugs on credit (CONFIG.front says how much, for how long, and what his men
-- do when you do not pay). drug_dealer.luau's list has the rows ("p|front|<STOCK index>|<how
-- many>", "p|payback") and is told "F|<fronting is on 0/1>|<dollars owed>|<owed to the plug
-- you stand with 0/1>|<game minutes left>". The shooters' car is lib\drug_turf.luau's
-- ("drug_front_hit" "<his name>|<models>", "drug_front_off"; it answers "drug_front_end");
-- a stash of yours is emptied by drug_dealer.luau ("drug_heat" "front|<dollars>|<a gram's
-- price of each drug>"; it answers "drug_front_took" "<dollars>|<what went>").
FRONT.levels = { "Dealer de rue", "Dealer de quartier", "Grossiste", "Baron" }
function FRONT.save()
	local F = FRONT
	F.unsaved, F.news, stock_news = 0, true, true
	pcall(CONFIG.sv_set, "front", F.owed > 0 and string.format("%d|%d|%s|%s|%d|%d|%d|%d", F.owed, F.base, F.id,
		(string.gsub(F.name, "|", "")), F.age, F.warned, F.next, F.turn) or "")
end
function FRONT.load()
	local F = FRONT
	local ok, text = pcall(CONFIG.sv_get, "front")
	local o, b, id, name, age, w, nx, turn = string.match((ok and type(text) == "string") and text or "",
		"^(%d+)|(%d+)|([^|]*)|([^|]*)|(%d+)|(%d+)|(%d+)|(%d+)$")
	if o ~= nil and tonumber(o) > 0 then
		F.owed, F.base, F.id, F.name, F.age, F.warned, F.turn = tonumber(o), tonumber(b), id, name, tonumber(age), tonumber(w), tonumber(turn)
		F.next = math.max(tonumber(nx), F.age + 10)      -- nothing in the first minutes after a load
		vise.log(TAG .. "front: you owe " .. name .. " $" .. o .. " (" .. age .. " game minutes in)")
	end
end
-- How long, in words (minutes of the game's clock).
function FRONT.span(m)
	if m >= 90 then
		return math.floor(m / 60 + 0.5) .. " heures"
	end
	return math.max(1, m) .. " minutes"
end
function FRONT.state()
	local F, C = FRONT, CONFIG.front
	local on = type(C) == "table" and C.enabled == true
	return "F|" .. (on and "1" or "0") .. "|" .. F.owed .. "|" .. ((F.owed > 0 and F.id == PLUG.id) and "1" or "0") .. "|"
		.. (on and math.max(0, C.minutes - F.age) or 0)
end
-- The debt is gone: paid, or taken back.
function FRONT.clear()
	local F = FRONT
	if F.hit ~= nil then
		pcall(vise.events.emit, "drug_front_off", "")
	end
	F.owed, F.base, F.age, F.last, F.warned, F.next, F.turn, F.hit, F.lost, F.note, F.ended = 0, 0, 0, nil, 0, 0, 0, nil, nil, nil, nil
	FRONT.save()
end
-- The fronted drugs are yours: they go on what you owe.
function FRONT.got(i, n)
	local F, C = FRONT, CONFIG.front
	local cost = price_of(i) * n
	if F.owed <= 0 then
		F.owed, F.base, F.id, F.name, F.age, F.last, F.warned, F.next, F.turn, F.hit, F.lost = 0, 0, PLUG.id, PLUG.name, 0, nil, 0, 0, 0, nil, nil
	end
	F.base += cost
	F.owed += math.floor(cost * (100 + C.fee) / 100 + 0.5)
	FRONT.save()
	say("À crédit : " .. amount(STOCK[i], n) .. ". Tu dois à " .. F.name .. " $" .. F.owed .. ". Rembourse-le en cash sous "
		.. FRONT.span(C.minutes - F.age) .. " (heure du jeu). " .. F.name .. " en a encore " .. left[i] .. " aujourd'hui.")
end
-- "Taking it on the front" and a drug picked.
function FRONT.take(i, n, inv, ped)
	local F, C, item = FRONT, CONFIG.front, STOCK[i]
	if type(C) ~= "table" or C.enabled ~= true then
		return
	end
	local most, price = C.limit[CORNER.tier] or 0, price_of(i)
	local room = most - math.ceil(F.owed * 100 / (100 + C.fee))      -- (what you paid back makes room again)
	if not placed or not near then
		say("Va voir le Fournisseur pour acheter.")
	elseif CORNER.tier < C.tier then
		say(PLUG.name .. " ne fait pas crédit à ceux qu'il connaît à peine. Reviens une fois " .. (FRONT.levels[C.tier] or "plus gros dealer") .. ".")
	elseif F.owed > 0 and F.id ~= PLUG.id then
		say(PLUG.name .. " ne te fait pas crédit : il paraît que tu dois encore à " .. F.name .. " $" .. F.owed .. ".")
	elseif F.owed > 0 and F.age >= C.minutes then
		say(PLUG.name .. " : t'es en retard avec mon argent. Paie d'abord ce que tu dois.")
	elseif room < price then
		say(F.owed > 0 and (PLUG.name .. " ne te fait plus crédit : tu lui dois déjà $" .. F.owed .. ".")
			or (PLUG.name .. " te fait crédit jusqu'à $" .. most .. " à ton niveau, et ceci : " .. amount(item, 1) .. " coûte $" .. price .. "."))
	elseif item.hash ~= nil and math.max(1, math.min(n, room // price, math.max(1, left[i]))) * (item.u or CONFIG.unit_grams) >= (item.g or CONFIG.unit_grams) then
		buy(i, math.max(1, math.min(n, room // price)), inv, ped, true)      -- (set 217: only what fills a whole item)
	elseif not PLUG.open then      -- Crack: no game item, the grams go straight into your stash (set 206)
		say(PLUG.name .. " ne deale que la nuit, de 20 h à 5 h.")
	elseif not sold_here(i) then
		say(PLUG.name .. " ne vend pas de " .. item.name .. ".")
	elseif left[i] < 1 then
		say(PLUG.name .. " n'a plus de " .. item.name .. " jusqu'à demain.")
	else
		n = math.max(1, math.min(n, room // price, left[i]))
		left[i] -= n
		save_stock()
		pcall(vise.events.emit, "drug_give", (item.to or item.name) .. "=" .. n * (item.u or CONFIG.unit_grams))
		FRONT.got(i, n)
		FRONT.hand(ped, item.name, n * (item.u or CONFIG.unit_grams))
	end
end
-- Set 218 ("there was no handover animation when he handed over the crack for a front"): what
-- is fronted is handed over with the clips too, his side only ($0: lib\drug_pack.luau leaves
-- the cash out); the plugin's gesture when nobody listens.
function FRONT.hand(ped, name, units)
	if CONFIG.hand_over == 0 then
		return
	end
	local old = PED_REQUEST .. "H " .. handle_hex(ped) .. " " .. CONFIG.hand_over
	local ok, heard = pcall(vise.events.emit, "drug_pack_buy", string.format("%.2f|%.2f|%.2f|%s|%d|%d|%s",
		plug_x, plug_y, plug_z, name, units, 0, old))
	if not ok or heard == false or heard == 0 then
		vise.log(old)
	end
end
-- "Pay back what you owe": the cash you carry, up to what you owe.
function FRONT.pay(inv, ped)
	local F = FRONT
	if F.owed <= 0 then
		say("Tu ne dois rien à personne.")
	elseif F.id ~= PLUG.id or not near then
		say("Va voir " .. F.name .. " pour payer ce que tu lui dois : $" .. F.owed .. ".")
	elseif inv == nil then
		say("Impossible de lire ton inventaire.")
	elseif cash(inv) < 1 then
		say(F.name .. " prend du cash en main et tu n'en as pas. Tu lui dois $" .. F.owed .. ".")
	else
		pay_for("front", math.min(cash(inv), F.owed), inv, ped, false)
	end
end
-- The cash went (paid()): you paid him, or (`taken`) his men took it off you.
function FRONT.paid(price, taken)
	local F, C = FRONT, CONFIG.front
	local name, base, id = F.name, F.base, F.id
	F.owed = math.max(0, F.owed - price)
	if taken then
		say(name .. " : ses hommes t'ont fait les poches : $" .. price .. " perdus."
			.. (F.owed > 0 and (" Tu lui dois encore $" .. F.owed .. ".") or " Ta dette est réglée."))
	elseif F.owed > 0 then
		say("Payé à " .. name .. " $" .. price .. ". Tu lui dois encore $" .. F.owed
			.. (F.age < C.minutes and (", à rendre sous " .. FRONT.span(C.minutes - F.age) .. ".") or ". Il veut tout."))
	else
		say("Payé à " .. name .. " $" .. price .. ". Vous êtes quittes : il te refera crédit.")
		pcall(vise.events.emit, "drug_plug_spent", id .. "|" .. base)
	end
	if F.owed <= 0 then
		FRONT.clear()
	else
		FRONT.save()
	end
end
-- His men took `v` dollars' worth of yours.
function FRONT.settle(v, words)
	local F = FRONT
	local name = F.name
	F.owed = math.max(0, F.owed - math.max(0, math.floor(v)))
	if F.owed <= 0 then
		say(words .. " Ça couvre ta dette envers " .. name .. ".")
		FRONT.clear()
	else
		say(words .. " Tu dois encore à " .. name .. " $" .. F.owed .. ".")
		FRONT.save()
	end
end
pcall(vise.events.on, "drug_lost", function(why)       -- drug_dealer.luau: you were killed (your stash is gone)
	for _, c in CORNERS do      -- ajout local : arrêté pendant l'opération, verdict tout de suite
		if why == "arrested" and c.level == 3 and (c.search or 0) > 0 then
			c.search = tick + 1
		end
	end
	if FRONT.hit ~= nil and tostring(why) == "killed" then
		FRONT.lost, FRONT.was = "killed", FRONT.held
	end
end)
pcall(vise.events.on, "drug_stash", function(text)      -- drug_dealer.luau: the grams on you, "Weed=12,Cocaine=139,..."
	local v = 0
	for name, g in string.gmatch(tostring(text), "([^=,]+)=(%d+)") do
		local k = table.find(CORNER_DRUGS, name)
		if k ~= nil then
			v += tonumber(g) * CORNER_PRICE[k]
		end
	end
	FRONT.held = v
end)
pcall(vise.events.on, "drug_front_took", function(text)
	FRONT.note = tostring(text)
end)
pcall(vise.events.on, "drug_front_end", function(text)
	FRONT.ended = tostring(text)
end)
-- Past the deadline: his men's moves, one at a time.
function FRONT.late(inv, ped)
	local F, C = FRONT, CONFIG.front
	if F.note ~= nil then        -- what his men found in your stashes
		local v, words = string.match(F.note, "^(%d+)|(.*)$")
		F.note = nil
		if v ~= nil and tonumber(v) > 0 then
			return FRONT.settle(tonumber(v), F.name .. " : ses hommes ont vidé ta réserve en ton absence : " .. words .. " perdus.")
		end
		F.next = F.age           -- nothing there to take: they come for you
	end
	if F.hit ~= nil then
		if F.lost ~= nil then    -- they got you: what you carried counts
			local v = F.was
			F.lost, F.hit, F.was, F.ended = nil, nil, 0, nil
			F.next = F.age + math.random(C.gap[1], C.gap[2])
			pcall(vise.events.emit, "drug_front_off", "")
			if v > 0 then
				FRONT.settle(v, F.name .. " : ses tireurs t'ont eu et ont pris la drogue sur toi.")
			else
				say(F.name .. " : ses tireurs t'ont eu.")
			end
			if F.owed > 0 and inv ~= nil and cash(inv) > 0 then
				pay_for("fronttake", math.min(cash(inv), F.owed), inv, ped, false)
			end
		elseif F.ended ~= nil or F.age > F.hit + 150 then
			if F.ended == nil then
				pcall(vise.events.emit, "drug_front_off", "")
			end
			F.hit, F.ended = nil, nil
		end
		return
	end
	F.ended, F.lost = nil, nil
	if F.age < F.next then
		return
	end
	F.next = F.age + math.random(C.gap[1], C.gap[2])
	F.turn += 1
	FRONT.save()
	if F.turn % 2 == 1 then      -- a corner, else a stash, that you are not at
		for _, c in CORNERS do
			if not c.near and (c.cash > 0 or c.sum > 0) then
				local v = c.cash + c.worth
				return FRONT.settle(v, F.name .. " : ses hommes ont vidé un de tes coins : " .. corner_lose(c) .. " perdus.")
			end
		end
		pcall(vise.events.emit, "drug_heat", "front|" .. F.owed .. "|" .. table.concat(CORNER_PRICE, ","))
		return
	end
	F.hit = F.age
	pcall(vise.events.emit, "drug_front_hit", (string.gsub(F.name, "|", "")) .. "|" .. table.concat(C.models, ","))
	say(F.name .. " : t'étais prévenu. Mes gars arrivent.")
end
-- Once a second: the game's clock is counted, he warns you, and past the deadline his men move.
function FRONT.step(inv, ped)
	local F, C = FRONT, CONFIG.front
	if type(C) ~= "table" or C.enabled ~= true or F.owed <= 0 then
		F.last = nil
		return
	end
	local h, m = clock("GET_CLOCK_HOURS"), clock("GET_CLOCK_MINUTES")
	if h == nil or m == nil then
		return
	end
	local now = h * 60 + m
	local d = F.last ~= nil and (now - F.last) % 1440 or 0
	F.last = now
	if d > 0 and d <= 720 then       -- (a bigger jump is a load or a set clock, not time gone by)
		F.age += d
		F.unsaved += d
		F.news = true
	end
	if tick < 900 or (DM_ok and DMAP.mission()) then
		return      -- just loaded, or a story mission: nothing is said or done
	end
	local left_m = C.minutes - F.age
	if left_m > 0 then
		local k = 0
		for j, at in C.warn do
			k = left_m <= at and j or k
		end
		if k > F.warned then
			F.warned = k
			say(k < #C.warn and (F.name .. " : oublie pas ce que tu me dois. $" .. F.owed .. ", " .. FRONT.span(left_m) .. " restantes.")
				or (F.name .. ": " .. FRONT.span(left_m) .. " pour me rapporter mes $" .. F.owed .. ". Dernier avertissement."))
			FRONT.save()
		end
	else
		if F.warned <= #C.warn then
			F.warned = #C.warn + 1
			F.next = F.age + C.first
			say(F.name .. " : c'est l'heure. Tu me dois $" .. F.owed .. ". Mes gars vont les reprendre, d'une façon ou d'une autre.")
			FRONT.save()
		end
		FRONT.late(inv, ped)
	end
	if F.unsaved >= 30 then
		FRONT.save()
	end
end
FRONT.load()

-- Ajout local : les commandes de test (appli, page principale ; dossier.test = true).
local function test_act(act)
	local D, M = CONFIG.dossier, CONFIG.corner.manager
	local managed = {}
	for i, c in CORNERS do
		if c.mgr then
			table.insert(managed, i)
		end
	end
	local need_mgr = act == "xgo" or act == "xxp" or act == "xspot" or act == "xbust"
	if need_mgr and #managed == 0 then
		return say("Test : aucun de tes coins n'a de gérant. Engage-en un d'abord (sur le coin, dans l'appli).")
	elseif act == "xdos" then
		say("Test : +20 points à ton dossier.")
		dos_add(20, "act", "test")
	elseif act == "xwar" then
		say("Test : mandat d'arrêt.")
		if not DOS.warrant then
			dos_add(math.max(1, D.levels[3] - DOS.pts), "raids", "test", CORNERS[1])
		end
	elseif act == "xwit" then
		DOS.witness = nil
		dos_witness("Un de tes gars (test)", 100, CORNERS[1])
	elseif act == "xclr" then
		DOS.pts, DOS.act, DOS.raids, DOS.wit, DOS.witness = 0, 0, 0, 0, nil
		dos_ring_drop()
		DOS.scan, DOS.rx, DOS.ry, DOS.rr = nil, nil, nil, nil
		DOS.warrant, DOS.zx, DOS.zy, DOS.zz, DOS.zj, DOS.lost_at, DOS.inside = false, nil, nil, nil, nil, nil, false
		dos_save()
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, 0)
		end
		say("Test : ton dossier est effacé, plus de mandat ni de zone rouge.")
	elseif act == "xgo" then
		for _, i in managed do
			local c = CORNERS[i]
			if c.job ~= nil then
				c.job.done = tick
			else
				c.mgr_force, c.mgr_wait = true, 0
			end
			c.mgr_next = tick + 20 * 43
		end
		say("Test : tes gérants finissent leur voyage tout de suite (sinon ils partent à ta trap house). Versement sur BuckMe dans 20 s.")
	elseif act == "xxp" then
		for _, i in managed do
			local c = CORNERS[i]
			for _ = 1, 10 do
				mgr_done(i, c)
			end
		end
		corner_save()
		say("Test : +10 missions pour tes gérants.")
	elseif act == "xspot" then
		for _, i in managed do
			local c = CORNERS[i]
			if not c.dossier then
				c.dossier, c.level, c.test_dossier = true, 1, true      -- un faux dossier : pas de vraie descente
			end
			c.mgr_spot = tick
		end
		say("Test : tes gérants ont vent d'un dossier de police (faux, aucune descente ne viendra). Ils vont sortir la came.")
	elseif act == "xbust" then
		local i = managed[1]
		say("Test : une descente au coin " .. i .. " (" .. M.arrest .. " % de risque pour le gérant).")
		mgr_raided(i, CORNERS[i])
	end
end

local function act_on(inv, ped)
	local act, i, n = string.match(want, "^p|(%a+)|?(%d*)|?(%d*)")
	want = nil
	i = tonumber(i)
	if act == "place" then
		place(ped)
	elseif act == "way" then
		waypoint()
	elseif act == "buy" and i ~= nil and STOCK[i] ~= nil then
		-- set 217: an amount that fills no whole item of the game goes as Crack does (cash, then grams)
		local m = math.max(1, math.min(math.clamp(tonumber(n) or 1, 1, 1000), left[i] or 1))
		if STOCK[i].hash == nil or m * (STOCK[i].u or CONFIG.unit_grams) < (STOCK[i].g or CONFIG.unit_grams) then        -- set 206: Crack
			buy_crack(i, m, inv, ped)
		else
			buy(i, m, inv, ped)
		end
	elseif act == "front" and i ~= nil and STOCK[i] ~= nil then      -- set 210
		FRONT.take(i, math.clamp(tonumber(n) or 1, 1, 1000), inv, ped)
	elseif act == "payback" then
		FRONT.pay(inv, ped)
	elseif act == "lawyer" and type(CONFIG.cool) == "table" and COOL.known then
		lawyer(inv, ped)
	elseif string.sub(act or "", 1, 1) == "x" and type(CONFIG.dossier) == "table" and CONFIG.dossier.test then      -- ajout local : les tests
		test_act(act)
	elseif (act == "shush" or act == "bribe" or act == "warrant") and type(CONFIG.dossier) == "table" then      -- ajout local : ton dossier
		local price = dos_ask(act)
		if price ~= nil then
			pay_for(act, price, inv, ped, true)
		end
	elseif (act == "tpay" or act == "cpay" or act == "bpay" or act == "wpay" or act == "kpay" or act == "gpay" or act == "lpay") and i ~= nil then
		pay_quiet = act == "wpay"      -- set 157: a worker's restock, from BuckMe, refused without a word
		act = act == "wpay" and "bpay" or act     -- set 121: a trap house, paid like the lawyer; set 128: cooking supplies
		-- set 180 ("everything should be paid through buckme on the trap app such as buying dealer
		-- tips"): the app's dealer tip ("kpay") and truces ("gpay") from BuckMe too
		local what = act == "tpay" and "trap" or act == "kpay" and "tip" or act == "gpay" and "truce" or act == "lpay" and "ptip" or "cook"
		pay_for(what, i, inv, ped, act ~= "cpay")      -- set 149: what the app buys (a trap house, "bpay" a worker) comes from BuckMe
		if pay == nil or pay.what ~= what then
			pcall(vise.events.emit, "drug_" .. what .. "_paid", "0")
		end
	elseif type(CONFIG.corner) == "table" and (act == "hire" or act == "corner" or act == "remote" or act == "collect" or act == "stock" or act == "close" or act == "upa" or act == "upb" or act == "upc" or act == "mgr") then
		corner_act(act, inv, ped)
	elseif act == "aside" then
		pcall(vise.events.emit, "drug_aside_bank", "1")   -- set 107: drug_dropoff.luau sends it
	elseif act == "crew" and GUARD.at == "turf" then     -- set 177: recruit one of your gang's men
		if i == 2 then
			if down(0x9F) then
				vise.log("drug_dealer: CUST R")
				say("Il a quitté ton territoire pour de bon. Quelqu'un d'autre traîne à sa place.")
			else
				say("Remplacer un homme marchera après un redémarrage du jeu (le plugin est nouveau).")
			end
		elseif GUARD.n >= 10 then
			say("Tu as déjà le maximum d'hommes avec toi : " .. GUARD.n .. ".")
		else
			for k = 1, 10 do
				if not GUARD.on[k] then
					GUARD.on[k], GUARD.free[k], GUARD.day, GUARD.ask = true, true, GUARD.day or day, tick + 86
					guard_save()
					vise.log("drug_dealer: CUST U " .. k)
					vise.log("drug_dealer: CUST J " .. k)
					say("Il roule avec toi. C'est ton gang : ni prime, ni salaire.")
					break
				end
			end
		end
	elseif act == "crew" and GUARD.at ~= nil and table.find(CORNERS, GUARD.at) then
		local G = CONFIG.guard
		if i == 1 then
			if GUARD.n >= (G.count[CORNER.tier] or 0) then
				say("Tu as déjà le maximum de gardes du corps : " .. GUARD.n .. ".")
			else
				pay_for("guard", G.fee, inv, ped)
			end
		elseif i == 4 then      -- set 80: the helper plugin puts somebody else there, and he is not picked again
			if down(0x9F) then
				vise.log("drug_dealer: CUST R")
				say("Il a quitté ton coin pour de bon. Quelqu'un d'autre prend sa place.")
			else
				say("Remplacer un homme marchera après un redémarrage du jeu (le plugin est nouveau).")
			end
		elseif CORNER.at ~= GUARD.at then
			say("Approche-toi d'abord du coin.")
		elseif i == 5 then      -- ajout local : vider le coin avant une descente
			local c = GUARD.at
			if (c.search or 0) > 0 then
				say("Trop tard : la police est déjà sur le coin.")
			else
				local came = false
				for k, g in c.stock do
					if g > 0 then
						pcall(vise.events.emit, "drug_heat", "back|" .. g .. "|" .. CORNER_DRUGS[k])
						c.stock[k], came = 0, true
					end
				end
				corner_save()
				if c.cash > 0 then
					corner_act("collect", inv, ped)
				end
				say(came and "La came du coin est de retour sur toi." or "Il n'y a plus de came sur ce coin.")
			end
		else
			corner_act(i == 2 and "stock" or "collect", inv, ped)
		end
	elseif act == "guards" and GUARD.n > 0 then     -- set 96: one pick ("a follower i cant get rid of")
		GUARD.home("Service terminé pour " .. (GUARD.n > 1 and "tes gardes du corps" or "ton garde du corps") .. " : ça repart à pied. Réengage dans l'équipe d'un coin.")
	end
end

-- Ajout local : F6 = descente de test sur le coin le plus proche.
local KEYS = { f6 = false }
function KEYS.step()
	if not CONFIG.corner.test_key then
		return
	end
	local f6 = down(0x75)
	if f6 and not KEYS.f6 then
		local best, n = nil, 0
		for i, c in CORNERS do
			if c.far <= 150 and (best == nil or c.far < best.far) then
				best, n = c, i
			end
		end
		if best == nil then
			say("Descente de test : approche-toi à moins de 150 m d'un coin.")
		elseif (best.search or 0) > 0 or (best.raid > 0 and not best.test) then
			say("Une descente est déjà en cours sur ce coin.")
		else
			-- chaque nouvel appui avant l'arrivée monte d'un niveau
			best.level = best.raid > 0 and (best.level or 1) % 3 + 1 or 1
			best.test, best.remind, best.dossier = true, 0, nil
			if best.raid == 0 then      -- un test repart avec l'équipe au complet
				best.taken, best.off, best.calm = nil, nil, nil
				if best.crew then
					corner_crew(n, best, false)
				end
			end
			best.raid = tick + 10 * 43
			say("Test niveau " .. best.level .. " (" .. CONFIG.corner.levels[best.level].name .. ") au coin " .. n
				.. " dans 10 secondes. F6 à nouveau pour changer de niveau.")
		end
	end
	KEYS.f6 = f6
end

-- Niveau 3 : dès que la police ouvre le feu, la marchandise et l'argent restés au coin sont perdus.
pcall(vise.events.on, "drug_search_assault", function(text)
	local x, y = string.match(tostring(text), "^([-%d%.]+)|([-%d%.]+)$")
	for i, c in CORNERS do
		if x ~= nil and (c.search or 0) > 0 and (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
			c.assaut = true
			corner_count(c)
			if c.test then
				say("Test : en vrai, $" .. c.cash .. " et " .. c.sum .. " g seraient perdus au coin " .. i .. ".")
			elseif c.cash >= 1 or c.sum >= 1 then
				say("La police tient le coin " .. i .. " : " .. corner_lose(c) .. " perdus.")
			end
		end
	end
end)

pcall(vise.events.on, "drug_search_escaped", function(text)
	local x, y = string.match(tostring(text), "^([-%d%.]+)|([-%d%.]+)$")
	for i, c in CORNERS do
		if x ~= nil and (c.search or 0) > 0 and (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
			local essai = c.test
			c.search, c.test, c.info = 0, false, 0
			if c.crew then
				corner_crew(i, c, false)      -- l'équipe revient au complet
			end
			if essai then
				say("Test : tu as semé la police, le coin " .. i .. " reprend. En vrai, il attendrait 3 minutes.")
			else
				c.off = tick + 3 * 60 * 43
				c.calm = c.off
				say("Tu as semé la police : le coin " .. i .. " reprend dans 3 minutes.")
			end
		end
	end
end)

pcall(vise.events.on, "drug_search_won", function(text)
	local x, y = string.match(tostring(text), "^([-%d%.]+)|([-%d%.]+)$")
	for i, c in CORNERS do
		if x ~= nil and (c.search or 0) > 0 and (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
			c.search, c.test, c.info = 0, false, 0
			c.off = tick + 15 * 60 * 43
			c.calm = c.off
			say("Tu les as repoussés : le coin " .. i .. " garde sa marchandise et son argent. Trop de tension : plus aucune vente pendant 15 minutes.")
		end
	end
end)

local function corner_at(text)
	local x, y = string.match(tostring(text), "^([-%d%.]+)|([-%d%.]+)$")
	for i, c in CORNERS do
		if x ~= nil and (c.x - tonumber(x)) ^ 2 + (c.y - tonumber(y)) ^ 2 < 25 then
			return i, c
		end
	end
	return nil, nil
end
pcall(vise.events.on, "drug_descente_msg", function(text)
	say(tostring(text))
end)
pcall(vise.events.on, "drug_search_arrest", function(text)
	local i, c = corner_at(text)
	if c ~= nil and (c.search or 0) > 0 then
		local essai = c.test
		c.search, c.test, c.info = 0, false, 0
		if essai then      -- un test (F6) ne bloque pas le coin
			say("Test : coin " .. i .. ", " .. corner_lose(c) .. " saisis. En vrai, il resterait fermé 10 minutes.")
		else
			c.off, c.taken = tick + 10 * 60 * 43, tick + 10 * 60 * 43
			say("Coin " .. i .. " : " .. corner_lose(c) .. " saisis. Plus personne n'y vend pendant 10 minutes.")
			mgr_raided(i, c)        -- ajout local
			if type(CONFIG.dossier) == "table" then      -- ajout local : ton dossier
				dos_add(CONFIG.dossier.crew, "raids", "corner crew arrested", c)
				dos_witness("Un de tes dealers du coin " .. i, CONFIG.dossier.crew_chance, c)
			end
		end
	end
end)
pcall(vise.events.on, "drug_search_over", function(text)
	local _, c = corner_at(text)
	if c ~= nil and (c.search or 0) > 0 then
		c.search = math.min(c.search, tick)   -- la fouille du coin se conclut au prochain passage
	end
end)
pcall(vise.events.on, "drug_search_wiped", function(text)
	local i, c = corner_at(text)
	if c ~= nil and (c.search or 0) > 0 then
		local essai = c.test
		c.search, c.test, c.info, c.assaut = 0, false, 0, nil
		if essai then      -- un test (F6) ne bloque pas le coin
			say("Test : tes dealers sont tombés. En vrai, le coin " .. i .. " resterait fermé 10 minutes.")
		else
			c.off, c.taken = tick + 10 * 60 * 43, tick + 10 * 60 * 43
			c.calm = c.off
			if c.grp ~= nil then
				corner_crew(i, c, false)   -- ceux qui restent debout s'en vont aussi
			end
			c.crew = false
			say("Tes dealers sont tombés : le coin " .. i .. " est fermé 10 minutes.")
			mgr_raided(i, c)        -- ajout local
			if type(CONFIG.dossier) == "table" then      -- ajout local : ton dossier
				dos_add(CONFIG.dossier.crew, "raids", "corner crew down", c)
			end
		end
	end
end)
pcall(vise.events.on, "drug_search_dead", function(text)
	local i, c = corner_at(text)
	if c ~= nil and c.test then      -- une descente de test (F6) ne fait rien perdre
		c.search, c.test = 0, false
		say("Test : en vrai, le coin " .. i .. " serait perdu. Il est conservé.")
	elseif c ~= nil then
		c.search = 0
		corner_closed(c, "Tu es mort pendant l'assaut : le coin " .. i .. " est perdu, avec sa marchandise et son argent.")
	end
end)
pcall(vise.events.on, "drug_crew_gone", function(text)
	local i, c = corner_at(text)
	if c ~= nil and c.crew then
		corner_crew(i, c, false)
	end
end)

vise.on_tick(function()
	CONFIG.sv_step()      -- set 220: one waiting save a tick
	if not CONFIG.enabled then
		return
	end
	tick += 1
	if type(CONFIG.corner) == "table" then
		KEYS.step()
	end
	-- set 189z: where the Plug stands, so drug_orders.luau puts no customer on him
	if tick % 430 == 17 and CONFIG.home ~= "" then
		local hx, hy = string.match(CONFIG.home, "^%s*([-%d%.]+)%s*,%s*([-%d%.]+)")
		if hx then
			pcall(vise.events.emit, "drug_plug_spots", "a|" .. hx .. "," .. hy)
		end
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return
	end
	if type(CONFIG.corner) == "table" then      -- ajout local : tes tirs et tes étoiles
		local oks, tire = pcall(N, "PED::IS_PED_SHOOTING", "h->b", ped)
		if oks and tire == true then
			CORNER.shot = tick
		end
		if tick % 43 == 5 then
			local oke, etoiles = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
			CORNER.stars = oke and type(etoiles) == "number" and etoiles or 0
		end
	end
	if tick % 43 == 23 and type(CONFIG.dossier) == "table" then      -- ajout local : ton dossier
		dos_step(ped)
	elseif DOS.scan ~= nil then      -- la région du mandat mesurée, quelques points par image
		dos_scan()
	end
	plug_stay(ped)      -- set 218
	if plug_next ~= nil then
		plug_switch()
	end
	upkeep(ped)
	if tick == 300 and have_pos then        -- set 77: once a load, for the log
		indoors(ped, "you stand")
	end
	deal_look()
	local inv = inventory_of(ped)
	if op ~= nil and inv ~= nil and tick % 3 == 0 then
		step(inv, ped)
	end
	report(inv, ped)
	if pay ~= nil and inv ~= nil and tick % 3 == 1 then
		pay_step(inv)
	end
	if tick % 43 == 17 and type(CONFIG.cool) == "table" then
		cool_step()
	elseif tick == 30 then
		pcall(vise.events.emit, "drug_ui", "ask")     -- the heat and the kitchen's stash, for this script
	end
	if type(CONFIG.corner) == "table" then
		corner_step()
		if type(CONFIG.guard) == "table" then
			guard_step(inv, ped)
		end
	end
	if (pay ~= nil or op ~= nil) and tick % 40 == 0 then
		pcall(vise.events.emit, "drug_cash_hold", "")
	end
	if tick % 30 == 11 then
		FRONT.step(inv, ped)      -- set 210
	end
	if want ~= nil then
		act_on(inv, ped)
	end
	if dirty or stock_news or FRONT.news then
		tell()
	end
end)
