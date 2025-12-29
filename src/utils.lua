-- utils.lua
-- Helper functions used throughout the game

local Utils = {}

-- Calculate distance between two points
function Utils.distance(x1, y1, x2, y2)
    local dx = x2 - x1
    local dy = y2 - y1
    return math.sqrt(dx * dx + dy * dy)
end

-- Normalize a vector (make it length 1)
function Utils.normalize(x, y)
    local len = math.sqrt(x * x + y * y)
    if len > 0 then
        return x / len, y / len
    end
    return 0, 0
end

-- Get direction from one point to another
function Utils.direction(fromX, fromY, toX, toY)
    return Utils.normalize(toX - fromX, toY - fromY)
end

-- Linear interpolation
function Utils.lerp(a, b, t)
    return a + (b - a) * t
end

-- Clamp a value between min and max
function Utils.clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

-- Check if a point is inside a rectangle
function Utils.pointInRect(px, py, rx, ry, rw, rh)
    return px >= rx and px <= rx + rw and py >= ry and py <= ry + rh
end

-- Circle-circle collision
function Utils.circleCollision(x1, y1, r1, x2, y2, r2)
    local dist = Utils.distance(x1, y1, x2, y2)
    return dist < r1 + r2
end

-- Circle-rectangle collision
-- Returns: colliding, closestX, closestY, distX, distY
function Utils.circleRectCollision(cx, cy, radius, rx, ry, rw, rh)
    local closestX = math.max(rx, math.min(cx, rx + rw))
    local closestY = math.max(ry, math.min(cy, ry + rh))
    local distX = cx - closestX
    local distY = cy - closestY
    local distSquared = distX * distX + distY * distY
    return distSquared < radius * radius, closestX, closestY, distX, distY
end

-- Random float between min and max
function Utils.randomFloat(min, max)
    return min + math.random() * (max - min)
end

-- Random integer between min and max (inclusive)
function Utils.randomInt(min, max)
    return math.random(min, max)
end

-- Shuffle a table in place
function Utils.shuffle(t)
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

-- Deep copy a table
function Utils.deepCopy(orig)
    local copy
    if type(orig) == 'table' then
        copy = {}
        for k, v in pairs(orig) do
            copy[Utils.deepCopy(k)] = Utils.deepCopy(v)
        end
        setmetatable(copy, Utils.deepCopy(getmetatable(orig)))
    else
        copy = orig
    end
    return copy
end

-- Angle between two points (in radians)
function Utils.angle(x1, y1, x2, y2)
    return math.atan2(y2 - y1, x2 - x1)
end

-- Convert angle to direction vector
function Utils.angleToVector(angle)
    return math.cos(angle), math.sin(angle)
end

-- Separate overlapping units (push them apart)
-- Call this on an entity to push it away from other entities
function Utils.separateFromUnits(entity, allUnits, separationStrength)
    separationStrength = separationStrength or 100
    local pushX, pushY = 0, 0
    local pushCount = 0
    
    for _, other in ipairs(allUnits) do
        if other ~= entity and other.isAlive ~= false then
            local dist = Utils.distance(entity.x, entity.y, other.x, other.y)
            local minDist = (entity.radius or 24) + (other.radius or 24)
            
            -- If overlapping or too close
            if dist < minDist and dist > 0.1 then
                -- Calculate push direction (away from other)
                local dx, dy = Utils.normalize(entity.x - other.x, entity.y - other.y)
                -- Push strength inversely proportional to distance
                local pushStrength = (minDist - dist) / minDist
                pushX = pushX + dx * pushStrength
                pushY = pushY + dy * pushStrength
                pushCount = pushCount + 1
            elseif dist <= 0.1 then
                -- They're on top of each other - push in random direction
                local angle = math.random() * math.pi * 2
                pushX = pushX + math.cos(angle)
                pushY = pushY + math.sin(angle)
                pushCount = pushCount + 1
            end
        end
    end
    
    -- Also separate from player if entity is not the player
    if entity.isPlayer ~= true and allUnits.player then
        local player = allUnits.player
        local dist = Utils.distance(entity.x, entity.y, player.x, player.y)
        local minDist = (entity.radius or 24) + (player.radius or 28)
        
        if dist < minDist and dist > 0.1 then
            local dx, dy = Utils.normalize(entity.x - player.x, entity.y - player.y)
            local pushStrength = (minDist - dist) / minDist
            pushX = pushX + dx * pushStrength * 1.5  -- Push harder away from player
            pushY = pushY + dy * pushStrength * 1.5
            pushCount = pushCount + 1
        end
    end
    
    if pushCount > 0 then
        -- Normalize and scale
        local len = math.sqrt(pushX * pushX + pushY * pushY)
        if len > 0 then
            return (pushX / len) * separationStrength, (pushY / len) * separationStrength
        end
    end
    
    return 0, 0
end

-- Apply separation to all units in a list
function Utils.applySeparation(units, dt, separationStrength, player)
    separationStrength = separationStrength or 150
    
    -- Create combined list for checking
    local checkList = {player = player}
    for i, unit in ipairs(units) do
        checkList[i] = unit
    end
    
    for _, unit in ipairs(units) do
        if unit.isAlive ~= false then
            local pushX, pushY = Utils.separateFromUnits(unit, checkList, separationStrength)
            unit.x = unit.x + pushX * dt
            unit.y = unit.y + pushY * dt
        end
    end
end

return Utils

