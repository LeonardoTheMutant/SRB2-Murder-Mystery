-- Shadow Moses Island (MAPKE)
-- Level script
-- Original level design by Konami & Hideo Kojima
-- SRB2 map port & code by LeonardoTheMutant

local MAPNUM = 474 --MAPKE

--
-- ELEVATORS
--
local ELEVATOR_RADIUS = 8388608 --128*FU
local DuranDuran = S_INVISIBLE --When you cant even say...

freeslot("MT_SHADOWMOSES_ELEVATOR", "MT_SHADOWMOSES_ELEVATORBTN")

mobjinfo[MT_SHADOWMOSES_ELEVATOR] = {
	--$Title Elevator hitbox (Shadow Moses)
	--$Arg0 Elevator ID
	radius = 8388608, --128*FU
	doomednum = 8173,
	spawnstate = DuranDuran
}



mobjinfo[MT_SHADOWMOSES_ELEVATORBTN] = {
	--$Title Elevator call button (Shadow Moses)
	--$Arg0 Elevator ID
	--$Arg1 Floor
	--Angled
	doomednum = 8174,
	spawnstate = DuranDuran,
	radius = 2097152, --32*FU
	height = 4194304, --64*FU
	flags = 1
}

--
-- Elevator Opcodes
--
local ELEVATOR_MUSIC = 0 --Change Music for players in the elevator
local ELEVATOR_WAIT = 1 --Wait X tics
local ELEVATOR_OPEN = 2 --Open doors at floor
local ELEVATOR_CLOSE = 3 --Close doors at floor
local ELEVATOR_MOVE = 4 --Move to floor


local ELEVATORS = {}
ELEVATORS[0] = {stack = {}, floor = 0, doors = false, mo = nil}
addHook("MapLoad", function(m)
	if (m ~= MAPNUM) then return end

	ELEVATORS[0].stack = {}
	ELEVATORS[0].floor = 0
	ELEVATORS[0].doors = false

	for p in players.iterate do
        p.busydoingtheliftbuttons = nil
    end
end)
addHook("NetVars", function(n)
	if (gamemap ~= MAPNUM) then return end --lets hope this restriction wont do a little trolling...

    ELEVATORS = n(ELEVATORS)
end)

-- SWITCH-CASE statement
local function sw(param, case_table)
	local case = case_table[param]
	if case then return case() end
	local def = case_table['default']
	return def and def() or nil
end

local function E_OpenElevatorDoors(id, floor)
    sw(floor, {
        [0] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(94)
--                 end,
--             })
        end,
        [1] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(98)
--                 end,
--             })
        end,
        [2] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(90)
--                 end,
--             })
        end
    })
end

local function E_CloseElevatorDoors(id, floor)
    sw(floor, {
        [0] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(95)
--                 end,
--             })
        end,
        [1] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(97)
--                 end,
--             })
        end,
        [2] = function()
--             sw(id, {
--                 [0] = function()
                    P_LinedefExecute(88)
--                 end,
--             })
        end
    })
end

local function E_ChangeMusic(id, floor)
	local ray = P_SpawnMobjFromMobj(ELEVATORS[id].mo, 0, 0, 0, MT_RAY)

	searchBlockmap("objects", function(r, found)
		if ((found.type == MT_PLAYER) and (abs(found.x - r.x) < ELEVATOR_RADIUS and abs(found.y - r.y) < ELEVATOR_RADIUS)) --is player inside the Elevator?
			local trackname
			sw(floor, {
				[-1] = function ()
					trackname = "ELEVTR"
				end,
                [0] = function()
					trackname = "MAPKEM"
                end,
                [1] = function()
                    trackname = "MAPKE1"
                end,
                [2] = function()
					trackname = "MAPKE2"
                end
            })
			S_ChangeMusic(trackname, true, found.player)
		end
	end, ray, (ray.x - 8388608), (ray.x + 8388608), (ray.y - 8388608), (ray.y + 8388608)) --128*FU radius range in every 4 arguments

	table.remove(ELEVATORS[id].stack, 1) --complete the instruction
