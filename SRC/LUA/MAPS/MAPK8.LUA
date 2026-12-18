-- The 8-Ball Hotel (MAPK8)
-- Level script
--
-- Original map by SuperOfSRB2 & LeonardoTheMutant
-- Remake by LeonardoTheMutant

local MAPNUM = 468 --MAPK8


--
-- THE 8-BALL
--
freeslot("MT_EIGHTBALL", "S_EIGHTBALL", "SPR_BAL8")

mobjinfo[MT_EIGHTBALL] = {
    --$Title 8-Ball
    --$Sprite BAL8A0
    --$Flags8Text Static?
    --$Arg0 Static?
    --$Arg0Type 11
    --$Arg0Enum {0="False"; 2="True";}
    --$NotAngled
    doomednum = 468,
    spawnstate = S_EIGHTBALL,
    speed = 786432, --12*FU
    radius = 1048576, --16*FU
    height = 2097152, --32*FU
    activesound = sfx_statu2,
    flags = MF_SOLID|MF_SLIDEME|MF_PUSHABLE
}

states[S_EIGHTBALL] = {SPR_8BAL, 0, -1, nil, 0, 0, S_EIGHTBALL} -- S_RJETGLOOK1

addHook("MapThingSpawn", function(mobj, mapthing)
    if (mapthing.options & MTF_AMBUSH) then mobj.flags = mobj.flags & ~MF_PUSHABLE end
end, MT_EIGHTBALL)



--
-- ELEVATORS
--
freeslot("MT_EIGHTBALL_ELEVATOR", "MT_EIGHTBALL_ELEVATORBTN")

local ELEVATOR_RADIUS = 8388608 --128*FU

mobjinfo[MT_EIGHTBALL_ELEVATOR] = {
    --$Title Elevator hitbox (8-Ball Hotel)
    --$Arg0 Elevator ID
    radius = 8388608, --128*FU
    doomednum = 8171,
    spawnstate = S_INVISIBLE
}

mobjinfo[MT_EIGHTBALL_ELEVATORBTN] = {
    --$Title Elevator call button (8-Ball Hotel)
    --$Arg0 Elevator ID
    --$Arg1 Floor
    --Angled
    doomednum = 8172,
    spawnstate = S_INVISIBLE,
    radius = 2097152, --32*FU
    height = 4194304, --64*FU
    flags = 1
}



--
-- Elevator Operands
--
local ELEVATOR_CONFIRM = 0 --Do not execute next instructions until "Finished moving Doors/Lift" signal is recieved
local ELEVATOR_WAIT = 1 --Wait X tics
local ELEVATOR_OPEN = 2 --Open doors at floor
local ELEVATOR_CLOSE = 3 --Close doors at floor
local ELEVATOR_MOVE = 4 --Move to floor



local ELEVATORS = {}
ELEVATORS[0] = {stack = {}, floor = 0, doors = false, mo = nil}
ELEVATORS[1] = {stack = {}, floor = 0, doors = false, mo = nil}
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

--
-- Map Load
--
addHook("MapLoad", function(map)
    if (map ~= MAPNUM) then return end

    ELEVATORS = {}
    ELEVATORS[0] = {stack = {}, floor = 0, doors = false, mo = nil}
    ELEVATORS[1] = {stack = {}, floor = 0, doors = false, mo = nil}

    for p in players.iterate do
        p.busydoingtheliftbuttons = nil
    end
end)

local function E_OpenElevatorDoors(id, floor)
    sw(floor, {
        [0] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(214) --Elevator door
                    P_LinedefExecute(221) --Floor door
                end,
                [1] = function()
                    P_LinedefExecute(261) --Floor door
                    P_LinedefExecute(263) --Elevator door
                end
            })
        end,
        [1] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(223)
                    P_LinedefExecute(225)
                end,
                [1] = function()
                    P_LinedefExecute(265)
                    P_LinedefExecute(267)
                end
            })
        end,
        [2] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(228)
                    P_LinedefExecute(230)
                end,
                [1] = function()
                    P_LinedefExecute(271)
                    P_LinedefExecute(273)
                end
            })
        end,
        [3] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(233)
                    P_LinedefExecute(235)
                end,
                [1] = function()
                    P_LinedefExecute(276)
                    P_LinedefExecute(278)
                end
            })
        end,
        [4] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(238)
                    P_LinedefExecute(240)
                end,
                [1] = function()
                    P_LinedefExecute(281)
                    P_LinedefExecute(283)
                end
            })
        end
    })
