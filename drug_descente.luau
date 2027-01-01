-- drug_descente (ajout local, pas de l'auteur du mod) : la police sur un coin, en trois niveaux.
--   1 Patrouille : 4 policiers.
--   2 Perquisition : 4 voitures pleines (16 agents).
--   3 Opération élimination : 2 fourgons de 3 et 4 voitures pleines (22 agents). Ils font une sommation :
--     O = obtempérer (l'équipe du coin est embarquée), N = refuser (5 étoiles, l'équipe tire).
-- L'hélicoptère dirigé par script a été retiré (il s'écrasait) : à 5 étoiles, le jeu envoie les siens.
-- (Set actuel) 1 : les armés fuient, les autres sont fouillés. 2 : tous fuient, les rattrapés sont embarqués.
-- 3 : pas de sommation, la police tire dès qu'elle descend.
-- Personne n'apparaît sur place : les voitures partent de loin, sirènes allumées, et roulent jusqu'au
-- coin ; l'hélicoptère arrive en vol.
-- drug_plug.luau envoie "drug_search" avec "x|y|z|secondes|niveau" et décide de ce qui est saisi.
local NpcDirector = require("npc_director")
local Helpers = require("vise_helpers")
local troupe = NpcDirector.Director.new({ default_cleanup_mode = "delete" })

local AGENT = "0x905A787467808668" -- s_m_x_vc_policedispatch_00
local VOITURE = { model = "0xBF0A70C52349C98F", preset = 0x8BDE041C }
local FOURGON = { model = "riot", preset = 0x0948AC66 }
local TICKS = 43

-- La police du coin : "voiture|agent" par juridiction (relevé du mod Patrouilles de ce PC).
local VICE_CITY = 0x53D45990
local LOCALES: { [number]: { string } } = {
	[0x57F0D646] = { "0xBF0A70C52349C98F|0x14D45C85EF35F23E", "0xBF0A70C52349C98F|0xCD6DE0990EEE91C2" },
	[0x439D2706] = { "0xAB8A9425D879B1C4|0x48FA43A3052A9F80", "0xE72C86983FEF4C16|0x48FA43A3052A9F80" },
	[0x14B57221] = { "0x006FB8715D528CAE|0x350EEC4E368CD615" },
	[0x0812EE80] = { "0x0969E976D376E60B|0x350EEC4E368CD615" },
	[0x93F4EB89] = { "0x090032E09079F6FE|0x96146F1CA3588219", "0xBF0A70C52349C98F|0x21ADA89B44B3B02C" },
	[0x78A5CFCD] = { "0x090032E09079F6FE|0x291D791AC94A7815", "0xBF0A70C52349C98F|0xABF1E9208E7F21EA" },
}
local PREREGLAGES: { [string]: number } = {
	["0xBF0A70C52349C98F"] = 0x8BDE041C, ["0xE72C86983FEF4C16"] = 0x25A217E7, ["0xAB8A9425D879B1C4"] = 0xB6213FB3,
	["0x006FB8715D528CAE"] = 0x845C4327, ["0x0969E976D376E60B"] = 0x82D4A58C, ["0x090032E09079F6FE"] = 0x272B583F,
}

local op = nil -- la descente en cours

local function log(m: string)
	vise.log("descente: " .. m)
end

local function N(nom: string, sig: string, ...: any): (boolean, any)
	return pcall(vise.native.call, nom, sig, ...)
end

