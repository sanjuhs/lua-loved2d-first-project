-- world.lua
-- World generation, obstacles, and background rendering

local Config = require("src.config")
local Colors = require("src.colors")
local Utils = require("src.utils")

local World = {}

-- Obstacle storage
World.obstacles = {}

-- Reference to environment module (set by main.lua)
World.environment = nil

-- Set environment reference for collision checking
function World.setEnvironment(env)
    World.environment = env
end

-- Check collision with environment obstacles (trees, rocks)
local function checkEnvironmentCollision(x, y, radius)
    if not World.environment or not World.environment.obstacles then
        return false
    end
    
    for _, obs in ipairs(World.environment.obstacles) do
        local obsY = obs.y - (obs.collisionRadius or 30) * 0.5
        local dist = Utils.distance(x, y, obs.x, obsY)
        if dist < radius + (obs.collisionRadius or 30) then
            return true
        end
    end
    return false
end

-- Obstacle patterns - edit this to change map layout!
World.obstaclePatterns = {
    -- Scattered rocks/crates
    {x = 300, y = 200}, {x = 364, y = 200},
    {x = 500, y = 400}, {x = 700, y = 300}, {x = 764, y = 300}, {x = 700, y = 364},
    
    -- Wall segment
    {x = 900, y = 500}, {x = 964, y = 500}, {x = 1028, y = 500}, {x = 1092, y = 500},
    
    -- L-shaped corner
    {x = 200, y = 700}, {x = 264, y = 700}, {x = 328, y = 700}, 
    {x = 200, y = 764}, {x = 200, y = 828},
    
    -- Middle area
    {x = 600, y = 600}, {x = 800, y = 700}, {x = 1000, y = 800}, {x = 1200, y = 600},
    
    -- Cluster
    {x = 1400, y = 300}, {x = 1464, y = 300}, {x = 1400, y = 364}, {x = 1464, y = 364},
    
    -- Bottom area
    {x = 400, y = 1000}, {x = 600, y = 1100}, {x = 800, y = 1000}, 
    {x = 1000, y = 1100}, {x = 1200, y = 1000},
    
    -- Right side wall
    {x = 1700, y = 600}, {x = 1700, y = 664}, {x = 1700, y = 728}, 
    {x = 1700, y = 792}, {x = 1700, y = 856},
    
    -- Scattered
    {x = 1500, y = 900}, {x = 1300, y = 1100}, {x = 500, y = 1200}, 
    {x = 900, y = 1300}, {x = 1600, y = 1200},
    
    -- Top right
    {x = 1800, y = 200}, {x = 1864, y = 200}, {x = 1800, y = 264},
}

-- Generate obstacles from patterns
function World.generateObstacles()
    World.obstacles = {}
    
    -- Only generate obstacles if enabled in config
    if not Config.world.hasObstacles then
        return
    end
    
    local tileSize = Config.world.tileSize
    
    for _, pos in ipairs(World.obstaclePatterns) do
        table.insert(World.obstacles, {
            x = pos.x,
            y = pos.y,
            width = tileSize,
            height = tileSize
        })
    end
end

-- Check collision with obstacles
function World.checkObstacleCollision(x, y, radius)
    for _, obs in ipairs(World.obstacles) do
        if Utils.circleRectCollision(x, y, radius, obs.x, obs.y, obs.width, obs.height) then
            return true, obs
        end
    end
    return false, nil
end

-- Unstick entity from obstacles
function World.unstickEntity(entity)
    local maxIterations = 10
    local iterations = 0
    local cr = entity.collisionRadius
    
    repeat
        local stuck = false
        iterations = iterations + 1
        
        for _, obs in ipairs(World.obstacles) do
            local colliding, _, _, distX, distY = Utils.circleRectCollision(
                entity.x, entity.y, cr, obs.x, obs.y, obs.width, obs.height
            )
            
            if colliding then
                stuck = true
                local dist = math.sqrt(distX * distX + distY * distY)
                if dist > 0.01 then
                    local overlap = cr - dist + 1
                    entity.x = entity.x + (distX / dist) * overlap
                    entity.y = entity.y + (distY / dist) * overlap
                else
                    entity.x = entity.x + 10
                end
                break
            end
        end
    until not stuck or iterations >= maxIterations
    
    entity.x = Utils.clamp(entity.x, cr, Config.world.width - cr)
    entity.y = Utils.clamp(entity.y, cr, Config.world.height - cr)
end

