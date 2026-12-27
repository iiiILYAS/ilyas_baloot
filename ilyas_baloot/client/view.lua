-- The eyes of the player at the table.

View = { f = nil, lower = 0.0 } -- f: where the camera is; lower: how far the own cards are put down (0..1)

local cam
local now, goal                 -- { x, y, z, tx, ty, tz, fov }
local shake, sway = 0.0, 0.0
local lookX, lookY = 0.0, 0.0
local orbit
View.mode = 'seat'

local KEYS = { 'x', 'y', 'z', 'tx', 'ty', 'tz', 'fov' }

local function spot(set, seat, x, y, z, tx, ty, tz, fov)
    local a, b = Sets.from(set, seat, x, y, z), Sets.from(set, seat, tx, ty, tz)
    return { x = a.x, y = a.y, z = a.z, tx = b.x, ty = b.y, tz = b.z, fov = fov }
end

local MODES = {
    seat = function(set, seat) return spot(set, seat, 0, -1.10, 1.06, 0, 0.10, 0.385, 48.0) end,
    top = function(set, seat) return spot(set, seat, 0, -0.42, 1.25, 0, -0.02, 0.24, 46.0) end,
    side = function(set, seat) return spot(set, seat, 1.55, -1.75, 1.15, -0.10, -0.32, 0.38, 46.0) end,
    paper = function(set, seat) return spot(set, seat, 0.245, -0.44, 0.62, 0.255, -0.232, 0.26, 40.0) end,
}

function View.start(set, seat)
    View.set, View.seat, View.mode, orbit = set, seat, 'seat', nil
    goal = MODES.seat(set, seat)
    now = {}
    for _, key in ipairs(KEYS) do now[key] = goal[key] end
    cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', now.x, now.y, now.z, 0.0, 0.0, 0.0, now.fov, false, 2)
    SetCamNearClip(cam, 0.05)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 900, true, true)
end

function View.stop(fast)
    if not cam then return end
    RenderScriptCams(false, not fast, 600, true, true)
    DestroyCam(cam, false)
    cam, View.f, View.set, orbit = nil, nil, nil, nil
end

function View.go(mode)
    if not cam or not MODES[mode] then return end
    View.mode, orbit = mode, nil
    goal = MODES[mode](View.set, View.seat)
end

-- True when the camera is away from the head: then the own body can be seen, with the cards in its hands.
function View.outside() return View.lower > 0.7 end

-- A slow turn around the table for the big moments, in front of the faces and not through them.
function View.orbit(time, seat)
    if not cam then return end
    orbit = { start = GetGameTimer(), time = time, seat = seat or View.seat }
    SetTimeout(time, function() if orbit then View.go('seat') end end)
end

function View.shake(power) shake = math.max(shake, power) end

-- mx, my: the mouse from -1 to 1. `free`: the right button is held, look around.
function View.update(dt, mx, my, free)
    if not cam then return end
    if orbit then
        local t = math.min(1.0, (GetGameTimer() - orbit.start) / orbit.time)
        local angle = math.rad(-70 + 200 * t)
        local center = Sets.from(View.set, orbit.seat, math.sin(angle) * 0.70, -math.cos(angle) * 0.70, 1.00 + 0.25 * math.sin(t * math.pi))
        local middle = Sets.from(View.set, orbit.seat, 0, 0, 0.30)
        goal = { x = center.x, y = center.y, z = center.z, tx = middle.x, ty = middle.y, tz = middle.z, fov = 50.0 }
    end
    local step = 1.0 - math.exp(-dt * (orbit and 3.0 or 6.5))
    for _, key in ipairs(KEYS) do now[key] = now[key] + (goal[key] - now[key]) * step end
    local wide = free and 32.0 or 2.2
    lookX, lookY = lookX + (mx * wide - lookX) * step, lookY + (my * wide * 0.6 - lookY) * step
    sway = sway + dt
    shake = shake * math.exp(-dt * 7.5)

    local dx, dy, dz = now.tx - now.x, now.ty - now.y, now.tz - now.z
    local pitch = math.deg(math.atan(dz, math.sqrt(dx * dx + dy * dy))) - lookY + math.sin(sway * 0.7) * 0.10
    local yaw = math.deg(math.atan(-dx, dy)) - lookX + math.sin(sway * 0.45) * 0.14
    local jump = math.sin(sway * 74) * shake
    pitch, yaw = pitch + jump * 1.1, yaw + math.cos(sway * 61) * shake * 0.6
    local roll = math.sin(sway * 53) * shake * 0.7
    SetCamCoord(cam, now.x, now.y, now.z + jump * 0.004)
    SetCamRot(cam, pitch + 0.0, roll + 0.0, yaw + 0.0, 2)
    SetCamFov(cam, now.fov + 0.0)
    View.fov = now.fov
    View.f = Frame.at(now.x, now.y, now.z, pitch, 0, yaw)

    local lower = (View.mode == 'seat' or View.mode == 'top') and not orbit and 0.0 or 1.0
    View.lower = View.lower + (lower - View.lower) * step
end

-- The line from the eye through the mouse.
function View.ray(mx, my)
    local f = View.f
    local up = math.tan(math.rad(View.fov) / 2)
    local side = up * GetAspectRatio(false)
    local rx, ry, rz, fx, fy, fz, ux, uy, uz = Frame.axes(f)
    local a, b = mx * side, -my * up
    return f.x, f.y, f.z, fx + rx * a + ux * b, fy + ry * a + uy * b, fz + rz * a + uz * b
end

-- Where card `i` of `n` is held: a fan in front of the eyes. `raise` lifts it, `close` brings it nearer.
function View.hold(i, n, raise, close)
    local step = math.min(5.6, 40 / math.max(n, 1))
    local angle = (i - (n + 1) / 2) * step
    local f = Frame.mul(View.f, Frame.at(0, 0, 0, 90))
    f = Frame.mul(f, Frame.at(0, -0.508 - 0.30 * View.lower, -0.385 + (close or 0), -14))
    f = Frame.mul(f, Frame.at(0, 0, 0, 0, 0, -angle))
    return Frame.mul(f, Frame.at(0, 0.345 + (raise or 0), i * 0.0013))
end