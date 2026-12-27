-- Places in space: a point and a turn (quaternion). `mul` puts one inside another, `mix` goes from one to the other.

Frame = {}

local sin, cos, sqrt, rad = math.sin, math.cos, math.sqrt, math.rad

local function turn(a, b)
    return a[4] * b[1] + a[1] * b[4] + a[2] * b[3] - a[3] * b[2],
        a[4] * b[2] - a[1] * b[3] + a[2] * b[4] + a[3] * b[1],
        a[4] * b[3] + a[1] * b[2] - a[2] * b[1] + a[3] * b[4],
        a[4] * b[4] - a[1] * b[1] - a[2] * b[2] - a[3] * b[3]
end

local function rotate(q, x, y, z)
    local tx, ty, tz = 2 * (q[2] * z - q[3] * y), 2 * (q[3] * x - q[1] * z), 2 * (q[1] * y - q[2] * x)
    return x + q[4] * tx + q[2] * tz - q[3] * ty, y + q[4] * ty + q[3] * tx - q[1] * tz, z + q[4] * tz + q[1] * ty - q[2] * tx
end

-- A place at x, y, z, turned around X first, then Y, then Z (degrees).
function Frame.at(x, y, z, rx, ry, rz)
    local a, b, c = rad(rx or 0) / 2, rad(ry or 0) / 2, rad(rz or 0) / 2
    local q = { sin(a), 0, 0, cos(a) }
    if ry and ry ~= 0 then q = { turn({ 0, sin(b), 0, cos(b) }, q) } end
    if rz and rz ~= 0 then q = { turn({ 0, 0, sin(c), cos(c) }, q) } end
    return { x = x, y = y, z = z, q = q }
end

function Frame.mul(a, b)
    local x, y, z = rotate(a.q, b.x, b.y, b.z)
    return { x = a.x + x, y = a.y + y, z = a.z + z, q = { turn(a.q, b.q) } }
end

-- The directions right, forward and up of a place.
function Frame.axes(f)
    local rx, ry, rz = rotate(f.q, 1, 0, 0)
    local fx, fy, fz = rotate(f.q, 0, 1, 0)
    local ux, uy, uz = rotate(f.q, 0, 0, 1)
    return rx, ry, rz, fx, fy, fz, ux, uy, uz
end

function Frame.mix(a, b, t)
    local p, q = a.q, b.q
    local dot = p[1] * q[1] + p[2] * q[2] + p[3] * q[3] + p[4] * q[4]
    local s, w = 1 - t, dot < 0 and -t or t
    if math.abs(dot) < 0.9995 then
        local angle = math.acos(math.min(1, math.abs(dot)))
        local over = sin(angle)
        s, w = sin(s * angle) / over, (dot < 0 and -1 or 1) * sin(t * angle) / over
    end
    local r = { p[1] * s + q[1] * w, p[2] * s + q[2] * w, p[3] * s + q[3] * w, p[4] * s + q[4] * w }
    local n = sqrt(r[1] * r[1] + r[2] * r[2] + r[3] * r[3] + r[4] * r[4])
    for i = 1, 4 do r[i] = r[i] / n end
    return { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t, z = a.z + (b.z - a.z) * t, q = r }
end

-- Where a line from `x, y, z` in the direction `dx, dy, dz` meets the flat face of a place: sideways, along and the distance.
function Frame.hit(f, x, y, z, dx, dy, dz)
    local rx, ry, rz, fx, fy, fz, ux, uy, uz = Frame.axes(f)
    local down = dx * ux + dy * uy + dz * uz
    if math.abs(down) < 1e-6 then return end
    local t = ((f.x - x) * ux + (f.y - y) * uy + (f.z - z) * uz) / down
    if t <= 0 then return end
    local px, py, pz = x + dx * t - f.x, y + dy * t - f.y, z + dz * t - f.z
    return px * rx + py * ry + pz * rz, px * fx + py * fy + pz * fz, t
end

-- ── How movements start and end ──────────────────────────────────────────────

Ease = {}
function Ease.soft(t) return t * t * (3 - 2 * t) end
function Ease.out(t) return 1 - (1 - t) ^ 3 end
function Ease.into(t) return t * t * t end
function Ease.back(t)
    local s = t - 1
    return 1 + 2.7 * s * s * s + 1.7 * s * s
end