end

local function E_MoveElevator(id, floor)
	local ray = P_SpawnMobjFromMobj(ELEVATORS[id].mo, 0, 0, 0, MT_RAY)

	searchBlockmap("objects", function(r, found)
		if ((abs(found.x - r.x) < ELEVATOR_RADIUS and abs(found.y - r.y) < ELEVATOR_RADIUS)) --is object inside the Elevator?
			--offsets for relative teleport
			local dx = found.x - r.x
			local dy = found.y - r.y
			local dz = found.z - r.z
			sw(floor, {
				[-1] = function ()
					P_MoveOrigin(found, (-2304*FU + dx), (576*FU + dy), dz)
				end,
                [0] = function()
					P_MoveOrigin(found, (-192*FU + dx), (2752*FU + dy), dz)
					S_StartSound(ELEVATORS[id].mo, sfx_ding)
                end,
                [1] = function()
                    P_MoveOrigin(found, (-2304*FU + dx), (2752*FU + dy), dz)
					S_StartSound(ELEVATORS[id].mo, sfx_ding)
                end,
                [2] = function()
                    P_MoveOrigin(found, (-4096*FU + dx), (2752*FU + dy), dz)
					S_StartSound(ELEVATORS[id].mo, sfx_ding)
                end
            })
		end
	end, ray, (ray.x - 8388608), (ray.x + 8388608), (ray.y - 8388608), (ray.y + 8388608)) --128*FU radius range in every 4 arguments

	ELEVATORS[id].floor = floor --move to floor
	table.remove(ELEVATORS[id].stack, 1) --complete the instruction
end

local function E_CallElevator(id, floor)
    if (ELEVATORS[id].floor ~= floor) then --If on another floor
        if (ELEVATORS[id].doors) then --Close doors if open
            table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_CLOSE, param = ELEVATORS[id].floor}) --Close doors where you currently are
            table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_WAIT, param = 35}) --Wait a second before doing anything else (due to lack of confirmation callback)
        end
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_MUSIC, param = -1})
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_MOVE, param = -1}) --Move to the "immersion" floor
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_WAIT, param = 350 * abs(ELEVATORS[id].floor - floor)}) --pretend the elevator is moving slowly
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_MUSIC, param = floor})
		table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_MOVE, param = floor}) --Move to the specified floor
    end
    table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_OPEN, param = floor}) --Open the doors on that floor
    table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_WAIT, param = 35}) --Wait a second before doing anything else (due to lack of confirmation callback)
    if (ELEVATORS[id].floor ~= floor) then
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_WAIT, param = 70}) --Wait 2 seconds before doing anything else
    end
end

--
-- MapThing Spawn
--
addHook("MapThingSpawn", function(mo, thing)
    mo.elevatorid = tonumber(thing.args[0]) or 0
    ELEVATORS[mo.elevatorid].mo = mo
end, MT_SHADOWMOSES_ELEVATOR)

addHook("MapThingSpawn", function(mo, thing)
    mo.elevatorid = tonumber(thing.args[0]) or 0
    mo.floor = tonumber(thing.args[1]) or 0
end, MT_SHADOWMOSES_ELEVATORBTN)



--
-- Elevator & Elevator Call Button controls
--
local SHOW_OVERLAY = 0
local floor_select = 0
local up, down

addHook("PreThinkFrame", function()
	if (gamemap ~= MAPNUM) then return end

    SHOW_OVERLAY = 0

    for p in players.iterate do
        if (p.busydoingtheliftbuttons) then
            up = (p.cmd.forwardmove >= 10)
            down = (p.cmd.forwardmove <= -10)
            if (up) and (not p.prevup) and (floor_select > 0) then
                floor_select = floor_select - 1
                S_StartSound(nil, sfx_menu1, p)
            end
            if (down) and (not p.prevdown) and (floor_select < 2) then
                floor_select = floor_select + 1
                S_StartSound(nil, sfx_menu1, p)
            end
            p.cmd.forwardmove = 0
            p.cmd.sidemove = 0
            p.prevup = up
            p.prevdown = down
        end
        if (p.spectator) then p.busydoingtheliftbuttons = nil end
    end
end)

