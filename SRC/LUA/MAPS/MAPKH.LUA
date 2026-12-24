-- Frostfire Nexus Zone (MAPKE)
-- Level script
-- Map by MinusMario & LeonardoTheMutant
-- Code by LeonardoTheMutant

local MAPNUM = 477 --MAPKH


--
-- ELEVATOR CPU & SHOWDOWN ARENA TELEPORTER
--
local cv_arena = CV_RegisterVar({name = "mm_frostfirenexus_arena", defaultvalue = "Yes", PossibleValue = CV_YesNo, flags = 4})

local prev_mm_shwdwn = MM.shwdwn
local spawnpoints = {}
addHook("MapLoad", function(m)
	if (m ~= MAPNUM) or (gametype ~= GT_LTMMURDERMYSTERY) then return end

	spawnpoints = {}

	for t in mapthings.iterate do --find all Zoom Tube waypoints
		if (t.type == 753) then table.insert(spawnpoints, t) end
	end

	prev_mm_shwdwn = MM.shwdwn
end)

addHook("ThinkFrame", function()
	if (gamemap == MAPNUM) and (gametype == GT_LTMMURDERMYSTERY) then
		if (prev_mm_shwdwn ~= MM.shwdwn) and (MM.shwdwn) and (#spawnpoints) and (cv_arena.value) then
			--If there are less spawnpoints than the players who are left for the duel, duplicate the spawnpoints
			if (#spawnpoints < MM.PlayerCount()) then
				local og_size = #spawnpoints
				repeat
					for i = 1, og_size do
						table.insert(spawnpoints, spawnpoints[i])
					end
				until (#spawnpoints >= MM.PlayerCount())
			end

			for p in players.iterate do
			repeat
				if (not valid(p)) then break end --continue
				local mo = p.mo or p.realmo
				if (not valid(mo)) then break end --continue
				--spawn the player at a random spawn
				if (#spawnpoints) then
					local i = KLASYKA.RandomKey(#spawnpoints) + 1
					if (spawnpoints[i].x ~= nil) and (spawnpoints[i].y ~= nil) and (spawnpoints[i].z ~= nil) and (spawnpoints[i].angle ~= nil) then
						P_SetOrigin(mo, (spawnpoints[i].x * FU), (spawnpoints[i].y * FU), (spawnpoints[i].z * FU))
						mo.angle = spawnpoints[i].angle * ANG1
					end
					MM.StartFlashFX(p, 16, 0) --start white flash
					S_StartSound(nil, sfx_mixup, p)
					p.mm.weapondelay = 175 --5 second weapon reload
					if (valid(p.mo)) then table.remove(spawnpoints, i) end --remove spawnpoint from the list so other alive players wont spawn at the same place
				end
				break
			until true
			end

			prev_mm_shwdwn = MM.shwdwn
		end

		prev_mm_shwdwn = MM.shwdwn
	end
end)
