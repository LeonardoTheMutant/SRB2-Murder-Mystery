-- MICHAELMYERS.LUA (Formely FUNCTIONS.LUA)
-- Code by LeonardoTheMutant, Jisk and Tedvin11
--
-- Function definitions for the core MM functionality and some global functions
-- Named after Michael Myers - one of the fictional serial murderers from the horror films (nah it's just because his initials are "MM")

-- DEPENDENCIES: Caroline, Klasyka

local wepcfgCVARs = {CV_FindVar("mm_wepcfg_murd"), CV_FindVar("mm_wepcfg_sheri"), CV_FindVar("mm_wepcfg_civil"), CV_FindVar("mm_wepcfg_hero")}

--Add language/translation to the game
MM.AddLang = function(langID, langTbl)
	assert(langID, "Invalid Language Index")
	assert(langTbl, "Invalid Language Table.")
	if (type(langID) ~= "string") then error("Language ID should be string and contain 2-3 characters long") end
	if (type(langTbl) ~= "table") then error("Language Table should be table.") end
	if (MM.text[langID]) then
		MM.text[langID] = nil --Empty the table so that the language can be updated
		printf("\x82WARNING\x80: Updating the \x81%s\x80 language...", langID)
	end
	MM.text[langID:upper()] = langTbl
	printf("\x87Murder Mystery\x80: Added the \x81%s\x80 language by %s", langID, MM.text[langID]["AUTHOR"])
	if (MM.text[langID]["VERSION"] ~= MM.version) then printf("\x82WARNING:\x80 This language file is \x85OUTDATED\x80 and may result crashes. Please ask \x84%s\x80 to update it for the \x87Murder Mystery %s", tostring(MM.text[langID:upper()]["AUTHOR"]), MM.version) end
end

--(Re)Load a list of available Suspense music
MM.LoadSuspenseTracks = function()
	MM.susnse_music = {}
	local lumpname
	for i = 0, 15 do
		lumpname = string.format("MMSUS%X", i)
		if (S_MusicExists(lumpname)) then
			table.insert(MM.susnse_music, lumpname)
			if (MM.debug) then printf("\x87Murder Mystery\x80: Loaded Suspense Track \x81%s", lumpname) end
		end
	end
end

--(Re)Load a list of available Showdown Duel music
MM.LoadShowdownTracks = function()
	MM.shwdwn_music = {}
	local lumpname
	for i = 0, 15 do
		lumpname = string.format("MMSHD%X", i)
		if (S_MusicExists(lumpname)) then
			table.insert(MM.shwdwn_music, lumpname)
			if (MM.debug) then printf("\x87Murder Mystery\x80: Loaded Showdown Track \x81%s", lumpname) end
		end
	end
end

--Save player preferences to local file
MM.SavePlayerCFG = function(player)
	if (player == consoleplayer) then
		local f = io.openlocal("client/MM.CFG", 'w')
		if (f) then
			f:write(string.format("lang %s\n", MM.lang or "EN"))
			f:write(string.format("exposevote %s\n", bool2int(player.mm.exposevote)))
			f:close()
		else CONS_Printf(player, "\x85".."ERROR:\x80 Failed to save personal preferences to \x81/luafiles/client/MM.CFG\x80") end
	end
end

--Load player preferences from local file
MM.LoadPlayerCFG = function(player)
	if (player == consoleplayer) then
		local f = io.openlocal("client/MM.CFG", 'r')
		if (f) then
			for line in f:lines() do
				local keyValues = {}
				for key, value in line:gmatch("(%S+)%s+(%S+)") do
					switch(key, {
						["lang"] = function()
							MM.lang = value
						end,
						["exposevote"] = function()
							COM_BufInsertText(player, "mm_exposemyvote "..(value or "false"))
						end
					})
				end
			end

			--Check LANG for correctness
			if (not MM.text[MM.lang]) then --in case the intended language is not imported into the game, fallback to English
				MM.lang = "EN"
			end

			f:close() --file close
		else --failed to open the file
			MM.lang = "EN"
			player.mm.exposevote = 0
		end
	end
end

MM.DebugPrint = function(str, ...)
	if (MM.debug) then printf("\x87Murder Mystery (Debug)\x80: %s", str, {...}) end
end

--Count the playing players
MM.PlayerCount = function(role)
	local plrc = 0
	if (role) then
		for p in players.iterate do if ((p.mm.role == role) and not (p.quittime)) then plrc = plrc + 1 end end
	else
		for p in players.iterate do if not (p.quittime) then plrc = plrc + 1 end end
	end
	return plrc
end

--Count the Alive Players
MM.PlayersAlive = function()
	local plrc = 0
	for p in players.iterate do
		if not (p.spectator or p.quittime) then plrc = plrc + 1 end
	end
	return plrc
end

--Player initializator
MM.InitPlayer = function(p)
	assert(p, "MM.InitPlayer(): player_t not given!")

	if (not p.mm) then p.mm = {} end
	p.mm.camping = 0
	p.mm.kills = 0
	p.mm.killtrailsteps = 0
	p.mm.weapondelay = 0
	p.mm.timetravel = {
		timezone = TIMEZONE_PRESENT,
		timesign = TWS_NONE,
		warptimer = 0
	}
	p.mm.camera = {
		available = false,
		state = 0,
		timer = 0,
		id = 1
	}
	p.mm.weaponoverheat_timer = 0
	p.mm.weaponoverheat_delay = 0
end

--Calculate the role multiplier (how many players with same role should exist)
MM.GetRoleMultiplier = function()
	local plrcount = MM.PlayerCount()
	if (plrcount < 8) then return 1
	elseif (plrcount >= 8) and (plrcount <= 14) then return 2
	elseif (plrcount >= 15) and (plrcount <= 21) then return 3
	elseif (plrcount >= 22) and (plrcount <= 28) then return 4
	elseif (plrcount >= 29) then return 5 end
end

--Retrieve the text lines, if they exist
MM.GetText = function(line, param)
	if (line) then
		if (MM.text[MM.lang][line]) then
			if (param) then
				if (MM.text[MM.lang][line][param]) then
					return MM.text[MM.lang][line][param]
				else
					if (MM.debug) then error(string.format("\x82Tried to access value at \x87MM.text[\x80\"%s\"\x87][\x80\"%s\"\x87][\x80\"%s\"\x87]\x82 that does not exist!\x80", MM.lang, line, param)) end
					return "MM.text[\""..MM.lang.."\"][\""..line.."\"][\""..param.."\"]"
				end
			end
			if (type(MM.text[MM.lang][line]) == "string") then
				return MM.text[MM.lang][line]
			else
				if (MM.debug) then error(string.format("\x82Tried to access the table at \x87MM.text[\x80\"%s\"\x87][\x80\"%s\"\x87]\x82 without parameter!\x80", MM.lang, line)) end
				return "MM.text[\""..MM.lang.."\"][\""..line.."\"][nil]"
			end
		else
			if (MM.debug) then error(string.format("\x82Tried to access value at \x87MM.text[\x80\"%s\"\x87][\x80\"%s\"\x87]\x82 that does not exist!\x80", MM.lang, line)) end
			return "MM.text[\""..MM.lang.."\"][\""..line.."\"]"
		end
	else
		return ""
	end
end

-- RoleAssigner v5
-- Give roles at the beginning of each new round
-- F to LeoTM - he got insane while coding this 256 times
MM.AssignRoles = function()
	if (gametype ~= GT_LTMMURDERMYSTERY) then return end

	if (MM.PlayerCount() < 2) then return end --Assign roles only when there are 2+ playing players

	local plrs = {} --table of player nodes that exist and are valid
	for p in players.iterate do --prepare players and get their player nodes
		p.mm.role = ROLE_DEAD
		table.insert(plrs, #p)
	end
    for r = ROLE_MURDERER, ROLE_SHERIFF do --assign Murderers and Sheriffs
        for i = 1, MM.GetRoleMultiplier() do
            local randPlr = KLASYKA.RandomKey(#plrs) + 1 --select random player
            players[plrs[randPlr]].mm.role = r --assign the role to that player
            table.remove(plrs, randPlr) --and finally forget about it
        end
    end

    --Assign Jester role
    if (MM.PlayerCount() > 3) and (KLASYKA.RandomKey(4) == 0) then
		local randPlr = KLASYKA.RandomKey(#plrs) + 1
		players[plrs[randPlr]].mm.role = ROLE_JESTER
		table.remove(plrs, randPlr)
	end
	--tell each player its role personally
	for p in players.iterate do
		--Assign the Civilian role to the rest of the players
		if (p.mm.role == ROLE_DEAD) then p.mm.role = ROLE_CIVILIAN end

		p.spectator = false --Disable spectator left from the previous round

		--Annouce about their roles to players
		switch(p.mm.role, {
			[ROLE_MURDERER] = function()
				MM.Chatprint(p, MM.GetText("CHAT_ROLE_MURDERER", "ROLEGET_PM"))
			end,
			[ROLE_SHERIFF] = function()
				MM.Chatprint(p, MM.GetText("CHAT_ROLE_SHERIFF", "ROLEGET_PM"))
			end,
			[ROLE_CIVILIAN] = function()
				MM.Chatprint(p, MM.GetText("CHAT_ROLE_CIVILIAN", "ROLEGET_PM"))
			end,
			[ROLE_JESTER] = function()
				MM.Chatprint(p, MM.GetText("CHAT_ROLE_JESTER", "ROLEGET_PM"))
			end,
		})

		MM.hud.game.roleflicker = 140 --timer for role name flickering on HUD, 4 seconds

		p.mm.prevrole = p.mm.role
	end
end

--Small helper function to convert a carret color code (ex. "^5") into vanilla SRB2 one ("\x85")
--Use this for ASCII strings only!
local carretToSRB2_color = function(s)
	local str = ""
	local code = 0
	local skipChar
	local strlen = #s
	for i = 1, strlen do
	repeat
		if (skipChar) then
			skipChar = false
			break
		end

		code = s:byte(i)

		if (code == 94) then -- '^' char found
			local digit = HEX2INT[s:byte(i + 1)]
			if (digit ~= nil) then --Next char is a Hex Digit
				str = str..CHAR[128 + digit] --Insert vanilla color code
				skipChar = true
				break
			end
		end

		str = str..CHAR[code]
		break
	until true
	end

	return str
end

--nikoberry: Exists in case this ever gets used more than in MM.ChatPrint
--also because this wouldn't be nice to read in MM.Chatprint
MM.ShouldNotify = function()
	if (isdedicatedserver) then return false end --dedicated servers do not have cv_chatnotifications
	return (CV_FindVar("chatnotifications").value)
end

--chatprintf but safe for vanilla SRB2
MM.Chatprint = function(p, msg, forcesound)
	if (splitscreen) then return end

	if (not srb2classic) then msg = carretToSRB2_color(unicode.ascii(msg)) end --convert the message into vanilla-appropriate color format & also "ASCIIfy"" it

	chatprintf(p, msg, ((forcesound or MM.ShouldNotify()) and not (CV_FindVar("chatmode").value == 2)))
end

--Function to display global messages in chat
--Works as regular chatprint but sends the global message personally to everyone in their (player.mmlang) language
--var argument is mostly used as an INTEGER for win reasons or player role that left. For some messages it's STRING
MM.ChatprintGlobal = function(msg, var)
	for p in players.iterate do
		switch(msg, {
			["MSG_MURDKILLED"] = function()
				MM.Chatprint(p, string.format("^5%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_MURDERER"]["KILLED"][1] or "Murderer"), var, (MM.text[MM.lang]["CHAT_ROLE_MURDERER"]["KILLED"][2] or "got eliminated!")))
			end,
			['MSG_SHERIKILLED'] = function()
				MM.Chatprint(p, string.format("^4%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][1] or "Sheriff"), var, (MM.text[MM.lang]["CHAT_ROLE_MURDERER"]["KILLED"][2] or "got murdered!")))
			end,
			["MSG_HEROKILLED"] = function()
				MM.Chatprint(p, string.format("^2%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_HERO"]["KILLED"][1] or "Sheriff"), var, (MM.text[MM.lang]["CHAT_ROLE_HERO"]["KILLED"][2] or "Sheriff")))
			end,
			['MSG_SHERIKILLED_DROP'] = function()
				MM.Chatprint(p, string.format("^4%s ^7%s^0 %s %s", (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][1] or "Sheriff"), var, (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][2] or "Sheriff"), (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][3] or "Get their emerald!")))
			end,
			['MSG_MURDDIED'] = function()
				MM.Chatprint(p, string.format("^5%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_MURDERER"]["KILLED"][1] or "Murderer"), var, MM.GetText("CHAT_DIEDHAZARD")))
			end,
			['MSG_SHERIDIED'] = function()
				MM.Chatprint(p, string.format("^4%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][1] or "Sheriff"), var, MM.GetText("CHAT_DIEDHAZARD")))
			end,
			['MSG_HERODIED'] = function()
				MM.Chatprint(p, string.format("^2%s ^7%s^0 %s", (MM.text[MM.lang]["CHAT_ROLE_HERO"]["KILLED"][1] or "Hero"), var, MM.GetText("CHAT_DIEDHAZARD")))
			end,
			['MSG_SHERIDIED_DROP'] = function()
				MM.Chatprint(p, string.format("^4%s ^7%s^0 %s %s", (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][1] or "Sheriff"), var, MM.GetText("CHAT_DIEDHAZARD"), (MM.text[MM.lang]["CHAT_ROLE_SHERIFF"]["KILLED"][3] or "Ger their emerald!")))
			end,
			['MSG_ONEQUIT'] = function()
				switch(var, {
					[ROLE_MURDERER] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_MURDERER', "ONEQUIT"))
					end,
					[ROLE_SHERIFF] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_SHERIFF', "ONEQUIT"))
					end,
					[ROLE_HERO] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_HERO', "ONEQUIT"))
					end
				})
			end,
			['MSG_LASTQUIT'] = function()
				switch(var, {
					[ROLE_MURDERER] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_MURDERER', "LASTQUIT"))
					end,
					[ROLE_SHERIFF] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_SHERIFF', "LASTQUIT"))
					end,
					[ROLE_HERO] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_HERO', "LASTQUIT"))
					end
				})
			end,
			['MSG_REPLACEQUIT'] = function()
				switch(var, {
					[ROLE_MURDERER] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_MURDERER', "REPLACEQUIT"))
					end,
					[ROLE_SHERIFF] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_SHERIFF', "REPLACEQUIT"))
					end,
					[ROLE_HERO] = function()
						MM.Chatprint(p, MM.GetText('CHAT_ROLE_HERO', "REPLACEQUIT"))
					end
				})
			end,
			['default'] = function()
				MM.Chatprint(p, MM.GetText(msg, var))
			end
		})
	end
