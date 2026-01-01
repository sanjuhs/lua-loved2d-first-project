-- environment.lua
-- Handles environmental decorations: grass, trees, rocks

local Config = require("src.config")
local Utils = require("src.utils")

local Environment = {
    grassImages = {},
    treeImages = {},
    rockImages = {},
    decorations = {},   -- Non-blocking grass
    obstacles = {},     -- Blocking trees and rocks
    loaded = false
}

-- Load all environment sprites
function Environment.load()
    if Environment.loaded then return end
    
    print("Loading environment sprites...")
    
    -- Load grass images (decorative, no collision)
    for i = 1, 8 do
        local path = "assets/environment/grass/grass_" .. i .. ".png"
        local success, img = pcall(love.graphics.newImage, path)
        if success then
            table.insert(Environment.grassImages, img)
            print("  Loaded " .. path)
        else
            print("  Warning: Could not load " .. path)
        end
    end
    
    -- Load tree images (obstacles with collision)
    for i = 1, 2 do
        local path = "assets/environment/trees/tree_" .. i .. ".png"
        local success, img = pcall(love.graphics.newImage, path)
        if success then
            table.insert(Environment.treeImages, img)
            print("  Loaded " .. path)
        else
            print("  Warning: Could not load " .. path)
        end
    end
    
    -- Load rock images (small obstacles)
    local path = "assets/environment/rocks/rock_1.png"
    local success, img = pcall(love.graphics.newImage, path)
    if success then
        table.insert(Environment.rockImages, img)
        print("  Loaded " .. path)
    else
        print("  Warning: Could not load " .. path)
    end
    
    Environment.loaded = true
    print("Environment sprites loaded!")
end

