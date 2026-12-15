-- OBJECTS.LUA
-- Code by LeonardoTheMutant
--
-- Logic script for various objects and mapthings

local killtrailCVAR = CV_FindVar("mm_killtrails")

-- Dead player body MapThing spawner (Map thing type 2023)
addHook("MapThingSpawn", function(mo, mapthing)
	if (mapthing.stringargs[0] and skins[mapthing.stringargs[0]]) then
		mo.skin = mapthing.stringargs[0]
		if (P_IsValidSprite2(mo, SPR2_SHIT)) then mo.state = S_MMPLRDEAD
		else mo.state = S_MMSKELT end
	else
		mo.state = S_MMSKELT
	end
	mo.color = mapthing.args[0]
	return true
end, MT_DEADPLR)

-- Sheriff's Emerald pickup logic
addHook("TouchSpecial", function(s, t) --special, toucher
	if (gametype ~= GT_LTMMURDERMYSTERY) then return end

	if valid(t) and valid(t.player) and ((t.player.mm.role == ROLE_CIVILIAN) or (t.player.mm.role == ROLE_JESTER)) then
		for emeraldID = 1, #MM.shremds do
			if ((MM.shremds[emeraldID].x == s.x) and (MM.shremds[emeraldID].y == s.y) and (MM.shremds[emeraldID].z == s.z)) then
				table.remove(MM.shremds, emeraldID)
				P_RemoveMobj(s)
				break
			end
		end
		S_StartSound(t.player.mo, sfx_cgot, t.player)
		switch(t.player.mm.role, {
			[ROLE_CIVILIAN] = function()
				t.player.mm.role = ROLE_HERO
				t.player.mm.prevrole = ROLE_HERO
			end,
			[ROLE_JESTER] = function()
				t.player.mm.role = ROLE_JESTERHERO
				t.player.mm.prevrole = ROLE_JESTERHERO
			end
		})
		if (t.player == consoleplayer) then
			MM.hud.game.roleflicker = 105 --3 secs
		end
		MM.ChatprintGlobal("CHAT_SHREMDPICKUP")
		MM.StartShowdown()
	end

	return true
end, MT_SHREMD)

-- Dead Player Body blood trail activator
addHook("TouchSpecial", function(s, t) --special, toucher
	if (gametype ~= GT_LTMMURDERMYSTERY) then return end

	if (t.player.mm and killtrailCVAR.value) then
		t.player.mm.killtrailsteps = 30
		return true
	end
end, MT_DEADPLR)


--
-- EVIL KNUCKLES PLUSH
--

-- Spawner
addHook("MapLoad", function()
	if (gametype ~= GT_LTMMURDERMYSTERY) then return end

	local s = {} --spawnpoints
	for t in mapthings.iterate do --find all Emerald Token spawnpoints
		if (t.type == 312) then table.insert(s, (#s + 1), t) end
	end
	if (#s) then --if there are spawnpoints available, spawn the plushie at a random spawn
		local i = KLASYKA.RandomKey(#s) + 1
		P_SpawnMobj((s[i].x * FU), (s[i].y * FU), (s[i].z * FU), MT_EVILKNUX)
		MM.DebugPrint(string.format("Spawned Evil Knux Plush at %d, %d, %d out of %d possible spawnpoint choices", s[i].x, s[i].y, s[i].z, #s))
	end
end)

-- Collision trigger
addHook("TouchSpecial", function(s, t) --special, toucher
	if (s.alpha == FU) then
		S_StartSound(nil, sfx_squeak, t.player)
		if (MM.PlayersAlive() == MM.PlayerCount()) and (MM.PlayerCount() < 3) then
			MM.ChatprintGlobal("CHAT_GOTPLUSHIE")
			G_ExitLevel()
		end
		s.alpha = s.alpha - 1024
		t.player.rings = t.player.rings + 500
		t.player.powers[pw_infinityring] = t.player.powers[pw_infinityring] + (MM.weapons[0][5] / 8)
		t.player.powers[pw_automaticring] = t.player.powers[pw_automaticring] + (MM.weapons[1][5] / 2)
		t.player.powers[pw_bouncering] = t.player.powers[pw_bouncering] + (MM.weapons[2][5] / 2)
		t.player.powers[pw_scatterring] = t.player.powers[pw_scatterring] + (MM.weapons[3][5] / 2)
		t.player.powers[pw_grenadering] = t.player.powers[pw_grenadering] + (MM.weapons[4][5] / 2)
		t.player.powers[pw_explosionring] = t.player.powers[pw_explosionring] + (MM.weapons[5][5] / 2)
		t.player.powers[pw_railring] = t.player.powers[pw_railring] + (MM.weapons[6][5] / 2)
		MM.DebugPrint(string.format("\x8A%s\x80 touched the Evil Knux Plush", t.player.name))
	end
	return true
end, MT_EVILKNUX)

-- Despawner
addHook("MobjThinker", function(m)
	if (m.alpha) then if (m.alpha ~= FU) then m.alpha = m.alpha - 1024 end
	else P_RemoveMobj(m) end
end, MT_EVILKNUX)
