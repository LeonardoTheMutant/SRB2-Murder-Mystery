-- MAPVOTE.LUA
-- Code by LeonardoTheMutant & nikoberry
--
-- Map Voting system for Intermission screens

local function findElementInTable(tbl, elm)
	for k, v in pairs(tbl) do
		if (elm == v) then return k end
	end
	return nil
end

local cv_inttime = CV_FindVar("inttime")
local cv_voteenabled = CV_FindVar("mm_vote_enable")
local cv_scoretime = CV_FindVar("mm_vote_scoretime")
local cv_votetime = CV_FindVar("mm_vote_votetime")
local cv_resulttime = CV_FindVar("mm_vote_resulttime")



--
-- MM_EXPOSEVOTE
--
-- by nikoberry


-- !!! DO NOT GIVE THIS COM_LOCAL !!!
-- If you do, other clients won't receive the XD_LUA netxcmd, i.e, it won't write to the executing player's player_t on anyones end but yours, making this pointless !!!
-- (also bc it would just overcomplicate things)
COM_AddCommand("mm_exposemyvote", function(p, arg)
	if (not valid(p)) then return end -- bogus netxcmd probably, blame srb2 (i always do this anyway just in case whacky crap happens, pretty sure vanilla crashes in this case anyway tho - nikoberry)

	if (gametype ~= GT_LTMMURDERMYSTERY) then
		CONS_Printf(p, "The game must be LTM's Murder Mystery (LTM_MM) to access this command"); return
	end

	if (not arg) then
		CONS_Printf(p, tostring(p.mm.exposevote) or "0"); return
	end

	p.mm.exposevote = SOC_IsTrue(arg) -- now technically any garbage will result "off" - LeonardoTheMutant

	MM.SavePlayerCFG(p)
end)