-- Generate random decorations and obstacles
function Environment.generate()
    Environment.decorations = {}
    Environment.obstacles = {}
    
    local envConfig = Config.environment or {}
    local worldW, worldH = Config.world.width, Config.world.height
    local spawnX, spawnY = Config.player.startX, Config.player.startY
    local minDistFromSpawn = envConfig.minDistFromSpawn or 300
    local minDistBetween = envConfig.minDistBetween or 100
    
    -- Helper to check if position is valid
    local function isValidPosition(x, y, minDist, checkObstacles)
        -- Check distance from spawn
        if Utils.distance(x, y, spawnX, spawnY) < minDistFromSpawn then
            return false
        end
        
        -- Check distance from other obstacles
        if checkObstacles then
            for _, obs in ipairs(Environment.obstacles) do
                if Utils.distance(x, y, obs.x, obs.y) < minDist then
                    return false
                end
            end
        end
        
        return true
    end
    
    -- Generate grass decorations (no collision)
    local grassCount = envConfig.grassCount or 60
    local grassScaleMin = (envConfig.grassScale or {0.08, 0.15})[1]
    local grassScaleMax = (envConfig.grassScale or {0.08, 0.15})[2]
    
    for i = 1, grassCount do
        if #Environment.grassImages > 0 then
            local x = math.random(100, worldW - 100)
            local y = math.random(100, worldH - 100)
            local imgIndex = math.random(1, #Environment.grassImages)
            local scale = Utils.randomFloat(grassScaleMin, grassScaleMax)
            
            table.insert(Environment.decorations, {
                type = "grass",
                x = x,
                y = y,
                image = Environment.grassImages[imgIndex],
                scale = scale,
                rotation = Utils.randomFloat(-0.1, 0.1)
            })
        end
    end
    
    -- Generate tree obstacles
    local treeCount = envConfig.treeCount or 12
    local treeScaleMin = (envConfig.treeScale or {0.15, 0.25})[1]
    local treeScaleMax = (envConfig.treeScale or {0.15, 0.25})[2]
    local treeCollision = envConfig.treeCollisionRadius or 40
    
    local attempts = 0
    local placedTrees = 0
    while placedTrees < treeCount and attempts < treeCount * 10 do
        attempts = attempts + 1
        local x = math.random(150, worldW - 150)
        local y = math.random(150, worldH - 150)
        
        if isValidPosition(x, y, minDistBetween * 1.5, true) and #Environment.treeImages > 0 then
            local imgIndex = math.random(1, #Environment.treeImages)
            local scale = Utils.randomFloat(treeScaleMin, treeScaleMax)
            
            table.insert(Environment.obstacles, {
                type = "tree",
                x = x,
                y = y,
                image = Environment.treeImages[imgIndex],
                scale = scale,
                collisionRadius = treeCollision * scale / 0.2,
                width = 80 * scale / 0.2,
                height = 80 * scale / 0.2
            })
            placedTrees = placedTrees + 1
        end
    end
    
    -- Generate rock obstacles (smaller)
    local rockCount = envConfig.rockCount or 15
    local rockScaleMin = (envConfig.rockScale or {0.12, 0.2})[1]
    local rockScaleMax = (envConfig.rockScale or {0.12, 0.2})[2]
    local rockCollision = envConfig.rockCollisionRadius or 25
    
    attempts = 0
    local placedRocks = 0
    while placedRocks < rockCount and attempts < rockCount * 10 do
        attempts = attempts + 1
        local x = math.random(100, worldW - 100)
        local y = math.random(100, worldH - 100)
        
        if isValidPosition(x, y, minDistBetween, true) and #Environment.rockImages > 0 then
            local scale = Utils.randomFloat(rockScaleMin, rockScaleMax)
            
            table.insert(Environment.obstacles, {
                type = "rock",
                x = x,
                y = y,
                image = Environment.rockImages[1],
                scale = scale,
                collisionRadius = rockCollision * scale / 0.15,
                width = 50 * scale / 0.15,
                height = 30 * scale / 0.15
            })
            placedRocks = placedRocks + 1
        end
    end
    
    -- Sort decorations by Y position for proper draw order
    table.sort(Environment.decorations, function(a, b) return a.y < b.y end)
    
    print("Generated " .. #Environment.decorations .. " decorations, " .. #Environment.obstacles .. " obstacles")
end

-- Draw decorations (grass) - call before entities
function Environment.drawDecorations()
    for _, deco in ipairs(Environment.decorations) do
        if deco.image then
            love.graphics.setColor(1, 1, 1, 0.9)
            local w, h = deco.image:getDimensions()
            love.graphics.draw(
                deco.image,
                deco.x, deco.y,
                deco.rotation,
                deco.scale, deco.scale,
                w / 2, h  -- Origin at bottom center
            )
        end
    end
end

-- Draw obstacles (trees, rocks) - call after entities for proper layering
function Environment.drawObstacles()
    -- Sort by Y for proper depth
    local sorted = {}
    for _, obs in ipairs(Environment.obstacles) do
        table.insert(sorted, obs)
    end
    table.sort(sorted, function(a, b) return a.y < b.y end)
    
    for _, obs in ipairs(sorted) do
        if obs.image then
            love.graphics.setColor(1, 1, 1, 1)
            local w, h = obs.image:getDimensions()
            love.graphics.draw(
                obs.image,
                obs.x, obs.y,
                0,
                obs.scale, obs.scale,
                w / 2, h  -- Origin at bottom center
            )
        end
    end
end

-- Check collision with obstacles (circle vs circle)
function Environment.checkCollision(x, y, radius)
    for _, obs in ipairs(Environment.obstacles) do
        local dist = Utils.distance(x, y, obs.x, obs.y - obs.collisionRadius * 0.5)
        if dist < radius + obs.collisionRadius then
            return true, obs
        end
    end
    return false, nil
end

-- Get push direction away from obstacle
function Environment.getPushDirection(x, y, obs)
    local obsY = obs.y - obs.collisionRadius * 0.5
    local dx, dy = x - obs.x, y - obsY
    local len = math.sqrt(dx * dx + dy * dy)
    if len > 0 then
        return dx / len, dy / len
    end
    return 0, -1
end

return Environment