local function joueur(): (string?, number?, number?, number?)
	local ok, ped = N("PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		return nil
	end
	local okp, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not okp or type(x) ~= "number" then
		return ped
	end
	return ped, x, y, z
end

local function existe(h: string): boolean
	local ok, v = N("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
	return ok and v == true
end

local function mort(h: string): boolean
	if not existe(h) then
		return false -- parti du jeu : ce n'est pas une victoire
	end
	local ok, v = N("ENTITY::IS_ENTITY_DEAD", "h->b", h)
	return ok and v == true
end

local function supprimer(h: string)
	if not existe(h) then
		return
	end
	N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	local b = buffer.create(16)
	buffer.writestring(b, 0, h, 16)
	N("ENTITY::DELETE_ENTITY", "buf->", b)
end

-- Un point libre près de (x, y) : sur un trottoir, sinon tel quel.
local function a_pied(x: number, y: number, z: number): (number, number, number)
	local out = buffer.create(16)
	local ok, trouve = N("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", x, y, z, true, out, 12)
	if ok and trouve == true then
		local sx, sy, sz = buffer.readf32(out, 0), buffer.readf32(out, 4), buffer.readf32(out, 8)
		if math.abs(sx - x) < 12 and math.abs(sy - y) < 12 and math.abs(sz - z) < 5 then
			return sx, sy, sz
		end
	end
	return x, y, z
end

-- Une place sur la route près de (x, y), à plus de 7 m des véhicules déjà posés.
local function sur_route(x: number, y: number, z: number, prises: { { number } }): (number, number, number, number)
	local pos, cap = buffer.create(16), buffer.create(16)
	local sx, sy, sz, h = x, y, z, 0
	local ok, trouve = N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, pos, cap, 1)
	if ok and trouve == true then
		local rx, ry, rz = buffer.readf32(pos, 0), buffer.readf32(pos, 4), buffer.readf32(pos, 8)
		if math.abs(rx - x) < 40 and math.abs(ry - y) < 40 and math.abs(rz - z) < 8 then
			sx, sy, sz = rx, ry, rz
			local c = buffer.readf32(cap, 0)
			if c == c then
				h = if math.abs(c) <= 6.3 then math.deg(c) else c
			end
		end
	end
	for _ = 1, 6 do
		local libre = true
		for _, p in prises do
			if (p[1] - sx) ^ 2 + (p[2] - sy) ^ 2 < 49 then
				libre = false
			end
		end
		if libre then
			break
		end
		sx -= math.sin(math.rad(h)) * 8
		sy += math.cos(math.rad(h)) * 8
	end
	table.insert(prises, { sx, sy })
	return sx, sy, sz, h
end

local STYLE_URGENCE = 0x104083
local VITESSE = 14.0 -- m/s
local SWAT = "s_m_x_aa_armoredswat_00"

local function position(h: string): (number?, number?, number?)
	local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" then
		return x, y, z
	end
	return nil
end

-- Vu par la caméra ? (même appel que le mod Patrouilles)
local function visible(x: number, y: number, z: number): boolean
	local ok, v = N("CAMERA::IS_SPHERE_VISIBLE", "v3,f32->b", x, y, z + 1.0, 2.0)
	return ok and v == true
end

-- Les véhicules à moins de 18 m d'un point (même méthode que le mod Patrouilles), nil si le jeu refuse.
local AUCUN = string.rep("\0", 16)
local function vehicules_pres(x: number, y: number, z: number): { string }?
	local ok, lot = N("ITEMSETS::CREATE_ITEMSET", "b->i32", true)
	if not ok or type(lot) ~= "number" or lot < 0 then
		return nil
	end
	local l: { string } = {}
	local ok2, n = N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,i32,i32->i32", x, y, z, 18.0, lot, 2)
	if ok2 and type(n) == "number" then
		for i = 0, math.min(n, 40) - 1 do
			local ok3, objet = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,i32->i32", i, lot)
			if ok3 and type(objet) == "number" then
				local ok4, h = N("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM", "i32->h", objet)
				if ok4 and type(h) == "string" and h ~= AUCUN then
					table.insert(l, h)
				end
			end
		end
	end
	N("ITEMSETS::DESTROY_ITEMSET", "i32->", lot)
	return if ok2 then l else nil
end

-- Le cap d'une route (degrés) retourné vers le coin si besoin, rendu en radians : sur ce portage,
-- SET_ENTITY_HEADING prend des radians (drug_cook.luau, set 189). En degrés, chaque voiture partait
-- tournée au hasard et s'éloignait du coin.
local function cap_vers(cx: number, cy: number, x: number, y: number, cap_deg: number): number
	local r = math.rad(cap_deg)
	if -math.sin(r) * (cx - x) + math.cos(r) * (cy - y) < 0 then
		r += math.pi
	end
	return r % (2 * math.pi)
end

local function dans_vehicule(h: string): boolean
	local ok, v = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
	return ok and v == true
end

local function dire(texte: string)
	pcall(vise.events.emit, "drug_descente_msg", texte)
end

-- Une réplique dite par le jeu (même appel que Vente d'armes) ; le premier nom accepté est noté au journal.
local REPLIQUES = { "DRAW_GUN", "COP_SEES_WEAPON", "SURRENDER", "GENERIC_CURSE_MED", "GENERIC_CURSE_HIGH" }
local voix_notee = false
local function parler(h: string, liste: { string }?)
	for _, nom in liste or REPLIQUES do
		local b = buffer.create(0x60)
		buffer.writeu32(b, 0x10, vise.joaat(nom))
		buffer.writei32(b, 0x24, 4)
		buffer.writeu8(b, 0x3c, 2)
		buffer.writeu8(b, 0x44, 2)
		buffer.writeu8(b, 0x45, 1)
		local ok, v = N("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "h,buf->b", h, b)
		if ok and v == true then
			if not voix_notee then
				voix_notee = true
				log("voix acceptée par le jeu : " .. nom)
			end
			return
		end
	end
end

local function norme(m: string): string
	m = string.lower(m)
	m = string.gsub(m, "^0x", "")
	return string.rep("0", 16 - #m) .. m
end

-- Les hommes du coin : les personnages proches dont le modèle est un de ceux des équipes.
local function equipe_du_coin(o: any): { string }
	local res = {}
	local moi = joueur()
	local sources = { moi }
	for _, h in o.agents do
		if existe(h) then
			table.insert(sources, h)
			if #sources >= 10 then
				break
			end
		end
	end
	local vus = {}
	for _, h in o.agents do
		vus[h] = true
	end
	for _, src in sources do
		local out = buffer.create(16)
		if not N("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", src, out, -1) then
			continue
		end
		local adresse = buffer.readu32(out, 0) + buffer.readu32(out, 4) * 0x100000000
		if adresse == 0 then
			continue
		end
		local tete = vise.memory.read(adresse, 16)
		if tete == nil then
			continue
		end
		local n = math.clamp(buffer.readu32(tete, 12), 0, 128)
		local contenu = vise.memory.read(adresse, 8 + 16 * (n + 1))
		if contenu == nil then
			continue
		end
		local i = 8
		while i + 16 <= buffer.len(contenu) do
			local h = buffer.readstring(contenu, i, 16)
			i += 16
			if h ~= moi and not vus[h] and existe(h) and not mort(h) then
				vus[h] = true
				local ok, m = N("ENTITY::GET_ENTITY_MODEL", "h->u64", h)
				local x, y = position(h)
				if ok and type(m) == "string" and o.modeles[norme(m)] and x ~= nil
					and (x - o.x) ^ 2 + (y - o.y) ^ 2 < 80 * 80 then
					table.insert(res, h)
				end
			end
		end
	end
	return res
end

-- Le plus proche encore en vie dans une liste.
local function plus_proche(h: string, liste: { string }): (string?, number)
	local x, y = position(h)
	local choisi, d2 = nil, math.huge
	if x == nil then
		return nil, d2
	end
	for _, c in liste do
		if existe(c) and not mort(c) then
			local cx, cy = position(c)
			if cx ~= nil and (cx - x) ^ 2 + (cy - y) ^ 2 < d2 then
				choisi, d2 = c, (cx - x) ^ 2 + (cy - y) ^ 2
			end
		end
	end
	return choisi, math.sqrt(d2)
end

local function engager(o: any, agent: string)
	local cible = plus_proche(agent, o.equipe)
	if cible ~= nil then
		NpcDirector.set_combat_target(agent, cible)
	end
end

-- Un agent sorti de sa voiture : il attaque, ou "approcher" l'envoie sur un homme du coin.
local function au_travail(o: any, h: string)
	o.sortis[h] = true
	if o.combat then
		engager(o, h)
		return
	end
	local moi, px, py = joueur()
	if moi ~= nil and px ~= nil and (px - o.x) ^ 2 + (py - o.y) ^ 2 < 40 * 40 then
		N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", h, moi, 20000, 8.0, 2.0) -- en attendant de voir un homme du coin
	end
end

-- Un départ sur la route, loin du coin (170 à 240 m).
-- Un départ sur la route, à 100-140 m du coin, hors de la vue de la caméra si possible.
local function depart_loin(x: number, y: number, z: number, angle: number, prises: { { number } }): (number?, number, number, number)
	for passe = 1, 2 do
		for essai = 0, 7 do
			local a = angle + essai * 0.55
			local d = 100 + (essai % 3) * 20
			local sx, sy, sz, h = sur_route(x + math.cos(a) * d, y + math.sin(a) * d, z, {})
			local loin = math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
			local libre = loin > 70 and loin < 180 and (passe == 2 or not visible(sx, sy, sz))
			for _, p in prises do
				if (p[1] - sx) ^ 2 + (p[2] - sy) ^ 2 < 64 then
					libre = false
				end
			end
			if libre then
				table.insert(prises, { sx, sy })
				return sx, sy, sz, h
			end
		end
	end
	return nil, 0, 0, 0
end

local function faire_vehicule(o: any, genre: any, x: number, y: number, z: number, h: number, apres: ((string) -> ())?)
	local tache = Helpers.spawn_vehicle_tracked(genre.model, x, y, z, math.rad(h), 10)
	if tache == nil then
		log("véhicule refusé : " .. genre.model)
		return
	end
	table.insert(o.files, { tache = tache, genre = genre, h = h, apres = apres })
end

-- Une voiture avec son équipage, envoyée vers le coin.
local function envoyer(o: any, genre: any, equipage: number, angle: number, departs: any, arrets: any)
	local uniforme = AGENT
	if o.locales ~= nil then -- hors de Vice City : les voitures et les uniformes du comté
		local voiture, homme = string.match(o.locales[math.random(1, #o.locales)], "^(.-)|(.+)$")
		genre, uniforme = { model = voiture, preset = PREREGLAGES[voiture] or 0 }, homme
	end
	if genre == FOURGON then
		uniforme = SWAT
	end
	local sx, sy, sz, h = depart_loin(o.x, o.y, o.z, angle, departs)
	if sx == nil then
		log("pas de route pour faire venir " .. genre.model)
		return
	end
	local bx, by, bz = sur_route(o.x + math.cos(angle) * 14, o.y + math.sin(angle) * 14, o.z, arrets)
	h = math.deg(cap_vers(o.x, o.y, sx, sy, h)) -- tournée vers le coin
	o.attendus += equipage
	faire_vehicule(o, genre, sx, sy, sz + 0.5, h, function(v: string)
		N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", v, true, true, false)
		local c = { v = v, agents = {}, bx = bx, by = by, bz = bz, etat = "monte", t = 0, voulu = equipage }
		table.insert(o.convoi, c)
		local function un_agent(place: number, essais: number)
			troupe:spawn_async({
				model = uniforme, x = sx + math.cos(h) * 3 * place, y = sy + math.sin(h) * 3 * place, z = sz,
				heading = 0, snap_ground = true, mission_entity = true, behavior = "none",
				loadout = NpcDirector.LOADOUTS.POLICE_OFFICER, timeout_ms = 15000,
			}, function(agent: string?, err: string?)
				if agent == nil then
					if essais > 1 and op == o then
						un_agent(place, essais - 1)
					else
						o.attendus -= 1
						c.voulu -= 1
						log("agent pas apparu (" .. tostring(err) .. ")")
					end
				elseif op ~= o then
					supprimer(agent)
				else
					table.insert(o.agents, agent)
					table.insert(c.agents, agent)
					N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", agent, true)
					N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", agent, v, #c.agents - 2)
				end
			end)
		end
		for place = 1, equipage do
			un_agent(place, 3)
		end
	end)
end

local function nuit(): boolean
	local ok, h = N("CLOCK::GET_CLOCK_HOURS", "->i32")
	return ok and type(h) == "number" and (h >= 20 or h < 6)
end

-- Comme le contrôle routier de Cops Overhaul : on allume une fois les feux spéciaux et la sirène, et on
-- laisse le jeu la faire sonner (la relancer sans cesse la coupe).
local function allumer(v: string)
	local ok, deja = N("VEHICLE::IS_VEHICLE_SIREN_ON", "h->b", v)
	if ok and deja == true then
		return
	end
	N("VEHICLE::_SET_VEHICLE_SPECIAL_LIGHTS", "h,b->", v, true)
	N("VEHICLE::SET_VEHICLE_SIREN", "h,b->", v, true)
end

-- Ajout local : tous les niveaux arrivent gyrophares et sirène, de jour comme de nuit. Patrouille et
-- perquisition : le son est coupé 20 s après l'arrivée (muet = true), les gyrophares restent.
-- Opération élimination : tout reste allumé.
local function sirene(o: any, v: string, muet: boolean?)
	if muet == true and o.niveau < 3 then
		N("VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS", "h,b->", v, true)
	end
	allumer(v)
end

-- Le trajet par la route : d'abord l'ordre de conduite de Patrouilles, sinon celui de Cops Overhaul.
local function arreter_voiture(v: string)
	N("VEHICLE::SET_VEHICLE_FORWARD_SPEED", "h,f32,b->", v, 0.0, false)
end

local function rouler(c: any)
	local pilote = c.agents[1]
	if pilote == nil or not existe(pilote) then
		return
	end
	if c.ordre == 2 then
		N("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u32,i32,f32,f32->",
			pilote, c.v, c.bx, c.by, c.bz, VITESSE, 0, 0, STYLE_URGENCE, 8.0, 20.0)
	else
		N("TASK::_TASK_VEHICLE_DRIVE_TO_COORD_2", "h,v3,f32,i32,i32,f32,f32->",
			c.v, c.bx, c.by, c.bz, VITESSE, 0, STYLE_URGENCE, 10.0, 8.0)
	end
end

-- Une place de route à 55-75 m du coin, hors de vue, sans autre véhicule à 18 m (comme Patrouilles).
local function route_cachee(o: any, v: string): (number?, number?, number?, number?)
	local depart = math.random() * 2 * math.pi
	for i = 0, 11 do
		local a, r = depart + i * math.pi / 6, if i % 2 == 0 then 55 else 75
		local pos, cap = buffer.create(16), buffer.create(16)
		local ok, trouve = N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b",
			o.x + math.cos(a) * r, o.y + math.sin(a) * r, o.z, pos, cap, 1)
		if ok and trouve == true then
			local x, y, z = buffer.readf32(pos, 0), buffer.readf32(pos, 4), buffer.readf32(pos, 8)
			local c = buffer.readf32(cap, 0)
			local d = math.sqrt((x - o.x) ^ 2 + (y - o.y) ^ 2)
			if c == c and d > 35 and d < 100 and math.abs(z - o.z) < 15 and not visible(x, y, z) then
				local pres = vehicules_pres(x, y, z)
				if pres ~= nil and (#pres == 0 or (#pres == 1 and pres[1] == v)) then
					return x, y, z, cap_vers(o.x, o.y, x, y, if math.abs(c) <= 6.3 then math.deg(c) else c)
				end
			end
		end
	end
	return nil, nil, nil, nil
end

-- Bloquée ou partie dans l'autre sens : replacée hors de vue plus près (3 fois au plus), sinon le trajet
-- est redonné avec l'autre ordre de conduite.
local function debloquer(o: any, c: any, reste: number)
	local x, y, z = position(c.v)
	if x ~= nil and (c.deplace or 0) < 3 and not visible(x, y, z) then
		local nx, ny, nz, cap = route_cachee(o, c.v)
		if nx ~= nil and ny ~= nil and nz ~= nil and cap ~= nil then
			local apres = math.sqrt((nx - c.bx) ^ 2 + (ny - c.by) ^ 2)
			if apres < reste - 15 then
				N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", c.v, nx, ny, nz + 0.5, false, false, false, 0.0)
				N("ENTITY::SET_ENTITY_HEADING", "h,f32->", c.v, cap)
				N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", c.v, false, 0, false)
				c.deplace, c.mieux = (c.deplace or 0) + 1, apres
				log(string.format("voiture bloquée à %.0f m : replacée hors de vue à %.0f m", reste, apres))
				rouler(c)
				return
			end
		end
	end
	c.ordre = if c.ordre == 2 then 1 else 2
	c.mieux = reste -- nouveau point de départ : pas un nouvel ordre chaque seconde
	if c.agents[1] ~= nil then
		N("TASK::CLEAR_PED_TASKS", "h,b->", c.agents[1], false)
	end
	rouler(c)
	log(string.format("voiture bloquée à %.0f m : trajet redonné", reste))
end

-- Chaque seconde : la voiture roule, puis l'équipage descend quand elle est arrivée.
local function conduire(o: any, c: any)
	c.t += 1
	if c.etat == "monte" then
		if (#c.agents >= c.voulu and #c.agents > 0) or c.t > 8 then
			rouler(c)
			sirene(o, c.v)
			c.etat, c.t, c.mieux, c.fige = "route", 0, 9999, 0
		end
	elseif c.etat == "route" then
		sirene(o, c.v) -- ne fait rien tant qu'elle est déjà allumée
		if c.t == 5 then
			local ok, son = N("VEHICLE::IS_VEHICLE_SIREN_AUDIO_ON", "h->b", c.v)
			log("sirène en route : " .. tostring(ok and son))
		end
		local x, y = position(c.v)
		local reste = if x ~= nil then math.sqrt((x - c.bx) ^ 2 + (y - c.by) ^ 2) else 999
		if reste < c.mieux - 3 then
			c.mieux, c.fige = reste, 0
		else
			c.fige += 1
		end
		if c.t >= 30 and reste > 300 and x ~= nil then
			for _, a in c.agents do
				local i = table.find(o.agents, a)
				if i ~= nil then
					table.remove(o.agents, i)
					o.attendus -= 1
				end
				supprimer(a)
			end
			supprimer(c.v)
			c.agents, c.etat = {}, "perdue"
			log(string.format("voiture égarée à %.0f m : retirée", reste))
			return
		end
		-- Arrivée : tout près du but, ou bloquée à moins de 45 m (comme Patrouilles), ou 100 s de route.
		if reste < 30 or (c.fige >= 6 and reste < 45) or c.t > 100 then
			arreter_voiture(c.v)
			c.etat, c.t = "descend", 0
			log(if reste < 45 then string.format("voiture arrivée (%.0f m)", reste) else string.format("voiture arrêtée à %.0f m : ils finissent à pied", reste))
			if c.agents[1] ~= nil then
				N("TASK::CLEAR_PED_TASKS", "h,b->", c.agents[1], false)
			end
		elseif c.fige >= 12 or (x ~= nil and reste > c.mieux + 40) then
			c.fige = 0
			if reste < 110 then -- assez près : à pied, plutôt que de repartir faire le tour du quartier
				arreter_voiture(c.v)
				c.etat, c.t = "descend", 0
				log(string.format("voiture arrêtée à %.0f m : ils finissent à pied", reste))
				if c.agents[1] ~= nil then
					N("TASK::CLEAR_PED_TASKS", "h,b->", c.agents[1], false)
				end
			else
				debloquer(o, c, reste)
			end
		end
	elseif c.etat == "descend" then
		local dedans = 0
		for _, agent in c.agents do
			if existe(agent) and dans_vehicule(agent) then
				dedans += 1
				if c.t >= 7 then -- la portière ne s'ouvre pas : on le pose à côté
					local x, y, z = position(c.v)
					if x ~= nil then
						N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", agent,
							x + 2.0, y + 0.6 * dedans, z, false, false, false, 0.0)
					end
				else
					N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", agent, 0, 0)
				end
			end
		end
		if dedans == 0 or c.t >= 9 then
			c.etat = "sur place"
			for _, agent in c.agents do
				if existe(agent) then
					au_travail(o, agent)
				end
			end
		end
	end
end

local RIEN = 0xA2719263 -- mains vides

local function arme(h: string): boolean
	local ok, v = N("WEAPON::IS_PED_ARMED", "h,i32->b", h, 6)
	return ok and v == true
end

local function ecart(a: string, b: string): number
	local ax, ay = position(a)
	local bx, by = position(b)
	if ax == nil or bx == nil then
		return 999
	end
	return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

local function viser(agent: string, cible: string, vitesse: number, distance: number)
	N("TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->",
		agent, cible, cible, vitesse, distance, 0, 0, 0xC6EE6B4C) -- il vise, sans tirer
end

local function se_rendre(h: string, agent: string)
	N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
	N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b,i32->", h, RIEN, true, 0, false, false, 4)
	N("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", h, 120000, agent, -1, 0)
end

-- Rend sa liberté à un homme : plus d'ordre en cours, il réagit de nouveau.
local function liberer(h: string)
	if existe(h) and not mort(h) then
		N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
		N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	end
end

local INSULTES = { "GENERIC_INSULT_HIGH", "GENERIC_CURSE_HIGH", "GENERIC_CURSE_MED" }

local function fuir(o: any, h: string, agent: string, second: string?)
	o.suspects[h] = { etat = "fuite", t = 0, agent = agent, second = second }
	o.touches[h] = true
	o.occupes[agent] = true
	N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
	N("TASK::TASK_FLEE_PED", "h,h,i32,i32->", h, agent, 4, 0)
	viser(agent, h, 3.0, 2.0)
	if second ~= nil then
		o.occupes[second] = true
		viser(second, h, 3.0, 3.0)
	end
	parler(h, INSULTES)
end

-- Les deux policiers libres les plus proches d'un homme (à moins de "portee" mètres).
local function libres(o: any, h: string, portee: number): (string?, string?)
	local dispo = {}
	for _, a in o.agents do
		if o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) and not o.occupes[a] then
			table.insert(dispo, a)
		end
	end
	local premier, d = plus_proche(h, dispo)
	if premier == nil or d > portee then
		return nil, nil
	end
	local reste = {}
	for _, a in dispo do
		if a ~= premier then
			table.insert(reste, a)
		end
	end
	local second = plus_proche(h, reste)
	return premier, second
end

-- Chaque seconde : au niveau 1 les hommes armés s'enfuient ; au niveau 2 tout le monde détale.
local function controler(o: any)
	for h, s in o.suspects do
		s.t += 1
		if existe(h) and not mort(h) and (not existe(s.agent) or mort(s.agent)) then
			local autre = libres(o, h, 80)
			if autre ~= nil then
				s.agent = autre
				o.occupes[autre] = true
			end
		end
		if not existe(h) or mort(h) or not existe(s.agent) or mort(s.agent) then
			liberer(h) -- plus aucun policier pour lui : il ne reste pas figé
			o.suspects[h] = nil
			o.traites[h] = true
		elseif s.etat == "rendu" and o.niveau == 1 and s.t - s.pris >= 12 then
			liberer(h) -- niveau 1 : fouillé puis relâché
			o.suspects[h] = nil
			o.traites[h] = true
			o.occupes[s.agent] = nil
			if s.second ~= nil then
				o.occupes[s.second] = nil
			end
			dire("Policier : « Pour cette fois, file. »")
		elseif s.etat == "fuite" then
			local d = ecart(h, s.agent)
			if d < 3.5 or (s.t > 25 and d < 12) then
				se_rendre(h, s.agent)
				viser(s.agent, h, 1.0, 3.0)
				s.etat, s.pris = "rendu", s.t
				dire("Policier : « Plus un geste ! » Rattrapé.")
				parler(s.agent)
				log("fuyard rattrapé")
			elseif d > 90 then
				liberer(h)
				o.suspects[h] = nil
				o.traites[h] = true
				dire("Il les a semés.")
				log("fuyard perdu")
			elseif s.t % 3 == 0 then
				N("TASK::TASK_FLEE_PED", "h,h,i32,i32->", h, s.agent, 4, 0) -- il ne s'arrête pas en route
				viser(s.agent, h, 3.0, 2.0)
				if s.second ~= nil and existe(s.second) and not mort(s.second) then
					viser(s.second, h, 3.0, 3.0)
				end
			end
		end
	end
	if o.niveau == 2 then
		if o.raid == 0 then -- un policier est à 22 m : le signal de la fuite
			for _, h in o.equipe do
				if libres(o, h, 22) ~= nil then
					o.raid = 1
					dire("« LES FLICS ! » Tout le monde détale. Policier : « Police ! Arrêtez-vous ! »")
					log("niveau 2 : " .. #o.equipe .. " homme(s) s'enfuient")
					break
				end
			end
		else
			o.raid += 1
		end
		if o.raid > 0 then
			for _, h in o.equipe do
				if o.suspects[h] == nil and not o.traites[h] then
					local a, b = libres(o, h, 80)
					if a ~= nil then
						fuir(o, h, a, b)
						parler(a)
					elseif o.raid % 3 == 0 then -- aucun policier libre pour lui : il détale quand même
						local proche = plus_proche(h, o.agents)
						if proche ~= nil then
							o.touches[h] = true
							N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
							N("TASK::TASK_FLEE_PED", "h,h,i32,i32->", h, proche, 4, 0)
						end
					end
				end
			end
		end
	else
		for _, h in o.equipe do
			if o.suspects[h] == nil and not o.traites[h] and arme(h) then
				local a, b = libres(o, h, 18)
				if a ~= nil then
					fuir(o, h, a, b)
					dire("Policier : « Arrête-toi ! Police ! » Un homme armé s'enfuit.")
					parler(a)
					log("homme armé : il s'enfuit")
					break -- un seul nouveau par seconde
				end
			end
		end
	end
end

local function fusillade(o: any): boolean
	for h in o.violents do
		if existe(h) and not mort(h) then
			local x, y = position(h)
			if x ~= nil and (x - o.x) ^ 2 + (y - o.y) ^ 2 < 120 * 120 then
				return true
			end
		end
	end
	return false
end

-- Niveaux 1 et 2 : qui a blessé ou tué un policier, ou s'enfuit en voiture, se fait tirer dessus.
local function blesse_par(victime: string, auteur: string): boolean
	local ok, v = N("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", victime, auteur, true, false)
	return ok and v == true
end

local function violences(o: any)
	for _, h in o.equipe do
		if not o.violents[h] and not o.lache[h] then
			local motif = nil
			local voiture = nil
			if dans_vehicule(h) and not o.arretes then
				local ok, v = N("PED::GET_VEHICLE_PED_IS_IN", "h,b->h", h, false)
				voiture = if ok and vise.native.handle_valid(v) then v else nil
				motif = "délit de fuite"
			end
			for _, a in o.agents do
				if existe(a) and ecart(a, h) < 40 and (blesse_par(a, h) or (voiture ~= nil and blesse_par(a, voiture))) then
					motif = if mort(a) then "meurtre d'un policier" else "agression d'un policier"
					break
				end
			end
			if motif ~= nil then
				o.violents[h] = 0
				o.suspects[h] = nil
				o.tenus[h] = nil
				o.traites[h] = true
				if not o.annonces[motif] then -- une seule annonce par descente, même pour plusieurs hommes
					o.annonces[motif] = true
					dire("Policier : « " .. string.upper(string.sub(motif, 1, 1)) .. string.sub(motif, 2) .. " ! Ouvrez le feu ! »")
				end
				log(motif .. " : la police tire")
			end
		end
	end
	local actif = false
	for h, t in o.violents do
		if not existe(h) or mort(h) then
			continue
		end
		local hx, hy = position(h)
		if hx ~= nil and (hx - o.x) ^ 2 + (hy - o.y) ^ 2 > 150 * 150 then
			o.violents[h] = nil -- parti trop loin : on le laisse, ses poursuivants reviennent
			o.lache[h] = true
			for _, a in o.agents do
				if o.occupes[a] and existe(a) and not mort(a) and ecart(a, h) < 200 then
					o.occupes[a] = nil
					N("TASK::CLEAR_PED_TASKS", "h,b->", a, false)
				end
			end
			dire("Policier : « On l'a perdu. Retour au coin. »")
			log("fuyard hors de portée : la police le laisse")
			continue
		end
		local tireurs = 0
		if dans_vehicule(h) then
			local ok, v = N("PED::GET_VEHICLE_PED_IS_IN", "h,b->h", h, false)
			if ok and vise.native.handle_valid(v) then
				arreter_voiture(v)
				N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", h, 0, 4160)
			end
		end
		for _, a in o.agents do
			if tireurs < 6 and o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) and ecart(a, h) < 150 then
				tireurs += 1
				o.occupes[a] = true
				if t % 2 == 0 then
					NpcDirector.set_combat_target(a, h)
				end
			end
		end
		o.violents[h] = t + 1
		if tireurs > 0 then
			actif = true
		end
	end
	if actif and fusillade(o) then
		o.reste = math.max(o.reste, 15 * TICKS) -- la police ne repart pas en pleine fusillade
	end
end

local function pres_des_dealers(o: any, moi: string, portee: number): boolean
	local _, d = plus_proche(moi, o.equipe)
	return d < portee
end

-- Niveaux 1 et 2 : deux policiers vous tiennent en joue (une fois par descente).
local function concerner(o: any)
	local moi, px, py = joueur()
	if moi == nil or px == nil or mort(moi) then
		return
	end
	local v = o.vous
	if v == nil then
		if not pres_des_dealers(o, moi, 8) then -- à côté des dealers seulement, avec ou sans sac
			if not o.loin and libres(o, moi, 15) ~= nil then
				o.loin = true
				local _, d = plus_proche(moi, o.equipe)
				log(string.format("policier près de vous, dealer le plus proche à %.0f m : pas de mise en joue", d))
			end
			return
		end
		local a, b = libres(o, moi, 30)
		if a == nil then
			return
		end
		o.vous = { a = a, b = b, t = 0, fini = false }
		pcall(vise.events.emit, "drug_heat", "stars|1|mis en joue pendant une descente")
		o.occupes[a] = true
		if b ~= nil then
			o.occupes[b] = true
		end
		dire("Policier : « Toi ! Ne bouge plus ! » Reste là, ou enfuis-toi.")
		parler(a)
		return
	end
	if v.fini then
		return
	end
	v.t += 1
	local d = if existe(v.a) and not mort(v.a) then ecart(v.a, moi) else math.huge
	for _, a in { v.a, v.b } do
		if a ~= nil and existe(a) and not mort(a) and v.t % 2 == 1 then
			viser(a, moi, 2.0, 3.0)
		end
	end
	if d > 30 and d < math.huge then
		v.fini = true
		pcall(vise.events.emit, "drug_heat", "stars|2|fuite pendant une descente")
		dire("Policier : « Il se tire ! » Tu es recherché.")
	elseif v.t >= 8 and d < 8 then
		v.fini = true
		if o.sac > 0 then
			pcall(vise.events.emit, "drug_bag_seize", "")
			dire("Policier : « Qu'est-ce qu'on a là ? » Ce que tu portais est saisi.")
		else
			dire("Policier : « Rien sur toi. Circule. »")
		end
	elseif v.t > 25 or d == math.huge then
		v.fini = true
	end
	if v.fini then
		o.occupes[v.a] = nil
		if v.b ~= nil then
			o.occupes[v.b] = nil
		end
	end
end

local function suivre_equipe(o: any)
	for _, h in equipe_du_coin(o) do
		o.connus[h] = true
	end
	o.equipe = {}
	for h in o.connus do
		if existe(h) and not mort(h) then
			table.insert(o.equipe, h)
		end
	end
	table.sort(o.equipe)
end

-- Un policier descendu loin du coin court vers l'homme du coin le plus proche (jamais de téléportation).
-- TASK_GO_TO_ENTITY à 7 valeurs, comme Hot Coffee sur ce PC (TASK_FOLLOW_NAV_MESH_TO_COORD a fait planter
-- le jeu). L'ordre n'est redonné que toutes les 10 s : le répéter sans cesse le faisait piétiner.
local function rallier(o: any, a: string): boolean
	if o.occupes[a] or o.marche_ko then
		return false
	end
	local x, y = position(a)
	if x == nil or (x - o.x) ^ 2 + (y - o.y) ^ 2 < 35 * 35 then
		return false
	end
	local cible, d = plus_proche(a, o.equipe)
	if cible == nil or d < 25 then
		return false -- personne à rejoindre, ou un homme du coin tout près : la suite s'occupe de lui
	end
	if o.horloge >= (o.marche[a] or 0) then
		o.marche[a] = o.horloge + 10 * TICKS
		local ok, err = N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32,f32,i32->", a, cible, -1, 10.0, 3.0, 0.0, 0)
		if not ok then
			o.marche_ko = true
			log("course jusqu'au coin refusée par le jeu : " .. tostring(err))
			return false
		end
	end
	return true
end

-- Chaque seconde : chaque policier descendu marche sur un homme du coin et le tient en joue.
local function approcher(o: any)
	suivre_equipe(o)
	local n, k = #o.equipe, 0
	for _, a in o.agents do
		if o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) then
			k += 1
			if rallier(o, a) then
				continue
			end
			if n > 0 then
				local cible = o.equipe[(k - 1) % n + 1]
				local d = ecart(a, cible)
				if not o.occupes[a] and (o.horloge // TICKS + k) % 3 == 0 then
					viser(a, cible, if d > 15 then 3.0 else 1.5, if o.niveau == 1 then 1.5 else 4.0)
				end
				-- Niveau 1 : une fouille de quelques secondes, puis l'homme reprend sa liberté.
				if o.niveau == 1 and d < 4 and not o.occupes[a] and not o.suspects[cible] and not o.traites[cible]
					and o.tenus[cible] == nil and not arme(cible) then
					o.tenus[cible] = { t = o.horloge, agent = a }
					o.occupes[a] = true
					N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", cible, true)
					N("TASK::CLEAR_PED_TASKS", "h,b->", cible, false)
					N("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", cible, 6000, a, -1, 0)
					dire("Policier : « Contrôle ! Les mains en vue, on te fouille. »")
					parler(a)
					parler(cible, INSULTES)
				end
			end
		end
	end
	for h, f in o.tenus do
		if f.fini ~= true and o.horloge - f.t > 7 * TICKS then
			f.fini = true
			o.traites[h] = true
			o.occupes[f.agent] = nil
			if existe(h) and not mort(h) then
				N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
				parler(h, INSULTES)
				dire("Fouille terminée : « C'est bon, circule. »")
			end
		end
	end
end

-- Les hommes contrôlés reprennent leur place quand la police s'en va.
local function relacher(o: any)
	local liste = {}
	for h in o.suspects do
		liste[h] = true
	end
	for h in o.tenus do
		liste[h] = true
	end
	for h in o.touches do
		liste[h] = true
	end
	for _, a in o.arretes or {} do
		liste[a.h] = nil
	end
	for h in liste do
		if existe(h) and not mort(h) then
			N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
			N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
		end
	end
	o.suspects, o.tenus = {}, {}
end

-- Obtempérer : les hommes du coin montent dans les voitures de police, les policiers aux places avant.
local function embarquer(o: any)
	o.arretes = {}
	local equipe = o.equipe
	local k = 0
	for _, c in o.convoi do
		for _, place in { 1, 2 } do
			k += 1
			local h = equipe[k]
			if h ~= nil and existe(c.v) then
				for i = #c.agents, 1, -1 do -- la place arrière est rendue
					if i - 2 == place and existe(c.agents[i]) and dans_vehicule(c.agents[i]) then
						N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", c.agents[i], 0, 0)
					end
				end
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
				N("TASK::CLEAR_PED_TASKS", "h,b->", h, false)
				N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", h, c.v, 20000, place, 1.0, 1)
				table.insert(o.arretes, { h = h, v = c.v, place = place })
			end
		end
	end
	log("sommation acceptée : " .. #equipe .. " homme(s) du coin trouvé(s)")
end

-- La commande du jeu "la police ignore le joueur" : posée pendant l'assaut tant qu'on ne vous a pas vu,
-- toujours retirée ensuite.
local ignore = false
local function ignorer(oui: boolean)
	local moi = joueur()
	if moi ~= nil and (oui or ignore) then
		N("PLAYER::SET_POLICE_IGNORE_PLAYER", "h,b->", moi, oui)
		ignore = oui
	end
end

-- Un policier de la descente vous voit (devant lui, rien entre vous, à moins de 40 m), ou vous tirez.
local function vu_par_la_police(o: any, moi: string): boolean
	local okt, tire = N("PED::IS_PED_SHOOTING", "h->b", moi)
	for _, a in o.agents do
		if o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) then
			local d = ecart(a, moi)
			if okt and tire == true and d < 60 then
				return true
			end
			if d < 40 then
				local okl, libre = N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,b,b->b", a, moi, false, false)
				-- Devant lui (à 90° près) : son vecteur avant (même appel que drug_cook), sans question d'unité.
				local okf, face = false, false
				local okv, fx, fy = pcall(vise.native.call, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", a)
				local ax, ay = position(a)
				local mx, my = position(moi)
				if okv and type(fx) == "number" and type(fy) == "number" and ax ~= nil and mx ~= nil and d > 0.5 then
					okf, face = true, (fx * (mx - ax) + fy * (my - ay)) / d >= 0.7
				end
				if not okl then -- commande refusée : à moins de 15 m, il vous voit
					if d < 15 then
						return true
					end
				elseif libre == true and (face == true or (not okf and d < 25)) then
					return true
				end
			end
		end
	end
	return false
end

local function retour_aux_voitures(o: any)
	o.depart = 0
	ignorer(false)
	relacher(o)
	for _, c in o.convoi do
		for place, h in c.agents do
			if (o.arretes == nil or place <= 2) and existe(h) and not mort(h) and existe(c.v) then
				N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", h, c.v, 20000, place - 2, 1.0, 1)
			end
		end
	end
end

local function obtemperer(o: any)
	embarquer(o)
	o.emmene = true
	pcall(vise.events.emit, "drug_search_arrest", string.format("%.2f|%.2f", o.x, o.y))
	retour_aux_voitures(o)
end

-- Niveau 3 : la police ouvre le feu sur les dealers, qui ripostent.
local function assaut(o: any)
	local en_route = {}
	for _, a in o.agents do
		if o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) and rallier(o, a) then
			en_route[a] = true
		end
	end
	if not o.combat then
		local proche = false
		for _, h in o.equipe do
			if libres(o, h, 40) ~= nil then
				proche = true
			end
		end
		if not proche then
			return
		end
		o.combat, o.choix = true, "non"
		pcall(vise.events.emit, "drug_search_assault", string.format("%.2f|%.2f", o.x, o.y))
		dire("Policier : « Feu à volonté ! » Reste hors de leur vue, sinon tu es repéré.")
		log("assaut : " .. #o.equipe .. " homme(s) du coin visé(s)")
	end
	local _, px, py = joueur()
	if px ~= nil then
		local d2 = (px - o.x) ^ 2 + (py - o.y) ^ 2
		local moi = joueur()
		if not o.etoiles and moi ~= nil then
			o.apercu = if vu_par_la_police(o, moi) then o.apercu + 1 else 0
			if o.apercu >= 2 then -- vu deux secondes de suite : 5 étoiles, comme dans le jeu
				o.etoiles = true
				ignorer(false)
				pcall(vise.events.emit, "drug_heat", "stars|5|operation elimination")
				dire("Policier : « Là-bas ! Il est avec eux ! » Tu es repéré.")
				log("joueur repéré")
			else
				ignorer(true)
			end
		end
		-- Repéré puis police larguée sans vous faire prendre : l'assaut s'arrête.
		local ok, n = N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", moi)
		if ok and type(n) == "number" and n > 0 then
			o.recherche, o.calme = true, 0
		elseif ok and o.recherche and o.etoiles then
			o.calme += 1
		end
		if not o.etoiles and moi ~= nil and not mort(moi) and d2 > 300 * 300 then
			o.parti = true
			dire("Tu es loin : la police a fini le travail au coin.")
			log("joueur parti sans être repéré : la police finit le coin")
			pcall(vise.events.emit, "drug_search_wiped", string.format("%.2f|%.2f", o.x, o.y))
			return
		end
		if o.etoiles and moi ~= nil and not mort(moi) and (o.calme >= 3 or (not o.recherche and d2 > 150 * 150) or d2 > 400 * 400) then
			o.parti = true
			dire("Police larguée : l'assaut s'arrête.")
			log("police larguée : fin de l'assaut")
			pcall(vise.events.emit, "drug_search_escaped", string.format("%.2f|%.2f", o.x, o.y))
			return
		end
	end
	local tireurs = {}
	for _, a in o.agents do
		if o.sortis[a] and existe(a) and not mort(a) and not dans_vehicule(a) and not en_route[a] then
			table.insert(tireurs, a)
			if (o.horloge // TICKS + #tireurs) % 4 == 0 then
				engager(o, a)
			end
		end
	end
	for k, h in o.equipe do
		if existe(h) and not mort(h) and (o.horloge // TICKS + k) % 6 == 0 then
			local cible = plus_proche(h, tireurs)
			if cible ~= nil then
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
				NpcDirector.set_combat_target(h, cible)
			end
		end
	end
end

local function ranger()
	if op == nil then
		return
	end
	ignorer(false)
	for _, f in op.files do
		f.tache:release()
	end
	for _, v in op.vehicules do
		supprimer(v)
	end
	op = nil
	troupe:cleanup("delete")
end

local function arriver(x: number, y: number, z: number, secondes: number, niveau: number, modeles: any)
	ranger()
	local o = {
		x = x, y = y, z = z, niveau = niveau, reste = secondes * TICKS, depart = nil, horloge = 0,
		agents = {}, vehicules = {}, files = {}, convoi = {}, attendus = 0, combat = false, suspects = {}, traites = {}, occupes = {}, locales = nil,
		sortis = {}, touches = {}, violents = {}, connus = {}, tenus = {}, equipe = {}, pres = 0, arrivee = 0,
		modeles = modeles, raid = 0, sac = 0, vous = nil, etoiles = false, recherche = false, calme = 0, parti = false, choix = nil, delai = 0, arretes = nil, absent = 0, lache = {}, marche = {}, marche_ko = false, apercu = 0, tombes = 0, vide = 0, attente = 0, renforts = 0, complet = false, annonces = {}, loin = false, o_prec = false, n_prec = false,
	}
	op = o
	local okj, j = N("LAW::_GET_JURISDICTION_AT_COORDS", "v3->u32", x, y, z)
	if okj and type(j) == "number" and j ~= VICE_CITY then
		o.locales = LOCALES[j]
	end
	log(string.format("juridiction %s : %s", okj and string.format("0x%08X", j) or "?", o.locales and "police locale" or "Vice City"))
	local departs, arrets = {}, {}
	local base = math.random() * 2 * math.pi
	local function a(k: number, n: number): number
		return base + k * 2 * math.pi / n
	end
	if niveau == 1 then -- patrouille : 2 voitures de 2
		envoyer(o, VOITURE, 2, a(0, 4), departs, arrets)
		envoyer(o, VOITURE, 2, a(1, 4), departs, arrets)
	elseif niveau == 2 then -- perquisition : 4 voitures pleines
		for k = 1, 4 do
			envoyer(o, VOITURE, 4, a(k, 4), departs, arrets)
		end
	else -- opération élimination : 2 fourgons de 3 et 4 voitures pleines
		envoyer(o, FOURGON, 3, a(0, 6), departs, arrets)
		envoyer(o, FOURGON, 3, a(3, 6), departs, arrets)
		for _, k in { 1, 2, 4, 5 } do
			envoyer(o, VOITURE, 4, a(k, 6), departs, arrets)
		end
	end
	log("niveau " .. niveau .. " : ils partent")
end

vise.events.on("drug_search", function(text)
	local x, y, z, s, n, liste = string.match(tostring(text), "^([-%d%.]+)|([-%d%.]+)|([-%d%.]+)|(%d+)|?(%d*)|?([%x,]*)$")
	local cx, cy, cz = tonumber(x), tonumber(y), tonumber(z)
	if cx ~= nil and cy ~= nil and cz ~= nil then
		local modeles = {}
		for m in string.gmatch(liste or "", "%x+") do
			modeles[norme(m)] = true
		end
		arriver(cx, cy, cz, tonumber(s) or 60, math.clamp(tonumber(n) or 1, 1, 3), modeles)
	end
end)

-- Arrêté pendant l'opération : la police a ce qu'elle voulait, elle repart.
pcall(vise.events.on, "drug_lost", function(why: any)
	if op ~= nil and op.niveau == 3 and op.depart == nil and why == "arrested" then
		retour_aux_voitures(op)
	end
end)

pcall(vise.events.on, "drug_bag", function(t: any)
	if op ~= nil then
		op.sac = tonumber(t) or 0
	end
end)

vise.on_tick(function(dt: number)
	troupe:tick(dt)
	local o = op
	if o == nil then
		return
	end
	for i = #o.files, 1, -1 do
		local f = o.files[i]
		local etat, v = f.tache:poll(dt)
		if etat == "ready" and v ~= nil then
			table.remove(o.files, i)
			table.insert(o.vehicules, v)
			N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
			N("ENTITY::SET_ENTITY_HEADING", "h,f32->", v, math.rad(f.h)) -- radians sur ce portage
			N("VEHICLE::_APPLY_VEHICLE_PRESET_BY_HASH", "h,u32->", v, f.genre.preset)
			N("VEHICLE::SET_VEHICLE_SIREN", "h,b->", v, false)
			log("véhicule sur place : " .. f.genre.model)
			if f.apres ~= nil then
				f.apres(v)
			end
		elseif etat ~= "pending" then
			table.remove(o.files, i)
			log("véhicule pas apparu : " .. f.genre.model .. " (" .. etat .. ")")
		end
	end
	o.horloge += 1
	if o.depart ~= nil then
		-- Ils remontent, repartent au volant, et disparaissent une fois loin de vous.
		o.depart += 1
		if o.arretes ~= nil and o.depart == 11 * TICKS then
			for _, a in o.arretes do -- celui qui n'est pas monté est mis dans la voiture
				if existe(a.h) and existe(a.v) and not dans_vehicule(a.h) then
					N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", a.h, a.v, a.place)
				end
			end
		end
		if o.arretes ~= nil and o.depart == 25 * TICKS then
			pcall(vise.events.emit, "drug_crew_gone", string.format("%.2f|%.2f", o.x, o.y))
		end
		if o.depart == 12 * TICKS then
			for _, c in o.convoi do
				if c.agents[1] ~= nil and existe(c.agents[1]) and not mort(c.agents[1]) and existe(c.v) then
					N("VEHICLE::SET_VEHICLE_SIREN", "h,b->", c.v, false)
					N("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", c.agents[1], c.v, 15.0, 786603, false)
				end
			end
		end
		if o.depart % TICKS == 0 and o.depart > 26 * TICKS then
			-- Chacun disparaît dès qu'il est loin de vous ; au bout de 75 secondes, tous.
			local _, px, py = joueur()
			local force = o.depart > 75 * TICKS
			local restants = 0
			for _, liste in { o.agents, o.vehicules } do
				for _, h in liste do
					if existe(h) then
						local x, y = position(h)
						if force or px == nil or x == nil or (x - px) ^ 2 + (y - py) ^ 2 > 70 * 70 then
							supprimer(h)
						else
							restants += 1
						end
					end
				end
			end
			if restants == 0 or force then
				op = nil
				troupe:cleanup("delete")
				log("ils sont repartis")
			end
		end
		return
	end

	-- Pendant l'assaut : si vous mourez près du coin, le coin est perdu.
	if o.choix == "non" and o.etoiles then
		local moi, mx, my = joueur() -- seulement si vous tombez près du coin
		if moi ~= nil and mort(moi) and (mx == nil or (mx - o.x) ^ 2 + (my - o.y) ^ 2 < 80 * 80) then
			pcall(vise.events.emit, "drug_search_dead", string.format("%.2f|%.2f", o.x, o.y))
			log("joueur mort pendant l'assaut : coin perdu")
			retour_aux_voitures(o)
			return
		end
	end

	if o.horloge % TICKS == 0 then
		if o.niveau < 3 then -- le plugin retient tes hommes tant que tu n'as pas tiré
			vise.log("drug_dealer: CUST h 1")
		end
		for _, c in o.convoi do
			if existe(c.v) then
				conduire(o, c)
			end
		end
		-- Arrêtées et vides, les voitures gardent leurs gyrophares ; aux niveaux 1 et 2 le son est
		-- coupé 20 s après leur arrivée.
		for _, c in o.convoi do
			if (c.etat == "descend" or c.etat == "sur place") and existe(c.v) then
				if not c.garee then -- une fois : les feux et le son restent sans conducteur
					c.garee = true
					N("AUDIO::SET_SIREN_WITH_NO_DRIVER", "h,b->", c.v, true)
				end
				c.garee_s = (c.garee_s or 0) + 1
				sirene(o, c.v, c.garee_s > 20)
			end
		end
		for _, c in o.convoi do
			local pilote = c.agents[1]
			if c.etat == "sur place" and (c.retours or 0) < 3 and existe(c.v) and pilote ~= nil and existe(pilote)
				and not mort(pilote) and dans_vehicule(pilote) and not fusillade(o) then
				local okv, v = N("PED::GET_VEHICLE_PED_IS_IN", "h,b->h", pilote, false)
				local x, y = position(c.v)
				if okv and v == c.v and x ~= nil and (x - c.bx) ^ 2 + (y - c.by) ^ 2 > 45 * 45 then
					c.etat, c.t, c.mieux, c.fige = "route", 0, 9999, 0
					c.retours = (c.retours or 0) + 1
					rouler(c)
					log("équipage remonté en voiture : retour au coin")
				end
			end
		end
		pcall(vise.events.emit, "drug_bag_ask", "")
		for _, c in o.convoi do
			if c.etat == "sur place" then
				o.arrivee += 1
				break
			end
		end
		if o.arrivee >= 20 and next(o.connus) == nil then
			dire("Policier : « Il n'y a personne ici. On rentre. »")
			log("aucun homme au coin : ils repartent")
			retour_aux_voitures(o)
			return
		end
		-- Les voitures s'arrêtent souvent loin : la fouille ne commence à se compter que lorsque la plupart des
		-- policiers sont là (ou au bout de 2 min 30), sinon elle finit avant leur arrivée.
		local la = 0
		for _, a in o.agents do
			if o.sortis[a] and existe(a) and not mort(a) then
				local x, y = position(a)
				if x ~= nil and (x - o.x) ^ 2 + (y - o.y) ^ 2 < 40 * 40 then
					la += 1
				end
			end
		end
		o.complet = o.complet or (#o.agents > 0 and la >= 0.6 * #o.agents) or o.horloge > 120 * TICKS
		if o.horloge % (15 * TICKS) == 0 then
			log(string.format("policiers : %d attendus, %d présents, %d au coin", o.attendus, #o.agents, la))
		end
		if o.niveau < 3 then
			approcher(o)
			violences(o)
			concerner(o)
			controler(o)
			if o.niveau == 2 and o.raid >= 35 and o.complet and not fusillade(o) then -- ceux qui ont été rattrapés sont emmenés
				local pris = {}
				for h, sus in o.suspects do
					if sus.etat == "rendu" and existe(h) and not mort(h) then
						table.insert(pris, h)
					end
				end
				o.equipe = pris
				dire(string.format("Policier : « %d interpellé(s). Dans les voitures ! »", #pris))
				obtemperer(o)
				return
			end
		else
			suivre_equipe(o)
			assaut(o)
			if o.parti then
				retour_aux_voitures(o)
				return
			end
			if o.combat then
				local tombes = 0
				for h in o.connus do
					if existe(h) and mort(h) then
						tombes += 1
					end
				end
				o.tombes = math.max(o.tombes, tombes)
				o.vide = if #o.equipe == 0 and o.tombes > 0 then o.vide + 1 else 0
				if o.vide >= 5 then
					dire("Policier : « Tous les suspects sont à terre. On boucle la zone. »")
					log("plus aucun dealer debout : coin fermé")
					pcall(vise.events.emit, "drug_search_wiped", string.format("%.2f|%.2f", o.x, o.y))
					retour_aux_voitures(o)
					return
				end
				-- Renforts : une voiture de 4 toutes les 20 s tant qu'il reste des dealers, 6 voitures au plus.
				o.attente += 1
				local debout = 0
				for _, a in o.agents do
					if existe(a) and not mort(a) then
						debout += 1
					end
				end
				if o.attente >= 20 and o.renforts < 6 and #o.equipe > 0 and debout < 24 and #o.files == 0 then
					o.attente = 0
					o.renforts += 1
					envoyer(o, VOITURE, 4, math.random() * 2 * math.pi, {}, {})
					log(string.format("renfort %d en route (%d policiers debout)", o.renforts, debout))
				end
			end
		end
	end

	if o.complet or o.niveau == 3 then
		o.reste -= 1
	end
	if o.reste <= 0 then -- la fouille est finie : retour aux voitures
		pcall(vise.events.emit, "drug_search_over", string.format("%.2f|%.2f", o.x, o.y))
		retour_aux_voitures(o)
		log("fouille finie")
	end
end)

vise.on_unload(function()
	ranger()
end)

log("prêt (3 niveaux)")