end

--Check if the events are canonical acording to the  "PAST -> PRESENT -> GOOD/BAD FUTURE" timeline
MM.IsTimelineCorrect = function(timezone1, timezone2)
	return ((timezone1 == TIMEZONE_PAST) and (timezone2 >= TIMEZONE_PAST))
		or ((timezone1 == TIMEZONE_PRESENT) and (timezone2 >= TIMEZONE_PRESENT))
		or (timezone1 == TIMEZONE_FUTURE_BAD) and (timezone2 == TIMEZONE_FUTURE_BAD)
		or (timezone1 == TIMEZONE_FUTURE_GOOD) and (timezone2 == TIMEZONE_FUTURE_GOOD)
end

--Skeleton Body spawn
MM.SpawnSkeletonBody = function(p, t) --player (MOBJ_T), timezone (TIMEZONE_* constant)
	local ShiftX = 0
	local ShiftY = 0
	local temp

	temp = tonumber(mapheaderinfo[gamemap].mm_timetravel_shiftx)
	if (temp) then ShiftX = temp end

	temp = tonumber(mapheaderinfo[gamemap].mm_timetravel_shifty)
	if (temp) then ShiftY = temp end

	if (ShiftX) or (ShiftY) then
		for timezone = TIMEZONE_PAST, TIMEZONE_FUTURE_BAD do
			if MM.IsTimelineCorrect(t, timezone) then
				local body = P_SpawnMobjFromMobj(p, ShiftX, ShiftY, 0, MT_DEADPLR)
				body.state = S_MMSKELT
			end
		end
	end
