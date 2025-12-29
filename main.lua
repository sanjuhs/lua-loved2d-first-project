-- Autobattler Prototype - Walking Circle Demo
-- Use WASD or Arrow Keys to move

-- Color palette (warm retro arcade vibe)
local colors = {
    bg1 = {0.12, 0.11, 0.18},      -- Deep purple-black
    bg2 = {0.18, 0.16, 0.24},      -- Lighter purple
    player = {0.98, 0.36, 0.35},   -- Coral red
    playerGlow = {1.0, 0.5, 0.4, 0.3}, -- Glow effect
    accent = {0.4, 0.9, 0.8},      -- Cyan accent
    shadow = {0, 0, 0, 0.3},
    -- Obstacle colors (wooden/earthy)
    obstacle = {0.45, 0.28, 0.15},      -- Dark wood brown
    obstacleDark = {0.32, 0.2, 0.1},    -- Darker edge
    obstacleLight = {0.58, 0.38, 0.2},  -- Highlight
    obstacleAccent = {0.35, 0.22, 0.1}  -- Wood grain
}

-- World settings (bigger map!)
local world = {
    width = 2048,
    height = 1536,
    tileSize = 64
}

-- Camera
local camera = {
    x = 0,
    y = 0,
    smoothing = 5  -- How quickly camera follows player
}

-- Player entity (spawn in safe area - top left corner is clear)
local player = {
    x = 100,
    y = 100,
    radius = 28,
    collisionRadius = 22,  -- Smaller radius for collision (allows squeezing through gaps)
    speed = 280,
    bobOffset = 0,
    trail = {}
}

