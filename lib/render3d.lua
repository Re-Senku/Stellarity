-- render3d --

Stellarity = Stellarity or {}

local R3D = {}
Stellarity.R3D = R3D

local sin, cos, rad, sqrt, max = math.sin, math.cos, math.rad, math.sqrt, math.max

local function identity()
    return { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
end

local function mul(out, a, b)
    local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 =
        a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]
    local b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12 =
        b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12]
    out[1] = a1 * b1 + a2 * b5 + a3 * b9
    out[2] = a1 * b2 + a2 * b6 + a3 * b10
    out[3] = a1 * b3 + a2 * b7 + a3 * b11
    out[4] = a1 * b4 + a2 * b8 + a3 * b12 + a4
    out[5] = a5 * b1 + a6 * b5 + a7 * b9
    out[6] = a5 * b2 + a6 * b6 + a7 * b10
    out[7] = a5 * b3 + a6 * b7 + a7 * b11
    out[8] = a5 * b4 + a6 * b8 + a7 * b12 + a8
    out[9] = a9 * b1 + a10 * b5 + a11 * b9
    out[10] = a9 * b2 + a10 * b6 + a11 * b10
    out[11] = a9 * b3 + a10 * b7 + a11 * b11
    out[12] = a9 * b4 + a10 * b8 + a11 * b12 + a12
    return out
end

local function set_rotation(m, rx, ry, rz)
    local cx, sx = cos(rad(rx)), sin(rad(rx))
    local cy, sy = cos(rad(ry)), sin(rad(ry))
    local cz, sz = cos(rad(rz)), sin(rad(rz))
    m[1] = cz * cy
    m[2] = cz * sy * sx - sz * cx
    m[3] = cz * sy * cx + sz * sx
    m[5] = sz * cy
    m[6] = sz * sy * sx + cz * cx
    m[7] = sz * sy * cx - cz * sx
    m[9] = -sy
    m[10] = cy * sx
    m[11] = cy * cx
    m[4], m[8], m[12] = 0, 0, 0
    return m
end

local function set_pivot_rotation(m, px, py, pz, rx, ry, rz, tx, ty, tz)
    set_rotation(m, rx, ry, rz)
    m[4] = px - (m[1] * px + m[2] * py + m[3] * pz) + (tx or 0)
    m[8] = py - (m[5] * px + m[6] * py + m[7] * pz) + (ty or 0)
    m[12] = pz - (m[9] * px + m[10] * py + m[11] * pz) + (tz or 0)
    return m
end

local FACES = {
    { name = "north", c = { 7, 3, 1, 5 }, n = { 0, 0, -1 } },
    { name = "east", c = { 8, 7, 5, 6 }, n = { 1, 0, 0 } },
    { name = "south", c = { 4, 8, 6, 2 }, n = { 0, 0, 1 } },
    { name = "west", c = { 3, 4, 2, 1 }, n = { -1, 0, 0 } },
    { name = "up", c = { 3, 7, 8, 4 }, n = { 0, 1, 0 } },
    { name = "down", c = { 5, 1, 2, 6 }, n = { 0, -1, 0 } },
}

local LIGHT = { -0.40, -0.60, -0.69 }
do
    local len = sqrt(LIGHT[1] ^ 2 + LIGHT[2] ^ 2 + LIGHT[3] ^ 2)
    for i = 1, 3 do
        LIGHT[i] = LIGHT[i] / len
    end
end
local AMBIENT = 0.62

-- Instance
local Inst = {}
Inst.__index = Inst

