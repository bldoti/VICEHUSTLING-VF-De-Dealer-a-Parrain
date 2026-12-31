-- Drug Dealer: turf (a VISE Luau module in scripts\lib, GTA VI 1.0.2.1), loaded by
-- drug_dropoff.luau with require and run from its tick; it shares that script's saved data.
-- People, cash and keys are the helper plugin's job (drug-inv.asi, asked through vise.log lines).
--
-- Set 177 ("I WANT TO OVERHAUL THE GANG SYSTEM", "I WANT IT TO FEEL REALISTIC AND I STILL DONT
-- GET THE ZONE", "I WANT IT MORE LIKE SAN ANDREAS"): gang wars over a fixed turf map.
--   - The city is cut into territories (CONFIG.turf.places), each a gang's from the start, a ring
--     on the big map: red for a gang's, your colour for yours, flashing while it is fought over.
--   - A gang's men hang out in each of its territories. Hurt or shoot at one of them and a gang
--     war starts: kill CONFIG.turf.waves waves of them (later ones come in a car too) without
--     leaving the territory and it is yours. Leave it too long, or die, and the war is lost.
--   - A territory of yours pays CONFIG.turf.pay a game day, and a sale made on it pays sell
--     percent more. Your gang's men hang out in it (plugin places 25-30, drug-inv.asi 0.48.0);
--     lock on to one and press Triangle to recruit him as a bodyguard, free (drug_plug.luau).
--   - Now and then a gang comes for a territory of yours: be there within attack.warn seconds
--     and beat its waves, or it is theirs again.
--   - Kept from before: truces, drive-bys from angry gangs, tips on dealers.
-- Gone (sets 84-101): zones made as you went, the shot caller, the 2-minute hold, taking a zone
-- as a corner (that was capped at your corners: why the zone was never yours), the bosses.
--
--
-- Set 191 ("i want to make the gang system like real life rather than arcade like the dealing
-- system"; the user's choices: taking turf both ways, street warnings, pay or beef, slow
-- retaliation, real turf income, square zones, "IT SHOULD BE WELL PLACED IN HOODS"):
--   - The map is 22 square blocks (CONFIG.turf.places) on the hood streets of Southside, Little
--     Cuba, Rockridge, La Perle, Crosstown, Salton and Balsero, drawn as squares (drug_ui.luau).
--   - Each block has your pull on it, 0 to 100 (control). On a gang's block it grows with every
--     sale your corner crews make there, with your own sales, and with every man of theirs put
--     down; it fades by the day while nobody of yours works the block. At 100 the block is
--     yours. A block of yours loses pull when the gang hits back; at control.lose it is theirs
--     again.
--   - Sell on a gang's block without its leave and its men warn you, the next time hold you up
--     and take a share of what you carry (drug-inv.asi 0.54.0; older: a last warning), then
--     shoot. Hitting one of them is a fight with the men there, not a war: only when war_at of
--     them are down is it a shootout for the block (30 to put down, as before), which takes the
--     block at once but brings heat (gang.war_heat) and their anger (gang.war_anger).
--   - Their leave: a tax (gang.tax percent of what you and your crews sell on their blocks, your
--     own share paid from BuckMe when the day turns), or you supply them: they order weight, you
--     hand it to their men, and you sell on their blocks free for supply.pass_days. With their
--     leave your pull there does not grow. A truce (as before) ends a beef.
--   - An angry gang (gang.angry) hits back at odd times over the days (gang.hit): it robs a
--     corner of yours, shoots at its crew (no sales for a while), robs a trap house you are away
--     from (drug_dealer.luau takes it out of the stash) or pushes onto a block of yours. No
--     countdown, no "be there in 4 minutes". Each hit spends some of its anger.
--   - A block pays only through sales: your corner crews bring turf.hood percent more on a
--     block of yours, and your own sales turf.sell percent more. The flat daily pay is gone.
-- Gone with it: gangs coming for a territory with a countdown (turf.attack), turf.pay.
--
-- Edit CONFIG below and save drug_dropoff.luau too (it loads this anew when it reloads).

return function(api)        -- api: call, valid, key, log (drug_dropoff.luau's game calls)
	-- Set 220: saves go through the loading script's queue (one write a tick, none for a value that
	-- has not changed); with an older drug_dropoff.luau straight to the save file, as before.
	api.save = api.save or vise.storage.set
	api.load = api.load or vise.storage.get

local CONFIG = {
	enabled = true,
	ticks_per_second = 43,       -- roughly; it follows the game's frame rate
	turf = {
		-- { name (on the phone, 28 letters at most, no ":"), x, y, z, side in metres, gang (a number
		-- of rival.gangs) }: a square block, its sides north-south and east-west, x y its middle.
		-- Set 191: 22 blocks of 200 m on the hood streets, placed on the map of the city's places
		-- (pawn shops, liquor and thrift stores, tire shops, botanicas, bail bonds): Southside (the
		-- PTT round their store and the community centre, the Kingfishers south of them), Little Cuba
		-- (Guardia), Rockridge (M7 Mara), La Perle and the recording studio (San 4 San), Crosstown
		-- (Kolt), Salton (Final Chapter), Balsero (La Polilla Negra). Blocks of one hood share
		-- their edges. None holds a place the game keeps as a gang's own (the San4San Stash House,
		-- the Southside Trap House) or a trap house you can buy (drug_trap.luau): the nearest edge
		-- is 15 m off. z is only a first guess for the ground (the city is flat); one with no
		-- walkable ground near its middle is dropped from the map when you get there.
		places = {
			{ "La Perle Strip", -1070, 1300, 3, 200, 5 },
			{ "La Perle North", -1100, 1500, 3, 200, 5 },
			{ "Botanica Block", -900, 1700, 3, 200, 5 },
			{ "Shoot-Out Block", -1100, 1100, 3, 200, 5 },
			{ "Rockridge Strip", -1300, 1100, 3, 200, 8 },
			{ "Dollar Store Block", -1400, 850, 3, 200, 8 },
			{ "Gun & Pawn Block", -1180, 700, 3, 200, 8 },
			{ "Vice City Pawn", -660, 1200, 3, 200, 7 },
			{ "Kirkwood", -660, 1400, 3, 200, 7 },
			{ "Rideout", -860, 980, 3, 200, 7 },
			{ "Little Cuba North", -1200, 120, 3, 200, 2 },
			{ "Little Cuba South", -1200, -80, 3, 200, 2 },
			{ "Lowballers", -2244, 288, 3, 200, 6 },
			{ "Buddy's Scrap", -2520, 610, 3, 200, 6 },
			{ "Salton Pawn", -1450, -600, 3, 200, 4 },
			{ "Lucky Plucker", -1280, -890, 3, 200, 4 },
			{ "PTT Block", -1700, -1840, 3, 200, 3 },
			{ "Scrapyard", -1900, -1980, 3, 200, 3 },
			{ "WLC Centre", -2100, -1980, 3, 200, 3 },
			{ "Mami's Grocery", -1700, -2040, 3, 200, 3 },
			{ "Juicy Joes", -1980, -2240, 3, 200, 1 },
			{ "Gator Plaza", -1860, -2440, 3, 200, 1 },
		},
		-- Set 177b3 ("i want men spread out"): a gang's men are scattered one by one all over its
		-- territory (`groups` spots, one man each, from near the middle out to `spread` of its
		-- radius), each walking about his spot. crew: all of them (places 1-crew), and wave 1 of a war.
		-- Set 189z22 ("make gang turf fully populated with gang members"): 20 men a territory (it
		-- was 12). The plugin has 24 places for a gang's men; 21-24 are kept for a plug's guards
		-- (drug_plugs.luau), so 20 is all of them. More needs more places in drug-inv.asi.
		spread = 0.85,
		-- Set 192 ("i want each gang zone to be filled with gang members chilling and walking
		-- talking so it feels alive", "many of them"): crew men on a gang's block with drug-inv.asi
		-- 0.55.0 or later (44 places: 1-20 and 25-44), crew_old with an older one (24 places).
		crew = 40, crew_old = 20,
		-- How they are made up, group after group until the crew is full, each group at a spot of
		-- its own: "hang" n men stand in a ring and talk, "pair" two walk the block side by side,
		-- "walk" one walks about, "post" one stands by himself, on his phone or watching.
		-- (Set 193: the posts are the block's dealers: buyers walk up to them. Five in a crew of 40.)
		-- Version française : tes hommes sur un bloc à toi. 6 places leur sont réservées (25-30) et
		-- ils prennent les groupes 2 et 3 des équipes de coin (9-24) quand aucun coin ne s'en sert :
		-- 22 au plus, répartis sur tout le bloc. post : il deale ; hang : un groupe, dont un deale ;
		-- walk : il patrouille. own_kit : 0 rien, 1 mieux entraînés, 2 gilet, 3 les deux.
		own_layout = { { "hang", 3 }, { "post", 1 }, { "walk", 1 }, { "post", 1 }, { "hang", 3 }, { "walk", 1 }, { "post", 1 },
			{ "hang", 3 }, { "walk", 1 }, { "post", 1 }, { "walk", 1 }, { "hang", 3 }, { "walk", 1 }, { "post", 1 } },
		own_kit = 0,
		-- Améliorer un bloc à toi (page ZONES, quand tu es dessus ; perdu avec le bloc) : prix, et
		-- pour les vendeurs, pour cent de plus sur les ventes faites sur ce bloc.
		ups = { { "Bloc, bons tireurs", 8000 }, { "Bloc, gilets", 10000 }, { "Bloc, plus de vendeurs", 6000 } },
		up_sell = 15, up_every = { 3, 8 },
		layout = { { "hang", 4 }, { "pair", 2 }, { "post", 1 }, { "hang", 3 }, { "walk", 1 }, { "pair", 2 }, { "hang", 4 }, { "post", 1 },
			{ "pair", 2 }, { "hang", 3 }, { "post", 1 }, { "hang", 4 }, { "pair", 2 }, { "post", 1 }, { "hang", 3 }, { "pair", 2 },
			{ "post", 1 }, { "hang", 3 } },
		-- Version française : prendre un nouveau quartier (page ZONES, hors de tout bloc). Il devient le
		-- bloc du gang le plus proche, qui vient le défendre : à prendre comme les autres. side : son côté
		-- en mètres ; apart : mètres au moins entre son milieu et celui d'un autre bloc.
		new = { price = 15000, max = 8, side = 180, apart = 300 },
		-- (version française) le stock de tes blocs : leurs vendeurs en vendent `rate` grammes par minute
		-- (fois `more` avec « plus de vendeurs ») au prix de la rue (rival.price) ; coffre vide, rien.
		-- buy : le réappro payant, ce pour cent du prix de la rue (plus cher que le Plug), plus `fee` ;
		-- steps : les quantités proposées ; near : mètres du coffre pour y déposer.
		stock = { rate = 2, more = 1.5, buy = 55, fee = 500, steps = { 100, 250, 500, 1000 }, near = 4, icon = "blip_cash_stash" },
		bodies = 120,            -- (version française) mètres de toi : les corps d'un combat sont enlevés
		appear = 35,             -- (version française) mètres de toi : un homme de bloc n'apparaît pas plus près
		ring = 1.15,             -- metres from the middle of a group that hangs out to each of its men
		walk = 45,               -- metres round his spot a walker (and a pair) goes
		crew_range = 170,        -- metres from their spot: they are there
		-- men in each wave of a war; wave 1 is the crew. Set 189z22: when a wave needs more places
		-- than are left of the 24, the fallen are cleared and their places used again (w_step).
		-- Set 192: a war is war_kills of them put down (set 189z24: "you should only have to kill
		-- 30 enemies alltogether in the gang zone"), whoever they are; when none are left standing
		-- near you before that, `wave` more come. At 30 the rest give up and walk off.
		war_kills = 30, wave = 5,
		car_from = 2,            -- from this wave on, four of them come in a car
		near = { 55, 80 },       -- metres from you a wave turns up (the plugin counts one over 100 m off as run away)
		wave_gap = 6,            -- seconds between one wave down and the next
		leave = 20,              -- seconds outside the territory in a war before it is lost
		out = 40,                -- metres past its square that count as outside
		sell = 20,               -- percent more for a sale you make on your turf
		hood = 25,               -- set 191: percent more for each sale a corner crew of yours makes on your turf
		-- Set 191: their men you put down in one fight before it is a shootout for the block.
		war_at = 5,
		-- Set 191, your pull on a block (0-100). own: a sale of yours there; crew: a sale of a
		-- corner crew of yours there (one every ~15 s while it has stock: about two game days of
		-- selling for a block); kill: each of their men put down there; rob: their dealer robbed
		-- near it. fade: lost a game day on a gang's block no corner of yours works. On a block of
		-- yours: hold comes back a game day for each corner of yours on it, hit is lost when the
		-- gang hits back there, and at lose it is theirs again (your pull then: back).
		control = { own = 2, crew = 0.2, kill = 2, rob = 6, fade = 4, hold = 5, hit = 12, lose = 40, back = 20 },
		homies = 6,              -- your men hanging out in a territory of yours (places 25-30, all the plugin has; it was 4)
		-- your men: drug_plug.luau's crew_models
		homie_models = { "cd864c35500378e9", "b819506b9d465953", "f579563aa27e13c6", "7ac80b661528f312", "e536778459b4f7d7",
			"909b55a2813e2660", "35bf247557b3778b", "738d7dea1347ccc9", "704825b738d59ad6" },
		ring_id = 900000,        -- the map square of block i is ring_id + i (drug_ui.luau draws it)
		rings = 6,               -- rings told again a second (drug_ui drops one not heard of for ~35 s)
	},
	-- Set 193 ("i want to add it so that the gang members are dealing so you can see real deals
	-- take place around the map espesially in the gang zones"). Needs drug-inv.asi 0.56.0 (key
	-- 0xED). On a gang's block a buyer turns up every `every` seconds, walks up to one of the men
	-- posted there, they hand over (goods, then money) and he walks off. On a block of yours your
	-- men sell the same way. Off the blocks, every `street` seconds, a street deal: a seller of
	-- the nearest gang and his buyer meet near you, then both walk off.
	deals = {
		on = true,
		every = { 10, 26 },         -- seconds between two buyers on a block
		from = { 20, 36 },          -- metres from the dealer a buyer turns up
		clear = 18,                 -- and at least this far from you
		reach = 130,                -- metres from you a dealer may be for a deal of his to be staged
		own_every = { 6, 14 }, own_again = 45,      -- (version française) les mêmes, pour tes hommes sur ton bloc
		again = 70,                 -- seconds before the same dealer, or the same buyer place, is used again
		street = { 80, 200 },       -- seconds between two street deals
		street_at = { 32, 55 },     -- metres from you the seller stands
		-- the buyers: the customers' models (drug_orders.luau)
		buyers = { "13bb5f7616899f6d", "2a183feb65e84a8c", "6f4a92e77592f563", "2d0764b63ae0cb7e", "f1b508c8730603af",
			"cb497456903293de", "f77e3d519688c722", "d224e0da84676162", "f404154f7cfdecae", "d13b84fea300d58a", "09ba59df13c72376",
			"9a3a5aaaee35d3e4", "359c45c3dc9c9e9c", "da38b803052ade88", "0fffdd3e009c810b", "462ca4008ce9cb29" },
	},
	-- Set 193 ("there should be a gang leader you have to ask around the gang members to find
	-- there leader and then it puts a waypoint on the leader and you can go up and ask to supply
	-- them"). Needs drug-inv.asi 0.56.0. Lock on to one of a gang's men on a block of theirs and
	-- press Triangle ("Find the boss"): after `asks` different men one tells you. The leader
	-- stands in the middle ring of the gang's first block; he gets the mod's own marker and a GPS
	-- route (off within `near` metres). Lock on to him, Triangle ("Talk business"): the supply
	-- deal, which is no longer made from the app. His block lost: he is somewhere else, ask again.
	leader = {
		on = true,
		asks = { 2, 4 },
		near = 45,
		names = { "Big Reese", "Comandante", "Trey Eight", "Deacon", "Old Man San", "La Sombra", "Mr. Kolt", "El Chino" },
		lines = { "\"C'est qui qui demande ?\" Il te toise et se détourne.", "\"Un boss ? Connais pas.\" Il retourne à son téléphone.",
			"\"T'es de la police ?\" Il n'en dit pas plus." },
	},
	-- The gangs, and what a dealer of theirs holds. spots: where the men of a crew stand, metres
	-- east and north of their spot; whom he faces (0 outward); idle clip; job (0 stands, 1 walks
	-- about within roam metres).
	rival = {
		roam = 40,
		kinds = 2, drugs = { 1, 2, 4, 5, 7 }, grams = { 20, 90 }, cash = { 500, 3000 },
		price = { 10, 80, 10, 30, 60, 9, 30, 200, 30, 50 },      -- set 213: real street prices a gram (drug_orders.luau); set 215: a deuce 200
		-- set 215 (real bulk prices): what a gang pays a gram for the ounces you supply, the ounce rate of drug_orders.luau
		bulk = { 7, 46, 5, 12, 36, 6, 23, 146, 20, 36 },
		-- as CORNER_DRUGS in drug_plug.luau, in that order
		drug_names = { "Weed", "Cocaine", "Acid", "Crystal", "MDMA", "Shrooms", "Percocets", "Purple Drank", "THC Vapes", "Steroids" },
		spots = { { 1.4, 0.9, 2, 1, 0 }, { -1.6, 1.0, 1, 3, 0 }, { 38, 0, 0, 2, 0 }, { 10, -6, 0, 0, 1 }, { -14, 9, 6, 1, 0 },
			{ -12.5, 10.5, 5, 2, 0 }, { -19, 33, 0, 1, 0 }, { -8, -12, 0, 0, 1 }, { 15, 12, 0, 0, 1 }, { -19, -33, 0, 3, 0 },
			{ 5, 20, 0, 0, 1 }, { -20, -3, 0, 0, 1 } },
		gangs = {
			{ name = "Kingfishers", models = { "c6781efa67d2dae7", "9bf5447492aeefe2", "259b29e87849afee" } },
			{ name = "Guardia", models = { "3a978560bd62cde3", "47a40fb31d871395", "ad1e45f84bbcb6c0" } },
			{ name = "PTT", models = { "304ba43af11ffcd4", "cd6d751ba0862bf7", "7bf0a84891a9a1cd", "197266ab6312a9b4" } },
			{ name = "Final Chapter", models = { "f409f72cee49ede6", "760b47539ccb62ef", "82ce64edb982f29b" } },
			{ name = "San 4 San", models = { "9f0f8592f1316c90", "b878414f80df5b42", "ac15c475079db8c2" } },
			{ name = "La Polilla Negra", short = "Polilla Negra", models = { "052c28dd4e645be0", "e3a74c7b8720055e", "7905f33ccfc2e4e3" } },
			{ name = "Kolt & Associates", short = "Kolt & Assoc.", models = { "575ab5e9b00466e4", "28a737e2064ed4dc" } },
			{ name = "M7 Mara", models = { "6ee1534010e24b98", "3a9068264b217056" } },
		},
	},
	-- Set 101, the gangs' standing. Each man of a gang you kill makes it angrier; at `angry` it
	-- sends drive-bys, and it cools by `cool` a game day. A truce: `truce` dollars of your cash
	-- (app, TURF WARS) and that gang leaves you be for `truce_days` game days (no attacks on your
	-- turf, no drive-bys); killing its men ends it. Drive-by (drug-inv.asi 0.28.0): while angry,
	-- `chance` percent a minute (not in a war, not in its turf, `gap` minutes apart), a car with
	-- `men` of them comes from min-max metres off; gone when you are give_up metres away or after
	-- `minutes`. defend: dollars for beating a gang that came for a territory of yours.
	gang = {
		-- Set 179 ("i keep getting attacked all the time maybe tone that down abit"): a gang
		-- war adds war_anger once (it was one point a man, 24 a war), anger tops out at
		-- max_anger and cools faster; a drive-by is looked at once a minute with `chance` in
		-- 100, never in the first `first` minutes of play, then `gap` minutes apart at least.
		-- Set 191: angry 8 (it was 15), cool 3 a day (6), war_anger 12 (5): a shootout for a block
		-- is a beef for days.
		angry = 8, cool = 3, truce = 10000, truce_days = 2, war_anger = 12, max_anger = 25, calm_down = 10,
		drive = { chance = 10, gap = 20, first = 10, men = 4, min = 90, max = 130, give_up = 400, minutes = 6 },
		-- Set 191. tax: percent of a sale on their blocks while you pay them. warn_days: game days
		-- without a sale on their blocks before a warning is forgotten. sell_anger: sales by your
		-- corner crews on their block, without their leave, that make them one point angrier.
		tax = 15, warn_days = 2, warn_wait = 240, sell_anger = 40, short_anger = 4,
		-- The hold-up: they take drugs percent of each drug you carry and cash percent of your cash
		-- (max_cash at most) once a gun has been on you for still seconds; run metres from where it
		-- began and they shoot; wait seconds and they have not reached you: it is off.
		rob = { drugs = 50, cash = 30, max_cash = 5000, still = 3, run = 14, wait = 30, men = 2 },
		-- Supplying a gang: it orders one of grams of a drug (rival.drugs) at pay percent of the
		-- street price (rival.price), wanted within days game days; handed to its men (within reach
		-- metres of one, on foot) you sell on its blocks free for pass_days, and it is calmer by calm.
		-- Set 195 ("supplying to gangs should unlock at a certain level"): tier is the level it takes
		-- (drug_orders.luau's "drug_rep": 1 Corner dealer, 2 Ounce dealer, 3 Weight mover, 4 Kingpin;
		-- 1: no lock). The level I picked is mine: where corners unlock too. An order open already
		-- is still taken.
		supply = { grams = { 28, 56, 112 }, pay = 65, days = 2, pass_days = 3, reach = 12, calm = 5, tier = 3,
			tier_names = { "Dealer de rue", "Dealer de quartier", "Grossiste", "Baron" }, tier_at = { 0, 2500, 25000, 150000 } },
		-- Hitting back: an angry gang, every[1]-every[2] minutes of play, does one of: rob a corner
		-- of yours (not one you stand within near metres of), shoot at its crew (no sales there for
		-- corner_off minutes), rob house percent of a trap house's stash (you more than away metres
		-- from it), push onto a block of yours (control.hit off your pull, half as much again). A
		-- hit spends `spend` of its anger.
		hit = { every = { 10, 22 }, spend = 3, corner_off = 20, house = 25, away = 150, near = 80,
			-- Ajout local : quand un gang revient sur un bloc à toi, il vient vraiment. men : hommes à
			-- mettre à terre ; wave : combien arrivent à la fois (22 = tous ensemble) ; warn : minutes pour rejoindre le bloc.
			-- Gagné : le bloc reste à toi. Pas venu à temps, parti du bloc ou tombé : il est à eux.
			defend = { men = 22, corner_men = 30, wave = 22, warn = 4, aim = 45, stars = 4,      -- aim : précision des attaquants (le mod : 20) ; stars : à la fin
				test_key = false } },      -- ajout local : F6 = attaque de test sur ton bloc le plus proche (false : coupé)
		war_heat = 35,           -- heat for a shootout for a block
		kill_heat = 2,           -- heat for each of their men you put down in a fight
	},
	-- Set 85, a tip on a dealer (needs drug-inv.asi 0.23): the app's "Buy a tip on a dealer"
	-- for `tip` dollars (from BuckMe since set 180). He stands min to max metres off, on your map (icon),
	-- with `kinds` picks of rival.drugs (grams[1]-grams[2] g each) and cash[1]-cash[2] dollars.
	-- Rob him at gunpoint or kill him and loot the body. One in `brave` draws instead. He is
	-- gone after `minutes`. One tip at a time. dealer = false: none.
	-- Set 106 (plugin 0.29.0): he is one of the gang whose zone is nearest, in its clothes, with
	-- `men` (0-2) of it, armed. Lock on to talk to any of them, or put a gun on one of his men,
	-- and they all open fire.
	-- Version française, les gros coups : un chef et ses hommes cachés dans une zone de la carte
	-- (`radius` m). Quand tu approches, le meilleur coin de la zone est cherché : plat, au niveau de la
	-- rue, à ciel ouvert, entre des murs, loin de la route et hors de ta vue. Un coin que tu as
	-- enregistré (page LIEUX) passe devant, puis ceux que le mod a repérés en passant (known). Le chef a tout sur lui. tip : contre `price` (BuckMe,
	-- rendu si aucun endroit ne va). free : croisé par hasard, un toutes les `every` minutes
	-- (every = false : jamais ; la page Réglages le change aussi).
	big = {
		icon = "blip_drugs_pack", radius = 100, range = 110, apart = 330,       -- apart : mètres d'un bloc de gang au moins
		good = 22, nooks = 20, known = 120,                                    -- la note qui suffit pour s'arrêter de chercher ; tes coins au plus
		gap = { 3.5, 10 },                                        -- mètres entre le chef et ses hommes
		warn = 13, fight = 7, patience = 8,                       -- mètres du chef : ils te préviennent, ils tirent ; secondes entre les deux                       -- mètres : ils te préviennent, ils tirent ; secondes entre les deux
		see_chief = 45, take = 3.5,                               -- mètres : le point du chef s'affiche
		reveal = 7,                                               -- ou tant de secondes après ton entrée dans la zone
		-- lo, hi : à combien de mètres de toi ; more : la drogue grossit avec la distance, jusqu'à tant de fois
		-- à `hi`. far : la cargaison lointaine, loin de la ville, plus gardée et bien plus grosse.
		tip = { price = 7500, men = { 5, 8 }, grams = { 300, 800 }, cash = { 3000, 8000 }, near = { 300, 800 }, minutes = 40,
			lo = 200, hi = 2500, more = 2 },
		far = { price = 10000, men = { 8, 12 }, grams = { 1200, 2000 }, cash = { 5000, 10000 }, near = { 2000, 9000 }, minutes = 75,
			lo = 2000, hi = 9000, more = 2 },
		free = { men = { 4, 6 }, grams = { 200, 500 }, cash = { 2000, 6000 }, near = { 250, 600 }, minutes = 15,
			every = { 20, 40 }, first = { 8, 15 }, see = 350, lose = 1200, lo = 200, hi = 900 },
	},
	dealer = {
		tip = 2000, min = 300, max = 800, minutes = 30, range = 110, icon = "blip_drugs_pack",
		kinds = 2, grams = { 40, 120 }, cash = { 1000, 4000 }, men = 2,
		-- Set 197 ("you should be able to rob the dealer like actually have a chance to rob him so he
		-- doesnt just shoot straight up there should be a high chance he surrenders and make it so
		-- that he can have no bodyguards sometimes and so that when you see him he might be dealing
		-- with a customer"; needs drug-inv.asi 0.58.0). Rolled once for each dealer and kept:
		men_odds = { 40, 30, 30 },      -- of 100 dealers: on his own, with one man, with two (never more than `men`)
		give_up = { 85, 75, 65 },       -- of 100 dealers, how many give it up at gunpoint: alone, with one man, with two.
		                                -- Then his men put their guns away too. The rest draw, as all of them did before.
		busy = 65,                      -- of 100 dealers, how many have customers coming and going
		cust_every = { 14, 30 },        -- seconds between two of his customers
		cust_near = { 13, 17 },         -- metres from him the first one turns up (the later ones: deals.from)
		names = { "Rico", "Smoke", "Paco", "Tiny", "Lalo", "Deuce", "Flaco", "Booker" },
		-- Drug Supply 1-2, Drug House 1-2, Drug Keep, Drug Distribution, Dealer
		models = { "9cdafed8c987ad1a", "7db8fe3b891eef3a", "a3d02cb148cf18ed", "d9cb08ecf7fe323d", "c8d89107f709de03",
			"47a1c2f6ab0315fb", "969b69a3803be5d5" },
	},
}

local TAG = "drug_turf: "
local ASK = "drug_dealer: "   -- what the helper plugin listens for
local COMPASS = { "au nord", "au nord-est", "à l'est", "au sud-est", "au sud", "au sud-ouest", "à l'ouest", "au nord-ouest" }

local N = api.call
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
local TPS = CONFIG.ticks_per_second
local tick = 0
local DM_ok, DMAP = pcall(require, "drug_map")      -- set 196: the map's filter rows, the mission check
local RV = { x = 0, y = 0, z = 0, rows = nil, n = 0, mine = "", rowmap = {},
	dk = { 0x3A, 0x3B, 0x3C, 0x3D, 0x3F, 0xEA },      -- (0xEA: the sixth bit, drug-inv.asi 0.55.0)
	-- set 191: sales to look at (yours, your corner crews'), what you carry, your corners and trap
	-- houses, gangs whose tax is due, corner sales counted for a gang's anger, gangs that have said so
	sold = {}, csold = {}, stash = {}, corners = {}, houses = {}, due = {}, cn = {}, said = {} }
local GS, gs_kill = {}, nil     -- set 101: the gangs' standing (below)
-- Set 177: the territories (T.list), the war being fought (W) and your men (T.homies).
-- Set 191: F is a fight with a block's men that is not (yet) a shootout for the block.
local T = { list = {}, at = nil, here = nil, homies = false, near = false, ring = 0, dirty = {}, back = 0, taken = {} }
local W, F = nil, nil
local t_save, t_pull = nil, nil
local new_spot, new_take, z_word, z_detail, st_add = nil, nil, nil, nil, nil      -- (version française, plus bas)
-- How many territories gang g holds.
local function t_held(g)
	local n = 0
	for _, t in T.list do
		n += t.gang == g and 1 or 0
	end
	return n
end
-- Set 191: is the spot in block t (a square)?
local function t_in(t, x, y)
	return math.abs(x - t.x) <= t.s / 2 and math.abs(y - t.y) <= t.s / 2
end
pcall(vise.events.on, "drug_cmd", function(text)
	if text == "p|tip" then
		RV.tip = true
	elseif text == "p|btip" then
		RV.btip = "tip"
	elseif text == "p|bfar" then
		RV.btip = "far"
	elseif text == "p|bcadd" or text == "p|bcdel" then      -- (version française) un coin pour les gros coups
		RV.nook = string.sub(text, 5)
	elseif type(text) == "string" and string.match(text, "^p|g[a-h]$") then
		RV.truce = string.byte(text, 4) - 96    -- set 101: a gang's truce row
	elseif type(text) == "string" and string.match(text, "^p|t[a-z]$") then
		RV.info = string.byte(text, 4) - 96      -- set 177: a territory's row (y the war, z your turf)
	elseif text == "p|zn" then
		RV.znew = true                           -- (version française) prendre un nouveau quartier
	elseif type(text) == "string" and (string.match(text, "^p|z[ogxdkprq]%a%a$") or string.match(text, "^p|z[bf]%a%a%a$")) then
		RV.zw = text                             -- (version française) un de tes blocs : sa page, GPS, abandon, suppression
	elseif type(text) == "string" and string.match(text, "^p|zu[a-c]%a%a$") then
		RV.up = string.byte(text, 5) - 96        -- (version française) améliorer un de tes blocs
		RV.up_t = T.list[(string.byte(text, 6) - 97) * 26 + string.byte(text, 7) - 96]
	elseif type(text) == "string" and string.match(text, "^p|rn|z%d+|.+$") then
		RV.zrn = text
	elseif type(text) == "string" and string.match(text, "^p|zt[a-h]$") then
		RV.tax = string.byte(text, 5) - 96       -- set 191: a gang's tax row
	elseif type(text) == "string" and string.match(text, "^p|zs[a-h]$") then
		RV.sup = string.byte(text, 5) - 96       -- set 191: a gang's supply row
	end
end)
-- Set 191: what the other scripts say is kept here; the tick reads it (notes_step).
pcall(vise.events.on, "drug_stash", function(text)          -- drug_dealer.luau: "Weed=12,Cocaine=139,..."
	RV.stash_note = text
end)
pcall(vise.events.on, "drug_mine", function(text)           -- drug_plug.luau: your corners
	RV.mine_note = text
end)
pcall(vise.events.on, "drug_traps_own", function(text)      -- drug_trap.luau: your trap houses
	RV.house_note = text
end)
pcall(vise.events.on, "drug_corner_sold", function(text)    -- drug_plug.luau: a corner crew's sale, "x|y|dollars"
	if #RV.csold < 40 then
		table.insert(RV.csold, text)
	end
end)
-- Set 210 (fronting, drug_plug.luau): a plug you did not pay sends a car of his men, the
-- drive-by's car. "drug_front_hit" "<his name>|<model>,<model>,...": one sets out when it can;
-- "drug_front_off": it is called off. Answered on "drug_front_end": "fought" or "left".
pcall(vise.events.on, "drug_front_hit", function(text)
	local name, models = string.match(tostring(text), "^([^|]*)|(.+)$")
	if name ~= nil then
		RV.front = { name = name, models = string.split(models, ",") }
	end
end)
pcall(vise.events.on, "drug_front_off", function()
	RV.front, RV.front_off = nil, true
end)
pcall(vise.events.on, "drug_robbed", function(text)         -- drug_dealer.luau: what a robbed trap house lost
	RV.robbed = text
end)
pcall(vise.events.on, "drug_rep", function(text)            -- set 195: drug_orders.luau: your level, "1" to "4"
	RV.rep_note = text
end)
do
	local ok, t = pcall(api.load, "turf_tier")
	RV.tier = ok and tonumber(t) or nil         -- nil: not heard yet (nothing is locked on a guess)
end
-- Set 195: may you supply a gang yet? And the words for when you may not.
local function sup_open()
	local need = CONFIG.gang.supply.tier or 1
	return need <= 1 or RV.tier == nil or RV.tier >= need
end
local function sup_level()
	local S = CONFIG.gang.supply
	return S.tier_names[S.tier] or "un plus gros nom", S.tier_at[S.tier] or 0, S.tier_names[RV.tier or 1] or "débutant"
end

local function say(text)
	api.log(TAG .. text)
	pcall(vise.events.emit, "drug_state", "M|" .. text)
end

local function down(key)
	local ok, value = pcall(api.key, key)
	return ok and value == true
end

local function hex(handle)
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(handle, 1, 16))
end

local function compass(dx, dy)
	return COMPASS[math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1]
end

-- The cash you carry (item 7c407083), or nil when the game does not say.
local function cash_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local best = nil
	for _, all in { false, true } do
		local ok2, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, 0x7c407083, all)
		if ok2 and type(n) == "number" and n >= 0 and (best == nil or n > best) then
			best = n
		end
	end
	return best
end

-- ---- What a gang's dealer holds, and markers -------------------------------------------
-- A fresh crew holds it, with new drugs and cash (C: CONFIG.rival, or CONFIG.dealer for a dealer).
local function rv_fill(r, C)
	local D = CONFIG.rival.drugs
	for i = 1, #CONFIG.rival.drug_names do
		r.stock[i] = 0
	end
	for _ = 1, C.kinds do
		local i = D[math.random(#D)]
		r.stock[i] += math.random(C.grams[1], C.grams[2])
	end
	r.cash = math.random(C.cash[1] // 10, C.cash[2] // 10) * 10
	local M = CONFIG.rival.men      -- (set 182c: gone since set 177's turf map, which broke dealer tips)
	r.s, r.wait, r.hit, r.left = 0, nil, false, M and math.random(M[1], M[2]) or 0
end

local function rv_gang(r)
	local G = CONFIG.rival.gangs
	return G[r.gang] or G[1]
end
local function rv_mark(r, on)
	if not r.icon then      -- set 92: a rival corner has no marker; drug_ui draws its turf ring
		r.blip = on and 1 or nil
	elseif r.blip and not on then
		local b = buffer.create(4)
		buffer.writei32(b, 0, r.blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		if buffer.readi32(b, 0) ~= 0 then      -- set 109: the plugin takes it off (drug-inv.asi 0.32)
			api.log(ASK .. "UNBL " .. r.blip)
		end
		r.blip = nil
	elseif on and r.blip == nil and DM_ok and not DMAP.ready(tick) then
		return      -- set 196: the markers' styles are not known yet
	elseif on and r.blip == nil then
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("rival", "blip_style_objective") or vise.joaat("blip_style_objective"), r.x, r.y, r.z + 1)
		r.blip = false      -- asked; looked at again in ten seconds
		if ok and type(id) == "number" and id ~= 0 then
			r.blip = id
			if not (DM_ok and DMAP.own("rival")) then      -- (set 196c: the style has its own picture)
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(r.icon or CONFIG.rival.icon), true)
			end
			pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat("blip_modifier_short_range"))     -- set 176y: not on the radar from afar
		end
		api.log(TAG .. (r.icon and "dealer" or "rival corner") .. ": map marker " .. tostring(ok and id))
	end
end

-- One marker a second; every ten seconds: one the game dropped (it does when you die) is made again.
local function rv_marks(list)
	local made = false
	for _, r in list do
		if RV.n % 10 == 5 and r.blip ~= nil then
			local ok, there = true, not r.icon
			if r.blip and r.icon then
				ok, there = blip_there(r.blip)
			end
			if ok and there ~= true then
				r.blip = nil
			elseif not r.icon then      -- set 92: a rival corner (id: its place); drug_ui rings it
				pcall(vise.events.emit, "drug_map", table.concat({ "c", math.floor(r.x) * 100000 + math.floor(r.y), r.x, r.y, r.z, 2 }, "|"))
			end
		elseif r.blip == nil and not made then
			made = true
			rv_mark(r, true)
		end
	end
end


-- A walkable spot on the street lo to hi metres off, clear of the corners, theirs and yours:
-- x, y, z (the ground) and how far, or nothing when this try found none.
-- set 105: apart (metres from other corners and zones) may be given: a tip's dealer only keeps 120 m.
local function rv_spot(lo, hi, apart)
	local a, far = math.random() * 2 * math.pi, lo + math.random() * (hi - lo)
	local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
		RV.x + math.sin(a) * far, RV.y + math.cos(a) * far, RV.z, 100.0, 3)
	local why = RV.why      -- (a dealer tip counts why spots fail: nav, inside, off, mine)
	if not ok or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or x ~= x or (x == 0 and y == 0) then
		if why then why[1] += 1 end
		return nil
	end
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	local d = math.sqrt((x - RV.x) ^ 2 + (y - RV.y) ^ 2)
	if (type(inside) == "number" and inside ~= 0) or d < lo * 0.7 or d > hi * 1.3 then
		if why then why[(type(inside) == "number" and inside ~= 0) and 2 or 3] += 1 end
		return nil
	end
	apart = (apart or 300) ^ 2
	for part in string.gmatch(RV.mine, "[^;]+") do
		local mx, my = string.match(part, "^(-?[%d.]+),(-?[%d.]+),")
		if mx ~= nil and (tonumber(mx) - x) ^ 2 + (tonumber(my) - y) ^ 2 < apart then
			if why then why[4] += 1 end
			return nil
		end
	end
	return x, y, z, d
end


-- One share in `share` of what r holds is yours (the drugs go where a closed corner's go, the
-- cash into your wallet as room allows): what it was, in words.
local function rv_give(r, share)
	local what = {}
	for i, g in r.stock do
		local n = math.ceil(g / share)
		if n > 0 then
			r.stock[i] -= n
			pcall(vise.events.emit, "drug_heat", "back|" .. n .. "|" .. CONFIG.rival.drug_names[i])
			table.insert(what, n .. " g " .. CONFIG.rival.drug_names[i])
		end
	end
	local cash = math.ceil(r.cash / share)
	if cash > 0 then
		r.cash -= cash
		pcall(vise.events.emit, "drug_aside", tostring(cash))      -- drug_dropoff.luau pays it in
		table.insert(what, "$" .. cash)
	end
	return what
end

local function tf_text(g, words)
	-- Set 176l ("the text that says youve been killing my people seems to show in hints and text it
	-- only needs to be text"): a gang's words are its text only, no hint line (was say(words)).
	pcall(vise.events.emit, "drug_state", "W|" .. rv_gang(g).name .. "|" .. words)
	api.log(TAG .. "gang text: " .. words)
end

-- ---- Set 101 (phase 4c): the gangs' standing, drive-bys, stash pay and bosses -------------
-- GS[g]: a anger, t truce days left, d (unused since set 177), h 1 = met (you were in its turf).
-- Set 191: w warnings given (1 a word, 2 held up or a last word, 3 they shoot), wq game days
-- since the last one, p 1 = you pay its tax, sp game days left of your pass as its supplier, owe
-- tax dollars due, o its order to you { i drug, n grams, pay, days left }. Storage "gangs" (nine
-- numbers a gang; an older save has four) and "gorders".
local function gs_save()
	local p, o = table.create(#GS), {}
	for g, s in GS do
		p[g] = table.concat({ s.a, s.t, s.d, s.h, s.w, s.wq, s.p, s.sp, s.owe }, ",")
		if s.o then
			table.insert(o, table.concat({ g, s.o.i, s.o.n, s.o.pay, s.o.days }, ","))
		end
	end
	pcall(api.save, "gangs", table.concat(p, ";"))
	pcall(api.save, "gorders", table.concat(o, ";"))
end
do
	local ok, text = pcall(api.load, "gangs")
	local i = 0
	for part in string.gmatch(ok and type(text) == "string" and text or "", "[^;]+") do
		local f = {}
		for n in string.gmatch(part, "%d+") do
			table.insert(f, tonumber(n))
		end
		if #f >= 4 and i < #CONFIG.rival.gangs then
			i += 1
			GS[i] = { a = math.min(f[1], CONFIG.gang.max_anger), t = f[2], d = 0, h = f[4], w = math.min(f[5] or 0, 3), wq = f[6] or 0,
				p = f[7] == 1 and 1 or 0, sp = f[8] or 0, owe = f[9] or 0 }      -- set 179: anger capped
		end
	end
	for g = i + 1, #CONFIG.rival.gangs do
		GS[g] = { a = 0, t = 0, d = 0, h = 0, w = 0, wq = 0, p = 0, sp = 0, owe = 0 }
	end
	local ok2, orders = pcall(api.load, "gorders")
	for g, d, n, pay, days in string.gmatch(ok2 and type(orders) == "string" and orders or "", "(%d+),(%d+),(%d+),(%d+),(%d+)") do
		local s = GS[tonumber(g)]
		if s and CONFIG.rival.drug_names[tonumber(d)] then
			s.o = { i = tonumber(d), n = tonumber(n), pay = tonumber(pay), days = tonumber(days) }
		end
	end
end
local function gname(g)
	return (CONFIG.rival.gangs[g] or CONFIG.rival.gangs[1]).name
end
-- Set 112: the app's rows take the short name (the phone has room for 28 letters a row; no
-- ":" in a row's name).
local function sname(t)
	return t.short or t.name
end
-- Dead men of the plugin's places (two numbers in bits, as rv_visit reads them).
local function dead_now()
	local n = 0
	for b = 1, #RV.dk do
		n += down(RV.dk[b]) and 2 ^ (b - 1) or 0
	end
	return n
end
-- n of gang g's men killed: angrier; a truce with it is over.
function gs_kill(g, n)
	local s = GS[g]
	if s == nil or n <= 0 then
		return
	end
	s.a = math.min(s.a + n, CONFIG.gang.max_anger)
	if s.t > 0 then
		s.t = 0
		tf_text({ gang = g }, "T'as brisé la trêve. On nous paie pas deux fois pour fermer les yeux.")
	end
	gs_save()
end
-- A new game day: truces run down, anger cools. Set 191: no flat pay for turf; your pull on the
-- blocks fades or holds, warnings are forgotten, a supplier's pass and an order run down, and the
-- day's tax is due.
local function gs_day()
	local ok, y = pcall(N, "CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
	if not ok or type(y) ~= "number" or y == RV.day then
		return
	end
	local first = RV.day == nil
	RV.day = y
	if first then
		return
	end
	local C, G = CONFIG.turf.control, CONFIG.gang
	local took = 0
	for _, t in T.list do
		local mine = 0      -- corners of yours on the block
		for _, c in RV.corners do
			mine += t_in(t, c.x, c.y) and 1 or 0
		end
		if t.gang == 0 then
			took += t.today or 0
			t.c = math.min(100, t.c + mine * C.hold)
		elseif mine == 0 and t.c > 0 and not (W and W.t == t) then
			t.c = math.max(0, t.c - C.fade)
		end
		t.today = 0
	end
	t_save()
	if took > 0 then
		say(string.format("Tes équipes ont fait $%d de plus sur ton territoire aujourd'hui.", took))
	end
	for g, s in GS do
		s.a = math.max(0, s.a - G.cool)
		if s.t > 0 then
			s.t -= 1
			if s.t == 0 then
				say("La trêve avec les " .. gname(g) .. " est terminée.")
			end
		end
		s.wq += 1
		if s.w > 0 and s.wq >= G.warn_days then
			s.w, s.wq = s.w - 1, 0
		end
		if s.sp > 0 then
			s.sp -= 1
			if s.sp == 0 then
				say("Les " .. gname(g) .. " n'ont rien reçu de toi depuis un moment : ton laissez-passer sur leurs blocs est terminé.")
			end
		end
		if s.o then
			s.o.days -= 1
			if s.o.days <= 0 then
				s.o = nil
				s.a = math.min(G.max_anger, s.a + G.short_anger)
				tf_text({ gang = g }, "On a attendu ce paquet. Propose pas ce que tu peux pas amener.")
			end
		end
		if s.owe > 0 then
			table.insert(RV.due, g)
		end
	end
	gs_save()
end
-- The app's row "Truce with ...": paid from BuckMe (set 180, "everything should be paid
-- through buckme on the trap app": drug_plug.luau "p|gpay|<price>", answered on
-- "drug_truce_paid"), then the truce. Set 191: a gang's tax for the day is paid the same way
-- (RV.due); BuckMe short of it and the deal is off.
local function gs_paid(g)
	local G = CONFIG.gang
	GS[g].t, GS[g].a = G.truce_days, 0
	gs_save()
	tf_text({ gang = g }, "L'argent est bon. On te laisse tranquille, toi et les tiens, pendant " .. G.truce_days .. " jours. Touche à un des nôtres et c'est fini.")
end
local function tax_paid(g, tax, paid)
	local G, s = CONFIG.gang, GS[g]
	s.owe = math.max(0, s.owe - tax)
	if paid then
		say(string.format("Les %s ont eu leurs $%d du jour.", gname(g), tax))
	else
		s.p, s.owe = 0, 0
		s.a = math.min(G.max_anger, s.a + G.short_anger)
		tf_text({ gang = g }, "Il manque du fric. Le deal est mort. Reste loin de nos blocs.")
	end
	gs_save()
end
local function gs_pay(ped)
	local G, p = CONFIG.gang, RV.gpay
	local done = RV.paid
	RV.paid = nil
	if done ~= nil then         -- BuckMe has answered
		if done.p.big then
			if done.ok then
				RV.big_buy, RV.big_kind = 40, done.p.big
			else
				say("BuckMe n'a pas les $" .. CONFIG.big[done.p.big].price .. " : pas de tuyau.")
			end
		elseif done.p.up then
			local b, t = done.p.up, done.p.t
			if done.ok and t.gang == 0 and (t.up or 0) // b % 2 == 0 then
				t.up = (t.up or 0) + b
				t_save()
				say(string.format("%s amélioré : %s.", t.name, b == 1 and "tes gars tirent mieux" or b == 2 and "tes gars portent un gilet"
					or "plus de vendeurs, et les ventes y rapportent " .. CONFIG.turf.up_sell .. "% de plus"))
			elseif not done.ok then
				say("BuckMe n'a pas assez : ton bloc n'est pas amélioré.")
			end
		elseif done.p.rs then
			local r = done.p.rs
			if done.ok and r.t.gang == 0 and not r.t.void then
				st_add(r.t, r.i, r.n)
				say(string.format("Réappro livré : %d g de %s dans le coffre de %s.", r.n, CONFIG.rival.drug_names[r.i], r.t.name))
				z_detail(r.t)
			elseif not done.ok then
				say("BuckMe n'a pas assez : pas de réappro.")
			end
		elseif done.p.zn then
			if done.ok then
				new_take(done.p.zn)
			else
				say("BuckMe n'a pas les $" .. CONFIG.turf.new.price .. " : pas de nouveau quartier.")
			end
		elseif done.p.tax then
			tax_paid(done.p.g, done.p.tax, done.ok)
		elseif done.ok then
			gs_paid(done.p.g)
		end
	end
	if RV.up and p == nil then
		local t, u = RV.up_t or T.here, CONFIG.turf.ups[RV.up]
		local b = 2 ^ (RV.up - 1)
		RV.up = nil
		if t and t.gang == 0 and (t.up or 0) // b % 2 == 0 then
			RV.gpay = { wait = 60, up = b, t = t }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. u[2])
			return
		end
	end
	RV.up = nil
	if RV.znew and p == nil then
		RV.znew = nil
		local at = new_spot(true)
		if at ~= nil then
			RV.gpay = { wait = 60, zn = at }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. CONFIG.turf.new.price)
			return
		end
	end
	RV.znew = nil
	if RV.truce and p == nil then
		local g = RV.truce
		local s = GS[g]
		if s == nil then
			RV.truce = nil
			return
		elseif s.t > 0 then
			say("Tu as une trêve avec les " .. gname(g) .. " : " .. s.t .. " jour" .. (s.t == 1 and "" or "s") .. ".")
		else
			RV.gpay = { g = g, wait = 60 }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. G.truce)
		end
	elseif p ~= nil then
		p.wait -= 1
		if p.wait <= 0 then
			RV.gpay = nil
			if p.big then
				say("Le paiement n'est pas passé : pas de tuyau.")
			elseif p.up then
				say("Le paiement n'est pas passé : ton bloc n'est pas amélioré.")
			elseif p.zn then
				say("Le paiement n'est pas passé : pas de nouveau quartier.")
			elseif p.rs then
				say("Le paiement n'est pas passé : pas de réappro.")
			elseif p.tax then
				tax_paid(p.g, p.tax, false)
			else
				say("Le paiement n'est pas passé : pas de trêve.")
			end
		end
	elseif #RV.due > 0 and RV.pay == nil then
		local g = table.remove(RV.due, 1)
		local s = GS[g]
		if s and s.owe > 0 then
			RV.gpay = { g = g, wait = 60, tax = s.owe }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. s.owe)
		end
	end
	RV.truce = nil
end
pcall(vise.events.on, "drug_truce_paid", function(text)
	local p = RV.gpay
	RV.gpay = nil
	if p ~= nil then
		RV.paid = { p = p, ok = text == "1" }
	end
end)
-- A drive-by: an angry gang's car comes for you (RV.drive while it is on).
local function gs_drive()
	local D, v = CONFIG.gang.drive, RV.drive
	if v ~= nil then
		local d = dead_now()
		if d > v.dead then
			if not v.front then
				gs_kill(v.g, d - v.dead)
			end
			v.dead = d
		end
		local far = (v.x - RV.x) ^ 2 + (v.y - RV.y) ^ 2 > D.give_up ^ 2
		if v.front and RV.front_off then        -- set 210: paid, or they got you: the car is called off
			v.told = true
		elseif v.made and tick > v.made + 5 * TPS and down(0xD5) then
			if v.front then
				v.told = true
				say("Tu as repoussé les tireurs de " .. v.name .. ". Il en enverra d'autres jusqu'à avoir son argent.")
				pcall(vise.events.emit, "drug_front_end", "fought")
			else
				say("Tu as repoussé les " .. gname(v.g) .. ". Ils y réfléchiront à deux fois.")
				GS[v.g].a = math.max(0, GS[v.g].a - CONFIG.gang.calm_down)
				gs_save()
			end
		elseif not far and tick < v.t0 + D.minutes * 60 * TPS then
			if v.made == nil and tick >= v.t0 + 15 * TPS then
				v.made = tick
				api.log(ASK .. "CUST Z")
				api.log(string.format("%sCUST A %.2f %.2f %.2f %d", ASK, v.x, v.y, v.z, v.h))
				local models = v.front and v.models or CONFIG.rival.gangs[v.g].models
				for k = 1, D.men do
					local a = math.rad(v.h + 90)
					api.log(string.format("%sCUST Y %d %.2f %.2f %.2f %d %s 0 4", ASK, 12 + k, v.x + math.cos(a) * (2 + k),
						v.y + math.sin(a) * (2 + k), v.z + 1, v.h, models[k % #models + 1]))
				end
				api.log(ASK .. "CUST B")
			end
			return
		end
		if v.front then       -- (a plug's car does not put the gangs' next one off)
			RV.drive, RV.front_off = nil, nil
			if not v.told then
				pcall(vise.events.emit, "drug_front_end", "left")
			end
		else
			RV.drive, RV.dnext = nil, tick + D.gap * 60 * TPS
		end
		api.log(ASK .. "CUST A 0")
		if v.made then
			api.log(ASK .. "CUST Z")
		end
		return
	end
	RV.front_off = nil
	if RV.front ~= nil then      -- set 210: a plug's men set out, where a gang's car could
		if T.at or W or (RV.big and RV.big.made) or (T.here and T.here.gang ~= 0) or RV.n % 5 ~= 0 or (DM_ok and DMAP.mission()) then
			return
		end
		local x, y, z = rv_spot(D.min, D.max)
		if x ~= nil then
			RV.drive = { front = true, name = RV.front.name, models = RV.front.models, g = 0, x = x, y = y, z = z,
				h = math.floor(math.deg(math.atan2(-(RV.x - x), RV.y - y))) % 360, t0 = tick, dead = 0 }
			RV.front = nil
			api.log(TAG .. "front: " .. RV.drive.name .. "'s car sets out for you")
		end
		return
	end
	if RV.dnext == nil then      -- set 179: none in the first minutes of play
		RV.dnext = tick + D.first * 60 * TPS
	end
	if T.at or W or (T.here and T.here.gang ~= 0) or tick < RV.dnext or RV.n % 60 ~= 30 then
		return
	end
	local who = nil
	for g, s in GS do
		if s.a >= CONFIG.gang.angry and s.t == 0 and t_held(g) > 0 and (who == nil or s.a > GS[who].a) then
			who = g
		end
	end
	if who == nil or math.random(100) > D.chance then
		return
	end
	local x, y, z = rv_spot(D.min, D.max)
	if x == nil then
		return
	end
	RV.drive = { g = who, x = x, y = y, z = z, h = math.floor(math.deg(math.atan2(-(RV.x - x), RV.y - y))) % 360, t0 = tick, dead = 0 }
	tf_text({ gang = who }, "T'as tué des nôtres. On sait où t'es. Regarde derrière toi.")
end

-- ---- Set 177: the turf map --------------------------------------------------------------------
-- T.list[i]: { name, x, y, z, r, gang (0: yours), hx, hy, hz (where its men hang out, found on
-- the ground the first time you come near), d (metres from you) }. Saved: "terr" (whose each
-- is, in order), "terr_spot" (i:x,y,z;...).
function t_save()
	local own, pull, spot, up = table.create(#T.list), table.create(#T.list), {}, {}
	for i, t in T.list do
		own[i] = tostring(t.gang)
		if t.gang ~= 0 then
			t.up = 0
		end
		up[i] = string.format("%d", t.up or 0)
		pull[i] = string.format("%.1f", t.c)
		if t.hx then
			table.insert(spot, string.format("%d:%.2f,%.2f,%.2f", i, t.hx, t.hy, t.hz))
		elseif t.void then
			table.insert(spot, i .. ":void")
		end
	end
	pcall(api.save, "terr", table.concat(own, ","))
	pcall(api.save, "terr_c", table.concat(pull, ","))      -- set 191: your pull on each
	pcall(api.save, "terr_spot", table.concat(spot, ";"))
	pcall(api.save, "terr_up", table.concat(up, ","))
end
do
	local C = CONFIG.turf
	for i, p in C.places do
		-- set 191: s its side, r half of it, home the gang whose block it is at the start, c your pull,
		-- e metres you are outside it, today what it paid your crews today
		T.list[i] = { name = p[1], x = p[2], y = p[3], z = p[4], s = p[5], r = p[5] / 2, gang = p[6], home = p[6], c = 0, d = 1e9,
			e = 1e9, i = i, today = 0 }
	end
	-- (version française) les quartiers pris en plus, après les autres : "terr_new"
	local okn, extra = pcall(api.load, "terr_new")
	for name, x, y, z, side, g in string.gmatch(okn and type(extra) == "string" and extra or "", "([^|;]+)|(-?[%d.]+)|(-?[%d.]+)|(-?[%d.]+)|([%d.]+)|(%d+)") do
		g = tonumber(g)
		if CONFIG.rival.gangs[g] and #T.list < #C.places + 40 then
			local i = #T.list + 1
			T.list[i] = { name = name, x = tonumber(x), y = tonumber(y), z = tonumber(z), s = tonumber(side), r = tonumber(side) / 2, gang = g, home = g,
				c = 0, d = 1e9, e = 1e9, i = i, today = 0, extra = true }
		end
	end
	-- (version française) les noms que tu as donnés aux blocs de départ : "terr_names" = "i=nom;..."
	local okm, given = pcall(api.load, "terr_names")
	for k, name in string.gmatch(okm and type(given) == "string" and given or "", "(%d+)=([^;]+)") do
		local t = T.list[tonumber(k)]
		if t ~= nil and not t.extra then
			t.name = name
		end
	end
	-- (version française) le stock de tes blocs ("terr_stock" = "i:g,g,...;") et leurs coffres ("terr_chest")
	local oks, st = pcall(api.load, "terr_stock")
	for k, list in string.gmatch(oks and type(st) == "string" and st or "", "(%d+):([%d,]+)") do
		local t = T.list[tonumber(k)]
		if t ~= nil then
			t.st = {}
			for g in string.gmatch(list, "%d+") do
				table.insert(t.st, tonumber(g))
			end
		end
	end
	local okc, ch = pcall(api.load, "terr_chest")
	for k, x, y, z in string.gmatch(okc and type(ch) == "string" and ch or "", "(%d+):(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)") do
		local t = T.list[tonumber(k)]
		if t ~= nil then
			t.chest = { x = tonumber(x), y = tonumber(y), z = tonumber(z), icon = C.stock.icon }
		end
	end
	local sig = #C.places .. "|" .. C.places[1][1] .. "|" .. C.places[#C.places][1]
	local okv, ver = pcall(api.load, "terr_v")
	local fresh = not (okv and ver == sig)
	if fresh then       -- set 177b: a new turf map: whose each is starts over
		pcall(api.save, "terr", "")
		pcall(api.save, "terr_spot", "")
		pcall(api.save, "terr_c", "")
		pcall(api.save, "terr_v", sig)
	end
	local ok, own = pcall(api.load, "terr")
	local i = 0
	for g in string.gmatch(ok and type(own) == "string" and own or "", "%d+") do
		i += 1
		if T.list[i] and (CONFIG.rival.gangs[tonumber(g)] or tonumber(g) == 0) then
			T.list[i].gang = tonumber(g)
		end
	end
	local oku, ups = pcall(api.load, "terr_up")
	local ui = 0
	for n in string.gmatch(oku and type(ups) == "string" and ups or "", "%d+") do
		ui += 1
		if T.list[ui] and T.list[ui].gang == 0 then
			T.list[ui].up = tonumber(n) % 8
		end
	end
	local ok3, pull = pcall(api.load, "terr_c")      -- set 191
	local j = 0
	for c in string.gmatch(ok3 and type(pull) == "string" and pull or "", "[%d.]+") do
		j += 1
		if T.list[j] then
			T.list[j].c = math.clamp(tonumber(c) or 0, 0, 100)
		end
	end
	for _, t in T.list do
		if t.gang == 0 and t.c <= C.control.lose then
			t.c = 100
		end
	end
	local ok2, spots = pcall(api.load, "terr_spot")
	for k, x, y, z in string.gmatch(ok2 and type(spots) == "string" and spots or "", "(%d+):(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)") do
		local t = T.list[tonumber(k)]
		if t then
			t.hx, t.hy, t.hz = tonumber(x), tonumber(y), tonumber(z)
		end
	end
	for k in string.gmatch(ok2 and type(spots) == "string" and spots or "", "(%d+):void") do
		local t = T.list[tonumber(k)]
		if t then
			t.void = true
		end
	end
	if fresh or not ok or type(own) ~= "string" or own == "" then
		-- the first load of set 177: the old zones and taken corners are gone (sets 84-101)
		pcall(api.save, "rivals", "")
		pcall(api.save, "turf", "")
		t_save()
		api.log(TAG .. "set 191: the turf map is new: " .. #T.list .. " square blocks (an older map, and whose each was, is cleared)")
	end
end

local function new_save()
	local p = {}
	for _, t in T.list do
		if t.extra then
			table.insert(p, string.format("%s|%.1f|%.1f|%.1f|%d|%d", t.name, t.x, t.y, t.z, t.s, t.home))
		end
	end
	pcall(api.save, "terr_new", table.concat(p, ";"))
end
local function t_mine()
	local n, names = 0, {}
	for _, t in T.list do
		if t.gang == 0 then
			n += 1
			table.insert(names, t.name)
		end
	end
	return n, names
end
local function far_words(t)
	return string.format("%d m %s", math.floor(t.d / 10 + 0.5) * 10, compass(t.x - RV.x, t.y - RV.y))
end
-- Set 191: the block a spot is in (nil: none).
local function t_at(x, y)
	for _, t in T.list do
		if not t.void and t_in(t, x, y) then
			return t
		end
	end
	return nil
end
-- You sell on gang g's blocks with its leave: a truce, its tax, or you supply it.
local function g_leave(g)
	local s = GS[g]
	return s ~= nil and (s.t > 0 or s.p == 1 or s.sp > 0)
end
-- Set 191: your pull on block t goes up or down by n. At 100 a gang's block is yours (its men walk
-- off); a block of yours at control.lose is its first gang's again. A shootout for it decides alone.
function t_pull(t, n)
	local C = CONFIG.turf
	local was = t.c
	t.c = math.clamp(t.c + n, 0, 100)
	T.csave = true
	if W and W.t == t then
		t.c = math.min(t.c, 99)
	elseif t.gang ~= 0 and t.c >= 100 then
		local g = t.gang
		t.gang, t.c, t.men = 0, 100, nil
		T.dirty[t.i] = true
		if T.at == t then
			api.log(ASK .. "CUST Z")
			T.at = nil
		end
		if F and F.t == t then
			F = nil
		end
		t_save()
		say(string.format("%s est à toi. Les %s ont lâché le bloc et tes gars le tiennent : tes équipes y vendent %d%% de plus et tes propres ventes rapportent %d%% de plus. Ils voudront le reprendre.",
			t.name, gname(g), C.hood, C.sell))
		api.log(TAG .. "block taken over time: " .. t.name)
	elseif t.gang == 0 and t.c <= C.control.lose and CONFIG.rival.gangs[t.home] then
		t.gang, t.c, t.men = t.home, C.control.back, nil
		T.dirty[t.i] = true
		t_save()
		say(string.format("Les %s sont de retour sur %s : le bloc est de nouveau à eux.", gname(t.home), t.name))
		api.log(TAG .. "block lost: " .. t.name)
	elseif t.gang ~= 0 and was < 50 and t.c >= 50 then
		say(string.format("%s : la moitié du bloc achète chez tes gars maintenant. Les %s l'ont remarqué.", t.name, gname(t.gang)))
	end
end
-- The square on the map: 1 yours, 2 a gang's, 3 fought over (drug_ui.luau: "q|id|x|y|z|kind|side").
local function t_ring(t)
	local kind = ((W and W.t == t) or (RV.atk and RV.atk.t == t)) and 3 or t.gang == 0 and 1 or 2
	pcall(vise.events.emit, "drug_map", table.concat({ "q", CONFIG.turf.ring_id + t.i, t.x, t.y, t.z, kind, t.s }, "|"))
end
local function t_rings()
	for i in T.dirty do
		if not T.list[i].void then
			t_ring(T.list[i])
		end
	end
	T.dirty = {}
	for _ = 1, CONFIG.turf.rings do     -- every ring is told again every ~15 s (drug_ui drops one not heard of for ~35 s)
		T.ring = T.ring % #T.list + 1
		if not T.list[T.ring].void then
			t_ring(T.list[T.ring])
		end
	end
end

-- Set 228 ("the gang members seem to stand in the middle of the road and they block the
-- traffic"): walkable ground is also the roadway. A point is off the road when the game says so
-- of it and, with r, of the four points r metres round it (a ring of men stands that wide).
local function off_road(x, y, z, r)
	for k = 0, (r and r > 0) and 4 or 0 do
		local a, d = k * math.pi / 2, k == 0 and 0 or r
		local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", x + math.sin(a) * d, y + math.cos(a) * d, z)
		if ok and road == true then
			return false
		end
	end
	return true
end

-- Where its men hang out: walkable ground near its middle, out of doors, off the road (set 228:
-- the first six tries are the old ones, twelve more follow; one on a road is only taken when
-- all eighteen are). again: a spot found earlier is looked at once more, from near by (roads
-- are only known near you), and moved when it is on a road and a better one is found.
local function t_spot(t, again)
	local wide = CONFIG.turf.ring + 0.6
	if again and (t.hx == nil or off_road(t.hx, t.hy, t.hz, wide)) then
		return true
	end
	local fall = nil
	for k = 0, 17 do
		local a = math.rad(k * 60 + t.i * 17 + (k >= 12 and 30 or 0))
		local f = k == 0 and 0 or t.r * (k < 6 and 0.35 or k < 12 and 0.2 or 0.5)
		local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
			t.x + math.sin(a) * f, t.y + math.cos(a) * f, t.e < 80 and RV.z or t.z, 60.0, 3)     -- set 191: your height while you are there
		if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and x == x and not (x == 0 and y == 0)
			and (x - t.x) ^ 2 + (y - t.y) ^ 2 < (t.r * 0.7) ^ 2 then
			local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
			if not (type(inside) == "number" and inside ~= 0) then
				if off_road(x, y, z, wide) then
					if again then
						api.log(TAG .. string.format("territory %s: its spot %.1f %.1f is on a road: moved", t.name, t.hx, t.hy))
						t.spots, t.men, t.gk = nil, nil, nil
					end
					t.hx, t.hy, t.hz = x, y, z
					t_save()
					api.log(TAG .. string.format("territory %s: its men hang out at %.1f %.1f %.1f", t.name, x, y, z))
					return true
				end
				fall = fall or { x, y, z }
			end
		end
	end
	if again then
		api.log(TAG .. string.format("territory %s: its spot %.1f %.1f is on a road, and no other was found: left", t.name, t.hx, t.hy))
		return true
	elseif fall then
		t.hx, t.hy, t.hz = fall[1], fall[2], fall[3]
		t_save()
		api.log(TAG .. string.format("territory %s: its men hang out at %.1f %.1f %.1f (on a road: nothing else was found)", t.name, fall[1], fall[2], fall[3]))
		return true
	end
	t.tries = (t.tries or 0) + (t.e < 60 and 1 or 0)
	if t.tries >= 4 then        -- set 177b: you are there and there is no ground to stand on: off the map
		t.void = true
		t_save()
		api.log(TAG .. "territory " .. t.name .. ": no walkable ground near its middle: dropped from the map")
	end
	return false
end

-- Set 189z22: VISE lets one script write 16 log lines a tick and drops the rest without a word
-- (counted in the game: 40 written, 16 arrived). A territory's 20 men are 20 lines for the plugin,
-- so they are queued here and sent a few a tick (step, at the end of this file). A line is only
-- sent while it still holds: the gang's men while that territory is the one you are at and there
-- is no war or drive-by, your men while that territory is the one they hang out in.
local QUEUE = { n = 0, i = 0 }
local function later(kind, t, line, grp)
	QUEUE.n += 1
	QUEUE[QUEUE.n] = { kind, t, line, grp }
end
-- Set 220 (performance): one line every third tick (it was five a tick). The plugin makes a man
-- the moment his line arrives, and five people made in a frame, eight frames running, showed as a
-- run of long frames each time a crew of 40 was put on its block (seen in the game's frame times:
-- about 13 frames over 50 ms in such a 10 seconds, 4.5 otherwise). A crew of 40 is there in 4
-- seconds now, not a quarter of one. A line that no longer holds is passed over at once.
local function queue_step()
	if QUEUE.i >= QUEUE.n then
		if QUEUE.n > 0 then
			QUEUE = { n = 0, i = 0 }
		end
		return
	end
	if tick % 3 ~= 0 then
		return
	end
	while QUEUE.i < QUEUE.n do
		QUEUE.i += 1
		local q = QUEUE[QUEUE.i]
		-- (version française) pas sous tes yeux : un homme à moins de `appear` mètres de toi n'est pas fait
		-- maintenant ; il le sera au prochain tour (toutes les 15 s), une fois que tu t'es éloigné
		local mx, my = string.match(q[3], "CUST [YK] %d+ (%S+) (%S+)")
		local close = mx ~= nil and (tonumber(mx) - RV.x) ^ 2 + (tonumber(my) - RV.y) ^ 2 < CONFIG.turf.appear ^ 2
		if not close and ((q[1] == "g" and T.at == q[2] and W == nil and RV.drive == nil) or (q[1] == "h" and T.homies == q[2] and (q[4] == nil or not T.taken[q[4]]))
			or (q[1] == "w" and W == q[2])) then      -- ajout local : "w", une vague de défense
			api.log(q[3])
			return
		end
	end
end

-- A gang's crew (places 1-crew) or your men (places 25-), standing about their spot.
local function t_crew(t, yours)
	local C, R = CONFIG.turf, CONFIG.rival
	local models = yours and C.homie_models or rv_gang(t).models
	local seed = math.floor(math.abs(t.hx) * 7 + math.abs(t.hy) * 13)
	local a = math.rad(seed % 360)
	local n = yours and C.homies or C.crew_old
	t.men = t.men or {}
	for k = 1, math.min(n, #R.spots) do
		if t.men[k] == nil then
			local p = R.spots[k]
			for _, f in { 1, 0.7, 0.4 } do
				local x, y = t.hx + (math.cos(a) * p[1] - math.sin(a) * p[2]) * f, t.hy + (math.sin(a) * p[1] + math.cos(a) * p[2]) * f
				local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, t.hz, 6.0, 3)
				if t.men[k] == nil and ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx
					and gx ~= 0 and (gx - x) ^ 2 + (gy - y) ^ 2 < 16 and math.abs(gz - t.hz) < 4 and off_road(gx, gy, gz) then      -- set 228
					t.men[k] = { gx, gy, gz + 1 }
				end
			end
			t.men[k] = t.men[k] or { t.hx + p[1] * 0.3, t.hy + p[2] * 0.3, t.hz + 1 }
		end
	end
	for k = 1, math.min(n, #R.spots) do
		local m, p = t.men[k], R.spots[k]
		local to = t.men[p[3]]
		local dx, dy = to and to[1] - m[1] or m[1] - t.hx, to and to[2] - m[2] or m[2] - t.hy
		later(yours and "h" or "g", t, string.format("%sCUST %s %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d", ASK, yours and "K" or "Y",
			yours and 24 + k or k, m[1], m[2], m[3], math.floor(math.deg(math.atan2(-dx, dy))) % 360,
			models[(seed + k) % #models + 1], p[4], p[5], t.hx, t.hy, t.hz + 1, R.roam))
	end
end
-- Set 192: a gang's men all over its block, in groups that hang out, talk and walk.
-- Key 0xEC: drug-inv.asi 0.55.0 or later: 44 places for them (man k stands in place(k): 21-24
-- are a plug's guards), job 6 (he walks beside another), acts 4-6 (1-3 in talk: a gesture every
-- few seconds), "CUST Z 1" (the living walk off, the dead stay).
local VK_BIG = 0xEC
local function place(k)
	return k <= 20 and k or k + 4
end
local function places()
	return down(VK_BIG) and 44 or 24
end
local function ground(x, y, z, r)
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, r, 3)
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and not (gx == 0 and gy == 0) then
		return gx, gy, gz
	end
	return nil
end
-- (version française) Un nouveau quartier où tu te tiens : son milieu, ou nil (et pourquoi, si tell).
local NEWDIR = { "Nord", "Nord-Est", "Est", "Sud-Est", "Sud", "Sud-Ouest", "Ouest", "Nord-Ouest" }
function new_spot(tell)
	local C = CONFIG.turf.new
	local why = nil
	local n = 0
	for _, t in T.list do
		n += (t.extra and not t.void) and 1 or 0
	end
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", RV.x, RV.y, RV.z)
	if n >= C.max then
		why = "Tu as déjà pris " .. C.max .. " nouveaux quartiers : c'est le maximum."
	elseif W ~= nil or F ~= nil then
		why = "Pas pendant une fusillade."
	elseif DM_ok and DMAP.mission() then
		why = "Pas pendant une mission."
	elseif type(inside) == "number" and inside ~= 0 then
		why = "Sors d'abord : un quartier se prend dehors."
	else
		for _, t in T.list do
			if not t.void and (t.x - RV.x) ^ 2 + (t.y - RV.y) ^ 2 < C.apart ^ 2 then
				why = "Trop près de " .. t.name .. " : éloigne-toi d'au moins " .. C.apart .. " m de son milieu."
				break
			end
		end
	end
	local x, y, z = nil, nil, nil
	if why == nil then
		x, y, z = ground(RV.x, RV.y, RV.z, 8.0)
		if x == nil then
			why = "Ici, personne ne peut marcher : choisis un coin de rue."
		end
	end
	if why ~= nil then
		if tell then
			say(why)
		end
		return nil
	end
	return { x = RV.x, y = RV.y, z = z }
end
function new_take(at)
	local C = CONFIG.turf.new
	-- le gang du bloc le plus proche vient le défendre
	local near, best = nil, math.huge
	for _, t in T.list do
		local d = (t.x - at.x) ^ 2 + (t.y - at.y) ^ 2
		if not t.void and CONFIG.rival.gangs[t.home] and d < best then
			near, best = t, d
		end
	end
	local g = near and near.home or math.random(#CONFIG.rival.gangs)
	local name = nil
	local home, hbest = nil, math.huge      -- (le nom vient d'un bloc de départ)
	for _, t in T.list do
		local d = (t.x - at.x) ^ 2 + (t.y - at.y) ^ 2
		if not t.extra and d < hbest then
			home, hbest = t, d
		end
	end
	near, best = home, hbest
	if near ~= nil and best < 1500 ^ 2 then
		-- le nom du quartier voisin, sans son dernier mot (Rockridge Strip : Rockridge), et la direction
		local stem = string.match(near.name, "^(.+) %S+$") or near.name
		name = NEWDIR[math.floor(math.atan2(at.x - near.x, at.y - near.y) / (math.pi / 4) + 0.5) % 8 + 1] .. " " .. stem
	else
		local n = 0
		for _, t in T.list do
			n += t.extra and 1 or 0
		end
		name = "Quartier " .. string.char(65 + n)
	end
	name = string.sub(string.gsub(name, "[|;:]", ""), 1, 24)
	for _, t in T.list do      -- (pas deux fois le même nom)
		if t.name == name then
			name = string.sub(name, 1, 22) .. " 2"
		end
	end
	local i = #T.list + 1
	local t = { name = name, x = at.x, y = at.y, z = at.z, s = C.side, r = C.side / 2, gang = g, home = g, c = 0, d = 1e9, e = 1e9, i = i,
		today = 0, extra = true }
	T.list[i] = t
	T.dirty[i] = true
	t_save()
	new_save()
	say(string.format("Nouveau quartier : %s, le carré sur ta carte. Les %s s'y installent pour le défendre. Mets-en %d à terre et c'est la guerre pour le bloc, comme pour les autres.",
		name, gname(g), CONFIG.turf.war_at))
	api.log(TAG .. string.format("a new block, %s, at %.1f %.1f %.1f, held by the %s", name, at.x, at.y, at.z, gname(g)))
end
-- The groups of a crew of n men: { kind, men } each.
local function t_groups(n, own)
	local list, left = {}, n
	for _, g in own and CONFIG.turf.own_layout or CONFIG.turf.layout do
		if left > 0 then
			local m = math.min(g[2], left)
			table.insert(list, { m == 1 and g[1] == "pair" and "walk" or g[1], m })
			left -= m
		end
	end
	while left > 0 do              -- (a layout too short for the crew: the rest walk about)
		table.insert(list, { "walk", 1 })
		left -= 1
	end
	return list
end
local TALK, STAND = { 4, 6, 4, 5 }, { 1, 3, 1, 2 }      -- a ring's clips: in talk (0.55.0), and as before
-- Version française : la place de ton homme k dans le plugin, et le groupe de coin qu'il emprunte.
-- (drug_plug.luau dit "drug_crew_grp" quand un de ses coins prend ou rend un groupe.)
local function own_place(k)
	if k <= 6 then
		return 24 + k, nil
	end
	local grp = k <= 14 and 3 or 2
	if T.taken[grp] then
		return nil, grp
	end
	return (grp - 1) * 8 + (k - 7) % 8 + 1, grp
end
pcall(vise.events.on, "drug_set", function(text)      -- la page Réglages : combien de tes gars par bloc
	local n = tonumber(string.match(tostring(text), "^men|(%d+)"))
	if n ~= nil and n ~= (CONFIG.turf.own_men or 22) then
		if n < (CONFIG.turf.own_men or 22) then
			T.cut, T.cut_at = n + 1, tick + 90      -- ceux en trop s'en vont, deux par tick
		else
			T.cut = nil
		end
		CONFIG.turf.own_men = n
		if T.homies and T.homies.men then
			T.homies.men = nil
		end
	end
end)
pcall(vise.events.on, "drug_crew_grp", function(text)
	local g, on = string.match(tostring(text), "^(%d)|(%d)")
	g = tonumber(g)
	if g == 2 or g == 3 then
		local was = T.taken[g]
		T.taken[g] = on == "1" or nil
		if on == "1" and not was and T.homies and T.homies.men then      -- ils lui laissent la place
			for k = (g - 1) * 8 + 1, g * 8 do
				api.log(ASK .. "CUST L " .. k)
			end
		end
	end
end)
local function t_gang_crew(t, own)
	local C = CONFIG.turf
	local big = not own and down(VK_BIG)
	local n = own and (C.own_men or 22) or big and C.crew or C.crew_old
	local groups = t_groups(n, own)
	local models = own and C.homie_models or rv_gang(t).models
	local seed = math.floor(math.abs(t.hx) * 7 + math.abs(t.hy) * 13)
	if t.spots ~= nil and #t.spots < #groups * 0.6 and (t.spots_try or 0) < 4 and RV.n >= (t.spots_at or 0) then
		t.spots = nil      -- (version française) trop peu de places trouvées : on recherche, un peu plus tard
	end
	if t.spots == nil or t.spots_for ~= #groups then        -- where each group is: the middle, then round it (out of doors)
		t.spots, t.spots_for, t.men, t.gk = { { t.hx, t.hy, t.hz } }, #groups, nil, nil
		t.spots_try, t.spots_at = (t.spots_try or 0) + 1, RV.n + 20
		for g = 2, #groups do     -- a sunflower spiral: evenly over the whole block
			local base = math.rad(seed % 360) + g * 2.39996
			local far = math.sqrt((g - 0.5) / #groups)
			local found = false       -- (set 189z22: a spot not found leaves no gap in the list)
			for _, turn in { 0, 0.45, -0.45 } do      -- set 228: off the road, so two more directions to try
				for _, f in { 1, 0.8, 1.1, 0.6, 0.9, 0.7 } do
					if not found then
						local x, y, z = ground(t.x + math.sin(base + turn) * t.r * C.spread * far * f, t.y + math.cos(base + turn) * t.r * C.spread * far * f, t.hz, 20.0)
						local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x or 0, y or 0, z or 0)
						if x and not (type(inside) == "number" and inside ~= 0) and (x - t.x) ^ 2 + (y - t.y) ^ 2 < t.r ^ 2
							and (x - t.hx) ^ 2 + (y - t.hy) ^ 2 > 12 ^ 2 and off_road(x, y, z, C.ring + 0.6) then
							found = true
							table.insert(t.spots, { x, y, z })
						end
					end
				end
			end
		end
		-- (version française) pas assez de places hors des routes : on en cherche encore, sans cette règle
		for g = #t.spots + 1, #groups do
			local base = math.rad(seed % 360) + g * 2.39996 + 1.1
			local far = math.sqrt((g - 0.5) / #groups)
			local x, y, z = ground(t.x + math.sin(base) * t.r * C.spread * far, t.y + math.cos(base) * t.r * C.spread * far, t.hz, 30.0)
			local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x or 0, y or 0, z or 0)
			if x and not (type(inside) == "number" and inside ~= 0) and (x - t.x) ^ 2 + (y - t.y) ^ 2 < t.r ^ 2 and (x - t.hx) ^ 2 + (y - t.hy) ^ 2 > 12 ^ 2 then
				table.insert(t.spots, { x, y, z })
			end
		end
		api.log(TAG .. "territory " .. t.name .. ": its " .. n .. " men are in " .. #groups .. " groups over " .. #t.spots .. " spots")
	end
	-- each man: where he stands, whom he faces, his clip, his job
	if t.gk == nil or t.gk_for ~= (own and 2 or big and 1 or 0) then     -- set 220: the ground points found so far, for this crew size
		t.gk, t.gk_for = {}, own and 2 or big and 1 or 0
	end
	local men, k = {}, 0
	for g, grp in groups do
		local a = t.spots[(g - 1) % #t.spots + 1]
		local kind, m = grp[1], grp[2]
		local turn = (seed + g * 77) % 360
		local first = k + 1
		for j = 1, m do
			k += 1
			local ang = math.rad(turn + (j - 1) * 360 / m)
			local ox, oy, face, act, job, r = 0, 0, turn, 0, 0, 15
			if kind == "hang" then              -- in a ring, each facing its middle
				ox, oy = math.sin(ang) * C.ring, math.cos(ang) * C.ring
				face = (math.deg(ang) + 180) % 360
				act = (big and TALK or STAND)[(j - 1) % 4 + 1]
			elseif kind == "pair" then          -- two side by side: the first walks about, the second beside him
				ox = (j - 1) * 1.1
				job, r = (j == 1 or not big) and 1 or 6, (j == 1 or not big) and C.walk or place(first)
			elseif kind == "walk" then
				job, r = 1, C.walk
			else                                -- a post: on his phone, or watching with his arms crossed
				act = g % 2 == 0 and 2 or 1
			end
			-- (set 220: a man's point on the ground is looked up once and kept; before, all 40 were
			-- asked of the game again in one tick at every 15-second refresh. One not found yet is
			-- asked again next time, as before.)
			local gk = t.gk[k]
			local x, y, z
			if gk then
				x, y, z = gk[1], gk[2], gk[3]
			else
				x, y, z = ground(a[1] + ox, a[2] + oy, a[3], 4.0)
				if x and (x - a[1] - ox) ^ 2 + (y - a[2] - oy) ^ 2 < 2.25 then
					t.gk[k] = { x, y, z }
				else
					x, y, z = a[1] + ox, a[2] + oy, a[3]
				end
			end
			-- (the game's headings: 0 north, counted anticlockwise; `face` is clockwise from north)
			men[k] = { x, y, z + 1, h = math.floor(360 - face) % 360, act = act, job = job, r = r, hx = a[1], hy = a[2], hz = a[3] + 1,
				deal = kind == "post" or (own and kind == "hang" and (j == 1 or j == 2 and (t.up or 0) >= 4)), face = face }        -- (set 193: a post deals; face: clockwise from north)
		end
	end
	t.men = men
	if own then
		local spots = {}
		for i, m in men do
			local at, grp = own_place(i)
			if at == nil then
				m.deal = false
			else
				spots[#spots + 1] = string.format("%.1f,%.1f,%.1f", m[1], m[2], m[3])
				later("h", t, string.format("%sCUST K %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d %d", ASK, at, m[1], m[2], m[3],
					m.h, models[(seed + i) % #models + 1], m.act, m.job, m.hx, m.hy, m.hz, m.r, math.max(C.own_kit, (t.up or 0) % 4)), grp)
			end
		end
		t.made = k
		pcall(vise.events.emit, "drug_men", "t|" .. table.concat(spots, ";"))      -- drug_journal.luau : ils restent de ton côté
		return
	end
	for i, m in men do
		later("g", t, string.format("%sCUST Y %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f %d", ASK, place(i), m[1], m[2], m[3],
			m.h, models[(seed + i) % #models + 1], m.act, m.job, m.hx, m.hy, m.hz, m.r))
	end
	t.made = k
end
local function homies_off()
	for k = 1, 22 do
		local at = own_place(k)
		if at ~= nil then
			api.log(ASK .. "CUST L " .. at)
			if k % 14 == 0 then
				T.offs = true      -- (16 lignes par tick au plus : la suite au tick d'après)
				break
			end
		end
	end
	pcall(vise.events.emit, "drug_men", "t|")
end

-- A wave of n of the gang's men from the side of the territory away from you, 55-80 m off;
-- with a car, four of them come in it (plugin job 4, the drive-by's car). Places W.slot on.
local function w_wave(n, car)
	local C, t = CONFIG.turf, W.t
	local models = CONFIG.rival.gangs[W.gang].models
	local dx, dy = t.x - RV.x, t.y - RV.y
	local l = math.sqrt(dx * dx + dy * dy)
	if l < 20 then
		local a = math.random() * 2 * math.pi
		dx, dy, l = math.sin(a), math.cos(a), 1
	end
	dx, dy = dx / l, dy / l
	local f = C.near[1] + math.random() * (C.near[2] - C.near[1])
	local cx, cy = RV.x + dx * f, RV.y + dy * f
	local ok, gx, gy, gz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", cx, cy, RV.z, 20.0, 3)
	local z = RV.z
	if ok and type(gx) == "number" and type(gy) == "number" and type(gz) == "number" and gx == gx and gx ~= 0 then
		cx, cy, z = gx, gy, gz
	end
	local h = math.floor(math.deg(math.atan2(-(RV.x - cx), RV.y - cy))) % 360
	local function send(line)       -- ajout local : en défense, par la file (16 lignes au plus par instant)
		if W.def then
			later("w", W, line)
		else
			api.log(line)
		end
	end
	local in_car = 0
	if car then
		in_car = math.min(4, n)
		send(string.format("%sCUST A %.2f %.2f %.2f %d", ASK, cx, cy, z, h))
	end
	for j = 0, n - 1 do
		local k = W.def and place(W.slot) or W.slot      -- défense : les places 21-24 (gardes du plug) sont sautées
		if k > places() then
			break
		end
		-- (ajout local : plus de 11, sur deux rangs ; une vague de 5 reste sur une ligne comme avant)
		local col, row = j, 0
		if n > 11 then
			col, row = j % 11, j // 11
		end
		local side = (col - math.min(n, 11) / 2) * 3
		local x, y = cx - dy * side + dx * row * 3, cy + dx * side + dy * row * 3
		local ok2, sx, sy, sz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 10.0, 3)
		if ok2 and type(sx) == "number" and type(sy) == "number" and type(sz) == "number" and sx == sx and sx ~= 0 then
			x, y = sx, sy
		end
		send(string.format("%sCUST Y %d %.2f %.2f %.2f %d %s 0 %d", ASK, k, x, y, (ok2 and type(sz) == "number" and sz == sz and sz ~= 0 and sz or z) + 1,
			h, models[(W.slot + j) % #models + 1], j < in_car and 4 or 0))
		W.slot += 1
	end
	send(ASK .. (W.def and ("CUST B " .. CONFIG.gang.hit.defend.aim) or "CUST B"))
	W.pending, W.sent = true, tick
end

-- Set 189z24 ("for the gang wars there should be a counter on how many of the enemies you have
-- to kill before its yours"), set 192: the men still to put down, of turf.war_kills. W.kills
-- counts them (the plugin's count of dead rivals as it goes up). The screen (drug_ui.luau) is
-- told every second, "left|1|1|place|gang"; "" when the war is over.
local function w_need()      -- ajout local : 22 pour défendre un bloc à toi, 30 pour un coin
	return W.def and (W.need or CONFIG.gang.hit.defend.men) or CONFIG.turf.war_kills
end
local function w_left()
	return math.max(1, w_need() - (W.kills or 0))
end
local function w_tell()
	-- Modification locale : pas de recherche policiere pendant la guerre de territoire.
	if W ~= nil then
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, 0)
		end
	end
	if W == nil then
		pcall(vise.events.emit, "drug_war", "")
	else
		pcall(vise.events.emit, "drug_war", string.format("%d|1|1|%s|%s", w_left(), W.t.name, gname(W.gang)))
	end
end

-- Set 191: a shootout for block t. It starts once you have put down turf.war_at of its men in a
-- fight (kills; the plugin's count of the dead stands at dead), not at the first blow. The crew
-- there is wave 1, so those you have put down count. It brings heat and the gang's anger.
local function w_start(t, kills, dead)
	local C, G = CONFIG.turf, CONFIG.gang
	local g = t.gang
	W = { t = t, gang = g, wave = 0, slot = place(t.made or 0) + 1, out = 0, dead = dead, on = true, next = nil, kills = kills }
	T.dirty[t.i] = true
	gs_kill(g, G.war_anger)
	pcall(vise.events.emit, "drug_heat", "add|" .. G.war_heat .. "|a shootout for a gang's block")
	say(string.format("C'est la guerre pour %s. Mets-en encore %d à terre chez les %s sans quitter leur bloc et il est à toi aujourd'hui. Ça amène de la pression, et ils reviendront se venger pendant des jours.",
		t.name, w_left(), gname(g)))
	api.log(TAG .. string.format("war for %s against the %s (%d down in the fight before it)", t.name, gname(g), kills))
end

local function w_end()
	local t = W.t
	if t.i then             -- (ajout local : la défense d'un coin n'a pas de carré)
		T.dirty[t.i] = true
	end
	api.log(ASK .. "CUST A 0")
	W = nil
	w_tell()
	T.at, T.zap, T.zx, T.zy = nil, tick + 45 * TPS, RV.x, RV.y      -- the bodies stay a while
	T.back = tick + 90 * TPS                -- and their crew is not back at once
	return t
end

-- Ajout local : le coup d'origine du mod sur un coin (braqué, ou son équipe prise pour cible).
local function corner_hit(c, opt, g)
	local C, H = CONFIG.turf, CONFIG.gang.hit
	pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|%s|%d|%s", c.x, c.y, opt, H.corner_off, gname(g)))
	local t = t_at(c.x, c.y)
	if t and t.gang == 0 then
		t_pull(t, -C.control.hit)
	end
end

-- Ajout local : la défense d'un bloc à toi.
local function d_stars()        -- à la fin de la fusillade, vivant : la police arrive (4 étoiles)
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok then
		return
	end
	local okd, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
	if okd and dead == true then
		return
	end
	pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, CONFIG.gang.hit.defend.stars)
end
local function d_won()
	local g = W.gang
	if down(VK_BIG) then            -- ceux qui restent debout s'en vont
		api.log(ASK .. "CUST Z 1")
	end
	local t = w_end()
	t.c = 100
	if GS[g] then
		GS[g].a = math.max(0, GS[g].a - CONFIG.gang.calm_down)
		gs_save()
	end
	t_save()
	d_stars()
	say(string.format("Tu as défendu %s ! Les %s se replient%s. La police arrive.", t.name, gname(g), t.corner and "" or ", le bloc reste à toi"))
	api.log(TAG .. "defence won: " .. t.name)
end
local function d_lost(why)
	local g, essai = W.gang, W.test
	local t = w_end()
	api.log(ASK .. "CUST Z")
	d_stars()
	if essai then
		say(string.format("%s Test : en vrai, les %s prendraient %s. Il reste à toi.", why, gname(g), t.name))
		return
	end
	if t.corner then        -- un coin : le coup d'origine
		corner_hit(t.corner, t.opt, g)
		say(string.format("%s Les %s s'en prennent à %s.", why, gname(g), t.name))
		api.log(TAG .. "corner defence lost: " .. t.name)
		return
	end
	t.gang, t.c, t.men = g, CONFIG.turf.control.back, nil
	t_save()
	say(string.format("%s Les %s prennent %s.", why, gname(g), t.name))
	api.log(TAG .. "defence lost: " .. t.name .. " (" .. why .. ")")
end

local function w_won()
	if W.def then
		return d_won()
	end
	local g = W.gang
	if down(VK_BIG) then            -- set 192: those still standing give up and walk off
		api.log(ASK .. "CUST Z 1")
	end
	local t = w_end()
	-- Modification locale : la police arrive une fois la guerre gagnee (3 etoiles).
	do
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok then
			pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", ped, 3)
		end
	end
	t.gang, t.c, t.men = 0, 100, nil
	t_save()
	local n = t_mine()
	say(string.format("%s est à toi ! Les %s ont quitté le bloc et tes gars le tiennent : tes équipes y vendent %d%% de plus et tes propres ventes rapportent %d%% de plus. Tu tiens %d bloc%s. Attends-toi à leur retour.",
		t.name, gname(g), CONFIG.turf.hood, CONFIG.turf.sell, n, n == 1 and "" or "s"))
	if t_held(g) == 0 then
		tf_text({ gang = g }, "Tu nous as tout pris. C'est pas fini.")
		say("Les " .. gname(g) .. " n'ont plus aucun territoire.")
	end
	api.log(TAG .. "war won: " .. t.name)
end

local function w_lost(why)
	if W.def then
		return d_lost(why)
	end
	local g = W.gang
	local t = w_end()
	api.log(ASK .. "CUST Z")
	say(string.format("%s Les %s gardent %s.", why, gname(g), t.name))
	api.log(TAG .. "war lost: " .. t.name .. " (" .. why .. ")")
end

-- Once a second while a war is on.
local function w_step(ped)
	local C, t = CONFIG.turf, W.t
	if W.corner then        -- (ajout local) un coin : "dans le bloc" = à moins de 45 m de lui
		local dc = math.sqrt((t.x - RV.x) ^ 2 + (t.y - RV.y) ^ 2)
		t.d, t.e = dc, dc - 45
	end
	local d = dead_now()
	if W.settle then             -- set 189z24: after "CUST Z" the plugin counts from nought again: wait for that
		if d == 0 or tick > W.settle then
			W.settle = nil
		end
		d = 0
	end
	if d > W.dead then
		W.kills = (W.kills or 0) + d - W.dead
		W.dead = d
	elseif d < W.dead and not W.settle then
		W.dead = d
	end
	w_tell()
	local ok, dead = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h,b->b", ped, false)
	if ok and dead == true then
		return w_lost("Tu es tombé.")
	end
	if W.kills >= w_need() then      -- set 192
		return w_won()
	end
	if t.e > C.out then          -- (set 191: metres outside the square)
		W.out += 1
		if W.out >= C.leave then
			return w_lost("Tu as quitté " .. t.name .. ".")
		elseif W.out == 1 or W.out % 5 == 0 then
			say(string.format("Retourne sur %s : %d s ou la fusillade est perdue.", t.name, C.leave - W.out))
		end
	else
		W.out = 0
	end
	-- (ajout local) défense : personne des leurs n'est encore là, et le plugin ne dit « dégagé » qu'une
	-- fois des morts comptés : la première vague part sans attendre ce signal.
	local clear = down(0xD5) or (W.def and W.wave == 0 and not W.pending and not W.settle)
	if W.pending then           -- a wave sent: wait till it is there (or 20 s, if none came)
		if not clear or tick > W.sent + 20 * TPS then
			W.pending = false
		end
		return
	end
	if not clear then
		return
	end
	-- set 192: nobody of theirs is left standing near you and it is not turf.war_kills yet: more come
	if W.next == nil then
		W.next = tick + C.wave_gap * TPS
		if not (W.def and W.wave == 0) then      -- (ajout local : la défense a déjà eu son message)
			say(string.format("Encore %d à mettre à terre. D'autres %s arrivent%s.", w_left(), gname(W.gang),
				W.wave + 2 >= C.car_from and ", certains en voiture" or ""))
		end
	elseif tick >= W.next then
		W.next = nil
		W.wave += 1
		local n = math.min(W.def and math.max(W.need or 0, CONFIG.gang.hit.defend.wave) or C.wave, w_left())
		if (W.def and place(W.slot + n - 1) or W.slot + n - 1) > places() then      -- set 189z22: no places left for them
			api.log(ASK .. "CUST Z")
			W.slot, W.dead = 1, 0
			W.settle = tick + 5 * TPS
		end
		w_wave(n, W.wave + 1 >= C.car_from)
	end
end

-- ---- Set 191: a fight, warnings, the hold-up -----------------------------------------------------
-- They are fighting you on their block: you hurt one, fired or aimed near them (the plugin), or
-- they had warned you enough. A fight with the men there, not a war: each man put down adds to
-- your pull, their anger and your heat, and at turf.war_at of them it is a shootout for the block.
local function f_step(at)
	local C, G = CONFIG.turf, CONFIG.gang
	local d = dead_now()
	if F == nil or F.t ~= at then
		F = { t = at, dead = 0, kills = 0 }
		gs_kill(at.gang, 1)
		say(string.format("Les %s de %s sont sur toi. Quitte leur bloc et ça s'arrête là ; mets-en %d à terre et c'est la guerre pour le bloc.",
			gname(at.gang), at.name, C.war_at))
		api.log(TAG .. "a fight on " .. at.name)
	end
	if d > F.dead then
		local n = d - F.dead
		F.dead, F.kills = d, F.kills + n
		gs_kill(at.gang, n)
		pcall(vise.events.emit, "drug_heat", "add|" .. n * G.kill_heat .. "|a gang's men put down")
		t_pull(at, n * C.control.kill)
	end
	if F and T.at == at and at.gang ~= 0 and F.kills >= C.war_at then
		local kills = F.kills
		F = nil
		w_start(at, kills, d)
	end
end

-- The plugin's work for a gang's men under pressure (drug-inv.asi 0.54.0): key 0xE3 is down while
-- it knows "CUST p <place> <1 walk up to you | 2 hold you up | 0 back to his spot>", key 0xE4
-- while a man holding you up has his gun on you from close by. An older plugin: neither.
local VK_PRESS, VK_HELD = 0xE3, 0xE4
-- Key 0xE6 (the same plugin): a fist fight. You hit one of them with your bare hands: only the
-- men near him come for you, unarmed. No guns until one dies, a second is knocked out, or a
-- weapon comes out.
local VK_FISTS = 0xE6
-- Up to n of block t's men nearest you are told `mode`; their places, or nil.
local function press(t, mode, n)
	if not down(VK_PRESS) or T.at ~= t or t.men == nil then
		return nil
	end
	local list = {}
	for k, m in t.men do
		if k <= (t.made or 0) then
			table.insert(list, { k = k, d = (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 })
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local men = {}
	for i = 1, math.min(n, #list) do
		men[i] = list[i].k
		api.log(string.format("%sCUST p %d %d", ASK, place(list[i].k), mode))
	end
	return #men > 0 and men or nil
end
-- The hold-up is over; mode: what its men are told (nil: nothing).
local function hold_end(mode)
	local h = RV.hold
	RV.hold = nil
	if h ~= nil and mode ~= nil then
		for _, k in h.men do
			api.log(string.format("%sCUST p %d %d", ASK, place(k), mode))
		end
	end
end
-- They take a share of what you carry: rob.drugs percent of each drug (drug_dealer.luau takes the
-- grams out), rob.cash percent of your cash (the plugin's own "pay" takes it from the wallet).
local function rob_you(ped, g)
	local R = CONFIG.gang.rob
	local what, more = {}, 0
	for name, n in RV.stash do
		local take = math.ceil(n * R.drugs / 100)
		if n > 0 and take > 0 then
			pcall(vise.events.emit, "drug_give", name .. "=-" .. take)
			RV.stash[name] = n - take
			if #what < 4 then
				table.insert(what, take .. " g de " .. name)
			else
				more += 1
			end
		end
	end
	local cash = cash_of(ped) or 0
	local take = math.min(R.max_cash, math.floor(cash * R.cash / 100))
	if take > 0 then
		pcall(vise.events.emit, "drug_cash_hold", "")
		api.log(string.format("drug_dealer: INV P 7c407083 %d %s 0 %d", take, hex(ped), cash))
		table.insert(what, "$" .. take)
	end
	say(#what == 0 and string.format("Les %s t'ont fait les poches et n'ont rien trouvé d'intéressant. \"La prochaine fois on demande pas.\"", gname(g))
		or string.format("Les %s t'ont pris %s%s. \"La prochaine fois on demande pas.\" Payer leur taxe ou les fournir t'achète leur accord.", gname(g),
			table.concat(what, ", "), more > 0 and " et plus" or ""))
	api.log(TAG .. "held up by the " .. gname(g) .. ": " .. table.concat(what, ", "))
end
-- A sale of yours on gang block t without its leave: a word, then the hold-up, then guns.
local function warn_up(t)
	local G = CONFIG.gang
	local g, s = t.gang, GS[t.gang]
	if s == nil or W or F or RV.hold or RV.drive then
		return
	end
	s.wq = 0
	-- Version française : quatre minutes entre deux paliers (posté, tu vends toutes les dix
	-- secondes : ils passaient des mots aux balles en une minute).
	RV.wt = RV.wt or {}
	if s.w > 0 and tick < (RV.wt[g] or 0) then
		return
	end
	RV.wt[g] = tick + G.warn_wait * TPS
	if s.w == 0 then
		s.w = 1
		press(t, 1, 1)
		say(string.format("Un gars des %s a repéré cette vente. \"C'est notre bloc. Va vendre ailleurs.\" Recommence et ils prennent ce que tu portes. Payer leur taxe, ou les fournir, t'achète leur accord (ZONES dans l'appli).",
			gname(g)))
	elseif s.w == 1 then
		s.w = 2
		local men = press(t, 2, G.rob.men)
		if men then
			RV.hold = { t = t, g = g, men = men, t0 = tick, x = RV.x, y = RV.y, still = 0 }
			say(string.format("Les %s t'avaient prévenu. Ils arrivent armes au poing : ne bouge pas et ils prennent une part de ce que tu portes. Fuis ou sors un flingue et ils tirent.", gname(g)))
		else
			say(string.format("Les %s : \"Dernière fois qu'on demande. Vends encore sur ce bloc et on tire.\"", gname(g)))
		end
	else
		s.w = 3
		s.a = math.min(G.max_anger, s.a + 2)
		api.log(ASK .. "CUST B")
		say(string.format("Les %s t'avaient prévenu. Ils ouvrent le feu.", gname(g)))
	end
	gs_save()
	api.log(TAG .. "warning " .. s.w .. " from the " .. gname(g) .. " on " .. t.name)
end
-- Once a second while they hold you up.
local function hold_step(ped)
	local h = RV.hold
	if h == nil then
		return
	end
	local R, G, s = CONFIG.gang.rob, CONFIG.gang, GS[h.g]
	if T.at ~= h.t or W then
		RV.hold = nil               -- they are gone
	elseif down(0xD4) or down(VK_FISTS) then
		RV.hold = nil               -- it is a fight now: you hit one, aimed or fired
		s.w = 3
		gs_save()
	elseif (RV.x - h.x) ^ 2 + (RV.y - h.y) ^ 2 > R.run ^ 2 then
		hold_end(nil)
		s.w = 3
		s.a = math.min(G.max_anger, s.a + 2)
		gs_save()
		api.log(ASK .. "CUST B")
		say(string.format("Tu as fui les %s. Ils tirent.", gname(h.g)))
	elseif down(VK_HELD) then
		h.still += 1
		if h.still >= R.still then
			rob_you(ped, h.g)
			hold_end(0)
		end
	elseif tick > h.t0 + R.wait * TPS then
		hold_end(0)
		say(string.format("Les %s laissent passer pour cette fois.", gname(h.g)))
	end
end

-- Once a second: where you are, the gang's crew or your men there, the start of a war.
local function t_step(ped)
	local C = CONFIG.turf
	local here = nil
	for _, t in T.list do
		local dx, dy = math.abs(t.x - RV.x), math.abs(t.y - RV.y)
		t.d = math.sqrt(dx * dx + dy * dy)
		t.e = math.max(dx, dy) - t.s / 2        -- set 191: metres outside its square (inside: 0 or less)
		if t.e <= 0 and here == nil and not t.void then
			here = t
		end
	end
	if here ~= T.here then
		T.here = here
		if here and W == nil then
			if here.gang == 0 then
				say("Ton territoire : " .. here.name .. ".")
			else
				if GS[here.gang] and GS[here.gang].h == 0 then
					GS[here.gang].h = 1         -- a gang you have met: its truce row
					gs_save()
				end
				local s = GS[here.gang]
				say(here.name .. ", territoire des " .. gname(here.gang) .. ". " .. (s == nil and "" or s.t > 0 and "Vous avez une trêve : ils te laissent tranquille."
					or s.p == 1 and "Tu paies leur taxe : vends librement." or s.sp > 0 and "Tu les fournis : vends librement."
					or s.w >= 2 and "Ils t'ont prévenu : vends ici et ça va mal tourner."
					or "Vends ici sans leur accord et ils voudront te dire deux mots."))
			end
		end
	end
	-- set 119: drug_streets.luau puts the turf's people on the street ("" = nobody's)
	local zone = ""
	if here and here.gang == 0 then
		zone = "your gang|" .. table.concat(C.homie_models, ",")
	elseif here then
		zone = gname(here.gang) .. "|" .. table.concat(rv_gang(here).models, ",")
	end
	RV.zn = (RV.zn or 0) + 1
	if zone ~= RV.zone or RV.zn % 20 == 0 then
		RV.zone = zone
		pcall(vise.events.emit, "drug_zone", zone)
	end
	-- (version française) les corps : enlevés par le plugin deux minutes après "CUST Z". Si des hommes
	-- d'un bloc sont là à ce moment, on attend que tu sois à `bodies` mètres : leur équipe est refaite.
	if T.zap and tick > T.zap and W == nil and not (RV.big and RV.big.made) then
		local far = T.zx == nil or (T.zx - RV.x) ^ 2 + (T.zy - RV.y) ^ 2 > CONFIG.turf.bodies ^ 2
		if T.at == nil or far then
			T.zap = nil
			api.log(ASK .. "CUST Z")
			if T.at ~= nil then
				T.at.men, T.at.gk = nil, nil
				T.at = nil
			end
		end
	end
	if W then
		w_step(ped)
	end
	-- the hang-out spot of the territory nearest you, found once
	-- (set 177b: the one you stand in first, then the nearest; one a second)
	local seek, sd = nil, math.huge
	if here and here.hx == nil then
		seek = here
	else
		for _, t in T.list do
			if t.hx == nil and not t.void and t.d < t.r + 300 and t.d < sd then
				seek, sd = t, t.d
			end
		end
	end
	if seek then
		t_spot(seek)
	end
	-- a gang's crew at its spot
	local at = T.at
	if at and (W == nil or W.t ~= at) and (at.gang == 0 or math.sqrt((at.hx - RV.x) ^ 2 + (at.hy - RV.y) ^ 2) > C.crew_range + 60) then
		RV.fists = nil
		if F and F.t == at then         -- set 191: you got off their block in a fight
			F = nil
			if at.gang ~= 0 then
				say(string.format("Tu as semé les %s. Ils s'en souviendront.", gname(at.gang)))
			end
			T.back = tick + 120 * TPS
		end
		api.log(ASK .. "CUST Z")
		T.at = nil
	elseif at and W == nil and F and F.t == at and down(0xD5) then
		-- set 191: every man near you is down or has run, and it never became a shootout
		F = nil
		T.at, T.zap, T.zx, T.zy = nil, tick + 45 * TPS, RV.x, RV.y
		T.back = tick + 120 * TPS
		say(string.format("Les %s de %s sont à terre ou partis. Leurs gars reviendront, et ils s'en souviendront.", gname(at.gang), at.name))
	elseif at and W == nil and down(0xD4) then
		f_step(at)          -- set 191: a fight first (it was: a war at the first blow)
	elseif at and W == nil and F == nil and at.gang ~= 0 and down(VK_FISTS) then
		if RV.fists ~= at then      -- set 191: a punch is a fist fight, not a war
			RV.fists = at
			gs_kill(at.gang, 1)
			say(string.format("Tu as frappé un gars des %s. Pour l'instant c'est aux poings avec ceux autour de lui : tue-en un, assomme un deuxième ou sors une arme et les flingues sortent.",
				gname(at.gang)))
			api.log(TAG .. "a fist fight on " .. at.name)
		end
	elseif W == nil and F == nil and tick >= T.back and RV.drive == nil and not (RV.big and RV.big.made) and (at == nil or (here and here ~= at and here.gang ~= 0 and here.hx)) then
		-- set 177b: the crew of the territory you stand in, else of the nearest gang spot in range
		local pick, pd = nil, C.crew_range ^ 2
		if here and here.gang ~= 0 and here.hx then
			pick = here
		else
			for _, t in T.list do
				local dd = t.hx and (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 or math.huge
				if t.gang ~= 0 and not t.void and dd < pd then
					pick, pd = t, dd
				end
			end
		end
		if pick and pick ~= at then
			api.log(ASK .. "CUST Z")
			T.at, pick.men, pick.gk = pick, nil, nil      -- (set 220: a new visit looks its ground points up afresh)
			if not pick.road_seen then      -- set 228: once a session, is their spot on a road?
				pick.road_seen = true
				t_spot(pick, true)
			end
			t_gang_crew(pick)
		elseif at and RV.n % 15 == 0 then
			t_gang_crew(at)
		end
	elseif at and W == nil and RV.n % 15 == 0 then
		t_gang_crew(at)
	end
	-- your men at a territory of yours (also while a gang attacks it: they fight with you)
	local mine = nil
	for _, t in T.list do
		if t.gang == 0 and t.hx and (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 < C.crew_range ^ 2 then
			mine = t
		end
	end
	if mine and (W == nil or W.t == mine or W.corner) then
		if T.homies ~= mine or RV.n % 15 == 0 then
			if T.homies ~= mine then
				mine.men, mine.gk = nil, nil
			end
			T.homies = mine
			t_gang_crew(mine, true)
		end
	elseif T.homies then
		T.homies = false
		homies_off()
	end
	-- drug_plug.luau: you stand with your men (lock on + Triangle: recruit one)
	local near = T.homies ~= false and (T.homies.hx - RV.x) ^ 2 + (T.homies.hy - RV.y) ^ 2 < 35 ^ 2
	if near ~= T.near or RV.n % 10 == 0 then
		T.near = near
		pcall(vise.events.emit, "drug_homies", near and "1" or "0")
	end
end

-- ---- Set 191: sales on the blocks, a gang's leave, hitting back -------------------------------
-- What the other scripts said since the last second: what you carry, your corners, your houses.
local function notes_step()
	local n = RV.rep_note
	if n ~= nil then            -- set 195
		RV.rep_note = nil
		local t = tonumber(n)
		if t and t ~= RV.tier then
			RV.tier = t
			pcall(api.save, "turf_tier", t)
		end
	elseif RV.tier == nil and RV.n % 20 == 11 then
		pcall(vise.events.emit, "drug_rep_ask", "")
	end
	n = RV.stash_note
	if n ~= nil then
		RV.stash_note = nil
		RV.stash = {}
		for name, g in string.gmatch(tostring(n), "([^,=]+)=(%d+)") do
			RV.stash[name] = tonumber(g)
		end
	end
	n = RV.mine_note
	if n ~= nil then
		RV.mine_note = nil
		RV.mine = tostring(n)
		RV.corners = {}
		for x, y in string.gmatch(RV.mine, "(-?[%d.]+),(-?[%d.]+),[^;]*") do
			table.insert(RV.corners, { x = tonumber(x), y = tonumber(y) })
		end
	end
	n = RV.house_note
	if n ~= nil then
		RV.house_note = nil
		RV.houses = {}
		for name, x, y, id in string.gmatch(tostring(n), "([^;|]+)|(-?[%d.]+),(-?[%d.]+),-?[%d.]+|?(%d*)") do
			table.insert(RV.houses, { name = name, x = tonumber(x), y = tonumber(y), id = tonumber(id) })
		end
	end
	if RV.n % 60 == 2 then
		pcall(vise.events.emit, "drug_stash_ask", "")
	end
end

-- Set 177: a sale on your turf pays more (drug_dropoff.luau: "drug_sold_cash", the price).
-- Set 191: the sale is kept for the tick (sales_step): on a gang's block it is its tax, or your
-- pull and its warning.
pcall(vise.events.on, "drug_sold_cash", function(text)
	local price = tonumber(text)
	if price and #RV.sold < 20 then
		table.insert(RV.sold, price)
	end
end)
-- Version française : posté sur le bloc d'un gang, tu sais que ces hommes ne sont pas les tiens.
pcall(vise.events.on, "drug_state", function(text)
	if type(text) == "string" and string.sub(text, 1, 2) == "U|" then
		RV.posted = string.sub(text, 3, 3) == "1"
	end
end)
local function sales_step()
	local C, G = CONFIG.turf, CONFIG.gang
	local b = RV.posted and T.here or nil
	if b ~= nil and b.gang ~= 0 and GS[b.gang] ~= nil and not g_leave(b.gang) then
		if RV.posted_at ~= b then
			RV.posted_at = b
			say(string.format("Tu es chez les %s (%s) : ces hommes ne sont pas tes gardes. Si tu vends ici, ils te préviennent, puis te braquent, puis tirent. Paie leur taxe ou va ailleurs.",
				gname(b.gang), b.name))
		end
	elseif not RV.posted then
		RV.posted_at = nil
	end
	while #RV.sold > 0 do
		local price = table.remove(RV.sold, 1)
		local t = T.here
		local s = t and GS[t.gang] or nil
		if t and t.gang == 0 then
			local extra = math.floor(price * (C.sell + ((t.up or 0) >= 4 and C.up_sell or 0)) / 100)
			if extra > 0 then
				pcall(vise.events.emit, "drug_aside", tostring(extra))
				say(string.format("Vendu sur ton territoire (%s) : $%d de plus.", t.name, extra))
			end
		elseif s and s.p == 1 then
			local tax = math.floor(price * G.tax / 100)
			if tax > 0 then
				s.owe += tax
				gs_save()
				say(string.format("Taxe des %s sur cette vente : $%d. Tu leur dois $%d au changement de jour.", gname(t.gang), tax, s.owe))
			end
		elseif s and not g_leave(t.gang) then
			local g = t.gang
			t_pull(t, C.control.own)
			if t.gang == g then
				warn_up(t)
			end
		end
	end
	-- your corner crews' sales ("x|y|dollars"): more on your turf, the tax or your pull on a gang's
	while #RV.csold > 0 do
		local x, y, dollars = string.match(tostring(table.remove(RV.csold, 1)), "^(-?[%d.]+)|(-?[%d.]+)|(%d+)")
		x, y, dollars = tonumber(x), tonumber(y), tonumber(dollars)
		local t = x and y and dollars and t_at(x, y) or nil
		local s = t and GS[t.gang] or nil
		if t and t.gang == 0 then
			local more = math.floor(dollars * (C.hood + ((t.up or 0) >= 4 and C.up_sell or 0)) / 100 + 0.5)
			if more > 0 then
				t.today = (t.today or 0) + more
				pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|cash|%d|", x, y, more))
			end
		elseif s and s.p == 1 then
			local tax = math.floor(dollars * G.tax / 100 + 0.5)
			if tax > 0 then
				pcall(vise.events.emit, "drug_corner_fx", string.format("%.2f|%.2f|cash|%d|", x, y, -tax))
			end
		elseif s and not g_leave(t.gang) then
			local g = t.gang
			if not RV.said[g] then
				RV.said[g] = true
				tf_text({ gang = g }, "Tes gars vendent ici : " .. t.name .. ". C'est notre bloc. Bouge-les, paie-nous, ou on les bouge.")
			end
			RV.cn[g] = (RV.cn[g] or 0) + 1
			if RV.cn[g] >= G.sell_anger then
				RV.cn[g] = 0
				s.a = math.min(G.max_anger, s.a + 1)
				gs_save()
			end
			t_pull(t, C.control.crew)
		end
	end
end

-- The nearest block gang g holds.
local function g_block(g)
	local best = nil
	for _, t in T.list do
		if t.gang == g and not t.void and (best == nil or t.d < best.d) then
			best = t
		end
	end
	return best
end
local function order_words(o)
	return string.format("%d g de %s pour $%d", o.n, CONFIG.rival.drug_names[o.i], o.pay)
end
-- Once a second: the app's tax and supply rows, and handing a gang its order.
local function deal_step(ped)
	local G = CONFIG.gang
	local g = RV.tax
	RV.tax = nil
	local s = g and GS[g] or nil
	if s then
		if s.p == 1 then
			s.p = 0
			if s.owe > 0 then
				table.insert(RV.due, g)
			end
			say("Tu ne paies plus les " .. gname(g) .. ". Vends sur leurs blocs maintenant et c'est à tes risques.")
		elseif s.a >= G.angry then
			say("Les " .. gname(g) .. " veulent du sang, pas une part. Achète d'abord une trêve.")
		else
			s.p, s.w = 1, 0
			say(string.format("Marché conclu. %d%% de ce que toi et tes équipes vendez sur les blocs des %s est pour eux : la part des équipes est prise sur le coin, la tienne via BuckMe au changement de jour. Ils te laissent tranquille là-bas, et ton influence sur ces blocs n'augmente plus tant que tu paies.",
				G.tax, gname(g)))
		end
		gs_save()
	end
	g = RV.sup
	RV.sup = nil
	s = g and GS[g] or nil
	if s then
		local t = g_block(g)
		if s.o then
			say(string.format("Les %s attendent %s, encore %d jour%s de jeu. Apporte ça à leurs hommes sur n'importe lequel de leurs blocs%s, à pied.", gname(g), order_words(s.o),
				s.o.days, s.o.days == 1 and "" or "s", t and (" (le plus proche : " .. t.name .. ", " .. far_words(t) .. ")") or ""))
		elseif not sup_open() then          -- set 195 (the older plugin: no leader to turn you down)
			local need, at, you = sup_level()
			say(string.format("Les %s n'achètent à personne en dessous de %s ($%d gagnés). Tu es %s.", gname(g), need, at, you))
		elseif s.a >= G.angry then
			say("Les " .. gname(g) .. " veulent du sang, pas ta came. Achète d'abord une trêve.")
		elseif t == nil then
			say("Les " .. gname(g) .. " ne tiennent aucun bloc où te rencontrer.")
		else
			local D, S = CONFIG.rival, G.supply
			local i = D.drugs[math.random(#D.drugs)]
			local n = S.grams[math.random(#S.grams)]
			s.o = { i = i, n = n, pay = math.max(10, math.floor(n * (D.bulk[i] or D.price[i] * S.pay / 100) / 10) * 10), days = S.days }
			gs_save()
			say(string.format("Les %s prendront %s. Apporte ça à leurs hommes sur n'importe lequel de leurs blocs (le plus proche : %s, %s) sous %d jours de jeu, à pied. Continue à les fournir et tu vends librement sur leurs blocs.",
				gname(g), order_words(s.o), t.name, far_words(t), S.days))
		end
	end
	-- the hand-over: you stand by one of their men, on foot, with the weight on you
	local at = T.at
	if RV.short ~= nil and RV.short ~= at then
		RV.short = nil
	end
	s = at and at.gang ~= 0 and GS[at.gang] or nil
	if s == nil or s.o == nil or W or F or RV.hold or at.men == nil or down(0xD4) then
		return
	end
	local near = false
	for k, m in at.men do
		if k <= (at.made or 0) and (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 < G.supply.reach ^ 2 then
			near = true
		end
	end
	local okf, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", ped)
	if not near or not okf or foot ~= true then
		return
	end
	local o = s.o
	local name = CONFIG.rival.drug_names[o.i]
	local have = RV.stash[name] or 0
	if have >= o.n then
		pcall(vise.events.emit, "drug_give", name .. "=-" .. o.n)
		pcall(vise.events.emit, "drug_aside", tostring(o.pay))
		pcall(vise.events.emit, "drug_anim", "")
		RV.stash[name] = have - o.n
		s.o, s.sp, s.w = nil, G.supply.pass_days, 0
		s.a = math.max(0, s.a - G.supply.calm)
		gs_save()
		say(string.format("Les %s ont pris %d g de %s : $%d. Tu es leur fournisseur pour %d jours de jeu : pas de taxe, pas d'embrouille sur leurs blocs.",
			gname(at.gang), o.n, name, o.pay, G.supply.pass_days))
		api.log(TAG .. "supplied the " .. gname(at.gang) .. ": " .. order_words(o))
	elseif RV.short ~= at then
		RV.short = at
		say(string.format("Les %s veulent %s. Tu en portes %d g.", gname(at.gang), order_words(o), have))
	end
end

-- Ajout local : un gang arrive sur un bloc à toi. Une fois par seconde.
local function atk_step()
	local A = RV.atk
	if A == nil then
		return
	end
	local t, D = A.t, CONFIG.gang.hit.defend
	if A.corner then            -- ajout local : un coin attaqué (tes gars du coin restent tels qu'ils sont)
		local c = A.corner
		local dc = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
		if W == nil and F == nil and dc < 45 then
			api.log(ASK .. "CUST Z")
			T.at = nil
			local P = { name = A.name, x = c.x, y = c.y, z = RV.z, s = 90, r = 45, d = dc, e = dc - 45, gang = 0, c = 100,
				corner = c, opt = A.opt }
			W = { t = P, gang = A.g, wave = 0, slot = 1, out = 0, dead = 0, settle = tick + 5 * TPS, on = true, next = nil, kills = 0,
				def = true, corner = true, test = A.test, need = D.corner_men }
			RV.atk = nil
			say(string.format("Les %s débarquent sur %s : %d hommes d'un coup. Mets-les tous à terre sans t'éloigner du coin ; tes gars du coin se battent avec toi.",
				gname(A.g), A.name, D.corner_men))
			api.log(TAG .. "corner defence of " .. A.name .. " against the " .. gname(A.g))
		elseif tick >= A.fin then
			RV.atk = nil
			if A.test then
				say("Test : tu n'es pas venu. En vrai, les " .. gname(A.g) .. " s'en prendraient à " .. A.name .. ".")
			else
				corner_hit(c, A.opt, A.g)
				say(string.format("Tu n'es pas venu : les %s s'en sont pris à %s.", gname(A.g), A.name))
				api.log(TAG .. "corner defence missed: " .. A.name)
			end
		elseif tick >= A.dit then
			A.dit = tick + 60 * TPS
			say(string.format("Les %s attaquent %s (%d m %s) : encore %d min pour y aller.", gname(A.g), A.name,
				math.floor(dc / 10 + 0.5) * 10, compass(c.x - RV.x, c.y - RV.y), math.max(1, math.ceil((A.fin - tick) / (60 * TPS)))))
		end
		return
	end
	if t.gang ~= 0 then         -- le bloc n'est déjà plus à toi
		RV.atk = nil
		T.dirty[t.i] = true
		return
	end
	if W == nil and F == nil and T.here == t then
		-- les places des hommes de gang sont libérées : les 22 arrivent ensemble (44 places avec ce plugin)
		api.log(ASK .. "CUST Z")
		T.at = nil
		W = { t = t, gang = A.g, wave = 0, slot = 1, out = 0, dead = 0, settle = tick + 5 * TPS, on = true, next = nil, kills = 0, def = true, test = A.test }
		RV.atk = nil
		T.dirty[t.i] = true
		say(string.format("Les %s débarquent sur %s : %d hommes d'un coup. Mets-les tous à terre sans quitter le bloc ; tes gars se battent avec toi.",
			gname(A.g), t.name, D.men))
		api.log(TAG .. "defence of " .. t.name .. " against the " .. gname(A.g))
		return
	end
	if tick >= A.fin and A.test then
		RV.atk = nil
		T.dirty[t.i] = true
		say("Test : tu n'es pas venu. En vrai, les " .. gname(A.g) .. " prendraient " .. t.name .. ".")
	elseif tick >= A.fin then
		RV.atk = nil
		t.gang, t.c, t.men = A.g, CONFIG.turf.control.back, nil
		T.dirty[t.i] = true
		t_save()
		say(string.format("Tu n'es pas venu : les %s ont pris %s.", gname(A.g), t.name))
		api.log(TAG .. "defence missed: " .. t.name)
	elseif tick >= A.dit then
		A.dit = tick + 60 * TPS
		say(string.format("Les %s attaquent %s (%s) : encore %d min pour y aller.", gname(A.g), t.name, far_words(t),
			math.max(1, math.ceil((A.fin - tick) / (60 * TPS)))))
	end
end

-- Ajout local : F6 lance une attaque de test sur ton bloc le plus proche (rien n'est perdu).
local test_f6 = false
local function atk_test_key()
	local D = CONFIG.gang.hit.defend
	if not D.test_key then
		return
	end
	local f6 = down(0x75)
	if f6 and not test_f6 then
		local best = nil
		for _, t in T.list do
			if t.gang == 0 and not t.void and (best == nil or t.d < best.d) then
				best = t
			end
		end
		local coin, ci, cd = nil, nil, 150
		for i, c in RV.corners do
			local dc = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
			if dc < cd then
				coin, ci, cd = c, i, dc
			end
		end
		if not (T.here and T.here.gang == 0) and coin and not (W or F or RV.atk) then
			local g = 1
			for gi, st in GS do
				if CONFIG.rival.gangs[gi] and (g == 1 or st.a > (GS[g] and GS[g].a or 0)) then
					g = gi
				end
			end
			RV.atk = { corner = coin, opt = "rob", name = "ton coin " .. ci, g = g, fin = tick + D.warn * 60 * TPS, dit = tick + 60 * TPS, test = true }
			say(string.format("TEST : les %s attaquent ton coin %d avec %d hommes (%d m). Approche-toi à moins de 45 m pour lancer la défense. Rien n'est perdu.",
				gname(g), ci, D.corner_men, math.floor(cd / 10 + 0.5) * 10))
			api.log(TAG .. "corner defence test on corner " .. ci)
		elseif W or F then
			say("Test : une fusillade est déjà en cours.")
		elseif RV.atk then
			say("Test : une attaque est déjà annoncée.")
		elseif best == nil then
			say("Test : tu n'as aucun bloc à défendre.")
		else
			local g = CONFIG.rival.gangs[best.home] and best.home or 1
			RV.atk = { t = best, g = g, fin = tick + D.warn * 60 * TPS, dit = tick + 60 * TPS, test = true }
			T.dirty[best.i] = true
			say(string.format("TEST : les %s attaquent ton bloc %s avec %d hommes (%s). Entre dans le bloc pour lancer la défense. Rien n'est perdu.",
				gname(g), best.name, D.men, far_words(best)))
			api.log(TAG .. "defence test on " .. best.name)
		end
	end
	test_f6 = f6
end

-- An angry gang hits back, at odd times over the days: no warning, no countdown.
local function hit_step()
	local G, C = CONFIG.gang, CONFIG.turf
	local H = G.hit
	if RV.robbed ~= nil then        -- drug_dealer.luau: what the trap house lost ("id|words")
		local words = string.match(tostring(RV.robbed), "^%d+|(.*)$")
		local a = RV.rob_ask
		RV.robbed, RV.rob_ask = nil, nil
		if a ~= nil and words ~= nil then
			say(words == "" and string.format("Les %s ont défoncé la porte en ton absence : %s. Il n'y avait rien à prendre.", gname(a.g), a.name)
				or string.format("Les %s ont défoncé la porte en ton absence : %s. Perdu : %s.", gname(a.g), a.name, words))
		end
	end
	if RV.hnext == nil then
		RV.hnext = tick + math.random(H.every[1], H.every[2]) * 60 * TPS
	end
	if tick < RV.hnext or W or F or RV.hold or RV.drive or RV.atk then
		return
	end
	RV.hnext = tick + math.random(H.every[1], H.every[2]) * 60 * TPS
	local who = nil
	for g, s in GS do
		if s.a >= G.angry and s.t == 0 and CONFIG.rival.gangs[g] and (who == nil or s.a > GS[who].a) then
			who = g
		end
	end
	if who == nil then
		return
	end
	local opts = {}
	for i, c in RV.corners do
		if (c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2 > H.near ^ 2 then
			table.insert(opts, { "rob", c, i })
			table.insert(opts, { "off", c, i })
		end
	end
	for _, h in RV.houses do
		if h.id and (h.x - RV.x) ^ 2 + (h.y - RV.y) ^ 2 > H.away ^ 2 then
			table.insert(opts, { "house", h })
		end
	end
	for _, t in T.list do
		if t.gang == 0 and t.home == who and t ~= T.here then
			table.insert(opts, { "block", t })
			table.insert(opts, { "block", t })
		end
	end
	if #opts == 0 then
		return
	end
	local o = opts[math.random(#opts)]
	GS[who].a = math.max(0, GS[who].a - H.spend)
	gs_save()
	api.log(TAG .. "the " .. gname(who) .. " hit back: " .. o[1])
	if o[1] == "rob" or o[1] == "off" then
		-- Ajout local : ils viennent vraiment sur le coin (le coup d'origine seulement si tu ne le défends pas).
		local c, D = o[2], H.defend
		local name = "ton coin " .. tostring(o[3] or "")
		local dc = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
		RV.atk = { corner = c, opt = o[1], name = name, g = who, fin = tick + D.warn * 60 * TPS, dit = tick + 60 * TPS }
		say(string.format("ALERTE : les %s attaquent %s avec %d hommes (%d m %s). Vas-y dans les %d minutes pour le défendre.",
			gname(who), name, D.corner_men, math.floor(dc / 10 + 0.5) * 10, compass(c.x - RV.x, c.y - RV.y), D.warn))
	elseif o[1] == "house" then
		RV.rob_ask = { g = who, name = o[2].name }
		pcall(vise.events.emit, "drug_heat", "rob|" .. H.house .. "|" .. o[2].id)
	else
		local t = o[2]
		-- Ajout local : ils viennent vraiment (au lieu d'un simple chiffre).
		local D = H.defend
		RV.atk = { t = t, g = who, fin = tick + D.warn * 60 * TPS, dit = tick + 60 * TPS }
		T.dirty[t.i] = true
		say(string.format("ALERTE : les %s attaquent ton bloc %s avec %d hommes (%s). Vas-y dans les %d minutes pour le défendre, sinon il est à eux.",
			gname(who), t.name, D.men, far_words(t), D.warn))
	end
end

-- ---- A tip on a dealer (set 85) ----------------------------------------------------------
-- RV.dl: { x, y, z, cash, stock, name, model, brave, left (seconds), icon, made, hot, blip, d },
-- kept in the storage ("dealer"). The plugin makes him and says how it goes (key codes):
-- 0xB9 it can, 0xC1 he is robbed or his body looted, 0xC2 he fights.
local function dl_save()
	local d = RV.dl
	pcall(api.save, "dealer", d == nil and "" or string.format("%.2f,%.2f,%.2f|%d|%d|%s|%s|%d|", d.x, d.y, d.z, d.cash,
		d.left, d.name, d.model, (d.brave and 1 or 0) + 2 * (d.gang or 0) + 64 * ((d.men or -1) + 1) + 256 * (d.busy == nil and 0 or d.busy and 2 or 1))
		.. table.concat(d.stock, ","))
end
local function load_dealer()
	RV.dl = nil
	local ok, text = pcall(api.load, "dealer")
	local x, y, z, cash, left, name, model, brave, stock = string.match(ok and type(text) == "string" and text or "",
		"^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)|(%d+)|(-?%d+)|(.-)|(%x+)|(%d+)|(.*)$")
	if x ~= nil and type(CONFIG.dealer) == "table" and type(CONFIG.rival) == "table" then
		local d = { x = tonumber(x), y = tonumber(y), z = tonumber(z), cash = tonumber(cash), left = tonumber(left), name = name,
			model = model, brave = tonumber(brave) % 2 == 1, icon = CONFIG.dealer.icon, stock = {}, d = 100000 }
		-- set 197: the same number also holds his men (64s: 0 = a tip from before set 197, else men + 1)
		-- and whether customers come (256s: 0 = from before, 1 no, 2 yes)
		local g, m, b = (tonumber(brave) // 2) % 32, (tonumber(brave) // 64) % 4, (tonumber(brave) // 256) % 4
		d.gang = CONFIG.rival.gangs[g] and g or nil
		d.men = m > 0 and m - 1 or nil
		d.busy = b > 0 and b == 2
		for n in string.gmatch(stock, "%d+") do
			table.insert(d.stock, tonumber(n))
		end
		RV.dl = d
	end
end
load_dealer()

local function dl_gone(text)
	rv_mark(RV.dl, false)
	api.log(ASK .. "CUST F")
	RV.dl = nil
	dl_save()
	say(text)
end

-- The app's "Buy a tip on a dealer": paid from BuckMe (set 180: drug_plug.luau "p|kpay|<price>",
-- answered on "drug_tip_paid"), then he is put somewhere (twenty tries, else the money comes back).
pcall(vise.events.on, "drug_tip_paid", function(text)
	local p = RV.pay
	if p ~= nil and not p.paid then
		if text == "1" then
			p.paid = true
		else
			RV.pay = nil
		end
	end
end)
local function dl_buy(ped)
	local C, p = CONFIG.dealer, RV.pay
	if RV.tip and p == nil and RV.dl == nil then
		RV.pay = { wait = 60, tries = 20, paid = false }
		RV.why = { 0, 0, 0, 0 }
		pcall(vise.events.emit, "drug_cmd", "p|kpay|" .. C.tip)
	elseif p ~= nil and not p.paid then
		p.wait -= 1
		if p.wait <= 0 then
			RV.pay = nil
			say("Le paiement n'est pas passé : pas de tuyau.")
		end
	elseif p ~= nil then
		local x, y, z, far
		-- set 182c: the last ten tries look closer (120-300 m), as the game may know no ground that far
		local lo, hi = C.min, C.max
		if p.tries <= 10 then lo, hi = 120, 300 end
		for _ = 1, 5 do         -- set 105: five spots a second, not one
			if x == nil then
				x, y, z, far = rv_spot(lo, hi, 120)
			end
		end
		p.tries -= 1
		if x ~= nil then
			local d = { x = x, y = y, z = z, cash = 0, left = C.minutes * 60, name = C.names[math.random(#C.names)],
				model = C.models[math.random(#C.models)], brave = false, icon = C.icon,
				stock = table.create(#CONFIG.rival.drug_names, 0), d = far }
			-- set 197: how many men he has with him, whether he gives it up, whether customers come
			local odds, roll = C.men_odds or { 0, 0, 100 }, math.random(100)
			d.men = roll <= odds[1] and 0 or roll <= odds[1] + odds[2] and 1 or 2
			d.men = math.min(d.men, C.men or 0)
			d.brave = math.random(100) > ((C.give_up or {})[d.men + 1] or 0)
			d.busy = math.random(100) <= (C.busy or 0)
			-- set 106: the gang of the nearest territory (set 177; any gang if none), in its clothes
			local best = math.huge
			d.gang = math.random(#CONFIG.rival.gangs)
			for _, t in T.list do
				local e = (t.x - x) ^ 2 + (t.y - y) ^ 2
				if e < best and CONFIG.rival.gangs[t.gang] then
					best, d.gang = e, t.gang
				end
			end
			local M = CONFIG.rival.gangs[d.gang].models
			d.model = M[math.random(#M)]
			rv_fill(d, C)
			d.left = C.minutes * 60  -- set 105: rv_fill sets left to a crew's head count, so he moved on at once
			RV.dl, RV.pay, RV.why = d, nil, nil
			dl_save()
			api.log(TAG .. string.format("dealer: %s at %.1f %.1f %.1f, %d m off", d.name, x, y, z, far))
			local with = d.men == 0 and "seul" or d.men == 1 and "avec un gars de son gang, armé" or "avec 2 gars de son gang, armés"
			api.log(TAG .. string.format("dealer: %d men, %s, %s", d.men, d.brave and "a brave one" or "gives it up at gunpoint",
				d.busy and "customers come" or "no customers"))
			say(string.format("Le tuyau : %s, un dealer des %s, bosse à %d m %s d'ici, la brique sur ta carte, %s. Braque-le : la plupart cèdent, certains dégainent. Ou mets-le à terre (mort ou assommé) et fouille-le : ce qu'il a est à toi. Il s'en va dans %d minutes.",
				d.name, CONFIG.rival.gangs[d.gang].name, math.floor(far / 10 + 0.5) * 10, compass(x - RV.x, y - RV.y), with, C.minutes))
		elseif p.tries <= 0 then
			local w = RV.why or { 0, 0, 0, 0 }
			api.log(TAG .. string.format("dealer tip: no spot (no ground %d, inside %d, too near or far %d, by your corners %d)", w[1], w[2], w[3], w[4]))
			RV.pay, RV.why = nil, nil
			pcall(vise.events.emit, "drug_aside", tostring(C.tip))
			say("Personne ne deale par ici en ce moment. Tes $" .. C.tip .. " te sont rendus.")
		end
	end
	RV.tip = false
end

-- Once a second while you have a tip.
local function dl_step()
	local C, d = CONFIG.dealer, RV.dl
	if d == nil then
		return
	end
	d.d = math.sqrt((d.x - RV.x) ^ 2 + (d.y - RV.y) ^ 2)
	d.left -= 1
	if d.made and down(0xC1) then
		local what = rv_give(d, 1)
		local bt, bd = nil, 300 ^ 2      -- set 191: your pull on his gang's block nearest him
		for _, t in T.list do
			local e = (t.x - d.x) ^ 2 + (t.y - d.y) ^ 2
			if t.gang ~= 0 and t.gang == d.gang and not t.void and e < bd then
				bt, bd = t, e
			end
		end
		if bt then
			t_pull(bt, CONFIG.turf.control.rob)
		end
		dl_gone("Tu as pris " .. table.concat(what, ", ") .. " à " .. d.name .. ".")
	elseif d.left <= 0 and d.d > C.range + 60 then
		dl_gone(d.name .. ", le dealer de ton tuyau, est parti.")
	elseif d.d < C.range then
		if not d.made or RV.n % 15 == 7 then
			d.made = true
			local G = CONFIG.rival.gangs[d.gang or 0]
			local M = G and G.models or C.models
			local k = math.floor(math.abs(d.x) * 7 + math.abs(d.y) * 13)
			api.log(ASK .. string.format("CUST I %.2f %.2f %.2f %d %s 2 %d %d %s %s", d.x, d.y, d.z + 1, k % 360, d.model,
				d.brave and 1 or 0, G and (d.men or C.men or 0) or 0, M[k % #M + 1], M[(k + 1) % #M + 1]))
		end
		if down(0xC2) and not d.hot then
			d.hot = true
			local G = CONFIG.rival.gangs[d.gang or 0]
			say(G and (d.name .. " et ses gars des " .. G.name .. " ouvrent le feu sur toi.") or (d.name .. " ne lâche rien : il dégaine."))
		end
	elseif d.made and d.d > C.range + 60 then
		d.made, d.hot, d.cust_n = false, false, nil
		api.log(ASK .. "CUST F")
	end
	if RV.dl ~= nil and RV.n % 10 == 3 then
		dl_save()
	end
end

-- ---- Les gros coups (version française) -------------------------------------------------------
-- RV.big : { tip, cx, cy, cz (le milieu de la zone), x, y, z (le coin, une fois trouvé), gang, n
-- (hommes), stock, cash, left (secondes), made (seconde où ils sont là), men (1 : le chef), h (le chef),
-- hx, hy, hz (où il est), cblip (son point), pin (la brique), seen, hot, warned }.
-- BIGS : jusqu'à trois en même temps, "tip" (le tuyau livraison), "far" (la cargaison), "free" (au
-- hasard) ; RV.big est celui dont on s'occupe : celui où ses hommes sont là, sinon le plus proche. Ceux
-- que tu as payés sont gardés ("big", "big_far"). Ses hommes prennent les places des gars d'un bloc, d'où
-- `apart`.
local BIGS = {}
local function big_save()
	for key, name in { tip = "big", far = "big_far" } do
		local b = BIGS[key]
		pcall(api.save, name, b and (string.format("%.2f,%.2f,%.2f|%d|%d|%d|%d|", b.cx, b.cy, b.cz, b.gang, b.n, b.cash, b.left)
			.. table.concat(b.stock, ",") .. ";" .. b.tip) or "")
	end
end
for _, name in { "big", "big_far" } do
	local ok, text = pcall(api.load, name)
	local x, y, z, g, n, cash, left, stock = string.match(ok and type(text) == "string" and text or "",
		"^(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)|(%d+)|(%d+)|(%d+)|(-?%d+)|(.*)$")
	if x ~= nil and CONFIG.rival.gangs[tonumber(g)] then
		local b = { tip = string.match(stock, ";(%a+)$") == "far" and "far" or "tip", cx = tonumber(x), cy = tonumber(y), cz = tonumber(z), moves = 0,
			pin = { x = tonumber(x), y = tonumber(y), z = tonumber(z), icon = CONFIG.big.icon }, gang = tonumber(g), n = tonumber(n), cash = tonumber(cash),
			left = tonumber(left), stock = {}, seen = true, area = {} }
		for q in string.gmatch(stock, "%d+") do
			table.insert(b.stock, tonumber(q))
		end
		BIGS[b.tip] = b
	end
end
pcall(vise.events.on, "drug_set", function(text)      -- la page Réglages : 0 aucun, 1 normal, 2 souvent
	local k = tonumber(string.match(tostring(text), "^big|([%d.]+)"))
	if k ~= nil and k ~= RV.big_k then
		RV.big_k = k
		RV.big_next = nil
	end
	k = tonumber(string.match(tostring(text), "^zone|(%d)"))
	if k ~= nil and k ~= RV.zone_k then      -- la forme de la zone : 1 un rond, 2 un carré
		RV.zone_k, RV.zone_new = k, true
	end
end)

-- ---- La zone sur la carte : un rond (ou un carré, page Réglages) et la brique en son milieu ----
local AREA = { shape = 1, said = 0 }
local function blip_off(id)
	local buf = buffer.create(4)
	buffer.writei32(buf, 0, id)
	pcall(N, "MAP::REMOVE_BLIP", "buf->", buf)
	if buffer.readi32(buf, 0) ~= 0 then
		api.log(ASK .. "UNBL " .. id)
	end
end
local OLD_VOLS = {}
local function vols_step()
	for i = #OLD_VOLS, 1, -1 do
		if tick > OLD_VOLS[i][2] then
			pcall(N, "VOLUME::DELETE_VOLUME", "i32->", OLD_VOLS[i][1])
			table.remove(OLD_VOLS, i)
		end
	end
end
local function area_off(b, now)
	local A = b.area
	if A.blip then
		blip_off(A.blip)
	end
	if A.vol then
		table.insert(OLD_VOLS, { A.vol, now and -1 or tick + 3 * TPS })
	end
	b.area = {}
end
local function area_on(b)
	local A = b.area
	if A.at ~= nil and tick - A.at > 300 * TPS then
		area_off(b)
	elseif A.blip and RV.n % 10 == 7 then
		local ok, there = blip_there(A.blip)
		if ok and there == false then
			area_off(b)
		end
	end
	A = b.area
	if A.at ~= nil then
		return
	end
	A.at = tick
	local r = CONFIG.big.radius
	-- (un cylindre se mesure en rayon, une boîte en largeur ; hauteur : comme les carrés des blocs)
	for _, shape in AREA.shape == 2 and { "volbox" } or { "volcylinder", "volbox" } do
		local w = shape == "volbox" and r * 2 or r
		local ok, vol = pcall(N, "VOLUME::_CREATE_VOLUME_BY_HASH", "u32,v3,v3,v3->i32", vise.joaat(shape), b.cx, b.cy, b.cz, 0, 0, 0, w, w, 400)
		if ok and type(vol) == "number" and vol ~= 0 then
			local ok2, id = pcall(N, "MAP::_BLIP_ADD_FOR_VOLUME", "u32,i32,b->i32", vise.joaat("blip_style_area"), vol, false)
			if ok2 and type(id) == "number" and id ~= 0 then
				A.vol, A.blip = vol, id
				pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat("blip_modifier_area_only"))
				pcall(N, "MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat("blip_modifier_enemy"))
				if AREA.said < 3 then
					AREA.said += 1
					api.log(TAG .. "big: its zone is on the map as a " .. shape .. " (marker " .. id .. ")")
				end
				return
			end
			pcall(N, "VOLUME::DELETE_VOLUME", "i32->", vol)
		end
		if AREA.said < 3 then
			AREA.said += 1
			api.log(TAG .. "big: the game gave no zone as a " .. shape)
		end
	end
end

-- ---- Tes coins enregistrés ("big_corners") : page LIEUX, « Enregistrer ce coin » ----
local NOOKS = {}
do
	local ok, text = pcall(api.load, "big_corners")
	for x, y, z in string.gmatch(ok and type(text) == "string" and text or "", "(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)") do
		table.insert(NOOKS, { x = tonumber(x), y = tonumber(y), z = tonumber(z) })
	end
end
local function nook_near()
	for i, c in NOOKS do
		if (c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2 < 25 ^ 2 and math.abs(c.z - RV.z) < 8 then
			return i
		end
	end
	return nil
end
local function nooks_step()
	local ask = RV.nook
	RV.nook = nil
	if ask == nil then
		return
	end
	local i = nook_near()
	if ask == "del" then
		if i ~= nil then
			table.remove(NOOKS, i)
			say("Coin supprimé. Il t'en reste " .. #NOOKS .. ".")
		end
	elseif i ~= nil then
		return say("Ce coin est déjà enregistré.")
	elseif #NOOKS >= CONFIG.big.nooks then
		return say("Tu as déjà " .. #NOOKS .. " coins enregistrés : supprimes-en un d'abord.")
	else
		local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", RV.x, RV.y, RV.z)
		local x, y, z = ground(RV.x, RV.y, RV.z, 3.0)
		if type(inside) == "number" and inside ~= 0 then
			return say("Pas à l'intérieur : place-toi dehors, dans une ruelle ou une arrière-cour.")
		elseif x == nil or (x - RV.x) ^ 2 + (y - RV.y) ^ 2 > 9 then
			return say("Ce coin ne va pas : personne ne peut y marcher.")
		elseif not off_road(x, y, z, 2) then
			return say("Ce coin est sur la route : mets-toi plus à l'écart.")
		elseif t_at(x, y) ~= nil then
			return say("Pas sur un bloc de gang : choisis un coin en dehors des carrés de la carte.")
		end
		table.insert(NOOKS, { x = x, y = y, z = z })
		say("Coin enregistré (" .. #NOOKS .. " sur " .. CONFIG.big.nooks .. ") : les gros coups s'y installeront en priorité.")
	end
	local p = {}
	for k, c in NOOKS do
		p[k] = string.format("%.2f,%.2f,%.2f", c.x, c.y, c.z)
	end
	pcall(api.save, "big_corners", table.concat(p, ";"))
end

-- ---- Le meilleur coin de la zone ----
-- Un rayon de a vers b : touche-t-il quelque chose, et à quelle distance (nil : le jeu ne répond pas).
local RAY = { bad = 0 }
local function ray_hit(ped, x1, y1, z1, x2, y2, z2)
	if RAY.bad >= 6 then
		return nil
	end
	if RAY.t ~= tick then
		RAY.t, RAY.used = tick, 0
	end
	RAY.used += 1
	if RAY.used > 40 then      -- (jamais plus de quarante d'un coup)
		return nil
	end
	local ok, id = pcall(N, "0x5CE1AA79C886F927", "v3,v3,i32,h,i32->i32", x1, y1, z1, x2, y2, z2, -1, ped, 0)
	local hit, at, nrm, ent = buffer.create(16), buffer.create(32), buffer.create(32), buffer.create(32)
	local ok2, status = false, nil
	if ok then
		ok2, status = pcall(N, "0xAEF704E212175383", "i32,buf,buf,buf,buf,b->i32", id, hit, at, nrm, ent, false)
	end
	if not ok2 or status ~= 2 then
		RAY.bad += 1
		if RAY.bad == 6 then
			api.log(TAG .. "big: no rays here (" .. tostring(ok and status or id) .. "): walls are not looked for")
		end
		return nil
	end
	RAY.bad = 0
	if buffer.readi32(hit, 0) == 0 then
		return false, 0
	end
	local dx, dy, dz = buffer.readf32(at, 0) - x1, buffer.readf32(at, 4) - y1, buffer.readf32(at, 8) - z1
	return true, math.sqrt(dx * dx + dy * dy + dz * dz)
end
local zbuf, nbuf = buffer.create(8), buffer.create(32)
local function floor_at(x, y, top)
	buffer.writef32(zbuf, 0, 0)
	local ok, hit = pcall(N, "MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, top, zbuf, nbuf)
	local g = ok and hit == true and buffer.readf32(zbuf, 0) or nil
	return g and g == g and g <= top and g > top - 40 and g or nil
end
-- La note d'un endroit (nil : il ne va pas, et pourquoi), et son rang : 1 une vraie ruelle ou une cour
-- que la rue ne voit pas, 2 un coin à l'écart, 3 passable. Toujours : dehors, plat, au niveau de la
-- rue, à ciel ouvert, à neuf mètres d'une route au moins (treize pour les rangs 1 à 3 ; rang 4 : faute de mieux).
-- wild : loin de tout, un terrain à l'écart sans murs fait l'affaire (rang 3).
-- Un parking à étages ou souterrain : sous un plafond bas, un grand sol plat.
local function car_park(ped, x, y, g)
	-- (plus de recherche de voiture : elle était faite loin de toi, et le jeu plantait)
	local wide, far = 0, 0
	for k = 0, 7 do
		local a = k * math.pi / 4
		local h = floor_at(x + math.sin(a) * 6.5, y + math.cos(a) * 6.5, g + 1.5)
		wide += (h ~= nil and math.abs(h - g) < 0.45 and 1 or 0)
		h = floor_at(x + math.sin(a) * 12, y + math.cos(a) * 12, g + 1.5)
		far += (h ~= nil and math.abs(h - g) < 0.6 and 1 or 0)
	end
	-- un grand sol plat sous un plafond bas (moins de 4 m : pas une station ni un pont)
	return wide >= 6 and far >= 4 and ray_hit(ped, x, y, g + 1.8, x, y, g + 4.0) == true
end
local function nook_score(ped, x, y, z, wild)
	local d = math.sqrt((x - RV.x) ^ 2 + (y - RV.y) ^ 2)
	if d < 45 then
		return nil, "near"
	end
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	inside = type(inside) == "number" and inside ~= 0      -- (certains parkings en sont un pour le jeu)
	if t_at(x, y) ~= nil or d > 135 then
		return nil, "far"             -- (les routes et les murs ne sont connus que près de toi)
	end
	local road = not off_road(x, y, z, 5) or not off_road(x, y, z, 9)
	local calm = not road and off_road(x, y, z, 13)
	if road and ray_hit(ped, x, y, z + 1.8, x, y, z + 7) ~= true then
		return nil, "road"            -- (sous un plafond : peut-être un parking, sous la rue ou à côté)
	end
	local g = floor_at(x, y, z + 1.5)
	if g == nil then
		return nil, "ground"
	end
	local off, low = 0, 0
	for k = 0, 7 do
		local a = k * math.pi / 4
		-- (rien trouvé : c'est dans un mur, pas une pente)
		local h = floor_at(x + math.sin(a) * 2.6, y + math.cos(a) * 2.6, g + 1.5)
		if h ~= nil and math.abs(h - g) > 0.4 then
			off += 1
		end
		h = floor_at(x + math.sin(a) * 20, y + math.cos(a) * 20, g + 2)
		if h ~= nil and h < g - 1.5 then
			low += 1
		end
	end
	local roof = ray_hit(ped, x, y, g + 1.8, x, y, g + 14) == true
	local park = off <= 1 and (roof or inside) and car_park(ped, x, y, g)
	if off > 2 then
		return nil, "slope"             -- un escalier, un talus, un rebord
	elseif park then
		low = 0                         -- (un étage de parking : bienvenu)
	elseif inside then
		return nil, "inside"
	elseif road then
		return nil, "road"
	elseif low >= 4 then
		return nil, "raised"            -- un quai, un toit, une passerelle
	elseif roof then
		return nil, "roof"              -- sous une station, un pont, un auvent
	end
	-- du monde qui passe là en ce moment
	local out = buffer.create(16)
	local okp, some = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, g + 1, wild and 9.0 or 14.0, true, true, out, false, true, true, true)
	if okp and some == true then
		return nil, "people"
	end
	local walls, near, w = 0, 0, {}
	for k = 0, 7 do
		local a = k * math.pi / 4
		local hit, far = ray_hit(ped, x, y, g + 1.3, x + math.sin(a) * 12, y + math.cos(a) * 12, g + 1.3)
		w[k] = hit == true
		walls += (w[k] and 1 or 0)
		near += (w[k] and far < 1.3 and 1 or 0)
	end
	if RAY.bad >= 6 then              -- (sans murs connus : au moins loin de toute route)
		if off_road(x, y, z, 20) and off_road(x, y, z, 28) then
			return 8, nil, g, 1
		end
		return calm and 5 or nil, "road", g, 3
	elseif near > 3 and not park then
		return nil, "tight"
	end
	local pairs_ = 0
	for k = 0, 3 do
		pairs_ += (w[k] and w[k + 4] and 1 or 0)
	end
	local bare = walls < 3 and not park
	if bare and not (wild and calm and off_road(x, y, z, 20) and off_road(x, y, z, 30)) then
		return nil, "open"
	end
	-- Vu de la rue ? Chaque bout de route des environs regarde l'endroit.
	local seen = 0
	for k = park and 16 or 0, 15 do      -- (un parking : la rue ne voit pas dedans)
		local a = k * math.pi / 8
		for _, r in { 18, 28, 40 } do
			local rx, ry = x + math.sin(a) * r, y + math.cos(a) * r
			local ok, road = pcall(N, "PATH::IS_POINT_ON_ROAD", "v3->b", rx, ry, g)
			if ok and road == true then
				if ray_hit(ped, rx, ry, g + 1.5, x, y, g + 1.3) == false then
					seen += 1
				end
				break
			end
		end
		if seen > (bare and 12 or 7) then
			return nil, "street"
		end
	end
	local hidden = ray_hit(ped, RV.x, RV.y, RV.z + 0.7, x, y, g + 1.2) == true
	if not hidden and d < 60 then
		return nil, "seen"
	end
	if park then
		return 14 + (hidden and 3 or 0) + (8 - seen), nil, g, seen <= 5 and 1 or 2
	elseif bare then
		return 4 + (hidden and 3 or 0) + (12 - seen), nil, g, 3
	end
	local rank = calm and walls >= 5 and pairs_ >= 2 and seen <= 2 and 1 or calm and walls >= 4 and pairs_ >= 1 and seen <= 4 and 2
		or (calm or wild) and seen <= 4 and 3 or wild and 3 or 4
	return walls + pairs_ * 2 + (hidden and 3 or 0) + (calm and 2 or 0) + (8 - seen), nil, g, rank
end

-- ---- Les bons coins connus ("big_known") ----
-- Ceux où un gros coup s'est installé sans passants : les zones suivantes peuvent se poser dessus. (Le
-- repérage pendant que tu joues est enlevé : il faisait planter le jeu.)
local FLOORS = { 0, 0, 0, 0, 4, 8, -4, -8 }      -- mètres : les étages d'un parking, et ses sous-sols
local KNOWN = { n = 0 }
do
	local ok, text = pcall(api.load, "big_known")
	for x, y, z in string.gmatch(ok and type(text) == "string" and text or "", "(-?[%d.]+),(-?[%d.]+),(-?[%d.]+)") do
		table.insert(KNOWN, { x = tonumber(x), y = tonumber(y), z = tonumber(z) })
	end
end
local function known_save()
	KNOWN.new = nil
	local p = {}
	for i = 1, #KNOWN do
		p[i] = string.format("%.1f,%.1f,%.1f", KNOWN[i].x, KNOWN[i].y, KNOWN[i].z)
	end
	pcall(api.save, "big_known", table.concat(p, ";"))
end
local function known_add(x, y, z)
	for i = 1, #KNOWN do
		if (KNOWN[i].x - x) ^ 2 + (KNOWN[i].y - y) ^ 2 < 70 ^ 2 then
			return
		end
	end
	for _, t in T.list do
		if not t.void and (t.x - x) ^ 2 + (t.y - y) ^ 2 < 220 ^ 2 then
			return
		end
	end
	table.insert(KNOWN, { x = x, y = y, z = z })
	if #KNOWN > CONFIG.big.known then
		table.remove(KNOWN, 1)
	end
	KNOWN.new = true
	if KNOWN.n < 5 then
		KNOWN.n += 1
		api.log(TAG .. string.format("big: a good corner kept at %.1f %.1f %.1f (%d known)", x, y, z, #KNOWN))
	end
end
-- Ses hommes s'en vont ; `dead` : les corps restent un moment.
local function chief_off(b)
	if b.cblip then
		blip_off(b.cblip)
	end
	b.cblip, b.cbx, b.cby, b.h, b.hx, b.hy, b.hz, b.down, b.still, b.lost = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
end
local function big_off(dead)
	local b = RV.big
	chief_off(b)
	if b.made then
		if dead then
			T.zap, T.zx, T.zy = tick + 45 * TPS, RV.x, RV.y
			T.back = tick + 60 * TPS
		else
			api.log(ASK .. "CUST Z")
		end
	end
	b.made, b.hot, b.warned, b.close = nil, nil, nil, nil
end
local function big_end(text, dead)
	local b = RV.big
	big_off(dead)
	area_off(b)
	if b.route then
		api.log(ASK .. "ROUT 4 off")
	end
	if b.pin then
		rv_mark(b.pin, false)
	end
	BIGS[b.tip or "free"] = nil
	RV.big = nil
	big_save()
	if text then
		say(text)
	end
end

-- Une zone pour le prochain : autour d'un de tes coins s'il y en a un à portée, sinon au hasard, à
-- l'écart des blocs. Rend son milieu, et à combien de mètres.
-- Des lieux à l'écart du centre que le mod connaît (motels, planques de l'histoire) : la hauteur est
-- lue sur place.
local PLACES = { { x = 1914.7, y = 415.5 }, { x = -28.0, y = -940.5 }, { x = -1139.6, y = -971.8 }, { x = -1417.3, y = 3367.7 },
	{ x = -2787.2, y = 4520.0 }, { x = -5338.9, y = 3504.7 }, { x = -6364.7, y = 4329.2 }, { x = -4238.5, y = 7337.8 },
	{ x = -4582.7, y = -2945.8 }, { x = -3018.1, y = -4118.7 }, { x = -2351.6, y = -5522.8 } }
local function big_near(x, y)      -- la zone d'un autre coup est trop proche
	for _, o in BIGS do
		if (o.cx - x) ^ 2 + (o.cy - y) ^ 2 < 350 ^ 2 then
			return true
		end
	end
	return false
end
local function big_spot(C)
	local list = {}
	for i, c in NOOKS do
		local d = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
		if d > C.lo and d < C.hi and (i ~= RV.nook_last or #NOOKS == 1) and not big_near(c.x, c.y) then
			table.insert(list, i)
		end
	end
	if #list > 0 then
		local i = list[math.random(#list)]
		RV.nook_last = i
		local c = NOOKS[i]
		local a, r = math.random() * 2 * math.pi, math.random(10, 70)      -- (le coin n'est pas au milieu)
		local x, y = c.x + math.sin(a) * r, c.y + math.cos(a) * r
		return x, y, c.z, math.sqrt((x - RV.x) ^ 2 + (y - RV.y) ^ 2)
	end
	list = {}
	for i = 1, #KNOWN do
		local c = KNOWN[i]
		local d = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
		if d > C.lo and d < C.hi and (c.used or 0) < tick then
			table.insert(list, c)
		end
	end
	for _, c in PLACES do
		local d = math.sqrt((c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2)
		local clear = C ~= CONFIG.big.free and d > C.lo and d < C.hi and (c.used or 0) < tick
		for _, t in T.list do
			if not t.void and (t.x - c.x) ^ 2 + (t.y - c.y) ^ 2 < 220 ^ 2 then
				clear = false
			end
		end
		if clear then
			table.insert(list, c)
		end
	end
	for i = #list, 1, -1 do      -- (pas sur la zone d'un autre coup)
		if big_near(list[i].x, list[i].y) then
			table.remove(list, i)
		end
	end
	if #list > 0 then
		local c = list[math.random(#list)]
		c.used = tick + 40 * 60 * TPS
		local a, r = math.random() * 2 * math.pi, math.random(10, 70)
		local x, y = c.x + math.sin(a) * r, c.y + math.cos(a) * r
		return x, y, c.z or 5, math.sqrt((x - RV.x) ^ 2 + (y - RV.y) ^ 2), c.z == nil
	elseif C == CONFIG.big.far then
		return nil
	end
	for _ = 1, 4 do
		local x, y, z, d = rv_spot(C.near[1], C.near[2], 120)
		if x ~= nil then
			local clear = not big_near(x, y) and not (RV.dl and (RV.dl.x - x) ^ 2 + (RV.dl.y - y) ^ 2 < 250 ^ 2)
			for _, t in T.list do
				if not t.void and (t.x - x) ^ 2 + (t.y - y) ^ 2 < CONFIG.big.apart ^ 2 then
					clear = false
				end
			end
			if clear then
				return x, y, z, d
			end
		end
	end
	return nil
end
local function big_place(b, x, y, z, blind)
	if b.route then
		b.route = nil
		api.log(ASK .. "ROUT 4 off")
	end
	b.blind = blind            -- la hauteur du lieu n'est pas connue : la tienne en arrivant
	if b.pin then
		rv_mark(b.pin, false)
	end
	area_off(b)
	b.cx, b.cy, b.cz, b.x, b.y, b.z, b.men = x, y, z, nil, nil, nil, nil
	b.pin = { x = x, y = y, z = z, icon = CONFIG.big.icon }
	b.look, b.inside, b.shown, b.bad = nil, nil, nil, nil
end
local function big_new(C, tip, x, y, z, d, blind)
	local names = CONFIG.rival.drugs
	-- un gang avec qui tu n'as pas d'accord, si possible
	local g = math.random(#CONFIG.rival.gangs)
	for _ = 1, 6 do
		if g_leave(g) then
			g = math.random(#CONFIG.rival.gangs)
		end
	end
	local b = { tip = tip, gang = g, n = math.random(C.men[1], C.men[2]), cash = math.random(C.cash[1] // 100, C.cash[2] // 100) * 100,
		left = C.minutes * 60, stock = table.create(#CONFIG.rival.drug_names, 0), seen = tip, moves = 0, area = {} }
	local total = math.random(C.grams[1] // 10, C.grams[2] // 10) * 10
	if C.more and d then            -- plus c'est loin, plus c'est gros
		local k = 1 + (C.more - 1) * math.clamp((d - C.lo) / (C.hi - C.lo), 0, 1)
		total = math.floor(total * k / 10) * 10
	end
	b.total = total
	local part = math.floor(total * (0.5 + math.random() * 0.3) / 10) * 10
	local i = names[math.random(#names)]
	b.stock[i] += part
	i = names[math.random(#names)]
	b.stock[i] += total - part
	big_place(b, x, y, z, blind)
	BIGS[tip or "free"] = b
	big_save()
	api.log(TAG .. string.format("big: %s, zone at %.1f %.1f %.1f, %d men, %d g, $%d", tip or "free", x, y, z, b.n, total, b.cash))
	return b
end

-- Tu approches : le meilleur coin de la zone est cherché, un essai tous les cinq ticks.
-- Les douze derniers coins où un gros coup s'est installé ("big_last") : pas deux fois au même endroit.
local LAST = {}
do
	local ok, text = pcall(api.load, "big_last")
	for x, y in string.gmatch(ok and type(text) == "string" and text or "", "(-?[%d.]+),(-?[%d.]+)") do
		table.insert(LAST, { x = tonumber(x), y = tonumber(y) })
	end
end
local function last_near(x, y)
	for _, c in LAST do
		if (c.x - x) ^ 2 + (c.y - y) ^ 2 < 45 ^ 2 then
			return true
		end
	end
	return false
end
local function last_add(x, y)
	table.insert(LAST, { x = x, y = y })
	while #LAST > 12 do
		table.remove(LAST, 1)
	end
	local p = {}
	for i, c in LAST do
		p[i] = string.format("%.1f,%.1f", c.x, c.y)
	end
	pcall(api.save, "big_last", table.concat(p, ";"))
end
local function big_look(ped)
	local b, C = RV.big, CONFIG.big
	if b == nil or b.x ~= nil or b.d == nil or b.d > C.radius + 20 or b.fail then
		return
	end
	local L = b.look
	if L ~= nil and L.watch then
		-- l'endroit choisi est regardé six secondes : si des gens y passent, un autre
		local w = L.watch
		if tick < w.at then
			return
		end
		w.at = tick + 50
		w.n += 1
		for k = 0, 2 do
			local a = k * 2 * math.pi / 3
			local out = buffer.create(16)
			local ok, some = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", w.x + math.sin(a) * 9, w.y + math.cos(a) * 9, w.z + 1, 11.0, true, true, out, false, true, true, true)
			if ok and some == true and buffer.tostring(out) ~= ped then
				w.busy += 1
				break
			end
		end
		if w.n < 5 then
			return
		end
		L.watch = nil
		L.t0 += tick - w.t0
		if w.busy >= 2 and (b.moves < 2 or #b.bad < 6) then
			table.insert(b.bad, { x = w.x, y = w.y })
			for i = #KNOWN, 1, -1 do
				if (KNOWN[i].x - w.x) ^ 2 + (KNOWN[i].y - w.y) ^ 2 < 30 ^ 2 then
					table.remove(KNOWN, i)
				end
			end
			known_save()
			L.why.people = (L.why.people or 0) + 1
			for rank = 1, 4 do
				local o = L.best[rank]
				if o and (o.x - w.x) ^ 2 + (o.y - w.y) ^ 2 < 25 ^ 2 then
					L.best[rank] = nil
				end
			end
			if #b.bad >= 6 and b.moves < 2 then      -- trop de monde partout ici : une autre zone
				b.fail = true
				api.log(TAG .. "big: too many people about in this zone (6 spots refused)")
			end
			return
		end
		if w.rank == 1 then
			known_add(w.x, w.y, w.z)
			known_save()
		end
		b.x, b.y, b.z = w.x, w.y, w.z
		last_add(b.x, b.y)
		api.log(TAG .. "big: " .. (L.info or "a known corner") .. " People seen " .. w.busy .. " of 5.")
		api.log(TAG .. string.format("big: nobody much passes there (%d of 5): %.1f %.1f %.1f, rank %d", w.busy, b.x, b.y, b.z, w.rank))
		return
	end
	if L == nil then
		if b.blind then
			b.cz, b.blind = RV.z, nil
		end
		L = { n = 0, best = {}, why = {}, t0 = tick }
		b.bad = b.bad or {}
		b.look = L
		-- un de tes coins dans la zone, sinon un coin repéré : c'est lui
		for _, from in { NOOKS, KNOWN } do
			local list = {}
			for i = 1, #from do
				local c = from[i]
				if (c.x - b.cx) ^ 2 + (c.y - b.cy) ^ 2 < (C.radius - 3) ^ 2 and (c.x - RV.x) ^ 2 + (c.y - RV.y) ^ 2 > 35 ^ 2 and not last_near(c.x, c.y) then
					table.insert(list, c)
				end
			end
			if #list > 0 then
				local c = list[math.random(#list)]
				if from == NOOKS or b.tip == "far" then
					b.x, b.y, b.z = c.x, c.y, c.z
					last_add(b.x, b.y)
				else
					L.watch = { x = c.x, y = c.y, z = c.z, rank = 1, n = 0, busy = 0, at = tick, t0 = tick }
				end
				api.log(TAG .. string.format("big: in one of %s corners, %.1f %.1f %.1f", from == NOOKS and "your" or "the known", c.x, c.y, c.z))
				return
			end
		end
	end
	for _ = 1, 1 do
		L.n += 1
		local a, r = math.random() * 2 * math.pi, math.sqrt(math.random()) * (C.radius - 10)
		local x, y, z = ground(b.cx + math.sin(a) * r, b.cy + math.cos(a) * r, b.cz + FLOORS[math.random(#FLOORS)], 12.0)
		if x ~= nil and x == x and (x - b.cx) ^ 2 + (y - b.cy) ^ 2 < (C.radius - 3) ^ 2 then
			local s, why, g, rank = nook_score(ped, x, y, z, b.tip == "far")
			for _, c in b.bad do
				if s ~= nil and (c.x - x) ^ 2 + (c.y - y) ^ 2 < 25 ^ 2 then
					s, why = nil, "people"
				end
			end
			if s ~= nil and last_near(x, y) then
				s, why = nil, "again"
			end
			if s ~= nil then
				local o = L.best[rank]
				if o == nil or s > o.s then
					L.best[rank] = { s = s, x = x, y = y, z = g }
				end
			elseif why then
				L.why[why] = (L.why[why] or 0) + 1
				if why == "ground" or why == "far" or why == "near" then
					L.n -= 1      -- (pas encore chargé, ou trop loin de toi : cet essai ne compte pas)
				end
			end
		end
	end
	-- d'abord une vraie ruelle ; au bout de dix secondes un coin à l'écart ; puis un endroit passable
	local age = tick - L.t0
	local late = age > 35 * TPS or L.n >= 240
	local o = L.best[1]
	local rank = 1
	if o ~= nil and o.s < C.good and L.n < 60 and not late then
		o = nil
	end
	if o == nil and (L.n >= 110 or late) then
		o, rank = L.best[1] or L.best[2], L.best[1] and 1 or 2
	end
	if o == nil and (L.n >= 170 or late) then
		o, rank = L.best[3], 3
	end
	if o == nil and late and (b.moves >= 2 or b.tip == "far") then      -- (la dernière zone : faute de mieux)
		o, rank = L.best[4], 4
	end
	if o ~= nil or late then
		-- (dans le Journal seulement, sauf si toutes les notifications sont demandées)
		local names = { near = "trop près de toi", far = "trop loin", road = "route", slope = "pente", raised = "en hauteur", roof = "couvert",
			people = "passants", tight = "trop étroit", open = "sans murs", street = "vu de la rue", seen = "sous tes yeux", ground = "sol inconnu",
			inside = "intérieur", again = "déjà pris" }
		local p = {}
		for k, n in L.why do
			table.insert(p, (names[k] or k) .. " " .. n)
		end
		L.info = "Info zone : " .. (o and "endroit de rang " .. rank .. " trouvé" or "aucun endroit") .. " en " .. L.n
			.. " essais. Refusés : " .. (#p > 0 and table.concat(p, ", ") or "aucun") .. "."
		if o == nil or b.tip == "far" then
			api.log(TAG .. "big: " .. L.info)
		end
	end
	if o ~= nil then
		if b.tip == "far" then
			b.x, b.y, b.z = o.x, o.y, o.z
			last_add(b.x, b.y)
		else
			L.watch = { x = o.x, y = o.y, z = o.z, rank = rank, n = 0, busy = 0, at = tick, t0 = tick }
		end
		api.log(TAG .. string.format("big: the corner is %.1f %.1f %.1f (rank %d, score %d after %d tries)", o.x, o.y, o.z, rank, o.s, L.n))
	elseif late then
		b.fail = true
		api.log(TAG .. "big: no good corner in this zone after " .. L.n .. " tries")
	end
end

-- Le chef au milieu, les autres entre `gap` mètres de lui, et à l'écart les uns des autres ; deux font
-- les cent pas. Une place cherchée par seconde, puis ils arrivent tous.
local function big_make(b, ped)
	local models = CONFIG.rival.gangs[b.gang].models
	local seed = math.floor(math.abs(b.x) * 7 + math.abs(b.y) * 13)
	if b.men == nil then
		b.men = { { b.x, b.y, b.z + 1, h = seed % 360, job = 2, act = 1 } }
		b.next = 2
	end
	local lo, hi = CONFIG.big.gap[1], CONFIG.big.gap[2]
	for _ = 1, 1 do
		local k = b.next
		if k <= b.n then
			b.next += 1
			local walk = k > b.n - 2
			for try = 0, 23 do      -- à son niveau, pas derrière un mur ; les derniers essais vont un peu plus loin
				if b.men[k] == nil then
					local a = math.rad(seed % 360 + k * 137 + try * 67)
					local r = lo + 0.5 + (hi - lo - 1) * ((k * 0.37 + try * 0.23) % 1) + (try > 17 and 4 or 0)
					local x, y, z = ground(b.x + math.sin(a) * r, b.y + math.cos(a) * r, b.z, 2.0)
					local d = x ~= nil and x == x and math.sqrt((x - b.x) ^ 2 + (y - b.y) ^ 2) or 0
					local fits = d >= lo and d <= hi + (try > 17 and 4 or 0) and math.abs(z - b.z) < 0.9
					for _, m in b.men do
						fits = fits and (m[1] - x) ^ 2 + (m[2] - y) ^ 2 > (try > 15 and 1.7 or 2.4) ^ 2
					end
					if fits and ray_hit(ped, b.x, b.y, b.z + 1.2, x, y, z + 1.2) ~= true then
						-- (un sur deux surveille, dos au chef ; les autres regardent n'importe où)
						b.men[k] = { x, y, z + 1, job = walk and 1 or 0, act = walk and 0 or k % 3 + 1,
							h = (k % 2 == 0 and math.floor(math.deg(math.atan2(-(x - b.x), y - b.y))) or (seed + k * 97)) % 360 }
					end
				end
			end
		end
	end
	if b.next <= b.n then
		return
	end
	if b.made == nil then
		T.at, T.zap = nil, nil
		api.log(ASK .. "CUST Z")
		b.made = RV.n
	end
	for k, m in b.men do
		api.log(string.format("%sCUST Y %d %.2f %.2f %.2f %d %s %d %d %.2f %.2f %.2f 3.5", ASK, k, m[1], m[2], m[3], m.h,
			models[(seed + k) % #models + 1], m.act, m.job, m[1], m[2], m[3]))
	end
end

-- Un homme à terre pour de bon : mort, au sol, ou assommé.
local function man_down(h)
	local ok, v = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", h)
	if ok and v == true then
		return true
	end
	ok, v = pcall(N, "PED::_IN_DOWNED_MOTION_STATE", "h->b", h)
	if ok and v == true then
		return true
	end
	ok, v = pcall(N, "PED::WAS_PED_KNOCKED_OUT", "h->b", h)
	if ok and v == true then
		ok, v = pcall(N, "PED::IS_PED_RAGDOLL", "h->b", h)
		return ok and v == true
	end
	return false
end

-- Le chef : trouvé à sa place, suivi par son point, fouillé. Tous les deux ticks (son point), et
-- quatre fois par seconde le reste.
local function chief_mark(b)
	if b.cblip and b.fixed and (b.hx - b.cbx) ^ 2 + (b.hy - b.cby) ^ 2 > 9 then
		blip_off(b.cblip)
		b.cblip = nil
	elseif b.cblip and not b.fixed and (b.hx - b.cbx) ^ 2 + (b.hy - b.cby) ^ 2 > 0.0025 then
		pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->", b.cblip, b.hx, b.hy, b.hz)
		b.cbx, b.cby = b.hx, b.hy
		if tick % 40 < 2 then      -- le jeu le déplace-t-il vraiment ? sinon il est refait tous les trois mètres
			local ok, gx, gy = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", b.cblip)
			b.fixed = ok and type(gx) == "number" and type(gy) == "number" and (gx ~= 0 or gy ~= 0) and (gx - b.hx) ^ 2 + (gy - b.hy) ^ 2 > 25
		end
	end
	if b.cblip == nil then
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
			DM_ok and DMAP.style("leader", "blip_style_objective") or vise.joaat("blip_style_objective"), b.hx, b.hy, b.hz)
		if ok and type(id) == "number" and id ~= 0 then
			b.cblip, b.cbx, b.cby = id, b.hx, b.hy
			pcall(vise.events.emit, "drug_blip", tostring(id))
			if not (DM_ok and DMAP.own("leader")) then
				pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(CONFIG.big.icon), true)
			end
		end
	end
end
local function big_fast(ped)
	local b = RV.big
	if b == nil then
		return
	end
	if tick % 5 == 3 and b.x == nil then
		return big_look(ped)
	end
	if not b.made or b.win or RV.n < b.made + 2 then
		return
	end
	local slow = tick % 11 == 5
	if b.h == nil then
		if slow and not b.lost then
			local m = b.men[1]
			local out = buffer.create(16)
			local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", m[1], m[2], m[3], 1.3, true, true, out, false, true, true, true)
			local h = buffer.tostring(out)
			if ok and found == true and api.valid(h) and h ~= ped then
				b.h = h
				api.log(TAG .. "big: the chief is found")
			elseif RV.n > b.made + 20 then
				b.lost = true
				api.log(TAG .. "big: the chief is not found: the lot is taken where he stood, once all are down")
			end
		end
		return
	end
	if not slow and (tick % 2 == 1 or b.cblip == nil) then
		return
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", b.h, true)
	local there = api.valid(b.h) and ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and not (x == 0 and y == 0)
	if there then
		b.hx, b.hy, b.hz = x, y, z
	end
	if b.hx == nil then
		return
	end
	local d = math.sqrt((b.hx - RV.x) ^ 2 + (b.hy - RV.y) ^ 2)
	if b.cblip ~= nil or d < CONFIG.big.see_chief or b.hot or (b.inside or 0) >= CONFIG.big.reveal then
		chief_mark(b)
	end
	if not slow then
		return
	end
	if there and man_down(b.h) then
		if not b.down then
			b.down, b.still = true, 0
			say("Le chef est à terre : fouille-le, il a tout sur lui.")
		end
	elseif there and b.down then
		b.down = nil           -- assommé seulement : il s'est relevé
	elseif not there and not b.down then
		b.h, b.lost = nil, true      -- le jeu l'a enlevé
		return
	end
	if b.down then
		local okl, looted = pcall(N, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h,b->b", b.h, false)
		-- (le corps a disparu, ou la fouille ne se dit pas : resté un moment sur lui)
		b.still = d < 1.8 and math.abs(b.hz - RV.z) < 2.6 and b.still + 1 or 0
		if (there and okl and looted == true) or b.still >= (there and 24 or 8) then
			b.win = true
		end
	end
end

-- Un coup, une fois par seconde (RV.big). held : les hommes d'un autre sont là, il ne bouge pas.
local function big_one(ped, held, mission, rate)
	local C, b = CONFIG.big, RV.big
	-- la zone n'a pas de bon coin : une autre, ou rendu
	if b.fail then
		b.fail, b.look = nil, nil
		b.moves += 1
		if not b.tip then
			RV.big_next = tick + math.random(2, 4) * 60 * TPS
			return big_end(b.seen and "Gros point de deal : ils ont remballé avant ton arrivée." or nil)
		end
		local x, y, z, d, blind
		for _ = 1, 8 do
			if x == nil and b.moves <= 2 then
				x, y, z, d, blind = big_spot(C[b.tip])
			end
		end
		if x == nil then
			pcall(vise.events.emit, "drug_aside", tostring(C[b.tip].price))
			return big_end("Gros coup : la livraison est annulée. Tes $" .. C[b.tip].price .. " te sont rendus.")
		end
		b.left = math.max(b.left, 15 * 60)
		big_place(b, x, y, z, blind)
		big_save()
		b.d = d
		say(string.format("Gros coup : ils ont changé d'endroit. Nouvelle zone sur ta carte, à %d m %s.", math.floor(d / 10 + 0.5) * 10, compass(x - RV.x, y - RV.y)))
		return
	end
	if not b.tip and not b.made then
		if mission or rate == 0 or b.d > C.free.lose then
			RV.big_next = tick + math.random(3, 6) * 60 * TPS      -- jamais vu de près : un autre bientôt, là où tu es
			return big_end()
		elseif b.d < C.free.see and not b.seen then
			b.seen = true
			say(string.format("Gros point de deal : les %s ont du lourd dans la zone marquée sur ta carte, à %d m %s. %d hommes armés, et leur chef a tout sur lui.",
				gname(b.gang), math.floor(b.d / 10 + 0.5) * 10, compass(b.cx - RV.x, b.cy - RV.y), b.n))
		end
	end
	if b.win then
		local what = rv_give(b, 1)
		big_end("Gros coup réussi : tu prends " .. table.concat(what, ", ") .. " sur le chef. Tire-toi avant que ça chauffe.", true)
		pcall(vise.events.emit, "drug_heat", "add|8|a big score")
		RV.big_next = nil
		return
	end
	if b.d <= C.radius or b.inside ~= nil then
		b.inside = (b.inside or 0) + 1
		if b.inside >= C.reveal and b.made and not b.shown and (b.cblip or b.lost) then
			b.shown = true
			if b.lost and b.cblip == nil then      -- le chef n'est pas trouvé : le point est mis là où il se tient
				b.hx, b.hy, b.hz = b.x, b.y, b.z
				chief_mark(b)
			end
			local up = (b.hz or RV.z) - RV.z
			say("Gros coup : leur chef est repéré, son point est sur ta carte." .. (up > 2.6 and " Il est plus haut que toi." or up < -2.6 and " Il est plus bas que toi." or ""))
			if b.route then
				b.route = nil
				api.log(ASK .. "ROUT 4 off")
			end
		end
	end
	if b.seen or b.made then
		b.left -= 1
		area_on(b)
		-- la brique au milieu, jusqu'à ce que le chef soit marqué
		if b.cblip ~= nil then
			if b.pin.blip then
				rv_mark(b.pin, false)
			end
		else
			rv_marks({ b.pin })
		end
	end
	if b.left % 20 == 0 then
		big_save()
	end
	if b.left <= 0 and not b.hot and b.d > C.radius then
		RV.big_next = nil
		return big_end(b.seen and "Gros coup : les " .. gname(b.gang) .. " ont remballé et sont partis." or nil)
	end
	if b.x == nil then
		return
	end
	local s = math.sqrt((b.x - RV.x) ^ 2 + (b.y - RV.y) ^ 2)      -- jusqu'à eux
	if b.made and s > C.range + 110 then
		big_off(false)
		return
	elseif b.made == nil then
		-- (pas pendant une guerre, une bagarre, une voiture qui te cherche ou une mission)
		if s < C.range + 60 and not held and W == nil and F == nil and RV.drive == nil and RV.hold == nil and not mission and not down(0xD4) then
			big_make(b, ped)
		end
		return
	end
	RV.hnext = RV.hnext and math.max(RV.hnext, tick + 60 * TPS)
	RV.dnext = RV.dnext and math.max(RV.dnext, tick + 60 * TPS)
	if RV.n % 15 == 0 and not b.hot then
		big_make(b, ped)
	end
	local flat = math.abs(b.z - RV.z) < 2.6      -- (au même étage)
	local clear = RV.n > b.made + 8 and down(0xD5)
	if down(0xD4) and not b.hot then
		b.hot = true
		gs_kill(b.gang, 1)
		say("Les " .. gname(b.gang) .. " ouvrent le feu ! Le chef a tout sur lui : mets-le à terre et fouille-le.")
	elseif not b.hot and not clear and flat and s < C.warn then
		b.close = (b.close or 0) + 1
		if not b.warned then
			b.warned = true
			say("Les " .. gname(b.gang) .. " t'ont vu : recule, ou sors ton flingue.")
		elseif s < C.fight or b.close >= C.patience then
			api.log(ASK .. "CUST B")
		end
	elseif s > C.warn + 6 then
		b.close = 0
	end
	-- le chef n'a pas été trouvé, ou le jeu l'a enlevé : le lot est là où il se tenait
	if clear and b.lost then
		if not b.told then
			b.told = true
			say("Gros coup : tous à terre ou partis. Le lot est là où se tenait leur chef.")
		end
		local x, y = b.hx or b.x, b.hy or b.y
		if flat and (x - RV.x) ^ 2 + (y - RV.y) ^ 2 < C.take ^ 2 then
			b.win = true
		end
	end
end

local function big_step(ped)
	local C = CONFIG.big
	if RV.zone_new then
		RV.zone_new = nil
		AREA.shape = RV.zone_k
		for _, o in BIGS do
			area_off(o)
		end
	end
	local mission = DM_ok and DMAP.mission()
	nooks_step()
	vols_step()
	-- un tuyau choisi (RV.btip : "tip" ou "far") : acheté, ou s'il l'est déjà, son itinéraire
	if RV.btip and RV.gpay == nil and RV.big_buy == nil then
		local o = BIGS[RV.btip]
		if o ~= nil then
			local on = not o.route
			for _, e in BIGS do
				e.route = nil
			end
			o.route = on or nil
			api.log(ASK .. "ROUT 4" .. (on and string.format(" %.2f %.2f %.2f", o.cx, o.cy, o.cz) or " off"))
			say(string.format("Gros coup : la zone des %s est à %d m %s, encore %d min. Itinéraire %s.", gname(o.gang), math.floor((o.d or 0) / 10) * 10,
				compass(o.cx - RV.x, o.cy - RV.y), math.max(1, math.ceil(o.left / 60)), on and "tracé" or "coupé"))
		else
			RV.gpay = { wait = 60, big = RV.btip }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. C[RV.btip].price)
		end
	end
	RV.btip = nil
	if RV.big_buy ~= nil then
		local kind = RV.big_kind or "tip"
		local K = C[kind]
		local x, y, z, d, blind = big_spot(K)
		RV.big_buy -= 1
		if x ~= nil then
			RV.big_buy = nil
			local o = big_new(K, kind, x, y, z, d, blind)
			say(string.format("Gros coup : %s des %s dans la zone marquée sur ta carte, à %d m %s. %d hommes, environ %d g et $%d sur leur chef. Elle part dans %d minutes.",
				kind == "far" and "une cargaison" or "une livraison", gname(o.gang), math.floor(d / 10 + 0.5) * 10, compass(x - RV.x, y - RV.y), o.n,
				math.floor(o.total / 50 + 0.5) * 50, o.cash, K.minutes))
		elseif RV.big_buy <= 0 then
			RV.big_buy = nil
			pcall(vise.events.emit, "drug_aside", tostring(K.price))
			say("Gros coup : aucune livraison en ce moment. Tes $" .. K.price .. " te sont rendus. Réessaie dans un autre quartier.")
		end
	end
	-- le hasard
	local rate = RV.big_k or 1
	if BIGS.free == nil then
		if RV.big_next == nil then
			local e = RV.big_once and C.free.every or C.free.first
			RV.big_once = true
			RV.big_next = e and rate > 0 and tick + math.random(e[1] * 60, e[2] * 60) * TPS // rate or math.huge
		end
		if tick >= RV.big_next and RV.n % 3 == 0 and not mission and W == nil and F == nil and RV.drive == nil and RV.big_buy == nil and RV.gpay == nil then
			local x, y, z = big_spot(C.free)
			if x ~= nil then
				big_new(C.free, nil, x, y, z)
			end
		end
	end
	-- chacun son tour ; celui où ses hommes sont là d'abord, et tant qu'ils y sont les autres attendent
	local order, busy = {}, nil
	for _, o in BIGS do
		o.d = math.sqrt((o.cx - RV.x) ^ 2 + (o.cy - RV.y) ^ 2)
		table.insert(order, o)
		if o.made then
			busy = o
		end
	end
	for _, o in order do
		RV.big = o
		big_one(ped, busy ~= nil and busy ~= o, mission, rate)
		busy = busy or (o.made and o) or nil
	end
	local pick = nil
	for _, o in BIGS do
		if o.made then
			pick = o
			break
		elseif pick == nil or o.d < pick.d then
			pick = o
		end
	end
	RV.big = pick
end

-- ---- The app's rows (page TURF WARS; drug_plug.luau puts them on the page) ----------------------
-- "#name:number:kind:word": kind 1 dollars, 2 metres, 3 days greyed, 0 dollars greyed; picking
-- one sends "p|word". Set 191: a block's row shows your pull on it; the gang whose block is
-- nearest has a tax row (what you owe), a supply row (what its order pays) and its truce row.
-- (version française) Un de tes blocs : sa page dans l'appli, et ce qu'on y choisit.
function z_word(i)
	return string.char(97 + (i - 1) // 26) .. string.char(97 + (i - 1) % 26)
end
local function st_save()
	local p = {}
	for k, t in T.list do
		if t.st ~= nil then
			table.insert(p, k .. ":" .. table.concat(t.st, ","))
		end
	end
	pcall(api.save, "terr_stock", table.concat(p, ";"))
	p = {}
	for k, t in T.list do
		if t.chest ~= nil then
			table.insert(p, string.format("%d:%.2f,%.2f,%.2f", k, t.chest.x, t.chest.y, t.chest.z))
		end
	end
	pcall(api.save, "terr_chest", table.concat(p, ";"))
end
function st_add(t, i, n)
	t.st = t.st or table.create(#CONFIG.rival.drug_names, 0)
	t.st[i] = (t.st[i] or 0) + n
	t.dry = nil
	st_save()
end
local function st_total(t)
	local n = 0
	for _, g in t.st or {} do
		n += g
	end
	return n
end
local function st_price(i, n)      -- le réappro payant de n grammes de la drogue i
	local S = CONFIG.turf.stock
	return math.floor(CONFIG.rival.price[i] * S.buy / 100 * n / 10 + 0.5) * 10 + S.fee
end
local function at_chest(t)
	return t.chest ~= nil and (t.chest.x - RV.x) ^ 2 + (t.chest.y - RV.y) ^ 2 < CONFIG.turf.stock.near ^ 2 and math.abs(t.chest.z - RV.z) < 3
end
-- La page du réappro : la quantité, puis une ligne par drogue avec son prix.
local function z_resupply(t)
	local S, w = CONFIG.turf.stock, z_word(t.i)
	local n = S.steps[RV.rs_step or 1]
	local p = { "Reappro " .. t.name, "Quantite;" .. n .. " g;p/zq" .. w }
	for i, name in CONFIG.rival.drug_names do
		table.insert(p, name .. ";$" .. st_price(i, n) .. ";p/zb" .. string.char(96 + i) .. w)
	end
	table.insert(p, "Retour au quartier;;p/zo" .. w)
	pcall(vise.events.emit, "drug_detail", table.concat(p, "|"))
end
function z_detail(t)
	local w = z_word(t.i)
	local total = st_total(t)
	local p = { t.name, (RV.zroute == t and "Couper le GPS" or "Definir sur le GPS") .. ";" .. (t.e <= 0 and "ici" or math.floor(t.d) // 10 * 10 .. " m") .. ";p/zg" .. w,
		"Stock du coffre;" .. total .. " g;", "Reapprovisionner ce quartier;;p/zr" .. w }
	for i, g in t.st or {} do
		if g > 0 then
			table.insert(p, "- " .. CONFIG.rival.drug_names[i] .. ";" .. g .. " g;")
		end
	end
	if at_chest(t) then
		local have = 0
		for i, name in CONFIG.rival.drug_names do
			have += RV.stash[name] or 0
		end
		table.insert(p, "Tout deposer au coffre;" .. have .. " g;p/zp" .. w)
		for i, name in CONFIG.rival.drug_names do
			if (RV.stash[name] or 0) > 0 then
				table.insert(p, "Deposer " .. name .. ";" .. RV.stash[name] .. " g;p/zf" .. string.char(96 + i) .. w)
			end
		end
	elseif t.e <= 0 then
		table.insert(p, (t.chest and "Deplacer le coffre ici" or "Poser le coffre ici") .. ";;p/zk" .. w)
	elseif t.chest == nil then
		table.insert(p, "Coffre : va sur le bloc pour le poser;;")
	end
	for k, u in CONFIG.turf.ups do
		local done = (t.up or 0) // 2 ^ (k - 1) % 2 >= 1
		local label = string.gsub(u[1], "^Bloc, ", "")
		table.insert(p, string.upper(string.sub(label, 1, 1)) .. string.sub(label, 2) .. ";" .. (done and "fait" or "$" .. u[2]) .. ";" .. (done and "" or "p/zu" .. string.char(96 + k) .. w))
	end
	table.insert(p, "Renommer le quartier;;ui/ren/z" .. t.i .. "/" .. t.name)
	table.insert(p, "Abandonner le quartier;;p/zx" .. w)
	if t.extra then
		table.insert(p, "Supprimer ce quartier;;p/zd" .. w)
	end
	pcall(vise.events.emit, "drug_detail", table.concat(p, "|"))
end
local function st_step()
	-- les coffres sur la carte (les tiens seulement), et une minute sur soixante : les ventes
	local list = {}
	for _, t in T.list do
		if t.chest ~= nil then
			if t.gang == 0 and not t.void then
				table.insert(list, t.chest)
			elseif t.chest.blip then
				rv_mark(t.chest, false)
			end
		end
	end
	rv_marks(list)
	if RV.n % 60 ~= 30 then
		return
	end
	local S, P = CONFIG.turf.stock, CONFIG.rival.price
	local cash, sold, dry = 0, 0, nil
	for _, t in T.list do
		if t.gang == 0 and not t.void and t.st ~= nil and not (W and W.t == t) then
			local had = st_total(t)
			local left = S.rate * ((t.up or 0) >= 4 and S.more or 1)
			for i, g in t.st do
				if left > 0 and g > 0 then
					local n = math.min(g, math.ceil(left))
					t.st[i] = g - n
					left -= n
					sold += n
					cash += n * P[i] * (1 + ((t.up or 0) >= 4 and CONFIG.turf.up_sell or 0) / 100)
				end
			end
			if had > 0 and st_total(t) == 0 then
				dry = t
			end
		end
	end
	if sold > 0 then
		RV.st_cash = (RV.st_cash or 0) + math.floor(cash)
		RV.st_sold = (RV.st_sold or 0) + sold
		pcall(vise.events.emit, "drug_aside", tostring(math.floor(cash)))
		st_save()
		if RV.n % 900 == 30 then      -- un bilan tous les quarts d'heure
			say(string.format("Tes blocs ont vendu %d g ($%d) ces 15 dernières minutes.", RV.st_sold, RV.st_cash))
			RV.st_cash, RV.st_sold = 0, 0
		end
	end
	if dry then
		say("Le coffre de " .. dry.name .. " est vide : il ne rapporte plus rien. Dépose de la drogue dans son coffre, ou réapprovisionne-le depuis ZONES.")
	end
end
local function z_step()
	st_step()
	local text = RV.zw
	RV.zw = nil
	if text ~= nil then
		local what, d, a, b = string.match(text, "^p|z(%a)(%a?)(%a)(%a)$")
		local t = T.list[(string.byte(a) - 97) * 26 + string.byte(b) - 96]
		local di = d ~= "" and string.byte(d) - 96 or nil
		if t == nil or t.void then
			return
		end
		if what == "d" and t.extra then
			if W and W.t == t then
				return say("Pas pendant la guerre pour ce quartier.")
			end
			t.void, t.men = true, nil
			if t.chest then
				rv_mark(t.chest, false)
			end
			t.st, t.chest = nil, nil
			st_save()
			if T.at == t then
				api.log(ASK .. "CUST Z")
				T.at = nil
			end
			if RV.zroute == t then
				RV.zroute = nil
				api.log(ASK .. "ROUT 4 off")
			end
			t_save()
			new_save()
			pcall(vise.events.emit, "drug_detail_close", "1")
			return say(t.name .. " est supprimé : il disparaît de ta carte.")
		elseif t.gang ~= 0 then
			return
		elseif what == "o" then
			z_detail(t)
		elseif what == "r" then
			z_resupply(t)
		elseif what == "q" then
			RV.rs_step = (RV.rs_step or 1) % #CONFIG.turf.stock.steps + 1
			z_resupply(t)
		elseif what == "b" and di and CONFIG.rival.drug_names[di] then
			if RV.gpay ~= nil then
				return say("Le dernier paiement est encore en cours...")
			end
			local n = CONFIG.turf.stock.steps[RV.rs_step or 1]
			RV.gpay = { wait = 60, rs = { t = t, i = di, n = n } }
			pcall(vise.events.emit, "drug_cmd", "p|gpay|" .. st_price(di, n))
		elseif what == "k" then
			if t.e > 0 then
				return say("Va sur le bloc pour poser son coffre.")
			end
			if t.chest then
				rv_mark(t.chest, false)
			end
			t.chest = { x = RV.x, y = RV.y, z = RV.z, icon = CONFIG.turf.stock.icon }
			st_save()
			say("Le coffre de " .. t.name .. " est posé ici, sur ta carte. Reviens-y pour y déposer ta drogue : ses vendeurs la vendent pour toi.")
			z_detail(t)
		elseif what == "p" or (what == "f" and di) then
			if not at_chest(t) then
				return say("Va devant le coffre de " .. t.name .. " pour y déposer.")
			end
			local n = 0
			for i, name in CONFIG.rival.drug_names do
				local g = RV.stash[name] or 0
				if g > 0 and (what == "p" or i == di) then
					pcall(vise.events.emit, "drug_give", name .. "=-" .. g)
					RV.stash[name] = 0
					t.st = t.st or table.create(#CONFIG.rival.drug_names, 0)
					t.st[i] = (t.st[i] or 0) + g
					n += g
				end
			end
			if n > 0 then
				t.dry = nil
				st_save()
				pcall(vise.events.emit, "drug_anim", "")
				say(string.format("%d g déposés dans le coffre de %s.", n, t.name))
			end
			z_detail(t)
		elseif what == "g" then
			if RV.zroute == t then
				RV.zroute = nil
				api.log(ASK .. "ROUT 4 off")
			else
				RV.zroute = t
				for _, o in BIGS do
					o.route = nil
				end
				api.log(string.format("%sROUT 4 %.2f %.2f %.2f", ASK, t.hx or t.x, t.hy or t.y, t.hz or t.z))
				say(t.name .. " est à " .. far_words(t) .. " : l'itinéraire est sur ton GPS.")
			end
			z_detail(t)
		elseif what == "x" then
			if W and W.t == t then
				return say("Pas pendant la guerre pour ce quartier.")
			end
			local g = CONFIG.rival.gangs[t.home] and t.home or math.random(#CONFIG.rival.gangs)
			t.gang, t.home, t.c, t.men, t.up = g, g, CONFIG.turf.control.back, nil, 0
			if t.chest then
				rv_mark(t.chest, false)
			end
			t.st, t.chest = nil, nil
			st_save()
			T.dirty[t.i] = true
			t_save()
			if t.extra then
				new_save()
			end
			pcall(vise.events.emit, "drug_detail_close", "1")
			say(string.format("Tu as abandonné %s : les %s le reprennent.", t.name, gname(g)))
		end
	end
	text = RV.zrn
	RV.zrn = nil
	if text ~= nil then
		local i, name = string.match(text, "^p|rn|z(%d+)|(.+)$")
		local t = T.list[tonumber(i) or 0]
		name = name and string.sub(string.gsub(name, "[|;:=/,]", ""), 1, 20) or ""
		if t ~= nil and t.gang == 0 and name ~= "" then
			t.name = name
			if t.extra then
				new_save()
			else
				local p = {}
				for k, o in T.list do
					if not o.extra and o.name ~= CONFIG.turf.places[k][1] then
						table.insert(p, k .. "=" .. o.name)
					end
				end
				pcall(api.save, "terr_names", table.concat(p, ";"))
			end
			say("C'est noté : " .. name .. ".")
			z_detail(t)
		end
	end
end
local function t_rows()
	local C, G = CONFIG.turf, CONFIG.gang
	local rows = ""
	local info = RV.info
	RV.info = nil
	if W then
		local t = W.t
		rows ..= "|#" .. string.sub("Guerre " .. t.name, 1, 19) .. ", " .. w_left() .. " rest.:" .. math.floor(t.d) // 10 * 10 .. ":2:ty"
		if info == 25 then
			say(string.format("Guerre pour %s : encore %d à mettre à terre. Reste sur le bloc.", t.name, w_left()))
		end
	end
	local n, names = t_mine()
	local today = 0
	for _, t in T.list do
		today += t.gang == 0 and (t.today or 0) or 0
	end
	if info == 26 then
		say(n == 0 and "Tu ne tiens encore aucun bloc. Les blocs de gang sont les carrés rouges sur ta carte. La méthode lente : mets une équipe sur l'un d'eux et vends-y, ton influence grandit chaque jour jusqu'à ce que le bloc soit à toi. La méthode rapide : la fusillade avec leurs hommes, qui amène pression et représailles."
			or string.format("Tu tiens %s. Tes équipes y vendent %d%% de plus ($%d aujourd'hui) et tes propres ventes rapportent %d%% de plus. Un bloc ne rapporte que par les ventes.",
				table.concat(names, ", "), C.hood, today, C.sell))
	end
	if T.here == nil and W == nil then      -- (version française) prendre un nouveau quartier
		local n = 0
		for _, t in T.list do
			n += (t.extra and not t.void) and 1 or 0
		end
		if n < CONFIG.turf.new.max then
			rows ..= "|#Prendre ce quartier:" .. CONFIG.turf.new.price .. ":1:zn"
		end
	end
	-- (version française) tes blocs, le plus proche d'abord : chacun ouvre sa page
	local mine = {}
	for _, t in T.list do
		if t.gang == 0 and not t.void then
			table.insert(mine, t)
		end
	end
	table.sort(mine, function(a, b)
		return a.d < b.d
	end)
	for _, t in mine do
		rows ..= "|#" .. string.sub(t.name, 1, 22) .. ":" .. (t.e <= 0 and 0 or math.floor(t.d) // 10 * 10) .. ":2:zo" .. z_word(t.i)
	end
	if RV.zroute and RV.zroute.e <= 0 then      -- arrivé : l'itinéraire s'en va
		RV.zroute = nil
		api.log(ASK .. "ROUT 4 off")
	end
	-- the gangs' blocks nearest you, a row each (picking one says more)
	local order = {}
	for _, t in T.list do
		if t.gang ~= 0 and not t.void then
			table.insert(order, t)
		end
	end
	table.sort(order, function(a, b)
		return a.d < b.d
	end)
	RV.rowmap = {}
	for k = 1, math.min(8, #order) do
		local t = order[k]
		RV.rowmap[k] = t
		rows ..= "|#" .. string.sub(t.name .. (t.c >= 1 and (" " .. math.floor(t.c) .. "%") or "") .. ", " .. sname(CONFIG.rival.gangs[t.gang]), 1, 28)
			.. ":" .. math.floor(t.d) // 10 * 10 .. ":2:t" .. string.char(96 + k)
	end
	if info and info <= 24 and RV.rowmap[info] then
		local t = RV.rowmap[info]
		say(string.format("%s : territoire des %s, à %s de toi, un carré rouge sur ta carte. Ton influence : %d%%. %s", t.name, gname(t.gang), far_words(t),
			math.floor(t.c), g_leave(t.gang) and "Tu y vends avec leur accord, donc elle n'augmente pas."
			or "Elle grandit à chaque vente que toi et tes équipes y faites et à chaque homme à eux mis à terre, et baisse quand personne à toi n'y bosse. À 100%, le bloc est à toi."))
	end
	local near = order[1] and order[1].gang or nil
	for g, s in GS do
		local cfg = CONFIG.rival.gangs[g]
		if cfg and s.h == 1 and g <= 8 and t_held(g) > 0 then
			local letter = string.char(96 + g)
			if g == near then       -- the gang next to you: its tax and what it would buy
				rows ..= "|#" .. sname(cfg) .. " taxe " .. G.tax .. "%, " .. (s.p == 1 and "oui" or "non") .. ":" .. s.owe .. ":1:zt" .. letter
				if s.o or sup_open() then
					rows ..= "|#" .. string.sub(s.o and (sname(cfg) .. " " .. s.o.n .. "g " .. CONFIG.rival.drug_names[s.o.i]) or ("Fournir " .. sname(cfg)), 1, 28)
						.. ":" .. (s.o and s.o.pay or 0) .. ":1:zs" .. letter
				else            -- set 195: not at your level yet (a greyed row, like the corners')
					rows ..= "|#" .. string.sub("Fournir, des " .. sup_level(), 1, 28) .. ":0:0:none"
				end
			end
			if g == near or s.a >= G.angry or s.t > 0 then     -- set 101: a truce row
				rows ..= "|#" .. sname(cfg) .. " treve" .. (s.t < 1 and s.a >= G.angry and "!" or "")
					.. ":" .. (s.t > 0 and s.t .. ":3:g" or G.truce .. ":1:g") .. letter
			end
		end
	end
	if type(CONFIG.dealer) == "table" and down(0xB9) and RV.dl == nil and RV.pay == nil then
		rows ..= "|Tuyau sur un dealer:" .. CONFIG.dealer.tip .. ":1:tip"
	end
	if type(CONFIG.big) == "table" and RV.gpay == nil and RV.big_buy == nil then
		local a, b = BIGS.tip, BIGS.far
		local add = (a and "|Livraison, zone:" .. math.floor(a.d or 0) // 10 * 10 .. ":2:btip" or "|Tuyau livraison:" .. CONFIG.big.tip.price .. ":1:btip")
			.. (b and "|Cargaison, zone:" .. math.floor(b.d or 0) // 10 * 10 .. ":2:bfar" or "|Cargaison lointaine:" .. CONFIG.big.far.price .. ":1:bfar")
		rows ..= add
	end
	if type(CONFIG.big) == "table" then
		local add = nook_near() and "|@Supprimer ce coin:0:3:bcdel" or "|@Enregistrer ce coin:0:3:bcadd"
		rows ..= add
	end
	if rows ~= RV.rows or RV.n % 10 == 0 then
		RV.rows = rows
		-- journal : les commandes des gangs et les treves, en jours de jeu
		local due = "gang"
		for g, s in GS do
			local cfg = CONFIG.rival.gangs[g]
			if cfg and s.o then
				due ..= "|o;" .. sname(cfg) .. ";" .. s.o.n .. " g " .. CONFIG.rival.drug_names[s.o.i] .. ";" .. s.o.days
			end
			if cfg and s.t > 0 then
				due ..= "|t;" .. sname(cfg) .. ";;" .. s.t
			end
		end
		pcall(vise.events.emit, "drug_due", due)
		pcall(vise.events.emit, "drug_rival", rows)
	end
end


-- ---- Set 193: a gang's leader -------------------------------------------------------------------
-- drug-inv.asi 0.56.0: key 0xE7 asked every tick lets its prompt show on the gang's men, and is
-- down once when you press on a man not asked before; 0xE2: on one asked already; 0xE1: on the
-- leader, whose place "CUST l <place>" names (0: none of the men here). "ROUT 4": the route.
local VK_BUY = 0xED
local VK_ASK, VK_AGAIN, VK_BOSS = 0xE7, 0xE2, 0xE1
local LD = {}       -- a gang: { n = men asked, need = men to ask, b = the block he was found on (0: not found) }
local LS = { on = false, key = {}, quiet = 0, sent = nil, mark = nil }
do
	local ok, text = pcall(api.load, "gleaders")
	local g = 0
	for n, need, b in string.gmatch(ok and type(text) == "string" and text or "", "(%d+),(%d+),(%d+)") do
		g += 1
		LD[g] = { n = tonumber(n), need = tonumber(need), b = tonumber(b) }
	end
	for i = g + 1, #CONFIG.rival.gangs do
		LD[i] = { n = 0, need = math.random(CONFIG.leader.asks[1], CONFIG.leader.asks[2]), b = 0 }
	end
end
local function lead_save()
	local p = {}
	for g, l in LD do
		p[g] = l.n .. "," .. l.need .. "," .. l.b
	end
	pcall(api.save, "gleaders", table.concat(p, ";"))
end
-- The block a gang's leader is on: its first, in the map's order.
local function lead_home(g)
	for i, t in T.list do
		if t.gang == g and not t.void then
			return t, i
		end
	end
	return nil, 0
end
local function lead_blip(m)
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32",
		DM_ok and DMAP.style("leader", "blip_style_objective") or vise.joaat("blip_style_objective"), m.t.hx, m.t.hy, m.t.hz + 1)      -- (set 196c: a crown)
	m.blip = ok and type(id) == "number" and id ~= 0 and id or nil
	return m.blip
end
-- The marker on a leader and the route to him (t nil: both off). One leader at a time.
local function lead_mark(t, g)
	local m = LS.mark
	if m and m.t ~= t then
		if m.blip then
			local b = buffer.create(4)
			buffer.writei32(b, 0, m.blip)
			pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
			if buffer.readi32(b, 0) ~= 0 then
				api.log(ASK .. "UNBL " .. m.blip)
			end
		end
		api.log(ASK .. "ROUT 4 off")
		LS.mark = nil
	end
	if t and LS.mark == nil then
		LS.mark = { t = t, g = g, route = (t.hx - RV.x) ^ 2 + (t.hy - RV.y) ^ 2 >= CONFIG.leader.near ^ 2 }
		local id = lead_blip(LS.mark)
		if LS.mark.route then
			api.log(string.format("%sROUT 4 %.2f %.2f %.2f", ASK, t.hx, t.hy, t.hz))
		end
		api.log(TAG .. "leader: marker " .. tostring(id) .. " on " .. t.name .. (LS.mark.route and ", GPS route on" or ""))
	end
end
-- Every tick: the plugin's prompt is asked for, and its presses are kept for lead_step.
local function lead_keys()
	local t = T.at
	if not LS.on or t == nil or t.gang == 0 or not t.made or W or F or RV.hold then
		return
	end
	if down(VK_ASK) then
		LS.key[1] = true
	end
	if down(VK_AGAIN) then
		LS.key[2] = true
	end
	if down(VK_BOSS) then
		LS.key[3] = true
	end
end
-- Once a second.
local function lead_step()
	local L = CONFIG.leader
	LS.on = type(L) == "table" and L.on == true and down(VK_BUY)
	if not LS.on or #T.list == 0 then
		return
	end
	-- his block fell: he is somewhere else, and what you knew is old
	for g, l in LD do
		if l.b ~= 0 then
			local _, i = lead_home(g)
			if i ~= l.b then
				l.b, l.n, l.need = 0, 0, math.random(L.asks[1], L.asks[2])
				lead_save()
				if LS.mark and LS.mark.g == g then
					lead_mark(nil)
				end
			end
		end
	end
	-- the plugin: which of the men here is the leader, once you know of him
	local t = T.at
	local boss = 0
	if t and t.gang ~= 0 and t.made and LD[t.gang] and LD[t.gang].b ~= 0 and lead_home(t.gang) == t then
		boss = place(1)
	end
	if t == nil or not t.made then
		LS.sent = nil
	elseif LS.sent ~= boss or RV.n % 10 == 3 then
		LS.sent = boss
		api.log(ASK .. "CUST l " .. boss)
	end
	local m = LS.mark
	if m and m.route and (m.t.hx - RV.x) ^ 2 + (m.t.hy - RV.y) ^ 2 < L.near ^ 2 then
		m.route = false             -- you are there: the marker shows him
		api.log(ASK .. "ROUT 4 off")
	end
	if m and m.blip and RV.n % 10 == 6 then
		local ok, there = blip_there(m.blip)
		if ok and there ~= true then        -- the game dropped it (it does when you die)
			lead_blip(m)
		end
	end
	local k = LS.key
	LS.key = {}
	-- the app's Supply row: the deal is made with the leader, in person
	if RV.sup and GS[RV.sup] and LD[RV.sup] and not GS[RV.sup].o then
		local g = RV.sup
		local home = lead_home(g)
		RV.sup = nil
		if not sup_open() then          -- set 195
			local need, at, you = sup_level()
			say(string.format("Les %s n'achètent à personne en dessous de %s ($%d gagnés). Tu es %s.", gname(g), need, at, you))
		elseif home == nil then
			say("Les " .. gname(g) .. " ne tiennent aucun bloc : il n'y a personne à qui parler.")
		elseif LD[g].b == 0 then
			local near = g_block(g) or home
			say(string.format("Les %s ne prennent pas de poids d'un inconnu. Trouve qui les dirige : demande à leurs hommes sur un de leurs blocs (le plus proche : %s, %s). Verrouilles-en un et appuie sur Triangle.",
				gname(g), near.name, far_words(near)))
		else
			lead_mark(home, g)
			say(string.format("%s dirige les %s. Il est sur %s, %s : sur ta carte et ton GPS. Verrouille-le et appuie sur Triangle pour faire affaire.",
				L.names[g] or "Le boss", gname(g), home.name, far_words(home)))
		end
	end
	if t == nil or t.gang == 0 or tick < LS.quiet or not (k[1] or k[2] or k[3]) then
		return
	end
	local g = t.gang
	local s, l = GS[g], LD[g]
	if s == nil or l == nil then
		return
	end
	local name = L.names[g] or "Le boss"
	LS.quiet = tick + 2 * TPS           -- one press counts once
	if not sup_open() and not s.o then      -- set 195: nobody takes you to the boss yet, and he has no time for you
		local need, at, you = sup_level()
		say(string.format("%s Les %s n'achètent qu'à un %s ($%d gagnés) : tu es %s. En attendant, leur taxe t'achète leur accord.",
			k[3] and boss ~= 0 and "\"Reviens quand tu bougeras du vrai poids.\"" or "\"Le boss voit pas les petits dealers de rue.\"", gname(g), need, at, you))
	elseif k[3] and boss ~= 0 then
		if LS.mark and LS.mark.g == g then
			lead_mark(nil)
		end
		RV.sup = g                      -- deal_step, next, makes the deal or says why not
		api.log(TAG .. "leader: you talk business with " .. name .. " of the " .. gname(g))
	elseif k[1] or k[3] then
		if s.a >= CONFIG.gang.angry then
			say("\"Dégage.\" Les " .. gname(g) .. " n'ont rien à te dire. Achète d'abord une trêve.")
		elseif l.b ~= 0 then
			local home = lead_home(g)
			lead_mark(home, g)
			say(string.format("\"Tu sais où il est.\" %s est sur %s", name, home == t and "ce bloc : le marqueur est sur lui."
				or (home.name .. ", " .. far_words(home) .. " : sur ta carte et ton GPS.")))
		else
			l.n += 1
			if l.n >= l.need then
				local home, i = lead_home(g)
				l.b = i
				lead_mark(home, g)
				say(string.format("\"%s. C'est lui qui dirige les %s.\" %s Verrouille-le et appuie sur Triangle pour faire affaire.", name, gname(g),
					home == t and "Il fait un signe de tête vers l'autre bout du bloc : le marqueur est sur lui."
					or string.format("Il est sur %s, %s : sur ta carte et ton GPS.", home.name, far_words(home))))
				api.log(TAG .. "leader: " .. name .. " of the " .. gname(g) .. " found after " .. l.n .. " men asked")
			else
				say(L.lines[(l.n - 1) % #L.lines + 1] .. " Demande à un autre.")
			end
			lead_save()
		end
	else
		say("Il t'a donné sa réponse. Demande à un autre.")
	end
end

-- ---- Set 193: deals you can watch ---------------------------------------------------------------
-- drug-inv.asi 0.56.0 (key 0xED): "CUST b <buyer place 1-6> <x> <y> <z> <heading> <model> <r a
-- gang's man | k one of yours | s a street seller | n nobody: he is a seller> <his place>";
-- "CUST b 0": they all walk off. The plugin walks him up, plays the hand-over on both and
-- sends him off; it lets them all go when the gang's men turn on you.
local DL = { next = 0, used = {}, slot = {}, at = false, s2 = nil }
local function outdoors(x, y, z)
	local _, inside = pcall(N, "INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", x, y, z)
	return not (type(inside) == "number" and inside ~= 0)
end
-- Where a buyer turns up for someone at x, y, z who faces `face` (clockwise from north; nil: any).
local function buyer_from(x, y, z, face)
	local D = CONFIG.deals
	for try = 1, 5 do
		local a = math.rad((face or math.random(0, 359)) + (try == 1 and 0 or math.random(-80, 80)))
		local d = D.from[1] + math.random() * (D.from[2] - D.from[1])
		local bx, by, bz = ground(x + math.sin(a) * d, y + math.cos(a) * d, z, 8.0)
		if bx and (bx - RV.x) ^ 2 + (by - RV.y) ^ 2 > D.clear ^ 2 and (bx - x) ^ 2 + (by - y) ^ 2 > 12 ^ 2 and outdoors(bx, by, bz) then
			return bx, by, bz
		end
	end
	return nil
end
local function toward(fx, fy, tx, ty)       -- the game's heading from one place to another
	return math.floor(math.deg(math.atan2(-(tx - fx), ty - fy))) % 360
end
-- Once a second.
local function deals_step()
	local D = CONFIG.deals
	if type(D) ~= "table" or not D.on or not down(VK_BUY) then
		return
	end
	-- Set 197 ("when you see him he might be dealing with a customer"): the dealer a tip led you
	-- to. While he stands there in peace a customer walks up to him now and then ("CUST b 4 ... d
	-- 0", plugin 0.58.0), buys and walks off; the first one turns up close by.
	local d, C = RV.dl, CONFIG.dealer
	if d and d.made and d.busy and not d.hot and type(C) == "table" and tick >= (d.cust or 0) and (DL.slot[4] or 0) <= tick
		and not down(0xC1) and not down(0xC2) then
		d.cust = tick + 3 * TPS
		local h = math.floor(math.abs(d.x) * 7 + math.abs(d.y) * 13) % 360       -- the heading he was made with
		local bx, by, bz
		if not d.cust_n then
			for try = 1, 6 do
				local a = math.rad((360 - h) % 360 + (try == 1 and 0 or math.random(-70, 70)))
				local far = C.cust_near[1] + math.random() * (C.cust_near[2] - C.cust_near[1])
				local gx, gy, gz = ground(d.x + math.sin(a) * far, d.y + math.cos(a) * far, d.z, 8.0)
				if bx == nil and gx and (gx - RV.x) ^ 2 + (gy - RV.y) ^ 2 > D.clear ^ 2 and outdoors(gx, gy, gz) then
					bx, by, bz = gx, gy, gz
				end
			end
		else
			bx, by, bz = buyer_from(d.x, d.y, d.z, (360 - h) % 360)
		end
		if bx then
			d.cust_n = (d.cust_n or 0) + 1
			d.cust = tick + math.random(C.cust_every[1], C.cust_every[2]) * TPS
			DL.slot[4] = d.cust
			api.log(string.format("%sCUST b 4 %.2f %.2f %.2f %d %s d 0", ASK, bx, by, bz + 1, toward(bx, by, d.x, d.y),
				D.buyers[math.random(#D.buyers)]))
			if d.cust_n == 1 then
				api.log(TAG .. "dealer: a customer walks up to him (the others follow without a line)")
			end
		end
	end
	-- other men about, or none: the buyers of the last lot go
	local where = T.at or T.homies or false
	if DL.at ~= where then
		if DL.at then
			api.log(ASK .. "CUST b 0")
		end
		DL.at, DL.used, DL.s2 = where, {}, nil
		DL.next = tick + (where and 8 or math.random(D.street[1], D.street[2]) // 2) * TPS
	end
	if W or F or RV.hold or RV.drive or down(0xD4) or down(VK_FISTS) then
		return
	end
	if DL.s2 and tick >= DL.s2.t then          -- a street deal's buyer, a moment after his seller
		api.log(DL.s2.line)
		DL.s2 = nil
	end
	if tick < DL.next then
		return
	end
	local t = T.at
	local men, kind = nil, nil
	if t and t.gang ~= 0 and t.men and t.made and not (T.homies and T.here == T.homies) then
		men, kind = t.men, "r"
	elseif T.homies and T.homies.men then
		men, kind = T.homies.men, "k"
	end
	if men then
		local ev, ag = kind == "k" and ((T.homies.up or 0) >= 4 and CONFIG.turf.up_every or D.own_every) or D.every, kind == "k" and D.own_again or D.again
		DL.next = tick + math.random(ev[1], ev[2]) * TPS
		local n = nil
		for i = 1, 4 do
			if n == nil and (DL.slot[i] or 0) <= tick then
				n = i
			end
		end
		local pick, pk, count = nil, nil, 0
		for k, m in men do
			if m.deal and (DL.used[k] or 0) <= tick
				and (m[1] - RV.x) ^ 2 + (m[2] - RV.y) ^ 2 < D.reach ^ 2 then
				count += 1
				if math.random(count) == 1 then
					pick, pk = m, k
				end
			end
		end
		if n == nil or pick == nil then
			return
		end
		local bx, by, bz = buyer_from(pick[1], pick[2], pick[3] - 1, pick.face)
		if bx == nil then
			return
		end
		DL.used[pk], DL.slot[n] = tick + ag * TPS, tick + ag * TPS
		api.log(string.format("%sCUST b %d %.2f %.2f %.2f %d %s %s %d", ASK, n, bx, by, bz + 1, toward(bx, by, pick[1], pick[2]),
			D.buyers[math.random(#D.buyers)], kind, kind == "r" and place(pk) or own_place(pk) or 25))
		if not DL.said then
			DL.said = true
			api.log(TAG .. "deals: a buyer for " .. (kind == "r" and "a gang's man on " .. t.name or "one of your men") .. " (the others follow without a line)")
		end
	elseif T.here == nil and where == false then
		-- off the blocks: a seller of the nearest gang and his buyer meet near you
		DL.next = tick + 10 * TPS
		if (DL.slot[5] or 0) > tick then
			return
		end
		local near = nil
		for _, b in T.list do
			if b.gang ~= 0 and not b.void and b.d and (near == nil or b.d < near.d) then
				near = b
			end
		end
		if near == nil then
			return
		end
		local a = math.random() * 2 * math.pi
		local d = D.street_at[1] + math.random() * (D.street_at[2] - D.street_at[1])
		local sx, sy, sz = ground(RV.x + math.sin(a) * d, RV.y + math.cos(a) * d, RV.z, 12.0)
		if sx == nil or (sx - RV.x) ^ 2 + (sy - RV.y) ^ 2 < 20 ^ 2 or not outdoors(sx, sy, sz) then
			return
		end
		local face = math.random(0, 359)
		local bx, by, bz = buyer_from(sx, sy, sz, face)
		if bx == nil then
			return
		end
		local models = rv_gang(near).models
		api.log(string.format("%sCUST b 5 %.2f %.2f %.2f %d %s n 0", ASK, sx, sy, sz + 1, (360 - face) % 360, models[math.random(#models)]))
		DL.s2 = { t = tick + 3 * TPS, line = string.format("%sCUST b 6 %.2f %.2f %.2f %d %s s 5", ASK, bx, by, bz + 1,
			toward(bx, by, sx, sy), D.buyers[math.random(#D.buyers)]) }
		DL.slot[5] = tick + 150 * TPS
		DL.next = tick + math.random(D.street[1], D.street[2]) * TPS
		api.log(TAG .. string.format("deals: a street deal near you, a %s seller at %.0f %.0f", gname(near.gang), sx, sy))
	end
end

local function main_step()
	if tick % TPS ~= 17 or tick < 130 then
		return
	end
	RV.n += 1
	if not down(0xD3) then
		if RV.n == 3 then
			api.log(TAG .. "gang wars need drug-inv.asi (in place after a game restart): none for now")
		end
		return
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not api.valid(ped) then
		return
	end
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok2 or type(x) == "nil" or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" or (x == 0 and y == 0) then
		return
	end
	RV.x, RV.y, RV.z = x, y, z
	if RV.rows == nil then
		pcall(vise.events.emit, "drug_rival", "?")      -- drug_plug.luau says where your corners are
	end
	t_step(ped)
	t_rings()
	if type(CONFIG.dealer) == "table" and down(0xB9) then
		dl_buy(ped)
		dl_step()
		rv_marks({ RV.dl })
	end
	if type(CONFIG.big) == "table" then
		big_step(ped)
	end
	if DM_ok and DMAP.mission() then       -- set 196: a story mission: payback and drive-bys wait
		local later = tick + 2 * 60 * TPS
		if RV.hnext ~= nil and RV.hnext < later then
			RV.hnext = later
		end
		if RV.dnext ~= nil and RV.dnext < later then
			RV.dnext = later
		end
	end
	notes_step()        -- set 191
	sales_step()
	hold_step(ped)
	lead_step()         -- set 193
	deal_step(ped)
	atk_step()          -- ajout local
	hit_step()
	deals_step()        -- set 193
	gs_day()
	gs_pay(ped)
	gs_drive()
	if T.csave and RV.n % 10 == 4 then
		T.csave = false
		t_save()
	end
	z_step()
	t_rows()
end

-- Once a tick, from drug_dropoff.luau; and when it unloads: the markers go (the game would keep them).
local function step()
	if not CONFIG.enabled then
		return
	end
	tick += 1
	if tick == 120 then
		api.log(ASK .. "CUST Z")       -- a gang's crew left standing by an earlier load
		api.log(ASK .. "CUST F")       -- and a dealer
		homies_off()
	end
	if T.cut and tick >= T.cut_at then
		for _ = 1, 2 do
			local at = T.cut <= 22 and own_place(T.cut) or nil
			if at ~= nil then
				api.log(ASK .. "CUST L " .. at)
			end
			T.cut += 1
		end
		if T.cut > 22 then
			T.cut = nil
		end
	end
	if T.offs and tick % 2 == 0 then
		T.offs = nil
		for k = 15, 22 do
			local at = own_place(k)
			if at ~= nil and not T.homies then
				api.log(ASK .. "CUST L " .. at)
			end
		end
	end
	main_step()
	if RV.big and tick % TPS ~= 17 then
		local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
		if ok and api.valid(ped) then
			big_fast(ped)
		end
	end
	lead_keys()         -- set 193
	atk_test_key()      -- ajout local
	if tick % TPS ~= 17 then        -- (not in the tick the once-a-second work writes its own lines)
		queue_step()
	end
end

local function unload()
	if KNOWN.new then
		known_save()
	end
	lead_mark(nil)
	if RV.dl then
		rv_mark(RV.dl, false)
	end
	if W then
		api.log(ASK .. "CUST A 0")
	end
	for _, o in BIGS do
		RV.big = o
		big_off(false)
		area_off(o, true)
		rv_mark(o.pin, false)
	end
	vols_step()
end

return { step = step, unload = unload }
end
