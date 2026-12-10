local Water = {}
local WATER_LEVEL = 10

-- waves
local function getWaterHeight(x, z, time)
    local wave1 = math.sin(x * 0.08 + time * 1.5) * 0.15
    local wave2 = math.cos(z * 0.06 + time * 1.2) * 0.10

    return WATER_LEVEL + wave1 + wave2
end

-- bouyancy
local water_height = getWaterHeight(x, z, time)

if player_y < water_height then
    local depth = water_height - player_y
    local bouyancy = depth * BOUYANCY_STREGTH
    player_collider:applyForce(0, bouyancy, 0)
end

return Water