function R3D.new(def, opts)
    opts = opts or {}
    local self = setmetatable({}, Inst)
    self.def = def
    self.tex_w, self.tex_h = def.tex_w, def.tex_h
    self.yaw = opts.yaw or 0
    self.center_y = opts.center_y or 17
    self.size = opts.size or 256
    self.fit = opts.fit or 38
    self.light = opts.light ~= false

    -- bone
    self.bones, self.bone_by_name = {}, {}
    for i, b in ipairs(def.bones) do
        local bone = {
            parent = b.parent,
            pivot = b.pivot,
            rot = b.rot,
            m = identity(),
            add = { 0, 0, 0, 0, 0, 0 },
            bias = 0,
            hidden = false,
        }
        self.bones[i] = bone
        self.bone_by_name[b.name] = bone
    end

    self.cubes = {}
    for i, c in ipairs(def.cubes) do
        local cube = {
            bone = c.bone,
            bias = c.bias or 0,
            stick = c.stick,
            layer = c.layer or 0,
            anchor = c.anchor,
            m = identity(),
            local_m = identity(),
            corners = {},
            view = {},
            faces = {},
        }
        local o, r = c.origin, c.rot
        if r[1] ~= 0 or r[2] ~= 0 or r[3] ~= 0 then
            set_pivot_rotation(cube.local_m, o[1], o[2], o[3], r[1], r[2], r[3])
        end
        local f, t = c.from, c.to
        for xi = 0, 1 do
            for yi = 0, 1 do
                for zi = 0, 1 do
                    cube.corners[#cube.corners + 1] = {
                        xi == 1 and t[1] or f[1],
                        yi == 1 and t[2] or f[2],
                        zi == 1 and t[3] or f[3],
                    }
                    cube.view[#cube.view + 1] = { 0, 0, 0 }
                end
            end
        end
        for fi, face in ipairs(FACES) do
            local uv = c.uv[fi]
            if uv then
                local tw, th = def.tex_w, def.tex_h
                cube.faces[#cube.faces + 1] = {
                    def = face,
                    u1 = uv[1] / tw,
                    v1 = uv[2] / th,
                    u2 = uv[3] / tw,
                    v2 = uv[4] / th,
                    key = 0,
                    shade = 1,
                    nx = 0,
                    ny = 0,
                    nz = 0,
                }
            end
        end
        self.cubes[i] = cube
    end

    self.view = identity()
    self.sorted = {}
    self.pool = {}
    self.verts = {}
    self.count = 0
    self.max_verts = #def.cubes * 6 * 6
    return self
end

function Inst:set_bone(name, rx, ry, rz, tx, ty, tz)
    local bone = self.bone_by_name[name]
    if not bone then
        return
    end
    local a = bone.add
    a[1], a[2], a[3], a[4], a[5], a[6] = rx or 0, ry or 0, rz or 0, tx or 0, ty or 0, tz or 0
end

function Inst:set_bias(name, v)
    local bone = self.bone_by_name[name]
    if bone then
        bone.bias = v or 0
    end
end

function Inst:set_visible(name, visible)
    local bone = self.bone_by_name[name]
    if bone then
        bone.hidden = not visible
    end
end

function R3D.add_wave_arm(def, side)
    side = side or 1
    local arms
    for i, b in ipairs(def.bones) do
        if b.name == "arms" then
            arms = i
        end
    end
    if not arms then
        return def
    end
    local copy = {}
    for k, v in pairs(def) do
        copy[k] = v
    end
    copy.bones = {}
    for i, b in ipairs(def.bones) do
        copy.bones[i] = b
    end
    copy.bones[#copy.bones + 1] = { name = "wave", parent = arms, pivot = { side * 6, 22, -1 }, rot = { 0, 0, 0 } }
    local wave_idx = #copy.bones
    copy.cubes = {}
    for i, c in ipairs(def.cubes) do
        local nc = c
        if c.bone == arms and ((side > 0 and c.from[1] >= 3.9) or (side < 0 and c.to[1] <= -3.9)) then
            nc = {}
            for k, v in pairs(c) do
                nc[k] = v
            end
            nc.bone = wave_idx
        end
        copy.cubes[i] = nc
    end
    return copy
end

R3D.LOOK_YAW, R3D.LOOK_PITCH = 14, 8
R3D.WAVE_RAISE, R3D.WAVE_SWING, R3D.WAVE_OUT = -105, 22, -35

function Inst:idle(t, lx, ly, wave, wt, hp, hy, hr)
    local breathe = sin(t * 2.2)
    local looking = lx ~= nil
    self:set_bone("body", 0, 0, 0, 0, breathe * 0.25, 0)
    self:set_bone(
        "head",
        sin(t * 1.3) * 1.5 + breathe * 0.8 - (ly or 0) * R3D.LOOK_PITCH + (hp or 0),
        sin(t * 0.7) * (looking and 3 or 9) + (lx or 0) * R3D.LOOK_YAW + (hy or 0),
        sin(t * 0.9) * 1.2 + (hr or 0),
        0,
        0,
        0
    )
    self:set_bone("arms", sin(t * 2.2 + 0.6) * 1.8, 0, 0, 0, 0, 0)
    self:set_bone("nose", 0, 0, sin(t * 5.1) * 2.5, 0, 0, 0)
    local p = wave or 0
    if p <= 0.0001 then
        self:set_bone("wave", 0, 0, 0, 0, 0, 0)
        self:set_bias("wave", 0)
    else
        local out = p ^ 0.6
        self:set_bone(
            "wave",
            -p * R3D.WAVE_RAISE,
            0,
            out * R3D.WAVE_OUT + p * sin((wt or 0) * 13) * R3D.WAVE_SWING,
            0,
            0,
            0
        )
        self:set_bias("wave", p * 5)
    end
end

function Inst:build()
    local bones, cubes = self.bones, self.cubes

    local k = self.size / self.fit
    local half = self.size / 2
    local yaw = self.yaw
    local v = self.view
    do
        local cy, sy = cos(rad(yaw)), sin(rad(yaw))
        v[1], v[2], v[3], v[4] = -cy * k, 0, -sy * k, half
        v[5], v[6], v[7], v[8] = 0, -k, 0, half + self.center_y * k
        v[9], v[10], v[11], v[12] = -sy, 0, cy, 0
    end

    local tmp = identity()
    for i, bone in ipairs(bones) do
        local a = bone.add
        local pv, r = bone.pivot, bone.rot
        set_pivot_rotation(tmp, pv[1], pv[2], pv[3], r[1] + a[1], r[2] + a[2], r[3] + a[3], a[4], a[5], a[6])
        if bone.parent > 0 then
            mul(bone.m, bones[bone.parent].m, tmp)
        else
            for j = 1, 12 do
                bone.m[j] = tmp[j]
            end
        end
    end

    local anchor_key
    local n, sorted = 0, self.sorted
    local lx, ly, lz = LIGHT[1], LIGHT[2], LIGHT[3]
    local m2 = identity()
    for _, cube in ipairs(cubes) do
        local cbone = cube.bone > 0 and bones[cube.bone] or nil
        if not (cbone and cbone.hidden) then
            local bm = cbone and cbone.m or nil
            if bm then
                mul(m2, bm, cube.local_m)
            else
                for j = 1, 12 do
                    m2[j] = cube.local_m[j]
                end
            end
            local m = mul(cube.m, v, m2)
            local m1, m2_, m3, m4, m5, m6, m7, m8, m9, m10, m11, m12 =
                m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9], m[10], m[11], m[12]
            for i = 1, 8 do
                local c, o = cube.corners[i], cube.view[i]
                local x, y, z = c[1], c[2], c[3]
                o[1] = m1 * x + m2_ * y + m3 * z + m4
                o[2] = m5 * x + m6 * y + m7 * z + m8
                o[3] = m9 * x + m10 * y + m11 * z + m12
            end
            local inv = 1 / k
            for _, face in ipairs(cube.faces) do
                local nl = face.def.n
                local nx = (m1 * nl[1] + m2_ * nl[2] + m3 * nl[3]) * inv
                local ny = (m5 * nl[1] + m6 * nl[2] + m7 * nl[3]) * inv
                local nz = (m9 * nl[1] + m10 * nl[2] + m11 * nl[3]) * inv
                if nz < -0.0001 then
                    local c = face.def.c
                    local depth = (cube.view[c[1]][3] + cube.view[c[2]][3] + cube.view[c[3]][3] + cube.view[c[4]][3])
                        * 0.25
                    face.key = depth - (cube.bias + (cbone and cbone.bias or 0)) * k
                    if cube.anchor and face.def.name == "north" then
                        anchor_key = depth
                    end
                    if cube.stick and anchor_key then
                        face.key = anchor_key - cube.layer * 0.01
                    end
                    face.cube = cube
                    face.shade = self.light and (AMBIENT + (1 - AMBIENT) * max(0, nx * lx + ny * ly + nz * lz)) or 1
                    n = n + 1
                    sorted[n] = face
                end
            end
        end
    end
    for i = #sorted, n + 1, -1 do
        sorted[i] = nil
    end
    table.sort(sorted, function(a, b)
        return a.key > b.key
    end)

    local pool, verts = self.pool, self.verts
    local count = 0
    local function push(p, u, vv, s)
        count = count + 1
        local vert = pool[count]
        if not vert then
            vert = { 0, 0, 0, 0, 1, 1, 1, 1 }
            pool[count] = vert
        end
        vert[1], vert[2], vert[3], vert[4] = p[1], p[2], u, vv
        vert[5], vert[6], vert[7] = s, s, s
        verts[count] = vert
    end
    for i = 1, n do
        local face = sorted[i]
        local view, c = face.cube.view, face.def.c
        local tl, tr, br, bl = view[c[1]], view[c[2]], view[c[3]], view[c[4]]
        local u1, v1, u2, v2, s = face.u1, face.v1, face.u2, face.v2, face.shade
        push(tl, u1, v1, s)
        push(tr, u2, v1, s)
        push(br, u2, v2, s)
        push(tl, u1, v1, s)
        push(br, u2, v2, s)
        push(bl, u1, v2, s)
    end
    for i = #verts, count + 1, -1 do
        verts[i] = nil
    end
    self.count = count
    return count
end

-- Love --
local FORMAT = {
    { "VertexPosition", "float", 2 },
    { "VertexTexCoord", "float", 2 },
    { "VertexColor", "byte", 4 },
}

function Inst:init_gpu(image, msaa)
    self.image = image
    image:setFilter("nearest", "nearest")
    self.mesh = love.graphics.newMesh(FORMAT, self.max_verts, "triangles", "stream")
    self.mesh:setTexture(image)
    if msaa and msaa > 0 then
        local ok, canvas = pcall(love.graphics.newCanvas, self.size, self.size, { msaa = msaa })
        if ok then
            self.canvas = canvas
            canvas:setFilter("linear", "linear")
        end
    end
    return self
end

function Inst:draw(x, y, scale, alpha)
    if not self.mesh then
        return
    end
    local count = self:build()
    if count == 0 then
        return
    end
    self.mesh:setVertices(self.verts)
    self.mesh:setDrawRange(1, count)
    scale = scale or 1
    local _ok, prev_canvas = pcall(love.graphics.getCanvas)
    if not _ok then
        prev_canvas = nil
    end
    local r, g, b, a = love.graphics.getColor()
    if self.canvas then
        love.graphics.push("all")
        love.graphics.setCanvas({ self.canvas, stencil = true })
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(self.mesh, 0, 0)
        love.graphics.pop()
        love.graphics.setCanvas(prev_canvas)
        love.graphics.setBlendMode("alpha", "premultiplied")
        love.graphics.setColor(1, 1, 1, alpha or 1)
        local half = self.size / 2
        love.graphics.draw(self.canvas, x - half * scale, y - half * scale, 0, scale, scale)
        love.graphics.setBlendMode("alpha")
    else
        love.graphics.setColor(1, 1, 1, alpha or 1)
        local half = self.size / 2
        love.graphics.draw(self.mesh, x - half * scale, y - half * scale, 0, scale, scale)
    end
    love.graphics.setColor(r, g, b, a)
end

R3D.Inst = Inst
R3D._mul, R3D._set_rotation, R3D._set_pivot_rotation, R3D._identity = mul, set_rotation, set_pivot_rotation, identity
return R3D