local failParseStr = "%sFailed to parse \"%s\" (Is the Map Name/ID correct?)"
local supplyParamsStr = "Please supply Map ID(s) and/or Map Name(s) as parameters"
COM_AddCommand("mmvote_mapblacklist", function(p, ...)
	local args = {...}
	--HUD frontend for the flash/spark effects
	if (HudGame_flash.translucency) then v.fadeScreen(HudGame_flash.color, HudGame_flash.translucency) end

	if (#args) then
		switch(args[1]:lower(), {
			["-l"] = function()
				CONS_Printf(p, "^7List of blacklisted maps^0:")
				local blacklistLen = #MM.mapvote.blacklist
				if (blacklistLen) then
					for i = 1, blacklistLen do
						local mapNumber, mapName = G_FindMapByNameOrCode(MM.mapvote.blacklist[i])
						if (mapNumber and mapName) then
							CONS_Printf(p, string.format("\t%s: %s", mapNumber, mapName))
						end
					end
				else
					CONS_Printf(p, "\t(empty)")
				end
			end,
			["-a"] = function()
				if (#args == 1) then
					CONS_Printf(p, supplyParamsStr)
					return
				end

				for i = 2, #args do
					local blacklistLen = #MM.mapvote.blacklist
					local mapNumber, mapName = G_FindMapByNameOrCode(args[i])
					if (mapNumber) then
						if (findElementInTable(MM.mapvote.blacklist, mapNumber)) then
							CONS_Printf(p, string.format("^2\"%s\" (%d) is already present in the blacklist", mapName, mapNumber))
						else
							MM.mapvote.blacklist[blacklistLen + 1] = mapNumber
							CONS_Printf(p, string.format("^3Added \"%s\" (%d) to the blacklist", mapName, mapNumber))
						end
					else
						CONS_Printf(p, string.format(failParseStr, "\x85", args[i]))
					end
				end
			end,
			["-r"] = function()
				if (#args == 1) then
					CONS_Printf(p, supplyParamsStr)
					return
				end

				for i = 2, #args do
					local blacklistLen = #MM.mapvote.blacklist
					local mapNumber, mapName = G_FindMapByNameOrCode(args[i])

					if (mapNumber) then
						local index = findElementInTable(MM.mapvote.blacklist, mapNumber)
						if (index) then
							table.remove(MM.mapvote.blacklist, index)
							CONS_Printf(p, string.format("^3Removed \"%s\" (%d) from the blacklist", mapName, mapNumber))
						else
							CONS_Printf(p, string.format("^5\"%d\" not found in the blacklist so not removed", mapNumber))
						end
					else
						CONS_Printf(p, string.format(failParseStr, "^5", args[i]))
					end
				end
			end,
			["default"] = function()
				CONS_Printf(p, string.format("Unrecognized parameter \"%s\"", args[1]))
			end
		})
	else
		CONS_Printf(p, "Please use one of the following command parameters:\n\t-l - List entries of the blacklist\n\t-a - Add entry(-ies)\n\t-r - Remove entry(-ies)")
	end
end, COM_ADMIN)

local function getRandomMaps(NoOfMaps)
	local mapsLen = 0
	local maps = {}

	--Get all MM, Match and Tag maps loaded in the game
	for i = 0, #mapheaderinfo do
		if (mapheaderinfo[i] and (mapheaderinfo[i].typeoflevel & TOL_LTM_MM) and not findElementInTable(MM.mapvote.blacklist, i)) then
			maps[mapsLen + 1] = i
			mapsLen = mapsLen + 1
		end
	end

	--Do we have enough maps to choose from?
	if (mapsLen < NoOfMaps) then
		printf("^2WARNING: ^0Not enough maps are available to pick %d random from. Trying to choose random maps again with blacklist ignored...", NoOfMaps)
		mapsLen = 0
		maps = {}
		for i = 0, #mapheaderinfo do
			if (mapheaderinfo[i] and (mapheaderinfo[i].typeoflevel & TOL_LTM_MM)) then
				maps[mapsLen + 1] = i
				mapsLen = mapsLen + 1
			end
		end
	end

	--Get random maps from available
	local m = {}
	local index
	for i = 1, NoOfMaps do
		index = random.key(mapsLen) + 1
		m[i] = maps[index]
		table.remove(maps, index)
		mapsLen = mapsLen - 1
	end
	return m
end

local fade_strength = 0
local NUM_MAPS = 6

enum(
	"MV_SCORE", --Default intermission leaderboard screen
	"MV_VOTE",
	"MV_RESULT"
)

local eMeM = MM

addHook("MapLoad", function()
	if not ((gametype == GT_LTMMURDERMYSTERY) and cv_voteenabled.value) then return end

	eMeM.mapvote.maplist = {460, 461, 462, 463, 464, 465} --plan B if getRandomMaps() fails
	eMeM.mapvote.votes = {}
	for i = 1, #eMeM.mapvote.maplist do
		eMeM.mapvote.votes[i] = {}
	end
	eMeM.mapvote.timers[MV_SCORE] = cv_scoretime.value * TICRATE
	eMeM.mapvote.timers[MV_VOTE] = cv_votetime.value * TICRATE
	eMeM.mapvote.timers[MV_RESULT] = cv_resulttime.value * TICRATE
	eMeM.mapvote.state = MV_SCORE
	eMeM.hud.intermission.routine = eMeM.hud.routines["intermission_main"]

	local totaltime = cv_scoretime.value + cv_votetime.value + cv_resulttime.value
	if (totaltime > cv_inttime.value) then CV_Set(cv_inttime, totaltime + 10) end
end)

--Background renderer
local function render_background(v)
	local BGpatch
	switch(eMeM.winner, {
		[WIN_MURD] = function()
			BGpatch = eMeM.GetPatch(v, "INTRMBG1")
		end,
		[WIN_CIVILS] = function()
			BGpatch = eMeM.GetPatch(v, "INTRMBG2")
		end,
		[WIN_JESTERKILLED] = function()
			BGpatch = eMeM.GetPatch(v, "INTRMBG5")
		end,
		['default'] = function()
			BGpatch = eMeM.GetPatch(v, "INTRMBG0")
		end
	})
	for x = 0, v.width(), BGpatch.width * v.dupx() do
		for y = 0, v.height(), BGpatch.height * v.dupy() do
			v.draw(x, y, BGpatch, V_NOSCALESTART)
		end
	end
end

local function pos_get2Dfrom1D(pos, width)
	width = width or 3
	return (pos % width), (pos / width)
end

local selectColormap
local winnerMapID
local voteIcon

local startX = 24 --X of the first picture
local startY = 24 --Y of the first picture
local xoffset = 96
local yoffset = 72
local HUD_INTERMISSION = "HUD_INTERMISSION"

local small_str = "small"
local center_str = "center"
local smallcenter_str = "small-center"
local drawString

local lvlsel_border_pal = {73, 35}

local function vote_render(v)
	render_background(v)

	drawString = v.drawString

	if (not selectColormap) then
		selectColormap = {v.getColormap(TC_RAINBOW, SKINCOLOR_JET), v.getColormap(TC_DEFAULT)}
	end

	drawString(160, 8, MM.GetText(HUD_INTERMISSION, "VOTING"), nil, center_str)
	drawString(160, 172, string.format("%s: ^7JUMP^0   %s: ^7SPIN^0", MM.GetText(HUD_INTERMISSION, "SELECT"), MM.GetText(HUD_INTERMISSION, "CANCEL")), nil, center_str)
	drawString(160, 188, string.format("^2%s %d %s", MM.GetText(HUD_INTERMISSION, "VOTING_ENDS_IN"), G_TicsToSeconds(MM.mapvote.timers[MV_VOTE]), MM.GetText("HUD_SECONDS")), nil, center_str)

	--This loop is designed for 6 maps per screen!!!
	for i = 1, NUM_MAPS do
		local x, y = pos_get2Dfrom1D((i - 1), 3)

		--adjust map name text
		local mapName = G_BuildMapTitle(MM.mapvote.maplist[i])
		if (v.stringWidth(mapName, tlags, "small") >= 78) then mapName = mapName:sub(0, 18).."..." end --Map name might be too long to fit

		--draw level select border
		local colorStr = ""
		if (consoleplayer.currentweapon == i) then
			v.drawFill((startX + (x*xoffset) - 1), (startY + (y*yoffset) - 1), 82, 52, lvlsel_border_pal[bool2int(consoleplayer.mm.kills) + 1])
			colorStr = "^2"
		end

		--draw map picture
		local picName = G_BuildMapName(MM.mapvote.maplist[i]) + "P"
		v.drawScaled((startX + (x*xoffset))*FU, (startY + (y*yoffset))*FU, 32768, MM.GetPatch(v, picName), 0, selectColormap[bool2int(i == consoleplayer.currentweapon) + 1])

		--draw map name
		drawString((startX + (x*xoffset) + 2), (startY + (y*yoffset) + 2), colorStr..mapName, V_ALLOWLOWERCASE, small_str)

		--draw voters
		local votes = eMeM.mapvote.votes[i]
		for r = 1, #votes do
		repeat
			local plr = players[votes[r]]
			if (not plr) then break end
			if (plr.mm.exposevote) then
				--draw player's head icon
				local voterSkin = (skins[plr.skin] or skins[1]).name
				local voterColormap = v.getColormap(voterSkin, (plr.skincolor or SKINCOLOR_GREY))
				local voterIcon = v.getSprite2Patch(voterSkin, "LIFE")
				v.drawScaled((startX + (x*xoffset) + (r-1)*4 + 4)*FU, (startY + (y*yoffset) + 58)*FU, 32768, voterIcon, 0, voterColormap)
			else
				--draw Blue Sphere
				v.drawScaled((startX + (x*xoffset) + (r-1)*4)*FU, (startY + (y*yoffset) + 52)*FU, 32768, MM.GetPatch(v, "NSSHUD"))
			end
			break
		until true
		end
	end
end

local function result_render(v)
	render_background(v)

	drawString = v.drawString

	local timeleft = MM.mapvote.timers[MV_RESULT]

	drawString(160, 8, MM.GetText(HUD_INTERMISSION, "DECISION"), V_ALLOWLOWERCASE, center_str)

	local picName = G_BuildMapName(winnerMapID) + "P"

	--map picture
	v.draw(80, 24, MM.GetPatch(v, picName))

	drawString(160, 128, "^2" + MM.GetText(HUD_INTERMISSION, "SPEEDINGOFF_TO"), V_ALLOWLOWERCASE, center_str)
	drawString(160, 144, G_BuildMapTitle(winnerMapID), V_ALLOWLOWERCASE, center_str)
	local author = mapheaderinfo[winnerMapID].author
	if (author) then
		local drawstr = string.format("%s: %s", MM.GetText(HUD_INTERMISSION, "AUTHORS"), author)
		drawString(160, 152, HIDEO.WordWrap(0, MM.hud.canvas.width, 0, MM.hud.canvas.font.small.scale, drawstr), V_ALLOWLOWERCASE, smallcenter_str)
	end
	drawString(160, 188, string.format("^2%s %d %s", MM.GetText(HUD_INTERMISSION, "WARPING_IN"), G_TicsToSeconds(timeleft), MM.GetText("HUD_SECONDS")), V_ALLOWLOWERCASE, center_str)

	if (MM.mapvote.timers[MV_RESULT] < 33) then
		v.fadeScreen(0xFF00, 32 - timeleft)
	end
end


sfxinfo[sfx_s240].caption = "Ding"
local SFX_SELECT = sfx_s240
sfxinfo[sfx_s243].caption = "Warping..."
local SFX_VOTING_START = sfx_s243
local SFX_CONFIRM = sfx_s3k63
local SFX_CANCEL = sfx_s3k72
local SFX_FAIL = sfx_s3k74
local SFX_COUNTDOWN = sfx_s3k89
local SFX_WINNER = sfx_lvpass
local SFX_SPEEDING_OFF = sfx_s3kaf

local up, down, left, right

addHook("KeyDown", function(e)
	if (gamestate ~= GS_INTERMISSION) or (MM.mapvote.state ~= MV_VOTE) or (gametype ~= GT_LTMMURDERMYSTERY) or (chatactive) then return end

	switch(e.num, {
		[KEY_UPARROW] = function()
			if (consoleplayer.mm.kills) then
				S_StartSound(nil, SFX_FAIL, consoleplayer)
				return
			end

			if (consoleplayer.currentweapon < 4) then consoleplayer.currentweapon = consoleplayer.currentweapon + 3
			else consoleplayer.currentweapon = consoleplayer.currentweapon - 3 end
			S_StartSound(nil, SFX_SELECT, consoleplayer)
		end,
		[KEY_DOWNARROW] = function()
			if (consoleplayer.mm.kills) then
				S_StartSound(nil, SFX_FAIL, consoleplayer)
				return
			end

			if (consoleplayer.currentweapon > 3) then consoleplayer.currentweapon = consoleplayer.currentweapon - 3
			else consoleplayer.currentweapon = consoleplayer.currentweapon + 3 end
			S_StartSound(nil, SFX_SELECT, consoleplayer)
		end,
		[KEY_LEFTARROW] = function()
			if (consoleplayer.mm.kills) then
				S_StartSound(nil, SFX_FAIL, consoleplayer)
				return
			end

			switch(consoleplayer.currentweapon, {
				[1] = function()
					consoleplayer.currentweapon = 3
				end,
				[4] = function()
					consoleplayer.currentweapon = 6
				end,
				["default"] = function()
					consoleplayer.currentweapon = consoleplayer.currentweapon - 1
				end
			})
			S_StartSound(nil, SFX_SELECT, consoleplayer)
		end,
		[KEY_RIGHTARROW] = function()
			if (consoleplayer.mm.kills) then
				S_StartSound(nil, SFX_FAIL, consoleplayer)
				return
			end

			switch(consoleplayer.currentweapon, {
				[3] = function()
					consoleplayer.currentweapon = 1
				end,
				[6] = function()
					consoleplayer.currentweapon = 4
				end,
				["default"] = function()
					consoleplayer.currentweapon = consoleplayer.currentweapon + 1
				end
			})
			S_StartSound(nil, SFX_SELECT, consoleplayer)
		end
	})
end)

addHook("IntermissionThinker", function()
	if (gametype ~= GT_LTMMURDERMYSTERY) then return end

	switch(MM.mapvote.state, {
		[MV_SCORE] = function()
			if (MM.mapvote.timers[MV_SCORE]) then
				if (cv_voteenabled.value) then
					MM.mapvote.timers[MV_SCORE] = MM.mapvote.timers[MV_SCORE] - 1
				end
			else
				MM.mapvote.maplist = getRandomMaps(6)
				for p in players.iterate do
					p.currentweapon = 1
					p.mm.kills = 0
				end
				MM.hud.intermission.routine = vote_render --swap to the Map Voting screen
				MM.mapvote.state = MV_VOTE
				S_StartSound(nil, SFX_VOTING_START)
			end
		end,
		[MV_VOTE] = function()
			if (MM.mapvote.timers[MV_VOTE]) then
				MM.mapvote.timers[MV_VOTE] = MM.mapvote.timers[MV_VOTE] - 1
				--Listen for player inputs
				for p in players.iterate do
				repeat
					local pmm = p.mm

					up = (p.cmd.forwardmove >= 10)
					down = (p.cmd.forwardmove <= -10)
					left = (p.cmd.sidemove <= -10)
					right = (p.cmd.sidemove >= 10)

					if (pmm.kills) then --I am too lazy to make another variable just to store boolean value
						--Player has voted, listen only for "Cancel choice" button
						if (p.cmd.buttons & BT_SPIN) and not (p.lastbuttons & BT_SPIN) then
							for i = 1, #eMeM.mapvote.votes[p.currentweapon] do
								if (eMeM.mapvote.votes[p.currentweapon][i] == #p) then
									table.remove(eMeM.mapvote.votes[p.currentweapon], i)
								end
							end
							pmm.kills = 0
							if (p == consoleplayer) then S_StartSound(nil, SFX_CANCEL, p) end
						end

						if (up and not p.prevup) or (down and not p.prevdown) or (left and not p.prevleft) or (right and not p.prevright) then S_StartSound(nil, SFX_FAIL, p) end
					else
						--Player has not voted yet, let it select the desired map
						if (p.cmd.buttons & BT_JUMP) and not (p.lastbuttons & BT_JUMP) then
							table.insert(eMeM.mapvote.votes[p.currentweapon], #p)
							pmm.kills = 1
							if (p == consoleplayer) then S_StartSound(nil, SFX_CONFIRM, p) end
							break --continue
						end

						if (up) and not (p.prevup) then
							if (p.currentweapon < 4) then p.currentweapon = p.currentweapon + 3
							else p.currentweapon = p.currentweapon - 3 end
							if (p == consoleplayer) then S_StartSound(nil, SFX_SELECT, p) end
						end

						if (down) and not (p.prevdown) then
							if (p.currentweapon > 3) then p.currentweapon = p.currentweapon - 3
							else p.currentweapon = p.currentweapon + 3 end
							if (p == consoleplayer) then S_StartSound(nil, SFX_SELECT, p) end
						end

						if (left) and not (p.prevleft) then
							switch(p.currentweapon, {
								[1] = function()
									p.currentweapon = 3
								end,
								[4] = function()
									p.currentweapon = 6
								end,
							["default"] = function()
								p.currentweapon = p.currentweapon - 1
								end
							})
							if (p == consoleplayer) then S_StartSound(nil, SFX_SELECT, p) end
						end

						if (right) and not (p.prevright) then
							switch(p.currentweapon, {
								[3] = function()
									p.currentweapon = 1
								end,
								[6] = function()
									p.currentweapon = 4
								end,
								["default"] = function()
									p.currentweapon = p.currentweapon + 1
								end
							})
							if (p == consoleplayer) then S_StartSound(nil, SFX_SELECT, p) end
						end
					end

					p.prevup = up
					p.prevdown = down
					p.prevleft = left
					p.prevright = right

					break --exit "repeat...until"
				until true
				end

				if (MM.mapvote.timers[MV_VOTE] <= 105) and not (MM.mapvote.timers[MV_VOTE] % TICRATE) then
					S_StartSound(nil, SFX_COUNTDOWN)
				end

			else
				MM.hud.intermission.routine = result_render --swap to the Vote Result screen
				MM.mapvote.state = MV_RESULT
				S_StartSound(nil, SFX_WINNER)

				--Get the best number of tallies
				local best = 0
				local votesPerMapSlot = {}
				for slot = 1, NUM_MAPS do
					votesPerMapSlot[slot] = #eMeM.mapvote.votes[slot]
					if (votesPerMapSlot[slot] > best) then best = votesPerMapSlot[slot] end
				end

				local bestMaps = {}
				local bestMapsNo = 0
				--How many tied slots are there with the top number?
				for slot = 1, NUM_MAPS do
					if (votesPerMapSlot[slot] == best) then
						bestMaps[bestMapsNo + 1] = slot
						bestMapsNo = bestMapsNo + 1
					end
				end

				--Now select the random slot among best slots
				winnerMapID = MM.mapvote.maplist[bestMaps[random.key(bestMapsNo) + 1]]
			end
		end,
		[MV_RESULT] = function()
			MM.mapvote.timers[MV_RESULT] = MM.mapvote.timers[MV_RESULT] - 1
			if (MM.mapvote.timers[MV_RESULT] == 32) then
				S_StartSound(nil, SFX_SPEEDING_OFF)
			end

			if (MM.mapvote.timers[MV_RESULT] == 1) then
				COM_BufInsertText(server, string.format("MAP %d", winnerMapID))
			end
		end
	})
end)