end

local function E_CloseElevatorDoors(id, floor)
    sw(floor, {
        [0] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(215) --Elevator door
                    P_LinedefExecute(222) --Floor door
                end,
                [1] = function()
                    P_LinedefExecute(262) --Floor door
                    P_LinedefExecute(264) --Elevator door
                end
            })
        end,
        [1] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(224)
                    P_LinedefExecute(226)
                end,
                [1] = function()
                    P_LinedefExecute(266)
                    P_LinedefExecute(268)
                end
            })
        end,
        [2] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(229)
                    P_LinedefExecute(231)
                end,
                [1] = function()
                    P_LinedefExecute(272)
                    P_LinedefExecute(274)
                end
            })
        end,
        [3] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(234)
                    P_LinedefExecute(236)
                end,
                [1] = function()
                    P_LinedefExecute(277)
                    P_LinedefExecute(279)
                end
            })
        end,
        [4] = function()
            sw(id, {
                [0] = function()
                    P_LinedefExecute(239)
                    P_LinedefExecute(241)
                end,
                [1] = function()
                    P_LinedefExecute(282)
                    P_LinedefExecute(284)
                end
            })
        end
    })
end

local function E_MoveElevator(id, floor)
    sw(id, {
        [0] = function()
            sw(floor, {
                [0] = function()
                    P_LinedefExecute(213)
                end,
                [1] = function()
                    P_LinedefExecute(227)
                end,
                [2] = function()
                    P_LinedefExecute(232)
                end,
                [3] = function()
                    P_LinedefExecute(237)
                end,
                [4] = function()
                    P_LinedefExecute(242)
                end
            })
        end,
        [1] = function()
            sw(floor, {
                [0] = function()
                    P_LinedefExecute(255)
                end,
                [1] = function()
                    P_LinedefExecute(269)
                end,
                [2] = function()
                    P_LinedefExecute(270)
                end,
                [3] = function()
                    P_LinedefExecute(275)
                end,
                [4] = function()
                    P_LinedefExecute(280)
                end
            })
        end
    })
end

local function E_CallElevator(id, floor)
    if (ELEVATORS[id].floor ~= floor) then --If on another floor
        if (ELEVATORS[id].doors) then --Close doors if open
            table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_CLOSE, param = ELEVATORS[id].floor}) --Close doors where you currently are
        end
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_MOVE, param = floor}) --Move to specified floor
    end
    table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_OPEN, param = floor}) --Open the doors on that floor
    if (ELEVATORS[id].floor ~= floor) then
        table.insert(ELEVATORS[id].stack, {cmd = ELEVATOR_WAIT, param = 70}) --Wait 2 seconds before doing anything else
    end
end

--Elevator 0 has finished vertical movement
addHook("LinedefExecute", function()
    if (gamemap ~= MAPNUM) then return end

    if (ELEVATORS[0].stack[1].cmd == ELEVATOR_CONFIRM) then
        ELEVATORS[0].floor = ELEVATORS[0].stack[1].param
        --S_StartSound(ELEVATORS[0].mo, sfx_eleva3)
        table.remove(ELEVATORS[0].stack, 1)
    end
end,"EL_F_MOV0")

--Elevator 0 has finished door movement
addHook("LinedefExecute", function()
    if (gamemap ~= MAPNUM) then return end

    if (ELEVATORS[0].stack[1].cmd == ELEVATOR_CONFIRM) then
        ELEVATORS[0].doors = not ELEVATORS[0].doors
        table.remove(ELEVATORS[0].stack, 1)
    end
end,"EL_F_DOR0")

--Elevator 1 has finished vertical movement
addHook("LinedefExecute", function()
    if (gamemap ~= MAPNUM) then return end

    if (ELEVATORS[1].stack[1].cmd == ELEVATOR_CONFIRM) then
        ELEVATORS[1].floor = ELEVATORS[1].stack[1].param
        --S_StartSound(ELEVATORS[1].mo, sfx_eleva3)
        table.remove(ELEVATORS[1].stack, 1)
    end
end,"EL_F_MOV1")

--Elevator 1 has finished door movement
addHook("LinedefExecute", function()
    if (gamemap ~= MAPNUM) then return end

    if (ELEVATORS[1].stack[1].cmd == ELEVATOR_CONFIRM) then
        ELEVATORS[1].doors = not ELEVATORS[1].doors
        table.remove(ELEVATORS[1].stack, 1)
    end
end,"EL_F_DOR1")