end

--Spawn Sheriff Emerald
MM.SpawnSHREMD = function(x, y, z, timezone)
	if (x == nil) or (y == nil) or (z == nil) then error("Not enough arguments for MM.SpawnSHREMD(int x, int y, int z, [int timezone])") end
	local mo = P_SpawnMobj(x ,y, z, MT_SHREMD)
	mo.dispoffset = 1
	if (timezone) then mo.timezone = timezone end
	table.insert(MM.shremds, (#MM.shremds + 1), mo)
end

--Kill Player by Player
MM.KillPlayerByPlayer = function(p, k) --player, killer (both MOBJ_T)
	if ((not p) or (not p.player)) then error("MM.KillPlayerByPlayer() argument #1: player's mobj_t expected") end
	if ((not k) or (not k.player)) then error("MM.KillPlayerByPlayer() argument #2: killer player's mobj_t expected") end
	local plr = p.player
	plr.pflags = plr.pflags|PF_GODMODE
	plr.mm.flags = plr.mm.flags | FLAG_DEAD
	plr.spectator = true
	plr.powers[pw_shield] = 0
	plr.mm.prevrole = plr.mm.role
	plr.mm.role = ROLE_DEAD
	plr.mm.camera.active = false
	MM.ResetHUD(plr)
	MM.StartFlashFX(plr, 4, 0x23) --Red flash effect
	P_PlayerRingBurst(plr, -1)
	P_PlayerWeaponPanelOrAmmoBurst(plr)
	plr.mm.killreason = KILLBY_PLR
	plr.mm.killername = k.player.name
	k.player.mm.kills = k.player.mm.kills + 1
	k.player.mm.camping = 0 --small reward for the killer
	if (not (k.player.mm.flags & FLAG_SNEAK)) then P_PlayDeathSound(p) end
	plr.rmomx = 0
	plr.rmomy = 0

	--Dead body spawn
	local body = P_SpawnMobjFromMobj(p,0,0,0,MT_DEADPLR)
	if (P_IsValidSprite2(p, SPR2_SHIT)) then --Does skin have SPR2_SHIT sprite ("SHITA0" sprite lump)?
		body.skin = p.skin
		body.state = S_MMPLRDEAD
		body.color = p.color
	else
		body.state = S_MMSKELT --Show skeleton instead
	end

	if (plr.mm.timetravel.timezone) then MM.SpawnSkeletonBody(p, plr.mm.timetravel.timezone) end

	S_StartSound(nil, MM.death_sfx[KLASYKA.RandomKey(#MM.death_sfx) + 1], plr) --play random death sound personally
end

--Kill Player by not player (map hazards such as pit, crusher, water drowning or simply as a punishment)
MM.KillPlayer = function(p, spawnbody, killedForPunishment) --player (mobt_t), "Spawn dead body?" (boolean), "Was this player killed for punishment?" (boolean)
	if ((not p) or (not p.player)) then error("MM.KillPlayer() argument #1: player's mobj_t expected") end
	local plr = p.player
	if (MM.PlayerCount() ~= 1) then
		plr.pflags = plr.pflags|PF_GODMODE
		plr.mm.flags = plr.mm.flags | FLAG_DEAD
		plr.spectator = true
	end
	plr.powers[pw_shield] = 0
	plr.mm.prevrole = plr.mm.role
	plr.mm.role = ROLE_DEAD
	plr.mm.camera.active = false
	MM.ResetHUD(plr)
	MM.StartFlashFX(plr, 4, 0x23) --Red flash effect
	if (killedForPunishment) then plr.mm.killreason = KILLBY_GAME
	else plr.mm.killreason = KILLBY_MAP end

	if (spawnbody) then
		local body = P_SpawnMobjFromMobj(p,0,0,0,MT_DEADPLR)
		if (P_IsValidSprite2(p, SPR2_SHIT)) then --Does skin have SPR2_SHIT sprite ("SHITA0" sprite lump)?
			body.skin = p.skin
			body.state = S_MMPLRDEAD
			body.color = p.color
		else
			body.state = S_MMSKELT --Show skeleton instead
		end

		if (plr.mm.timetravel.timezone) then MM.SpawnSkeletonBody(p, plr.mm.timetravel.timezone) end
	else
		S_StartSound(p, sfx_altdi1) --play global death sound
	end

	S_StartSound(nil, MM.death_sfx[KLASYKA.RandomKey(#MM.death_sfx) + 1], plr) --play random death sound personally
end

--Count Player's taemmates
MM.TeammatesCount = function(p)
	local teammates = 0

	switch(p.mm.role, {
		[ROLE_MURDERER] = function()
			teammates = MM.PlayerCount(ROLE_MURDERER) - 1
		end,
		[ROLE_SHERIFF] = function()
			teammates = (MM.PlayerCount(ROLE_SHERIFF) - 1) + MM.PlayerCount(ROLE_HERO) + MM.PlayerCount(ROLE_JESTERHERO)
		end,
		[ROLE_HERO] = function()
			teammates = MM.PlayerCount(ROLE_SHERIFF) + (MM.PlayerCount(ROLE_HERO) - 1) + MM.PlayerCount(ROLE_JESTERHERO)
		end,
		[ROLE_JESTERHERO] = function()
			teammates = MM.PlayerCount(ROLE_SHERIFF) + MM.PlayerCount(ROLE_HERO)
		end
	})

	return teammates
end

--Check if Player1 and Player2 are teammates
MM.AreTeammates = function(p1, p2)
	if not (p1.mm and p2.mm) then return false end
	if not (p1.mm.role) and (p2.mm.role) then return false end

	return ((p1.mm.role == ROLE_MURDERER) and (p2.mm.role == ROLE_MURDERER))
		or (((p1.mm.role == ROLE_SHERIFF) or (p1.mm.role == ROLE_HERO)) and ((p2.mm.role == ROLE_SHERIFF) or (p2.mm.role == ROLE_HERO)))
		or (((p1.mm.role == ROLE_SHERIFF) or (p1.mm.role == ROLE_JESTERHERO)) and ((p2.mm.role == ROLE_SHERIFF) or (p2.mm.role == ROLE_JESTERHERO)))
		or (((p1.mm.role == ROLE_HERO) or (p1.mm.role == ROLE_JESTERHERO)) and ((p2.mm.role == ROLE_HERO) or (p2.mm.role == ROLE_JESTERHERO)))
end

--Damage two teammate players and notify them
MM.HitTeammate = function(v, a)
	local colorA, colorV
	switch(a.mm.role, {
		[ROLE_MURDERER] = function()
			colorA = ROLE_MURDERER
		end,
		[ROLE_SHERIFF] = function()
			colorA = ROLE_SHERIFF
		end,
		[ROLE_HERO] = function()
			colorA = ROLE_HERO
		end,
		[ROLE_JESTERHERO] = function()
			colorA = ROLE_HERO
		end
	})
	switch(v.mm.role, {
		[ROLE_MURDERER] = function()
			colorV = ROLE_MURDERER
		end,
		[ROLE_SHERIFF] = function()
			colorV = ROLE_SHERIFF
		end,
		[ROLE_HERO] = function()
			colorV = ROLE_HERO
		end,
		[ROLE_JESTERHERO] = function()
			colorV = ROLE_HERO
		end
	})
	MM.Chatprint(a, MM.RoleColorHUD[colorV]..MM.GetText("CHAT_TEAMMATEHIT_PM", 1))
	MM.Chatprint(v, MM.RoleColorHUD[colorA]..MM.GetText("CHAT_TEAMMATEHIT_PM", 2))
	P_DoPlayerPain(v)
	P_PlayerWeaponAmmoBurst(v)
	v.powers[pw_flashing] = 105 --3 seconds
end

--End a round if any ending conditions are met
MM.TryEndgame = function()
	if (not MM.PlayerCount(ROLE_MURDERER)) then
		MM.EndRound(WIN_CIVILS, "CHAT_ENDROUND", WIN_CIVILS)
	end

	if not (MM.PlayerCount(ROLE_SHERIFF) or MM.PlayerCount(ROLE_HERO) or MM.PlayerCount(ROLE_JESTERHERO))
	and (not (MM.PlayerCount(ROLE_CIVILIAN) or MM.PlayerCount(ROLE_JESTER)) or ((MM.PlayerCount(ROLE_CIVILIAN) or MM.PlayerCount(ROLE_JESTER)) and (not wepcfgCVARs[ROLE_CIVILIAN].value))) then
		MM.EndRound(WIN_MURD, "CHAT_ENDROUND", WIN_MURD)
	end

	MM.StartSuspense()
	MM.StartShowdown()
end

--Player deinitializator, executes on PlayerQuit hook
MM.PlayerQuit = function(p)
	local role = p.mm.role
	p.mm.prevrole = role
	p.mm.role = ROLE_DEAD
	switch(role, {
		[ROLE_MURDERER] = function()
			if ((not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_MURDERER)))
			or ((MM.PlayerCount(ROLE_CIVILIAN) == 1) and (not MM.PlayerCount(ROLE_SHERIFF)) and (not MM.PlayerCount(ROLE_HERO)) and (not MM.PlayerCount(ROLE_MURDERER))) then
				MM.EndRound(WIN_TIE, "MSG_LASTQUIT", ROLE_MURDERER)
			elseif (MM.PlayerCount(ROLE_CIVILIAN) and (not MM.PlayerCount(ROLE_MURDERER))) then
				MM.ChatprintGlobal("MSG_REPLACEQUIT", ROLE_MURDERER)
				MM.SetRandomCivilianAs(ROLE_MURDERER)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Murderer replaced", os.date("%X"))) end
			else
				MM.ChatprintGlobal("MSG_ONEQUIT", ROLE_MURDERER)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Murderer left", os.date("%X"))) end
			end
		end,
		[ROLE_SHERIFF] = function()
			if (not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_SHERIFF)) then
				if (MM.PlayerCount(ROLE_HERO)) then MM.ChatprintGlobal("MSG_LASTQUIT", ROLE_SHERIFF)
				else MM.EndRound(WIN_TIE, "MSG_LASTQUIT", ROLE_SHERIFF) end
			elseif (MM.PlayerCount(ROLE_CIVILIAN) and (not MM.PlayerCount(ROLE_SHERIFF))) then
				MM.ChatprintGlobal("MSG_REPLACEQUIT", ROLE_SHERIFF)
				MM.SetRandomCivilianAs(ROLE_SHERIFF)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Sheriff replaced", os.date("%X"))) end
			else
				MM.ChatprintGlobal("MSG_ONEQUIT", ROLE_SHERIFF)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Sheriff left", os.date("%X"))) end
			end
		end,
		[ROLE_HERO] = function()
			if (not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_HERO)) then
				if (MM.PlayerCount(ROLE_SHERIFF)) then MM.ChatprintGlobal("CHAT_LASTQUIT", ROLE_HERO)
				else MM.EndRound(WIN_TIE, "MSG_LASTQUIT", ROLE_HERO) end
			elseif (MM.PlayerCount(ROLE_CIVILIAN) and (not MM.PlayerCount(ROLE_HERO)) and (not MM.PlayerCount(ROLE_SHERIFF))) then
				MM.ChatprintGlobal("MSG_REPLACEQUIT", ROLE_HERO)
				MM.SetRandomCivilianAs(ROLE_HERO)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Hero replaced", os.date("%X"))) end
			else
				MM.ChatprintGlobal("MSG_ONEQUIT", ROLE_HERO)
				if (isdedicatedserver) then CONS_Printf(server, string.format("[%s INFO]: Hero left", os.date("%X"))) end
			end
		end,
		[ROLE_CIVILIAN] = function()
			if (not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_SHERIFF)) and (not MM.PlayerCount(ROLE_HERO))
			and (not MM.PlayerCount(ROLE_JESTER)) and (not MM.PlayerCount(ROLE_JESTERHERO)) then
				MM.EndRound(WIN_NONE, "MSG_LASTQUIT", 3) --The Civilian has left the game where he was the last hope, we will still consider him as the Hero
			end
		end,
		[ROLE_JESTER] = function()
			if (not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_SHERIFF)) and (not MM.PlayerCount(ROLE_HERO)) then
				MM.EndRound(WIN_NONE, "MSG_LASTQUIT", 3) --The Jester has left the game where he was the last hope, we will still consider him as the Hero
			end
		end,
		[ROLE_JESTERHERO] = function()
			if (not MM.PlayerCount(ROLE_CIVILIAN)) and (not MM.PlayerCount(ROLE_SHERIFF)) and (not MM.PlayerCount(ROLE_HERO)) then
				MM.EndRound(WIN_NONE, "MSG_LASTQUIT", 3) --The Jester has left the game where he was the last hope, we will still consider him as the Hero
			end
		end
	})

	MM.StartSuspense()
	MM.StartShowdown()
end

--Start the Flash Effect on screen
--color is the SRB2 palette color index
MM.StartFlashFX = function(p, duration, color)
	assert(p, "MM.StartFlashFX argument #1: player_t not given!")
	assert(duration, "MM.StartFlashFX argument #2: Effect duration time is not specified")
	if (type(duration) ~= "number") then error("MM.StartFlashFX argument #2: The value of the effect duration must be a number") end
	if (color and (type(color) ~= "number")) then error("MM.StartFlashFX argument #3: The value of the effect's color must be a number") end

	color = color or 0

	if (p == displayplayer) then
		MM.hud.game.flash.translucency = 10
		MM.hud.game.flash.duration = duration
		MM.hud.game.flash.color = color
	end
end

--Reset/Restore the HUD
MM.ResetHUD = function(p)
	if (p) and (p ~= consoleplayer) then return end

	MM.hud.game.routine = MM.hud.routines["game_main"]
	MM.hud.scores.routine = MM.hud.routines["scores_main"]
	MM.hud.intermission.routine = MM.hud.routines["intermission_main"]
end

--Function to end the round, arguments here:
--possible values for the winner of the game are 0-None (Tie), 1-Murderer, 2-Civilians (Sheriff, Innocent, Hero)
--endtext is the text to display in the chat (taken from the MM.text)
--reason is used differently for each endtext message but usualy it is a win reason (WIN_* constant)
MM.EndRound = function(winner, endtext, reason)
	MM.winner = winner
	if (endtext == "CHAT_ENDROUND") then MM.winreason = reason end
	MM.shwdwn = false
	MM.susnse = false
	G_ExitLevel()
	if (endtext) then MM.ChatprintGlobal(endtext, reason) end
	if (isdedicatedserver) then CONS_Printf(server, string.format("[%s GAME]: Round end, lasted %d:%02d", os.date("%X"), G_TicsToMinutes(leveltime), G_TicsToSeconds(leveltime))) end
end

--Enable Suspense music when there are no Sheriffs & Heroes left but one Innocent and at least one dropped Sheriff's Emerald
MM.StartSuspense = function()
	if not (MM.PlayerCount(ROLE_SHERIFF) or MM.PlayerCount(ROLE_HERO) or MM.PlayerCount(ROLE_JESTERHERO))
	and (((MM.PlayerCount(ROLE_CIVILIAN) == 1) and not MM.PlayerCount(ROLE_JESTER)) or (not MM.PlayerCount(ROLE_CIVILIAN) and MM.PlayerCount(ROLE_JESTER)))
	and ((#MM.shremds and not wepcfgCVARs[ROLE_CIVILIAN].value) or (wepcfgCVARs[ROLE_CIVILIAN].value)) then
		--Promote Jester to Hero form, if he is the only Civilian left
		if (MM.PlayerCount(ROLE_JESTER)) then
			for p in players.iterate do
				if (p.mm.role == ROLE_JESTER) then p.mm.role = ROLE_JESTERHERO; break end
			end
		end

		local trackNo = 0
		if (mapheaderinfo[gamemap].mm_suspensetrack) then --check map's SOC for specified track
			local t = {}
			for s in string.gmatch(mapheaderinfo[gamemap].mm_suspensetrack, "[^%s]+") do table.insert(t, s) end

			MM.susnse = t[1]
			trackNo = t[2] or 0
		else
			if (#MM.susnse_music) then MM.susnse = MM.susnse_music[KLASYKA.RandomKey(#MM.susnse_music) + 1] --if there are tracks in the Suspense Tracklist, choose a random track
			else return false end
		end
		if (MM.susnse and S_MusicExists(MM.susnse)) then
			S_ChangeMusic(MM.susnse, true, nil, trackNo)
			return true
		end
	end
	return false
end

--Enable Showdown music when there are no Civilians left
MM.StartShowdown = function()
	if not (MM.PlayerCount(ROLE_CIVILIAN) or MM.PlayerCount(ROLE_JESTER)) and (not MM.shwdwn) and (not MM.twopgame) and (MM.PlayerCount()) then
		local trackNo = 0
		if (mapheaderinfo[gamemap].mm_showdowntrack) then --check map's SOC for specified track
			local t = {}
			for s in string.gmatch(mapheaderinfo[gamemap].mm_showdowntrack, "[^%s]+") do table.insert(t, s) end

			MM.shwdwn = t[1]
			trackNo = t[2] or 0
		else
			if (#MM.shwdwn_music) then MM.shwdwn = MM.shwdwn_music[KLASYKA.RandomKey(#MM.shwdwn_music) + 1] --if there are tracks in the Showdown Tracklist, choose a random track
			else return false end
		end
		if (MM.shwdwn and S_MusicExists(MM.shwdwn)) then
			S_ChangeMusic(MM.shwdwn, true, nil, trackNo)
			return true
		end
	end
	return false
end

--Set random Civilian as the given role + notify them of the new role
MM.SetRandomCivilianAs = function(role)
	local plrs = {}
	for plr in players.iterate do
		if (plr.mm.role == ROLE_CIVILIAN) then table.insert(plrs, #plr) end
	end
    local p = players[plrs[KLASYKA.RandomKey(#plrs)+1]]
	p.mm.role = role
	p.mm.prevrole = role
	MM.hud.game.roleflicker = 105 --3 secs
	local msg
	switch(role, {
		[ROLE_MURDERER] = function()
			msg = "CHAT_ROLE_MURDERER"
		end,
		[ROLE_SHERIFF] = function()
			msg = "CHAT_ROLE_SHERIFF"
		end,
		[ROLE_HERO] = function()
			msg = "CHAT_ROLE_HERO"
		end
	})
	MM.Chatprint(p, MM.text[MM.lang][msg]["NEWROLEGET_PM"] or "You got new role!")
	return
end

--Kick/Ban player from the game
MM.PunishPlayer = function(p, msg, ban) --player (player_t), punishment message (string), ban instead of kick? (boolean)
	if (p == server) then COM_BufInsertText(server, "QUIT")
	else
		if (ban) then COM_BufInsertText(server, string.format("BAN %d %s", #p, msg))
		else COM_BufInsertText(server, string.format("KICK %d %s", #p, msg)) end
	end
end

--Retrieve the Weapon Flags (set by the CVARs) for the given role
MM.GetWepCfgFlags = function(role)
	local returnValue = 0
	local civilsPresent = (MM.PlayerCount(ROLE_CIVILIAN) or MM.PlayerCount(ROLE_JESTER))
	switch(role, {
		[ROLE_MURDERER] = function()
			if (civilsPresent) then returnValue = wepcfgCVARs[ROLE_MURDERER].value % 4 --Normal gameplay
			else returnValue = (wepcfgCVARs[ROLE_MURDERER].value / 4) % 4 end --Showdown Duel
		end,
		[ROLE_SHERIFF] = function()
			if (civilsPresent) then returnValue = wepcfgCVARs[ROLE_SHERIFF].value % 4 --Normal gameplay
			else returnValue = (wepcfgCVARs[ROLE_SHERIFF].value / 4) % 4 end --Showdown Duel
		end,
		[ROLE_HERO] = function()
			if (civilsPresent) then returnValue = wepcfgCVARs[ROLE_HERO].value % 4 --Normal gameplay
			else returnValue = (wepcfgCVARs[ROLE_HERO].value / 4) % 4 end --Showdown Duel
		end,
		[ROLE_JESTERHERO] = function()
			if (civilsPresent) then returnValue = wepcfgCVARs[ROLE_HERO].value % 4 --Normal gameplay
			else returnValue = (wepcfgCVARs[ROLE_HERO].value / 4) % 4 end --Showdown Duel
		end,
		['default'] = function()
			returnValue = wepcfgCVARs[ROLE_CIVILIAN].value
		end
	})
	return returnValue
end



--
-- HUD
--

--Load (precache) patch into (V)RAM
MM.LoadPatch = function(v, patchname)
	assert(v, "MM.LoadPatch() argument #1: Video drawer object expected")
	assert(patchname, "MM.LoadPatch() argument #2: Patch graphic name expected")
	if (type(patchname) ~= "string") then error("MM.LoadPatch() argument #2: Patch graphic name expected in string type") end

	if (not MM.graphics) then MM.graphics = {} end

	if (MM.graphics[patchname]) then MM.DebugPrint("Patch \x81"..patchname.."\x80 is already loaded into memory") end
	MM.graphics[patchname] = v.cachePatch(patchname)
	MM.DebugPrint("Loaded patch \x81"..patchname)
end

--Safely retrieve the prechached patch from (V)RAM
MM.GetPatch = function(v, patchname)
	assert(v, "MM.GetPatch() argument #1: Video drawer object expected")
	assert(patchname, "MM.GetPatch() argument #2: Patch graphic name expected")

	if (type(patchname) ~= "string") then error("MM.GetPatch() argument #2: Patch graphic name expected in string type") end

	if (not MM.graphics) then MM.graphics = {} end

	if (not valid(MM.graphics[patchname])) then
		--Idealy this branch has to be in "while patch is not loaded" loop and repeat until you finally load it
		MM.DebugPrint("Loading patch \x81"..patchname)
		MM.LoadPatch(v, patchname)
		--Assume the patch was loaded, if not, something is wrong with your game.
		return MM.graphics[patchname]
	end

	return MM.graphics[patchname]
end

--Unload patch from (V)RAM
MM.UnloadPatch = function(patchname)
	assert(patchname, "MM.UnloadPatch() argument #1: Patch graphic name expected")
	if (type(patchname) ~= "string") then error("MM.UnloadPatch() argument #1: Patch graphic name expected in string type") end

	if (MM.graphics[patchname]) then
		MM.graphics[patchname] = nil
		MM.DebugPrint("Unloaded patch \x81"..patchname)
	else
		MM.DebugPrint("Trying to unload patch \x81"..patchname.."\x80 that is not in the memory!")
	end
end

--
-- MISCELANEOUS
--

-- Returns the height of the sector floor at (x, y)
rawset(_G, "P_GetSectorFloorZAt", function(sector, x, y)
	if (sector.f_slope) then return P_GetZAt(sector.f_slope, x, y)
	else return sector.floorheight end
end)

-- Returns the height of the sector ceiling at (x, y)
rawset(_G, "P_GetSectorCeilingZAt", function(sector, x, y)
	if (sector.c_slope) then return P_GetZAt(sector.c_slope, x, y)
	else return sector.ceilingheight end
end)
-- Returns the top height of the FOF at (x, y)
rawset(_G, "P_GetFOFTopZAt", function(fof, x, y)
	if (fof.t_slope) then return P_GetZAt(fof.t_slope, x, y)
	else return fof.topheight end
end)

-- Returns the height of the sector ceiling at (x, y)
rawset(_G, "P_GetFOFBottomZAt", function(fof, x, y)
	if (fof.b_slope) then return P_GetZAt(fof.b_slope, x, y)
	else return fof.bottomheight end
end)

--Shortcut for "if (arg and arg.valid)"
rawset(_G, "valid", function(arg)
	return (arg and arg.valid)
end)

--Check if the given argument from SOC resembles "true"
rawset(_G, "SOC_IsTrue", function(arg)
	local returnValue = false
	if (arg) then
		arg = arg:upper()
		if (arg == "TRUE") or (arg == "ON") or (arg == "YES") or (arg == "1") then
			returnValue = true
		end
	end
	return returnValue
end)
