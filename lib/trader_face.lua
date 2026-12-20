Stellarity = Stellarity or {}

local Face = {}
Stellarity.TraderFace = Face

local HEAD = 2
local Z0, Z1 = -4.06, -4.02
local SW = { skin = 0, skin2 = 1, brow = 2, white = 3, pupil = 4, mouth = 5, line = 6, bridge = 7 }
local PX, PY = 100, 60

local function swatch_uv(i)
    local u = PX + i
    return { u + 0.25, PY + 0.25, u + 0.75, PY + 0.75 }
end

local function box(bone, cx, cy, w, h, sw, layer)
    local uv = swatch_uv(SW[sw])
    return {
        bone = bone,
        name = "face",
        stick = true,
        layer = layer or 1,
        from = { cx - w / 2, cy - h / 2, Z0 },
        to = { cx + w / 2, cy + h / 2, Z1 },
        origin = { 0, 0, 0 },
        rot = { 0, 0, 0 },
        uv = { uv, uv, uv, uv, uv, uv },
    }
end

local PARTS = {
    { "cover_l", 2.0, 27.5, 2.1, 1.1, "skin", 1 },
    { "cover_r", -2.0, 27.5, 2.1, 1.1, "skin", 1 },
    { "white_l", 2.0, 27.5, 2.1, 1.1, "white", 2 },
    { "white_r", -2.0, 27.5, 2.1, 1.1, "white", 2 },
    { "wide_l", 2.0, 27.6, 2.5, 1.8, "white", 2 },
    { "wide_r", -2.0, 27.6, 2.5, 1.8, "white", 2 },
    { "lid_l", 2.0, 28.0, 2.1, 1.0, "skin", 3 },
    { "lid_r", -2.0, 28.0, 2.1, 1.0, "skin", 3 },
    { "pupil_l", 2.0, 27.5, 1.0, 1.0, "pupil", 4 },
    { "pupil_r", -2.0, 27.5, 1.0, 1.0, "pupil", 4 },
    { "arc_la", 2.5, 27.5, 1.1, 0.4, "line", 4 },
    { "arc_lb", 1.5, 27.5, 1.1, 0.4, "line", 4 },
    { "arc_ra", -1.5, 27.5, 1.1, 0.4, "line", 4 },
    { "arc_rb", -2.5, 27.5, 1.1, 0.4, "line", 4 },
    { "brow_l", 1.5, 28.4, 2.8, 0.9, "brow", 5 },
    { "brow_r", -1.5, 28.4, 2.8, 0.9, "brow", 5 },
    { "mcover", 0, 25.5, 5.0, 1.2, "skin2", 1 },
    { "mouth_c", 0, 25.3, 2.2, 0.5, "mouth", 2 },
    { "mouth_l", 1.7, 25.5, 1.0, 0.5, "mouth", 2 },
    { "mouth_r", -1.7, 25.5, 1.0, 0.5, "mouth", 2 },
}

