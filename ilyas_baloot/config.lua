Config = {}

-- 'ar' or 'en' (texts are in locales.lua)
Config.Lang = 'ar'

-- The options of the target (Sit down, Pick up the table): 'en' or 'ar'
Config.TargetLang = 'en'

-- ── The table ────────────────────────────────────────────────────────────────

-- The item that puts a table down. How to add it: install/items.md
Config.Item = 'baloot_table'

-- How many tables one player can have in the world. He gets the item back when he picks it up.
Config.TablesEach = 1

-- Staff with this permission can pick up every table. Admins that may use all commands already have it.
Config.Admin = 'command.baloot'

-- Only for servers without an inventory: a command for staff that puts a table down, like 'baloot'
Config.Command = false

-- Tables that are always there, nobody can pick them up: vec4(x, y, z of the ground, heading)
Config.Tables = {
    -- vec4(0.0, 0.0, 0.0, 0.0),
}

-- 'auto', 'ox_target', 'qb-target' or 'key' (E and G)
Config.Target = 'auto'

-- ── The game ─────────────────────────────────────────────────────────────────

-- Seconds to think. After that the hand plays by itself, and after `Misses` times in a row a bot takes the place.
Config.Time = { bid = 25, raise = 9, play = 25 }
Config.Misses = 3

-- Signs for the partner (G)
Config.Signs = {
    on = true,
    wait = 3,       -- seconds between two signs
    catch = 6,      -- how long the others can call it out
    silence = 30,   -- no signs for so long after being caught
    wrong = 10,     -- ... and after calling out nothing
    botEyes = 0.12, -- how often a bot notices a sign (0.0 to 1.0)
}

-- Wins only count for the title when there were people on both sides
Config.TitlesNeedPeople = true
Config.Titles = {
    { wins = 0, name = 'مبتدئ' },
    { wins = 3, name = 'لاعب' },
    { wins = 10, name = 'حريف' },
    { wins = 25, name = 'معلم' },
    { wins = 60, name = 'شيخ البلوت' },
}

-- Who fills the empty places. They have the same body as the players, the numbers are the ones of every clothing menu:
-- { number, colour }. `father`, `mother` and `mix` (0.0 = father, 1.0 = mother) make the face.
-- For a ped of the game instead: { name = '...', model = 'a_m_y_business_02' }
Config.Bots = {
    {
        name = 'الياس', father = 10, mother = 31, mix = 0.1, eyes = 5,
        hair = { 12, 0 }, beard = { 10, 0 },
        top = { 6, 0 }, shirt = { 1, 0 }, arms = { 14, 0 }, legs = { 4, 0 }, shoes = { 1, 0 },
    },
    {
        name = 'زياد', father = 11, mother = 32, mix = 0.2, eyes = 5,
        hair = { 4, 0 }, beard = { 11, 0 },
        top = { 9, 0 }, shirt = { 15, 0 }, arms = { 0, 0 }, legs = { 1, 0 }, shoes = { 1, 1 },
    },
    {
        name = 'سيف', father = 20, mother = 41, mix = 0.1, eyes = 5,
        hair = { 2, 0 }, beard = { 2, 0 },
        top = { 12, 0 }, shirt = { 15, 0 }, arms = { 12, 0 }, legs = { 4, 0 }, shoes = { 10, 0 },
    },
    {
        name = 'سعدي', father = 10, mother = 32, mix = 0.35, eyes = 5,
        hair = { 10, 0 }, beard = { 18, 0 },
        top = { 3, 0 }, shirt = { 1, 0 }, arms = { 14, 0 }, legs = { 4, 1 }, shoes = { 1, 2 },
    },
}

-- ── Looks ────────────────────────────────────────────────────────────────────

-- How far away the table and the running game are shown, in metres
Config.ShowTable = 60.0
Config.ShowGame = 16.0

-- A warm lamp over the table at night while people play
Config.Lamp = true

-- Colour around the card that the teaching mode (H) suggests
Config.Accent = { 18, 245, 166 }

-- 0.0 turns every sound off
Config.SoundVolume = 0.8

-- 'arabic' writes the score as ١٢٣, 'latin' as 123
Config.Digits = 'arabic'

-- Sitting on the cushion: the first one that the game has. `z` moves the body up or down.
-- The first line is our own: legs crossed, the cards in the hands (stream/ilyas_baloot@table.ycd).
Config.Sit = {
    { dict = 'ilyas_baloot@table', clip = 'sit', idle = 'idle', play = 'play', slam = 'slam', z = 0.0 },
    { dict = 'anim@amb@business@bgen@bgen_no_work@', clip = 'sit_phone_phoneputdown_idle_nowork', z = 0.0 },
    { dict = 'amb@world_human_picnic@male@base', clip = 'base', z = 0.0 },
    { dict = 'amb@world_human_picnic@male@idle_a', clip = 'idle_a', z = 0.0 },
}