-- Move entity with collision detection
function World.moveEntity(entity, dx, dy, dt)
    if dx == 0 and dy == 0 then return end
    
    local cr = entity.collisionRadius
    local speed = entity.speed
    local moveX = dx * speed * dt
    local moveY = dy * speed * dt
    
    local newX = Utils.clamp(entity.x + moveX, cr, Config.world.width - cr)
    local newY = Utils.clamp(entity.y + moveY, cr, Config.world.height - cr)
    
    -- Check combined movement against world obstacles
    local canMove = true
    for _, obs in ipairs(World.obstacles) do
        if Utils.circleRectCollision(newX, newY, cr, obs.x, obs.y, obs.width, obs.height) then
            canMove = false
            break
        end
    end
    
    -- Also check environment obstacles (trees, rocks)
    if canMove and checkEnvironmentCollision(newX, newY, cr) then
        canMove = false
    end
    
    if canMove then
        entity.x = newX
        entity.y = newY
    else
        -- Try X only
        newX = Utils.clamp(entity.x + moveX, cr, Config.world.width - cr)
        canMove = true
        for _, obs in ipairs(World.obstacles) do
            if Utils.circleRectCollision(newX, entity.y, cr, obs.x, obs.y, obs.width, obs.height) then
                canMove = false
                break
            end
        end
        if canMove and checkEnvironmentCollision(newX, entity.y, cr) then
            canMove = false
        end
        if canMove then entity.x = newX end
        
        -- Try Y only
        newY = Utils.clamp(entity.y + moveY, cr, Config.world.height - cr)
        canMove = true
        for _, obs in ipairs(World.obstacles) do
            if Utils.circleRectCollision(entity.x, newY, cr, obs.x, obs.y, obs.width, obs.height) then
                canMove = false
                break
            end
        end
        if canMove and checkEnvironmentCollision(entity.x, newY, cr) then
            canMove = false
        end
        if canMove then entity.y = newY end
    end
end

-- Draw grassland background
function World.drawBackground()
    local tileSize = Config.world.tileSize
    local cols = math.ceil(Config.world.width / tileSize)
    local rows = math.ceil(Config.world.height / tileSize)
    
    -- Draw base grass tiles
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            local x = col * tileSize
            local y = row * tileSize
            
            -- Alternating grass colors for texture
            if (col + row) % 2 == 0 then
                love.graphics.setColor(Colors.grass1)
            else
                love.graphics.setColor(Colors.grass2)
            end
            love.graphics.rectangle("fill", x, y, tileSize, tileSize)
            
            -- Add some grass variation/detail
            love.graphics.setColor(Colors.grassAccent[1], Colors.grassAccent[2], Colors.grassAccent[3], 0.3)
            
            -- Random grass tufts (deterministic based on position)
            math.randomseed(col * 1000 + row)
            for i = 1, 3 do
                local gx = x + math.random(5, tileSize - 5)
                local gy = y + math.random(5, tileSize - 5)
                local gw = math.random(2, 4)
                local gh = math.random(6, 12)
                love.graphics.rectangle("fill", gx, gy, gw, gh)
            end
        end
    end
    
    -- Reset random seed
    math.randomseed(os.time())
    
    -- Draw world boundary
    love.graphics.setColor(0.3, 0.5, 0.2, 0.5)
    love.graphics.setLineWidth(6)
    love.graphics.rectangle("line", 0, 0, Config.world.width, Config.world.height)
end

-- Draw subtle grid lines
function World.drawGridLines()
    local tileSize = Config.world.tileSize
    
    love.graphics.setColor(1, 1, 1, 0.02)
    love.graphics.setLineWidth(1)
    
    for x = 0, Config.world.width, tileSize do
        love.graphics.line(x, 0, x, Config.world.height)
    end
    for y = 0, Config.world.height, tileSize do
        love.graphics.line(0, y, Config.world.width, y)
    end
end

-- Draw obstacles
function World.drawObstacles()
    for _, obs in ipairs(World.obstacles) do
        local x, y, w, h = obs.x, obs.y, obs.width, obs.height
        
        -- Shadow
        love.graphics.setColor(0, 0, 0, 0.3)
        love.graphics.rectangle("fill", x + 4, y + 4, w, h, 4, 4)
        
        -- Main body
        love.graphics.setColor(Colors.obstacle)
        love.graphics.rectangle("fill", x, y, w, h, 4, 4)
        
        -- Top highlight
        love.graphics.setColor(Colors.obstacleLight)
        love.graphics.rectangle("fill", x + 2, y + 2, w - 4, 8, 2, 2)
        
        -- Wood grain
        love.graphics.setColor(Colors.obstacleAccent)
        love.graphics.setLineWidth(1)
        for i = 1, 3 do
            local lineY = y + 15 + i * 12
            if lineY < y + h - 5 then
                love.graphics.line(x + 6, lineY, x + w - 6, lineY)
            end
        end
        
        -- Border
        love.graphics.setColor(Colors.obstacleDark)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", x, y, w, h, 4, 4)
        
        -- Corner nails
        love.graphics.setColor(0.6, 0.5, 0.35)
        love.graphics.circle("fill", x + 8, y + 8, 3)
        love.graphics.circle("fill", x + w - 8, y + 8, 3)
        love.graphics.circle("fill", x + 8, y + h - 8, 3)
        love.graphics.circle("fill", x + w - 8, y + h - 8, 3)
    end
end

return World