function Face.extend(def)
    local copy = {}
    for k, v in pairs(def) do
        copy[k] = v
    end
    copy.bones, copy.cubes = {}, {}
    for i, b in ipairs(def.bones) do
        copy.bones[i] = b
    end
    for i, c in ipairs(def.cubes) do
        if c.name == "head" and c.bone == HEAD then
            local a = {}
            for k, v in pairs(c) do
                a[k] = v
            end
            a.anchor = true
            c = a
        end
        copy.cubes[i] = c
    end
    for _, p in ipairs(PARTS) do
        copy.bones[#copy.bones + 1] = { name = p[1], parent = HEAD, pivot = { p[2], p[3], Z0 }, rot = { 0, 0, 0 } }
        copy.cubes[#copy.cubes + 1] = box(#copy.bones, p[2], p[3], p[4], p[5], p[6], p[7])
    end
    return copy
end

local NEUTRAL = {
    brow_y = 0,
    brow_rot = 0,
    brow_l_y = 0,
    brow_r_y = 0,
    lid_l = 0,
    lid_r = 0,
    squint_l = 0,
    squint_r = 0,
    wide = 0,
    look = 0,
    smile = 0,
    open = 0,
    nod = 0,
    turn = 0,
    tilt = 0,
}
Face.NEUTRAL = NEUTRAL

local function X(t)
    local r = {}
    for k, v in pairs(NEUTRAL) do
        r[k] = v
    end
    for k, v in pairs(t) do
        r[k] = v
    end
    return r
end

Face.EXPR = {
    neutral = X({}),
    happy = X({ squint_l = 1, squint_r = 1, smile = 1, nod = 5 }),
    pleased = X({ lid_l = 0.3, lid_r = 0.3, smile = 0.8, nod = 4, tilt = 3 }),
    excited = X({ wide = 1, smile = 1, nod = -3 }),
    surprised = X({ wide = 1, open = 1, brow_y = 0.05, nod = -4 }),
    sly = X({ lid_l = 0.55, lid_r = 0.55, smile = 0.7, brow_rot = 10, brow_y = -0.3, look = 1, tilt = -5, turn = 6 }),
    thinking = X({ look = -1, brow_l_y = 0.05, brow_r_y = -0.35, smile = -0.1, tilt = 6, turn = -5, nod = -3 }),
    worried = X({ brow_rot = -14, brow_y = 0, wide = 0, smile = -0.6, nod = 3 }),
    annoyed = X({ lid_l = 0.5, lid_r = 0.5, brow_rot = 16, brow_y = -0.45, smile = -0.8, nod = 4 }),
    wink = X({ squint_l = 1, smile = 1, brow_l_y = 0, tilt = -6, nod = 2 }),
}

function Face.mix(a, b, k)
    local r = {}
    for key in pairs(NEUTRAL) do
        local av, bv = a[key] or 0, b[key] or 0
        r[key] = av + (bv - av) * k
    end
    return r
end

local function show(inst, name, v)
    inst:set_visible(name, v)
end

local function place(inst, name, tx, ty, rz)
    inst:set_bone(name, 0, 0, rz or 0, tx or 0, ty or 0, 0)
end

function Face.apply(inst, f, blink)
    local lid_l = math.max(f.lid_l, blink or 0)
    local lid_r = math.max(f.lid_r, blink or 0)
    local sq_l, sq_r = f.squint_l, f.squint_r

    local by = f.brow_y
    show(inst, "brow_l", true)
    show(inst, "brow_r", true)
    place(inst, "brow_l", 0, by + f.brow_l_y, f.brow_rot)
    place(inst, "brow_r", 0, by + f.brow_r_y, -f.brow_rot)

    local wide = f.wide > 0.5
    local gaze = (not wide) and math.abs(f.look) > 0.05
    for _, s in ipairs({ "l", "r" }) do
        local sq = s == "l" and sq_l or sq_r
        local lid = s == "l" and lid_l or lid_r
        local sign = s == "l" and 1 or -1
        local closed = sq > 0.5 or lid > 0.92
        local gz = (gaze or wide) and not closed
        show(inst, "cover_" .. s, closed or gz)
        show(inst, "arc_" .. s .. "a", sq > 0.5)
        show(inst, "arc_" .. s .. "b", sq > 0.5)
        show(inst, "white_" .. s, gz and not wide)
        show(inst, "wide_" .. s, gz and wide)
        show(inst, "pupil_" .. s, gz)
        show(inst, "lid_" .. s, (not closed) and not wide and lid > 0.05)
        if sq > 0.5 then
            inst:set_bone("arc_" .. s .. "a", 0, 0, sign * -25, 0, 0.25, 0)
            inst:set_bone("arc_" .. s .. "b", 0, 0, sign * 25, 0, 0.25, 0)
        end
        if gz then
            inst:set_bone("pupil_" .. s, 0, 0, 0, wide and 0 or f.look * 0.5, wide and 0.1 or 0, 0)
        end
        if (not closed) and not wide and lid > 0.05 then
            inst:set_bone("lid_" .. s, 0, 0, 0, 0, 0.5 - lid, 0)
        end
    end

    local sm = f.smile
    local show_mouth = math.abs(sm) > 0.15 or f.open > 0.1
    show(inst, "mcover", show_mouth)
    show(inst, "mouth_c", show_mouth and f.open <= 0.5)
    show(inst, "mouth_l", show_mouth and f.open <= 0.5)
    show(inst, "mouth_r", show_mouth and f.open <= 0.5)
    if show_mouth and f.open > 0.5 then
        show(inst, "mouth_c", true)
        inst:set_bone("mouth_c", 0, 0, 0, 0, -0.2, 0)
    elseif show_mouth then
        inst:set_bone("mouth_c", 0, 0, 0, 0, 0, 0)
        inst:set_bone("mouth_l", 0, 0, 0, 0, sm * 0.7, 0)
        inst:set_bone("mouth_r", 0, 0, 0, 0, sm * 0.7, 0)
    end
    return f.nod, f.turn, f.tilt
end

return Face