addHook("MobjThinker", function(mo)
    searchBlockmap("objects", function(ref, found)
        if (found.type == MT_PLAYER) and (not found.player.spectator)
        and (abs(found.x - ref.x) < ELEVATOR_RADIUS and abs(found.y - ref.y) < ELEVATOR_RADIUS) then
            local p = found.player
            if (not ELEVATORS[ref.elevatorid].stack[1]) then
                if (p == consoleplayer) then
                    if (p.busydoingtheliftbuttons) then
                        SHOW_OVERLAY = 3 --floor select
                    else
                        SHOW_OVERLAY = 1 --"Press to select" text
                    end
                end

                if (p.cmd.buttons & BT_CUSTOM1) and not (p.lastbuttons & BT_CUSTOM1) then
                    if (p.busydoingtheliftbuttons) then
                        E_CallElevator(ref.elevatorid, floor_select)
                    else
                        floor_select = ELEVATORS[ref.elevatorid].floor
                    end
                    p.busydoingtheliftbuttons = not p.busydoingtheliftbuttons
                end
            else
                --if someone else calls the lift while you select the floor, the floor selection menu should be canceled
                found.player.busydoingtheliftbuttons = false
            end
	else
		if (found.player) then found.player.busydoingtheliftbuttons = false end
        end
    end, mo, mo.x - ELEVATOR_RADIUS, mo.x + ELEVATOR_RADIUS, mo.y - ELEVATOR_RADIUS, mo.y + ELEVATOR_RADIUS)
end, MT_SHADOWMOSES_ELEVATOR)

addHook("TouchSpecial", function(ref, found)
    if (found.type == MT_PLAYER) and (not found.player.spectator) and (AngleDiff(found.angle, ref.angle) < ANGLE_45) then
        local p = found.player
        if (not ELEVATORS[ref.elevatorid].stack[1]) and ((ELEVATORS[ref.elevatorid].floor ~= ref.floor) or ((ELEVATORS[ref.elevatorid].floor == ref.floor) and not ELEVATORS[ref.elevatorid].doors)) then
            if (p == consoleplayer) then SHOW_OVERLAY = 2 end
            if (p.cmd.buttons & BT_CUSTOM1) then
                E_CallElevator(ref.elevatorid, ref.floor)
            end
        end
    end

    return true
end, MT_SHADOWMOSES_ELEVATORBTN)


-- Overlay renderer
hud.add(function(v, p)
    if (gamemap ~= MAPNUM) then return end

    sw(SHOW_OVERLAY, {
        [1] = function()
            v.drawString(160, 156, "\x87".."CUSTOM1\x80 to select the floor", V_ALLOWLOWERCASE|V_RETURN8,  "center")
        end,
        [2] = function()
            v.drawString(160, 156, "\x87"+"CUSTOM1\x80 to call the elevator", V_ALLOWLOWERCASE, "center")
        end,
        [3] = function()
            v.drawString(160, 96, "1")
            v.drawString(160, 104, "B1")
            v.drawString(160, 112, "B2")
            v.draw(140, 96 + (floor_select*8), v.cachePatch("M_CURSOR"))
            v.drawString(160, 156, "Select the floor with\x87 FORWARD\x80 and\x87 BACKWARD\x80\nthen\x87 CUSTOM1\x80 to finish", V_ALLOWLOWERCASE|V_RETURN8, "center")
        end
    })
end, "game")


--
-- ELEVATOR CPU & SHOWDOWN ARENA TELEPORTER
--
local cv_arena = CV_RegisterVar({name = "mm_shadowmoses_arena", defaultvalue = "Yes", PossibleValue = CV_YesNo, flags = 4})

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
	if (gamemap ~= MAPNUM) then return end

	--
	--Elevator CPU
	--