--
-- MapThing Spawn
--
addHook("MapThingSpawn", function(mo, thing)
    mo.elevatorid = tonumber(thing.args[0]) or 0
    ELEVATORS[mo.elevatorid].mo = mo
end, MT_EIGHTBALL_ELEVATOR)

addHook("MapThingSpawn", function(mo, thing)
    mo.elevatorid = tonumber(thing.args[0]) or 0
    mo.floor = tonumber(thing.args[1]) or 0
end, MT_EIGHTBALL_ELEVATORBTN)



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
            if (up) and (not p.prevup) and (floor_select < 4) then
                floor_select = floor_select + 1
                S_StartSound(nil, sfx_menu1, p)
            end
            if (down) and (not p.prevdown) and (floor_select > 0) then
                floor_select = floor_select - 1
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
end, MT_EIGHTBALL_ELEVATOR)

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
end, MT_EIGHTBALL_ELEVATORBTN)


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
            v.drawString(160, 96, "4", V_YELLOWMAP)
            v.drawString(160, 104, "3", V_BLUEMAP)
            v.drawString(160, 112, "2", V_GREENMAP)
            v.drawString(160, 120, "1", V_REDMAP)
            v.drawString(160, 128, "P", V_INVERTMAP)
            v.draw(140, 128 - (floor_select*8), v.cachePatch("M_CURSOR"))
            v.drawString(160, 156, "Select the floor with\x87 FORWARD\x80 and\x87 BACKWARD\x80\nthen\x87 CUSTOM1\x80 to finish", V_ALLOWLOWERCASE|V_RETURN8, "center")
        end
    })
end, "game")


--
-- ELEVATOR CPU
--
addHook("ThinkFrame", function()
    if (gamemap ~= MAPNUM) then return end

    for id = 0, 1 do
        if (ELEVATORS[id].stack[1]) then
            sw(ELEVATORS[id].stack[1].cmd, {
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
                        --S_StartSound(ELEVATORS[id].mo, sfx_doorb1)
                        ELEVATORS[id].stack[1].cmd = ELEVATOR_CONFIRM
                    end
                end,
                [ELEVATOR_CLOSE] = function() --Close doors
                    if (ELEVATORS[id].doors) then --If doors open
                        E_CloseElevatorDoors(id, ELEVATORS[id].stack[1].param)
                        --S_StartSound(ELEVATORS[id].mo, sfx_doora1)
                        ELEVATORS[id].stack[1].cmd = ELEVATOR_CONFIRM
                    else
                        table.remove(ELEVATORS[id].stack, 1) --Ignore
                    end
                end,
                [ELEVATOR_MOVE] = function() --Move to floor
                    E_MoveElevator(id, ELEVATORS[id].stack[1].param)
                    --S_StartSound(ELEVATORS[id].mo, sfx_eleva1)
                    ELEVATORS[id].stack[1].cmd = ELEVATOR_CONFIRM
                end
            })
        end
    end
end)



--
-- DEBUG
--
-- COM_AddCommand("elevatorcmd", function(p, i, c, p)
--     table.insert(ELEVATORS[tonumber(i) or 0].stack, {cmd = tonumber(c) or ELEVATOR_WAIT, param = tonumber(p) or 0})
-- end)
-- hud.add(function(v)
--     for id = 0, 1 do
--         for i = 1, #ELEVATORS[id].stack do
--             if (ELEVATORS[id].stack[i].cmd == ELEVATOR_CONFIRM) then v.drawString(id * 48, i * 8, "CNF "+ ELEVATORS[id].stack[i].param)
--             elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_WAIT) then v.drawString(id * 48, i * 8, "TIM "+ ELEVATORS[id].stack[i].param)
--             elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_OPEN) then v.drawString(id * 48, i * 8, "OPN "+ ELEVATORS[id].stack[i].param)
--             elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_CLOSE) then v.drawString(id * 48, i * 8, "CLS "+ ELEVATORS[id].stack[i].param)
--             elseif (ELEVATORS[id].stack[i].cmd == ELEVATOR_MOVE) then v.drawString(id * 48, i * 8, "MOV "+ ELEVATORS[id].stack[i].param)
--             end
--         end
--     end
-- end)