-- Obstacles (brown squares the player can't pass through)
local obstacles = {}

-- Animation time
local time = 0

-- Generate obstacles for the map
function generateObstacles()
    obstacles = {}
    
    -- Create some interesting obstacle patterns
    local patterns = {
        -- Scattered rocks/crates around the map
        {x = 300, y = 200},
        {x = 364, y = 200},
        {x = 500, y = 400},
        {x = 700, y = 300},
        {x = 764, y = 300},
        {x = 700, y = 364},
        
        -- A wall segment
        {x = 900, y = 500},
        {x = 964, y = 500},
        {x = 1028, y = 500},
        {x = 1092, y = 500},
        
        -- L-shaped corner
        {x = 200, y = 700},
        {x = 264, y = 700},
        {x = 328, y = 700},
        {x = 200, y = 764},
        {x = 200, y = 828},
        
        -- Scattered in the middle area
        {x = 600, y = 600},
        {x = 800, y = 700},
        {x = 1000, y = 800},
        {x = 1200, y = 600},
        
        -- Another cluster
        {x = 1400, y = 300},
        {x = 1464, y = 300},
        {x = 1400, y = 364},
        {x = 1464, y = 364},
        
        -- Bottom area obstacles
        {x = 400, y = 1000},
        {x = 600, y = 1100},
        {x = 800, y = 1000},
        {x = 1000, y = 1100},
        {x = 1200, y = 1000},
        
        -- Right side wall
        {x = 1700, y = 600},
        {x = 1700, y = 664},
        {x = 1700, y = 728},
        {x = 1700, y = 792},
        {x = 1700, y = 856},
        
        -- Some more scattered
        {x = 1500, y = 900},
        {x = 1300, y = 1100},
        {x = 500, y = 1200},
        {x = 900, y = 1300},
        {x = 1600, y = 1200},
        
        -- Top right area
        {x = 1800, y = 200},
        {x = 1864, y = 200},
        {x = 1800, y = 264},
    }
    
    for _, pos in ipairs(patterns) do
        table.insert(obstacles, {
            x = pos.x,
            y = pos.y,
            width = 64,
            height = 64
        })
    end
end

function love.load()
    love.graphics.setBackgroundColor(colors.bg1)
    love.graphics.setLineStyle("smooth")
    
    -- Initialize trail
    for i = 1, 12 do
        table.insert(player.trail, {x = player.x, y = player.y, alpha = 0})
    end
    
    -- Generate the obstacles
    generateObstacles()
    
    -- Make sure player isn't stuck in any obstacle
    unstickPlayer()
    
    -- Center camera on player initially
    local w, h = love.graphics.getDimensions()
    camera.x = player.x - w / 2
    camera.y = player.y - h / 2
end

-- Check circle-rectangle collision
function circleRectCollision(cx, cy, radius, rx, ry, rw, rh)
    -- Find the closest point on the rectangle to the circle center
    local closestX = math.max(rx, math.min(cx, rx + rw))
    local closestY = math.max(ry, math.min(cy, ry + rh))
    
    -- Calculate distance from circle center to closest point
    local distX = cx - closestX
    local distY = cy - closestY
    local distSquared = distX * distX + distY * distY
    
    return distSquared < radius * radius, closestX, closestY, distX, distY
end

-- Check if player is stuck inside any obstacle and push them out
function unstickPlayer()
    local maxIterations = 10  -- Prevent infinite loops
    local iterations = 0
    local wasStuck = false
    local cr = player.collisionRadius
    
    repeat
        local stuck = false
        iterations = iterations + 1
        
        for _, obs in ipairs(obstacles) do
            local colliding, closestX, closestY, distX, distY = circleRectCollision(
                player.x, player.y, cr,
                obs.x, obs.y, obs.width, obs.height
            )
            
            if colliding then
                stuck = true
                wasStuck = true
                local dist = math.sqrt(distX * distX + distY * distY)
                
                if dist > 0.01 then
                    -- Push the circle out along the collision normal
                    local overlap = cr - dist + 1  -- +1 for safety margin
                    player.x = player.x + (distX / dist) * overlap
                    player.y = player.y + (distY / dist) * overlap
                else
                    -- Center is inside obstacle - push to nearest edge
                    local pushX = obs.x + obs.width / 2 - player.x
                    local pushY = obs.y + obs.height / 2 - player.y
                    
                    if math.abs(pushX) > math.abs(pushY) then
                        if pushX > 0 then
                            player.x = obs.x - cr - 1
                        else
                            player.x = obs.x + obs.width + cr + 1
                        end
                    else
                        if pushY > 0 then
                            player.y = obs.y - cr - 1
                        else
                            player.y = obs.y + obs.height + cr + 1
                        end
                    end
                end
                break  -- Recheck all obstacles after pushing
            end
        end
    until not stuck or iterations >= maxIterations
    
    -- Keep player in world bounds after unsticking
    player.x = math.max(cr, math.min(world.width - cr, player.x))
    player.y = math.max(cr, math.min(world.height - cr, player.y))
    
    return wasStuck
end

-- Reset player to safe spawn
function resetPlayer()
    player.x = 100
    player.y = 100
    -- Reset trail
    for i = 1, #player.trail do
        player.trail[i].x = player.x
        player.trail[i].y = player.y
        player.trail[i].alpha = 0
    end
end

-- Resolve collision - push circle out of rectangle
function resolveCollision(newX, newY, radius, obstacle)
    local colliding, closestX, closestY, distX, distY = circleRectCollision(
        newX, newY, radius,
        obstacle.x, obstacle.y, obstacle.width, obstacle.height
    )
    
    if colliding then
        local dist = math.sqrt(distX * distX + distY * distY)
        if dist > 0 then
            -- Push the circle out
            local overlap = radius - dist
            newX = newX + (distX / dist) * overlap
            newY = newY + (distY / dist) * overlap
        else
            -- Circle center is inside rectangle, push out based on smallest overlap
            local overlapLeft = (newX + radius) - obstacle.x
            local overlapRight = (obstacle.x + obstacle.width) - (newX - radius)
            local overlapTop = (newY + radius) - obstacle.y
            local overlapBottom = (obstacle.y + obstacle.height) - (newY - radius)
            
            local minOverlap = math.min(overlapLeft, overlapRight, overlapTop, overlapBottom)
            
            if minOverlap == overlapLeft then
                newX = obstacle.x - radius
            elseif minOverlap == overlapRight then
                newX = obstacle.x + obstacle.width + radius
            elseif minOverlap == overlapTop then
                newY = obstacle.y - radius
            else
                newY = obstacle.y + obstacle.height + radius
            end
        end
    end
    
    return newX, newY
end

function love.update(dt)
    time = time + dt
    local w, h = love.graphics.getDimensions()
    
    -- Safety check: push player out if somehow stuck in obstacle
    unstickPlayer()
    
    -- Handle input
    local dx, dy = 0, 0
    
    if love.keyboard.isDown("w") or love.keyboard.isDown("up") then
        dy = -1
    end
    if love.keyboard.isDown("s") or love.keyboard.isDown("down") then
        dy = 1
    end
    if love.keyboard.isDown("a") or love.keyboard.isDown("left") then
        dx = -1
    end
    if love.keyboard.isDown("d") or love.keyboard.isDown("right") then
        dx = 1
    end
    
    -- Normalize diagonal movement
    if dx ~= 0 and dy ~= 0 then
        dx = dx * 0.7071
        dy = dy * 0.7071
    end
    
    -- Calculate new position
    local moving = dx ~= 0 or dy ~= 0
    local moveX = dx * player.speed * dt
    local moveY = dy * player.speed * dt
    
    -- Use smaller collision radius for movement (allows squeezing through gaps)
    local cr = player.collisionRadius
    
    -- Keep player in world bounds
    local boundedX = math.max(cr, math.min(world.width - cr, player.x + moveX))
    local boundedY = math.max(cr, math.min(world.height - cr, player.y + moveY))
    
    -- Try combined movement first (diagonal)
    local canMoveBoth = true
    if moving then
        for _, obs in ipairs(obstacles) do
            local colliding = circleRectCollision(boundedX, boundedY, cr, obs.x, obs.y, obs.width, obs.height)
            if colliding then
                canMoveBoth = false
                break
            end
        end
    end
    
    if canMoveBoth and moving then
        -- Can move diagonally - great!
        player.x = boundedX
        player.y = boundedY
    else
        -- Try each axis separately for wall sliding
        -- First try X movement
        local testX = math.max(cr, math.min(world.width - cr, player.x + moveX))
        local canMoveX = true
        for _, obs in ipairs(obstacles) do
            local colliding = circleRectCollision(testX, player.y, cr, obs.x, obs.y, obs.width, obs.height)
            if colliding then
                canMoveX = false
                break
            end
        end
        
        -- Then try Y movement (use new X position if X moved)
        local baseX = canMoveX and testX or player.x
        local testY = math.max(cr, math.min(world.height - cr, player.y + moveY))
        local canMoveY = true
        for _, obs in ipairs(obstacles) do
            local colliding = circleRectCollision(baseX, testY, cr, obs.x, obs.y, obs.width, obs.height)
            if colliding then
                canMoveY = false
                break
            end
        end
        
        -- Apply movement
        if canMoveX then
            player.x = testX
        end
        if canMoveY then
            player.y = testY
        end
    end
    
    -- Bob animation when moving
    if moving then
        player.bobOffset = math.sin(time * 12) * 4
    else
        player.bobOffset = player.bobOffset * 0.9 + math.sin(time * 3) * 1.5 * 0.1
    end
    
    -- Update trail (in world coordinates)
    for i = #player.trail, 2, -1 do
        player.trail[i].x = player.trail[i-1].x
        player.trail[i].y = player.trail[i-1].y
        player.trail[i].alpha = (1 - i / #player.trail) * 0.4
    end
    player.trail[1].x = player.x
    player.trail[1].y = player.y
    player.trail[1].alpha = 0.4
    
    -- Smooth camera follow
    local targetCamX = player.x - w / 2
    local targetCamY = player.y - h / 2
    
    camera.x = camera.x + (targetCamX - camera.x) * camera.smoothing * dt
    camera.y = camera.y + (targetCamY - camera.y) * camera.smoothing * dt
    
    -- Clamp camera to world bounds
    camera.x = math.max(0, math.min(world.width - w, camera.x))
    camera.y = math.max(0, math.min(world.height - h, camera.y))
end

function love.draw()
    local w, h = love.graphics.getDimensions()
    
    -- Apply camera transform
    love.graphics.push()
    love.graphics.translate(-camera.x, -camera.y)
    
    -- Draw checkered background (world space)
    drawCheckerboard()
    
    -- Draw grid lines (subtle)
    drawGridLines()
    
    -- Draw obstacles
    drawObstacles()
    
    -- Draw player trail
    drawTrail()
    
    -- Draw player shadow
    love.graphics.setColor(colors.shadow)
    love.graphics.circle("fill", player.x + 4, player.y + player.bobOffset + 6, player.radius * 0.9)
    
    -- Draw player glow
    for i = 3, 1, -1 do
        local glowAlpha = 0.15 / i
        love.graphics.setColor(colors.playerGlow[1], colors.playerGlow[2], colors.playerGlow[3], glowAlpha)
        love.graphics.circle("fill", player.x, player.y + player.bobOffset, player.radius + i * 8)
    end
    
    -- Draw player body
    love.graphics.setColor(colors.player)
    love.graphics.circle("fill", player.x, player.y + player.bobOffset, player.radius)
    
    -- Draw highlight on player
    love.graphics.setColor(1, 1, 1, 0.4)
    love.graphics.circle("fill", player.x - 8, player.y + player.bobOffset - 8, player.radius * 0.35)
    
    -- Draw player outline
    love.graphics.setColor(1, 1, 1, 0.2)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", player.x, player.y + player.bobOffset, player.radius)
    
    -- End camera transform
    love.graphics.pop()
    
    -- Draw UI (screen space, not affected by camera)
    drawUI()
    
    -- Draw minimap
    drawMinimap()
end

function drawCheckerboard()
    local tileSize = world.tileSize
    local cols = math.ceil(world.width / tileSize)
    local rows = math.ceil(world.height / tileSize)
    
    for row = 0, rows - 1 do
        for col = 0, cols - 1 do
            local x = col * tileSize
            local y = row * tileSize
            
            -- Alternating colors
            if (col + row) % 2 == 0 then
                love.graphics.setColor(colors.bg1)
            else
                love.graphics.setColor(colors.bg2)
            end
            
            love.graphics.rectangle("fill", x, y, tileSize, tileSize)
        end
    end
    
    -- Draw world boundary
    love.graphics.setColor(colors.accent[1], colors.accent[2], colors.accent[3], 0.3)
    love.graphics.setLineWidth(4)
    love.graphics.rectangle("line", 0, 0, world.width, world.height)
end

function drawGridLines()
    local tileSize = world.tileSize
    
    love.graphics.setColor(1, 1, 1, 0.03)
    love.graphics.setLineWidth(1)
    
    -- Vertical lines
    for x = 0, world.width, tileSize do
        love.graphics.line(x, 0, x, world.height)
    end
    
    -- Horizontal lines
    for y = 0, world.height, tileSize do
        love.graphics.line(0, y, world.width, y)
    end
end

function drawObstacles()
    for _, obs in ipairs(obstacles) do
        local x, y, w, h = obs.x, obs.y, obs.width, obs.height
        
        -- Shadow
        love.graphics.setColor(0, 0, 0, 0.3)
        love.graphics.rectangle("fill", x + 4, y + 4, w, h, 4, 4)
        
        -- Main body (dark wood)
        love.graphics.setColor(colors.obstacle)
        love.graphics.rectangle("fill", x, y, w, h, 4, 4)
        
        -- Top edge highlight
        love.graphics.setColor(colors.obstacleLight)
        love.graphics.rectangle("fill", x + 2, y + 2, w - 4, 8, 2, 2)
        
        -- Wood grain lines
        love.graphics.setColor(colors.obstacleAccent)
        love.graphics.setLineWidth(1)
        for i = 1, 3 do
            local lineY = y + 15 + i * 12
            if lineY < y + h - 5 then
                love.graphics.line(x + 6, lineY, x + w - 6, lineY)
            end
        end
        
        -- Border
        love.graphics.setColor(colors.obstacleDark)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", x, y, w, h, 4, 4)
        
        -- Corner accents (nail/bolt look)
        love.graphics.setColor(0.6, 0.5, 0.35)
        local dotSize = 3
        love.graphics.circle("fill", x + 8, y + 8, dotSize)
        love.graphics.circle("fill", x + w - 8, y + 8, dotSize)
        love.graphics.circle("fill", x + 8, y + h - 8, dotSize)
        love.graphics.circle("fill", x + w - 8, y + h - 8, dotSize)
    end
end

function drawTrail()
    for i = #player.trail, 1, -1 do
        local t = player.trail[i]
        if t.alpha > 0.01 then
            local size = player.radius * (1 - i / (#player.trail + 2))
            love.graphics.setColor(colors.player[1], colors.player[2], colors.player[3], t.alpha * 0.5)
            love.graphics.circle("fill", t.x, t.y, size)
        end
    end
end

function drawUI()
    local w, h = love.graphics.getDimensions()
    
    -- Title
    love.graphics.setColor(colors.accent)
    love.graphics.print("AUTOBATTLER PROTOTYPE", 20, 20)
    
    -- Controls hint
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("WASD / Arrow Keys to move  |  R = Reset position", 20, 45)
    
    -- Position display (world coordinates)
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.print(string.format("World: %.0f, %.0f", player.x, player.y), 20, 70)
    love.graphics.print(string.format("Map: %d x %d", world.width, world.height), 20, 90)
end

function drawMinimap()
    local w, h = love.graphics.getDimensions()
    
    -- Minimap settings
    local mapW = 150
    local mapH = 112  -- Maintain aspect ratio of world
    local mapX = w - mapW - 15
    local mapY = 15
    local scaleX = mapW / world.width
    local scaleY = mapH / world.height
    
    -- Background
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", mapX - 5, mapY - 5, mapW + 10, mapH + 10, 4, 4)
    
    -- Map area
    love.graphics.setColor(colors.bg2[1], colors.bg2[2], colors.bg2[3], 0.8)
    love.graphics.rectangle("fill", mapX, mapY, mapW, mapH)
    
    -- Obstacles on minimap
    love.graphics.setColor(colors.obstacle[1], colors.obstacle[2], colors.obstacle[3], 0.9)
    for _, obs in ipairs(obstacles) do
        local ox = mapX + obs.x * scaleX
        local oy = mapY + obs.y * scaleY
        local ow = math.max(2, obs.width * scaleX)
        local oh = math.max(2, obs.height * scaleY)
        love.graphics.rectangle("fill", ox, oy, ow, oh)
    end
    
    -- Camera viewport on minimap
    local screenW, screenH = love.graphics.getDimensions()
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.rectangle("line", 
        mapX + camera.x * scaleX,
        mapY + camera.y * scaleY,
        screenW * scaleX,
        screenH * scaleY
    )
    
    -- Player on minimap
    love.graphics.setColor(colors.player)
    love.graphics.circle("fill", mapX + player.x * scaleX, mapY + player.y * scaleY, 4)
    
    -- Border
    love.graphics.setColor(colors.accent)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", mapX, mapY, mapW, mapH)
    
    -- Label
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("MINIMAP", mapX, mapY + mapH + 5)
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    elseif key == "r" then
        -- Reset player position if stuck
        resetPlayer()
    end
end

function love.resize(w, h)
    -- Recenter camera on player
    camera.x = player.x - w / 2
    camera.y = player.y - h / 2
    
    -- Clamp to bounds
    camera.x = math.max(0, math.min(world.width - w, camera.x))
    camera.y = math.max(0, math.min(world.height - h, camera.y))
end