-- 	for id = 0, 1 do
	local id = 0
		if (ELEVATORS[id].stack[1]) then
			sw(ELEVATORS[id].stack[1].cmd, {
				[ELEVATOR_MUSIC] = function() --Change Music
					E_ChangeMusic(id, ELEVATORS[id].stack[1].param)
				end,
				[ELEVATOR_WAIT] = function() --Wait
					if (ELEVATORS[id].stack[1].param) then
						ELEVATORS[id].stack[1].param = ELEVATORS[id].stack[1].param - 1
					else
						table.remove(ELEVATORS[id].stack, 1)
					end
				end,
				[ELEVATOR_OPEN] = function() --Open doors
					if (ELEVATORS[id].doors) then --If doors open
						table.remove(ELEVATORS[id].stack, 1) --Ignore
					else
						E_OpenElevatorDoors(id, ELEVATORS[id].stack[1].param)
						ELEVATORS[id].doors = true
						table.remove(ELEVATORS[id].stack, 1)
						--S_StartSound(ELEVATORS[id].mo, sfx_doorb1)
					end
				end,
				[ELEVATOR_CLOSE] = function() --Close doors
					if (ELEVATORS[id].doors) then --If doors open
						E_CloseElevatorDoors(id, ELEVATORS[id].stack[1].param)
						ELEVATORS[id].doors = false
						table.remove(ELEVATORS[id].stack, 1)
						--S_StartSound(ELEVATORS[id].mo, sfx_doora1)
					else
						table.remove(ELEVATORS[id].stack, 1) --Ignore
					end
				end,
				[ELEVATOR_MOVE] = function() --Move to floor
					E_MoveElevator(id, ELEVATORS[id].stack[1].param)
					--S_StartSound(ELEVATORS[id].mo, sfx_eleva1)
				end
			})
		end
-- 	end

	--
	-- Showdown Arena teleporter
	--

	if (gametype == GT_LTMMURDERMYSTERY) then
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
					S_StartSound(nil, sfx_mixup, p)
					MM.StartFlashFX(p, 16, 0) --start white flash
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

--
-- DEBUG
--
-- COM_AddCommand("elevatorcmd", function(p, i, c, p)
--     table.insert(ELEVATORS[tonumber(i) or 0].stack, {cmd = tonumber(c) or ELEVATOR_WAIT, param = tonumber(p) or 0})
-- end)
-- hud.add(function(v)
-- 	local id = 0
-- 	for i = 1, #ELEVATORS[id].stack do
-- 		if (ELEVATORS[id].stack[i].cmd == ELEVATOR_MUSIC) then v.drawString(id * 48, i * 8, "MUS "+ ELEVATORS[id].stack[i].param)
-- 		elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_WAIT) then v.drawString(id * 48, i * 8, "TIM "+ ELEVATORS[id].stack[i].param)
-- 		elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_OPEN) then v.drawString(id * 48, i * 8, "OPN "+ ELEVATORS[id].stack[i].param)
-- 		elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_CLOSE) then v.drawString(id * 48, i * 8, "CLS "+ ELEVATORS[id].stack[i].param)
-- 		elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_MOVE) then v.drawString(id * 48, i * 8, "MOV "+ ELEVATORS[id].stack[i].param)
-- 		end
-- 	end
-- end)

--
-- GRAPHICS
--

local digitTile1 = "55"..string.rep("7", 8).."11"
local digitTile2 = "44"..string.rep("7", 8).."22"

local duelSign_digits = {
	palette = {
		{31, 31, 31, 31, 31, 31, 41, 39}, --0
		{41, 31, 31, 41, 41, 41, 41, 39}, --1
		{31, 31, 41, 31, 31, 41, 31, 39}, --2
		{31, 31, 31, 31, 41, 41, 31, 39}, --3
		{41, 31, 31, 41, 41, 31, 31, 39}, --4
		{31, 41, 31, 31, 41, 31, 31, 39}, --5
		{31, 41, 31, 31, 31, 31, 31, 39}, --6
		{31, 31, 31, 41, 41, 41, 41, 39}, --7
		{31, 31, 31, 31, 31, 31, 31, 39}, --8
		{31, 31, 31, 31, 41, 31, 31, 39}  --9

	},
	image = {
		"700000000007",
		"570000000071",
		digitTile1,
		digitTile1,
		digitTile1,
		digitTile1,
		digitTile1,
		digitTile1,
		digitTile1,
		digitTile1,
		"576666666671",
		"766666666667",
		digitTile2,
		digitTile2,
		digitTile2,
		digitTile2,
		digitTile2,
		digitTile2,
		digitTile2,
		digitTile2,
		"473333333372",
		"733333333337"
	}
}

--Graphics optimization at its peak (do not let the programmer cook graphics)

local zero = "0"
local one = "1"
local two = "2"
local tilePart0 = string.rep(zero, 2)
local tilePart1 = string.rep(one, 2)
local tilePart2 = string.rep(two, 2)
local tilePartSpace = string.rep(" ", 12)

local signTile0 = tilePart0..string.rep(tilePart1, 4)..tilePartSpace..tilePart1..tilePartSpace..string.rep(one, 3)..string.rep(zero, 4)..string.rep(one, 3)..tilePartSpace..tilePart1..tilePartSpace..string.rep(tilePart1, 4)..tilePart0
local signTile1 = string.rep(tilePart0, 41) --plain line of zeroes
local signTile2 = tilePart0..string.rep(tilePart1, 39)..tilePart0 --"00111100"
local signTile3 = tilePart0..string.rep(tilePart2, 39)..tilePart0 --"00222200"
local signTile4 = tilePart0..string.rep(tilePart1, 4)..string.rep(tilePart0, 31)..string.rep(tilePart1, 4)..tilePart0
local signTile5 = tilePart0..string.rep(tilePart1, 4)..tilePartSpace..tilePart1..tilePartSpace..string.rep(tilePart1, 5)..tilePartSpace..tilePart1..tilePartSpace..string.rep(tilePart1, 4)..tilePart0
local signTile6 = tilePart0..string.rep(one, 11)..string.rep(zero, 5)..tilePart1..string.rep(tilePart0, 2)..string.rep(one, 19)..string.rep(zero, 3)..string.rep(one, 3)..string.rep(tilePart0, 2)..string.rep(one, 7)..string.rep(zero, 3)..string.rep(one, 17)..tilePart0
local signTile7 = tilePart0..string.rep(tilePart1, 10)..string.rep(tilePart0, 2)..string.rep(one, 17)..string.rep(tilePart0, 4)..tilePart1..string.rep(zero, 5)..string.rep(one, 7)..string.rep(zero, 5)..string.rep(tilePart1, 5)..tilePart0

--No I am serious - do not let me make the graphics :skull:
local duelSign = {
	palette = {
		{31, 39, 31},
		{31, 39, 47},
		{31, 39, 46},
		{31, 39, 45},
		{31, 39, 44},
		{31, 39, 43},
		{31, 39, 42},
		{31, 39, 41},
		{31, 39, 40},
		{31, 39, 41}
	},
	image = {
		signTile1,signTile1,signTile2,signTile3,signTile3,
		"0022222111111111122221111222222222211111111111112211111111112222111111111111222200",
		"0022221111111111112221111222222222211111111111112211111111111222111111111111222200",
		"0022221111222221111221111222222222211112222222222211112222211122222211112222222200",
		"0022221111222222111221111222222222211112222222222211112222221122222211112222222200",
		"0022221111222221111221111222222222211111111111222211112222211122222211112222222200",
		"0022221111111111111221111222222222211111111111222211111111111222222211112222222200",
		"0022221111111111111221111222222222211112222222222211111111111222222211112222222200",
		"0022221111222221111221111222222222211112222222222211112222111122222211112222222200",
		"0022221111222222111221111222222222211112222222222211112222211122222211112222222200",
		"0022221111222222111221111111111112211111111111112211112222211122222211112222222200",
		"0022221111222222111221111111111112211111111111112211112222211122222211112222222200",
		signTile3,signTile3,signTile3,
		"0022222111111122112211111111112211221111111221122111111111111221122111111112222200",
		"0022222111111122112211111111112211221111111221122111111111111221122111111112222200",
		signTile3,signTile3,signTile2,signTile2,
		"0011111111111111000000000000000111111111111000000000011111000000011111111111111100",
		"0011111111111111000000000000000111111111111000000000011100001110000111111111111100",
		"0011111111111000000011111000000111111111111000110000011100001110000111111111111100",
		"0011111111111000000011111000000111111111111000110000011100001110000111111111111100",
		"0011111111111111111111000000000111111111111000110001110000111111100001111111111100",
		signTile7,signTile7,
		"0011111111111000000000000000000000000011111000001111111100000000000111111111111100",
		"0011111111111000000000000000000000000011111000001111111100000000000111111111111100",
		"0011111111111000000000000000000000000011111000001111111111100000111111111111111100",
		"0011111111111000001111111111111111111111111000000000011111100000111111111111111100",
		"0011111111111000001111111111111111111111111000111000011111100000111111111111111100",
		"0011111111111000001100000000000001111111111000111000000000000000000000111111111100",
		"0011111111111000001100001111100001111111111000111000000001100000110000111111111100",
		"0011111111111000001100001111100001111111111000111000000001100000110000111111111100",
		"0011111111111000001100001111100001111111111000111000000001100000110000111111111100",
		"0011111111111000001100001100000001111111111000111000000000000000000000111111111100",
		"0011111111111000001100001100000001111111111000111000011111110001111111111111111100",
		signTile6,signTile6,signTile6,signTile6,
		"0011111111111000001100001111111111111111111000100000111111000000011111111111111100",
		"0011111111111000001100001111111111111111111000100001111111000000011111111111111100",
		"0011111111111000001100001111111110000111111000111111111100001110000111111111111100",
		"0011111111110000011111000000000000000011111000111111111100001110000111111111111100",
		"0011111111000000111111100000000000000011111000111111100000111111100000111111111100",
		"0011111111000000111111100000000000000111111111111111100000111111100000111111111100",
		signTile2,signTile2,signTile4,signTile4,signTile2,signTile2,signTile5,signTile5,signTile5,
		signTile5,signTile5,signTile5,signTile5,signTile5,signTile5,signTile5,signTile5,signTile5,
		signTile5,signTile5,signTile5,signTile5,signTile5,signTile5,signTile0,signTile0,signTile0,
		signTile0,signTile2,signTile2,signTile4,signTile4,signTile2,signTile1,signTile1
	}
}

local function sortOfSine(a, base)
	local b = a % (base * 2)
	if (b > (base - 1)) then return (base * 2) - b - 1
	else return b end
end

local timertime
hud.add(function(v)
	if not ((gamemap == MAPNUM) and (MM.hud.show)) then return end
	timertime = (MM.timelimit * 2100) - leveltime
	if (MM and HIDEO and MM.shwdwn) then
		HIDEO.DrawTextPatch(v, 234, 4, duelSign, sortOfSine(leveltime, 9)+1, V_SNAPTOTOP|V_SNAPTORIGHT)
		if ((timertime / 35) > 99) then
			for i = 1, 2 do
				for j = 1, 2 do
					HIDEO.DrawTextPatch(v, (194 + (i*36) + (j*14)), 63, duelSign_digits, 10, V_SNAPTOTOP|V_SNAPTORIGHT)
				end
			end
		else
			HIDEO.DrawTextPatch(v, 244, 63, duelSign_digits, (timertime/350)+1, V_SNAPTOTOP|V_SNAPTORIGHT)
			HIDEO.DrawTextPatch(v, 258, 63, duelSign_digits, ((timertime/35)%10)+1, V_SNAPTOTOP|V_SNAPTORIGHT)
			HIDEO.DrawTextPatch(v, 280, 63, duelSign_digits, (G_TicsToCentiseconds(timertime)/10)+1, V_SNAPTOTOP|V_SNAPTORIGHT)
			HIDEO.DrawTextPatch(v, 294, 63, duelSign_digits, (G_TicsToCentiseconds(timertime)%10)+1, V_SNAPTOTOP|V_SNAPTORIGHT)
		end
	end
end)
