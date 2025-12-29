-- Onmyoji: Spirit Tamer
-- An Onmyoji-themed autobattler game
-- Defeat spirits, tame them, build your army of supernatural allies!

-- Add src folder to require path
package.path = package.path .. ";./src/?.lua"

-- Load modules
local Config = require("src.config")
local Entities = require("src.entities")
local Colors = require("src.colors")
local Utils = require("src.utils")
local World = require("src.world")
local Combat = require("src.combat")

-- Game state
local game = {
    time = 0,
    stats = {
        kills = 0,
        armySize = 0
    }
}

-- Camera
local camera = {
    x = 0,
    y = 0,
    smoothing = Config.camera.smoothing
}

-- Player
local player = {
    x = Config.player.startX,
    y = Config.player.startY,
    radius = Config.player.radius,
    collisionRadius = Config.player.collisionRadius,
    speed = Config.player.speed,
    hp = Config.player.hp,
    maxHp = Config.player.maxHp,
    damage = Config.player.damage,
    attackTimer = 0,
    attackCooldown = Config.player.attackCooldown,
    isAlive = true,
    isPlayer = true,
    bobOffset = 0,
    trail = {},
    -- Regeneration
    lastDamageTime = 0,
    regenRate = Config.player.regenRate,
    regenDelay = Config.player.regenDelay
}

-- Enemies, allies, and corpses
local enemies = {}
local allies = {}
local corpses = {}  -- Dead enemies waiting to be revived

-- Nearby corpse for revival prompt
local nearbyCorpse = nil

-- Create an enemy from entity definition
local function createEnemy(x, y, typeName)
    local def = Entities.enemyTypes[typeName]
    if not def then
        print("Warning: Unknown enemy type: " .. typeName)
        typeName = "zashiki_warashi"
        def = Entities.enemyTypes[typeName]
    end
    
    return {
        x = x,
        y = y,
        radius = def.radius,
        collisionRadius = def.collisionRadius,
        speed = def.speed,
        hp = def.hp,
        maxHp = def.hp,
        damage = def.damage,
        attackTimer = 0,
        attackCooldown = def.attackCooldown,
        attackRange = def.attackRange or 50,
        aggroRange = def.aggroRange,
        isAlive = true,
        type = typeName,
        name = def.name,
        color = def.color,
        glowColor = def.glowColor or def.color,
        bobOffset = 0,
        bobPhase = math.random() * math.pi * 2,
        state = "idle",
        targetX = x,
        targetY = y,
        wanderTimer = 0,
        -- Combat type
        combatType = def.type,        -- "melee", "ranged", "hybrid", "boss"
        damageType = def.damageType,  -- "single", "aoe"
        aoeRadius = def.aoeRadius or 50,
        meleeRange = def.meleeRange or def.attackRange or 50
    }
end

-- Create ally from defeated enemy (NOW USES PLAYER COLOR - RED!)
local function createAlly(corpse)
    local conv = Entities.allyConversion
    
    return {
        x = corpse.x,
        y = corpse.y,
        radius = corpse.radius * conv.radiusScale,
        collisionRadius = corpse.collisionRadius * conv.radiusScale,
        speed = conv.speedMatchPlayer and player.speed or (corpse.speed * Config.combat.allySpeedMultiplier),
        hp = corpse.maxHp * conv.hpPercent,
        maxHp = corpse.maxHp * conv.hpPercent,
        damage = corpse.damage * conv.damagePercent,
        attackTimer = 0,
        attackCooldown = Config.combat.allyAttackCooldown,
        attackRange = corpse.attackRange or 50,
        isAlive = true,
        baseColor = Colors.player,  -- Tamed = red!
        originalType = corpse.type,
        name = corpse.name,
        bobOffset = 0,
        bobPhase = math.random() * math.pi * 2,
        -- Inherit combat properties
        combatType = corpse.combatType or "melee",
        damageType = corpse.damageType or "single",
        aoeRadius = corpse.aoeRadius or 50,
        meleeRange = corpse.meleeRange or 50
    }
end

-- Create corpse from defeated enemy
local function createCorpse(enemy)
    return {
        x = enemy.x,
        y = enemy.y,
        radius = enemy.radius,
        collisionRadius = enemy.collisionRadius,
        speed = enemy.speed,
        maxHp = enemy.maxHp,
        damage = enemy.damage,
        attackRange = enemy.attackRange,
        type = enemy.type,
        name = enemy.name,
        originalColor = enemy.color,
        lifetime = Config.revival.corpseLifetime,
        fadeAlpha = 1.0,
        bobOffset = 0,
        -- Combat properties to pass to ally
        combatType = enemy.combatType,
        damageType = enemy.damageType,
        aoeRadius = enemy.aoeRadius,
        meleeRange = enemy.meleeRange
    }
end

-- Revive a corpse into an ally
local function reviveCorpse(corpse)
    local ally = createAlly(corpse)
    table.insert(allies, ally)
    game.stats.armySize = #allies
    
    -- Remove from corpses
    for i, c in ipairs(corpses) do
        if c == corpse then
            table.remove(corpses, i)
            break
        end
    end
end

-- Find a valid spawn location (not too close to player or other groups)
local function findSpawnLocation(existingLocations, minDistFromPlayer, minDistBetween)
    local maxAttempts = 50
    local margin = 100
    
    for attempt = 1, maxAttempts do
        local x = margin + math.random() * (Config.world.width - margin * 2)
        local y = margin + math.random() * (Config.world.height - margin * 2)
        
        -- Check distance from player spawn
        local distFromPlayer = Utils.distance(x, y, Config.player.startX, Config.player.startY)
        if distFromPlayer < minDistFromPlayer then
            goto continue
        end
        
        -- Check distance from other spawn locations
        local valid = true
        for _, loc in ipairs(existingLocations) do
            if Utils.distance(x, y, loc.x, loc.y) < minDistBetween then
                valid = false
                break
            end
        end
        
        if valid then
            return x, y
        end
        
        ::continue::
    end
    
    -- Fallback to random location
    return margin + math.random() * (Config.world.width - margin * 2),
           margin + math.random() * (Config.world.height - margin * 2)
end

-- Spawn all enemies in groups
local function spawnEnemies()
    enemies = {}
    local spawnLocations = {}
    local config = Entities.spawnConfig
    
    -- Spawn each enemy type in groups
    for typeName, groupCount in pairs(config.groupCounts) do
        local def = Entities.enemyTypes[typeName]
        if not def then
            print("Warning: Unknown enemy type in spawn config: " .. typeName)
            goto nextType
        end
        
        for g = 1, groupCount do
            -- Find spawn location for this group
            local groupX, groupY = findSpawnLocation(
                spawnLocations,
                config.minDistanceFromSpawn,
                config.minDistanceBetweenGroups
            )
            table.insert(spawnLocations, {x = groupX, y = groupY})
            
            -- Determine group size
            local minSize = def.groupSize[1]
            local maxSize = def.groupSize[2]
            local groupSize = math.random(minSize, maxSize)
            
            -- Spawn enemies in the group
            for i = 1, groupSize do
                -- Spread enemies around the group center
                local spreadRadius = math.min(50 + groupSize * 10, 150)
                local angle = (i / groupSize) * math.pi * 2 + math.random() * 0.5
                local dist = math.random() * spreadRadius
                
                local ex = groupX + math.cos(angle) * dist
                local ey = groupY + math.sin(angle) * dist
                
                -- Keep in bounds
                ex = Utils.clamp(ex, 50, Config.world.width - 50)
                ey = Utils.clamp(ey, 50, Config.world.height - 50)
                
                table.insert(enemies, createEnemy(ex, ey, typeName))
            end
        end
        
        ::nextType::
    end
    
    print("Spawned " .. #enemies .. " enemies in groups")
end

-- Update player
local function updatePlayer(dt)
    if not player.isAlive then return end
    
    World.unstickEntity(player)
    
    -- Health regeneration (slow, after delay)
    if player.hp < player.maxHp then
        local timeSinceDamage = game.time - player.lastDamageTime
        if timeSinceDamage >= player.regenDelay then
            player.hp = math.min(player.maxHp, player.hp + player.regenRate * dt)
        end
    end
    
    -- Input
    local dx, dy = 0, 0
    if love.keyboard.isDown("w", "up") then dy = -1 end
    if love.keyboard.isDown("s", "down") then dy = 1 end
    if love.keyboard.isDown("a", "left") then dx = -1 end
    if love.keyboard.isDown("d", "right") then dx = 1 end
    
    if dx ~= 0 and dy ~= 0 then
        dx, dy = dx * 0.7071, dy * 0.7071
    end
    
    local moving = dx ~= 0 or dy ~= 0
    World.moveEntity(player, dx, dy, dt)
    
    -- Bob animation
    if moving then
        player.bobOffset = math.sin(game.time * Config.visuals.playerBobSpeed) * Config.visuals.playerBobAmount
    else
        player.bobOffset = player.bobOffset * 0.9 + math.sin(game.time * 3) * 1.5 * 0.1
    end
    
    -- Update trail
    for i = #player.trail, 2, -1 do
        player.trail[i].x = player.trail[i-1].x
        player.trail[i].y = player.trail[i-1].y
        player.trail[i].alpha = (1 - i / #player.trail) * 0.4
    end
    if #player.trail > 0 then
        player.trail[1].x = player.x
        player.trail[1].y = player.y
        player.trail[1].alpha = 0.4
    end
    
    -- Check for nearby corpses to revive
    nearbyCorpse = nil
    for _, corpse in ipairs(corpses) do
        local dist = Utils.distance(player.x, player.y, corpse.x, corpse.y)
        if dist <= Config.revival.reviveRange then
            nearbyCorpse = corpse
            break
        end
    end
    
    -- Auto-attack
    player.attackTimer = player.attackTimer - dt
    if player.attackTimer <= 0 then
        local target, dist = Combat.findNearestTarget(player.x, player.y, true, player, enemies, allies)
        if target and dist <= Config.combat.attackRange then
            Combat.createProjectile(player.x, player.y, target.x, target.y, player.damage, true, Colors.player)
            player.attackTimer = player.attackCooldown
        end
    end
end

-- Update enemies
local function updateEnemies(dt)
    -- First, apply separation so enemies don't stack
    for _, enemy in ipairs(enemies) do
        if enemy.isAlive then
            -- Separate from other enemies
            local pushX, pushY = 0, 0
            for _, other in ipairs(enemies) do
                if other ~= enemy and other.isAlive then
                    local dist = Utils.distance(enemy.x, enemy.y, other.x, other.y)
                    local minDist = enemy.radius + other.radius + Config.separation.minGap
                    if dist < minDist and dist > 0.1 then
                        local dx, dy = Utils.normalize(enemy.x - other.x, enemy.y - other.y)
                        local pushStrength = (minDist - dist) / minDist
                        pushX = pushX + dx * pushStrength * Config.separation.enemyToEnemy
                        pushY = pushY + dy * pushStrength * Config.separation.enemyToEnemy
                    end
                end
            end
            enemy.x = enemy.x + pushX * dt
            enemy.y = enemy.y + pushY * dt
        end
    end
    
    for i = #enemies, 1, -1 do
        local enemy = enemies[i]
        
        if enemy.isAlive then
            enemy.bobOffset = math.sin(game.time * Config.visuals.unitBobSpeed + enemy.bobPhase) * Config.visuals.unitBobAmount
            
            local target, dist = Combat.findNearestTarget(enemy.x, enemy.y, false, player, enemies, allies)
            
            if target and dist <= enemy.aggroRange then
                enemy.state = "chase"
                
                -- Determine optimal attack distance based on type
                local optimalDist = enemy.attackRange
                if enemy.combatType == "melee" then
                    optimalDist = enemy.meleeRange
                elseif enemy.combatType == "ranged" or enemy.combatType == "boss" then
                    optimalDist = enemy.attackRange * 0.7  -- Stay back a bit
                elseif enemy.combatType == "hybrid" then
                    optimalDist = enemy.attackRange * 0.5  -- Medium distance
                end
                
                local dx, dy = Utils.direction(enemy.x, enemy.y, target.x, target.y)
                
                -- Movement based on combat type
                if enemy.combatType == "melee" then
                    -- Melee: always close in
                    if dist > enemy.meleeRange * 0.8 then
                        World.moveEntity(enemy, dx, dy, dt)
                    end
                elseif enemy.combatType == "ranged" then
                    -- Ranged: keep distance, back up if too close
                    if dist < enemy.attackRange * 0.4 then
                        World.moveEntity(enemy, -dx * 0.5, -dy * 0.5, dt)
                    elseif dist > enemy.attackRange * 0.9 then
                        World.moveEntity(enemy, dx * 0.7, dy * 0.7, dt)
                    end
                else
                    -- Hybrid/Boss: medium approach
                    if dist > optimalDist then
                        World.moveEntity(enemy, dx, dy, dt)
                    end
                end
                
                -- Attack logic
                enemy.attackTimer = enemy.attackTimer - dt
                if enemy.attackTimer <= 0 then
                    local canAttack = false
                    
                    if enemy.combatType == "melee" then
                        canAttack = dist <= enemy.meleeRange
                    else
                        canAttack = dist <= enemy.attackRange
                    end
                    
                    if canAttack then
                        if enemy.combatType == "melee" then
                            -- Melee attack (instant damage)
                            Combat.meleeAttack(enemy, target, enemy.damage, 
                                enemy.damageType == "aoe", enemy.aoeRadius,
                                false, player, enemies, allies, game.time)
                        else
                            -- Ranged attack (projectile)
                            local isAoe = enemy.damageType == "aoe"
                            Combat.createProjectile(enemy.x, enemy.y, target.x, target.y, 
                                enemy.damage, false, enemy.color, isAoe, enemy.aoeRadius)
                        end
                        enemy.attackTimer = enemy.attackCooldown
                    end
                end
            else
                enemy.state = "idle"
                enemy.wanderTimer = enemy.wanderTimer - dt
                if enemy.wanderTimer <= 0 then
                    enemy.targetX = enemy.x + Utils.randomFloat(-150, 150)
                    enemy.targetY = enemy.y + Utils.randomFloat(-150, 150)
                    enemy.targetX = Utils.clamp(enemy.targetX, 50, Config.world.width - 50)
                    enemy.targetY = Utils.clamp(enemy.targetY, 50, Config.world.height - 50)
                    enemy.wanderTimer = 3 + math.random() * 3
                end
                
                local dx, dy = Utils.direction(enemy.x, enemy.y, enemy.targetX, enemy.targetY)
                if Utils.distance(enemy.x, enemy.y, enemy.targetX, enemy.targetY) > 20 then
                    World.moveEntity(enemy, dx * 0.4, dy * 0.4, dt)
                end
            end
            
            World.unstickEntity(enemy)
        else
            -- Enemy died - create corpse for revival!
            local corpse = createCorpse(enemy)
            table.insert(corpses, corpse)
            table.remove(enemies, i)
            game.stats.kills = game.stats.kills + 1
        end
    end
end

-- Update corpses
local function updateCorpses(dt)
    for i = #corpses, 1, -1 do
        local corpse = corpses[i]
        corpse.lifetime = corpse.lifetime - dt
        corpse.fadeAlpha = Utils.clamp(corpse.lifetime / 3, 0, 1)  -- Fade out in last 3 seconds
        
        -- Pulse effect
        corpse.bobOffset = math.sin(game.time * 4) * 2
        
        -- Remove expired corpses
        if corpse.lifetime <= 0 then
            table.remove(corpses, i)
        end
    end
end

-- Update allies
local function updateAllies(dt)
    -- First, apply separation so allies don't stack on each other
    for _, ally in ipairs(allies) do
        if ally.isAlive then
            local pushX, pushY = 0, 0
            
            -- Separate from other allies
            for _, other in ipairs(allies) do
                if other ~= ally and other.isAlive then
                    local dist = Utils.distance(ally.x, ally.y, other.x, other.y)
                    local minDist = ally.radius + other.radius + Config.separation.minGap
                    if dist < minDist and dist > 0.1 then
                        local dx, dy = Utils.normalize(ally.x - other.x, ally.y - other.y)
                        local pushStrength = (minDist - dist) / minDist
                        pushX = pushX + dx * pushStrength * Config.separation.allyToAlly
                        pushY = pushY + dy * pushStrength * Config.separation.allyToAlly
                    elseif dist <= 0.1 then
                        -- Exactly on top - push in random direction
                        local angle = math.random() * math.pi * 2
                        pushX = pushX + math.cos(angle) * Config.separation.allyToAlly
                        pushY = pushY + math.sin(angle) * Config.separation.allyToAlly
                    end
                end
            end
            
            -- Separate from player (don't crowd the player)
            local distToPlayer = Utils.distance(ally.x, ally.y, player.x, player.y)
            local minDistToPlayer = ally.radius + player.radius + Config.separation.minGap + 5
            if distToPlayer < minDistToPlayer and distToPlayer > 0.1 then
                local dx, dy = Utils.normalize(ally.x - player.x, ally.y - player.y)
                local pushStrength = (minDistToPlayer - distToPlayer) / minDistToPlayer
                pushX = pushX + dx * pushStrength * Config.separation.allyToPlayer
                pushY = pushY + dy * pushStrength * Config.separation.allyToPlayer
            end
            
            ally.x = ally.x + pushX * dt
            ally.y = ally.y + pushY * dt
        end
    end
    
    for i = #allies, 1, -1 do
        local ally = allies[i]
        
        if ally.isAlive then
            ally.bobOffset = math.sin(game.time * Config.visuals.unitBobSpeed + ally.bobPhase) * Config.visuals.unitBobAmount
            
            local target, dist = Combat.findNearestTarget(ally.x, ally.y, true, player, enemies, allies)
            
            -- Determine attack range based on ally's combat type
            local effectiveRange = ally.attackRange or Config.combat.allyAttackRange
            if ally.combatType == "melee" then
                effectiveRange = ally.meleeRange or 50
            end
            
            if target and dist <= Config.combat.allyAttackRange * 1.2 then
                -- Attack mode - move toward target
                local dx, dy = Utils.direction(ally.x, ally.y, target.x, target.y)
                
                if ally.combatType == "melee" then
                    -- Melee allies chase aggressively
                    if dist > ally.meleeRange * 0.8 then
                        World.moveEntity(ally, dx, dy, dt)
                    end
                elseif ally.combatType == "ranged" then
                    -- Ranged allies keep distance
                    if dist > effectiveRange then
                        World.moveEntity(ally, dx * 0.8, dy * 0.8, dt)
                    elseif dist < effectiveRange * 0.4 then
                        World.moveEntity(ally, -dx * 0.5, -dy * 0.5, dt)
                    end
                else
                    -- Default behavior
                    if dist > 50 then
                        World.moveEntity(ally, dx, dy, dt)
                    end
                end
                
                -- Attack logic
                ally.attackTimer = ally.attackTimer - dt
                if ally.attackTimer <= 0 then
                    local canAttack = false
                    
                    if ally.combatType == "melee" then
                        canAttack = dist <= (ally.meleeRange or 50)
                    else
                        canAttack = dist <= (ally.attackRange or Config.combat.attackRange)
                    end
                    
                    if canAttack then
                        if ally.combatType == "melee" then
                            -- Melee attack
                            Combat.meleeAttack(ally, target, ally.damage,
                                ally.damageType == "aoe", ally.aoeRadius or 50,
                                true, player, enemies, allies, game.time)
                        else
                            -- Ranged attack
                            local isAoe = ally.damageType == "aoe"
                            Combat.createProjectile(ally.x, ally.y, target.x, target.y,
                                ally.damage, true, Colors.player, isAoe, ally.aoeRadius)
                        end
                        ally.attackTimer = ally.attackCooldown
                    end
                end
            else
                -- Follow player - stay close!
                local distToPlayer = Utils.distance(ally.x, ally.y, player.x, player.y)
                if distToPlayer > Config.combat.allyFollowDistance then
                    local dx, dy = Utils.direction(ally.x, ally.y, player.x, player.y)
                    -- Move at full speed to keep up with player
                    World.moveEntity(ally, dx, dy, dt)
                end
            end
            
            World.unstickEntity(ally)
        else
            table.remove(allies, i)
            game.stats.armySize = #allies
        end
    end
end

-- Draw HP bar
local function drawHPBar(x, y, hp, maxHp, width, height, barColor)
    local ratio = Utils.clamp(hp / maxHp, 0, 1)
    
    love.graphics.setColor(Colors.hpBarBg)
    love.graphics.rectangle("fill", x - width/2, y, width, height, 2, 2)
    
    love.graphics.setColor(barColor or Colors.hpBar)
    love.graphics.rectangle("fill", x - width/2, y, width * ratio, height, 2, 2)
    
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.rectangle("line", x - width/2, y, width, height, 2, 2)
end

-- Draw a unit
local function drawUnit(unit, color, isAlly, showName)
    local x, y = unit.x, unit.y + unit.bobOffset
    
    -- Use glow color if available
    local glowColor = unit.glowColor or color
    
    -- Shadow
    love.graphics.setColor(Colors.shadow)
    love.graphics.circle("fill", x + 3, y + 5, unit.radius * 0.9)
    
    -- Glow (use glow color for spirits)
    for i = Config.visuals.glowLayers, 1, -1 do
        love.graphics.setColor(glowColor[1], glowColor[2], glowColor[3], 0.15 / i)
        love.graphics.circle("fill", x, y, unit.radius + i * Config.visuals.glowSize)
    end
    
    -- Body
    love.graphics.setColor(color)
    love.graphics.circle("fill", x, y, unit.radius)
    
    -- Combat type indicator (melee = inner ring, ranged = outer particles)
    if unit.combatType == "melee" then
        love.graphics.setColor(1, 1, 1, 0.15)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", x, y, unit.radius * 0.6)
    elseif unit.combatType == "boss" then
        -- Boss crown effect
        love.graphics.setColor(1, 0.8, 0.2, 0.5)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", x, y, unit.radius + 8)
        love.graphics.circle("line", x, y, unit.radius + 12)
    end
    
    -- Ally ring (golden ring to show they're tamed)
    if isAlly then
        love.graphics.setColor(1, 0.9, 0.5, 0.7)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", x, y, unit.radius + 4)
    end
    
    -- Highlight
    love.graphics.setColor(1, 1, 1, 0.35)
    love.graphics.circle("fill", x - unit.radius * 0.3, y - unit.radius * 0.3, unit.radius * 0.3)
    
    -- Outline
    love.graphics.setColor(1, 1, 1, 0.2)
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", x, y, unit.radius)
    
    -- HP bar and name
    local yOffset = unit.radius + 8
    
    -- HP bar (only if damaged or is enemy/boss)
    if unit.hp < unit.maxHp or unit.combatType == "boss" then
        local barWidth = math.max(40, unit.radius * 2)
        local barColor = isAlly and Colors.player or (unit.isPlayer and Colors.hpBar or color)
        drawHPBar(x, y - yOffset - 8, unit.hp, unit.maxHp, barWidth, 5, barColor)
        yOffset = yOffset + 12
    end
    
    -- Enemy name (show for enemies, not allies or player)
    if showName and unit.name and not unit.isPlayer and not isAlly then
        love.graphics.setColor(1, 1, 1, 0.8)
        local font = love.graphics.getFont()
        local nameWidth = font:getWidth(unit.name)
        love.graphics.print(unit.name, x - nameWidth / 2, y - yOffset - 12)
    end
end

-- Draw player trail
local function drawPlayerTrail()
    for i = #player.trail, 1, -1 do
        local t = player.trail[i]
        if t.alpha > 0.01 then
            local size = player.radius * (1 - i / (#player.trail + 2))
            love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], t.alpha * 0.5)
            love.graphics.circle("fill", t.x, t.y, size)
        end
    end
end

-- Draw player HP in UI
local function drawPlayerHP()
    local w, h = love.graphics.getDimensions()
    local barWidth, barHeight = 200, 20
    local x, y = w - barWidth - 20, 140
    
    -- Panel
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", x - 10, y - 30, barWidth + 20, 70, 6, 6)
    
    love.graphics.setColor(Colors.player)
    love.graphics.print("YOUR HP", x, y - 25)
    
    -- Bar background
    love.graphics.setColor(Colors.hpBarBg)
    love.graphics.rectangle("fill", x, y, barWidth, barHeight, 4, 4)
    
    -- Bar fill
    local ratio = Utils.clamp(player.hp / player.maxHp, 0, 1)
    local barColor = ratio > 0.5 and Colors.hpBar or (ratio > 0.25 and Colors.hpBarMid or Colors.hpBarLow)
    love.graphics.setColor(barColor)
    love.graphics.rectangle("fill", x, y, barWidth * ratio, barHeight, 4, 4)
    
    -- Border
    love.graphics.setColor(Colors.player)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", x, y, barWidth, barHeight, 4, 4)
    
    -- Text
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(string.format("%d / %d", player.hp, player.maxHp), x, y + 3, barWidth, "center")
end

-- Draw UI
local function drawUI()
    local w, h = love.graphics.getDimensions()
    
    love.graphics.setColor(1, 0.85, 0.4)  -- Golden title
    love.graphics.print("ONMYOJI: SPIRIT TAMER", 20, 20)
    
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("WASD = Move | E = Tame fallen spirit | R = Reset", 20, 45)
    
    love.graphics.setColor(Colors.player)
    love.graphics.print(string.format("Tamed Spirits: %d", game.stats.armySize), 20, 75)
    
    love.graphics.setColor(0.7, 0.5, 0.9)
    love.graphics.print(string.format("Wild Spirits: %d", #enemies), 20, 95)
    
    -- Show corpse count
    if #corpses > 0 then
        love.graphics.setColor(1, 0.8, 0.3)
        love.graphics.print(string.format("Fallen Spirits: %d (press E to tame)", #corpses), 20, 115)
    end
    
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.print(string.format("Defeated: %d", game.stats.kills), 20, 135)
    
    -- Game over / Victory
    if not player.isAlive then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", w/2 - 160, h/2 - 60, 320, 120, 10, 10)
        love.graphics.setColor(0.8, 0.2, 0.2)
        love.graphics.printf("SPIRIT CONSUMED", w/2 - 160, h/2 - 40, 320, "center")
        love.graphics.setColor(1, 1, 1, 0.6)
        love.graphics.printf("Your journey ends here...", w/2 - 160, h/2 - 10, 320, "center")
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.printf("Press R to begin anew", w/2 - 160, h/2 + 20, 320, "center")
    elseif #enemies == 0 then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", w/2 - 160, h/2 - 60, 320, 120, 10, 10)
        love.graphics.setColor(1, 0.85, 0.3)
        love.graphics.printf("ALL SPIRITS TAMED!", w/2 - 160, h/2 - 40, 320, "center")
        love.graphics.setColor(1, 1, 1, 0.7)
        love.graphics.printf("You have mastered the spirit realm", w/2 - 160, h/2 - 10, 320, "center")
        love.graphics.printf("Spirits collected: " .. game.stats.armySize, w/2 - 160, h/2 + 20, 320, "center")
    end
end

-- Draw minimap
local function drawMinimap()
    local w, h = love.graphics.getDimensions()
    local mapW, mapH = 150, 112
    local mapX, mapY = w - mapW - 15, 15
    local scaleX, scaleY = mapW / Config.world.width, mapH / Config.world.height
    
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", mapX - 5, mapY - 5, mapW + 10, mapH + 10, 4, 4)
    
    love.graphics.setColor(Colors.grass2[1], Colors.grass2[2], Colors.grass2[3], 0.8)
    love.graphics.rectangle("fill", mapX, mapY, mapW, mapH)
    
    -- Obstacles
    love.graphics.setColor(Colors.obstacle[1], Colors.obstacle[2], Colors.obstacle[3], 0.9)
    for _, obs in ipairs(World.obstacles) do
        love.graphics.rectangle("fill", 
            mapX + obs.x * scaleX, mapY + obs.y * scaleY,
            math.max(2, obs.width * scaleX), math.max(2, obs.height * scaleY))
    end
    
    -- Enemies
    for _, enemy in ipairs(enemies) do
        if enemy.isAlive then
            love.graphics.setColor(enemy.color)
            love.graphics.circle("fill", mapX + enemy.x * scaleX, mapY + enemy.y * scaleY, 3)
        end
    end
    
    -- Corpses (orange/yellow blinking)
    local corpseAlpha = 0.5 + math.sin(game.time * 6) * 0.3
    love.graphics.setColor(0.9, 0.6, 0.2, corpseAlpha)
    for _, corpse in ipairs(corpses) do
        love.graphics.circle("fill", mapX + corpse.x * scaleX, mapY + corpse.y * scaleY, 3)
    end
    
    -- Allies (now shown in player color - red)
    love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], 0.9)
    for _, ally in ipairs(allies) do
        if ally.isAlive then
            love.graphics.circle("fill", mapX + ally.x * scaleX, mapY + ally.y * scaleY, 3)
        end
    end
    
    -- Player
    love.graphics.setColor(Colors.player)
    love.graphics.circle("fill", mapX + player.x * scaleX, mapY + player.y * scaleY, 4)
    
    love.graphics.setColor(Colors.accent)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", mapX, mapY, mapW, mapH)
    
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("MINIMAP", mapX, mapY + mapH + 5)
end

-- Reset game
local function resetGame()
    player.x = Config.player.startX
    player.y = Config.player.startY
    player.hp = Config.player.maxHp
    player.isAlive = true
    player.attackTimer = 0
    player.lastDamageTime = 0
    
    for i = 1, #player.trail do
        player.trail[i].x = player.x
        player.trail[i].y = player.y
        player.trail[i].alpha = 0
    end
    
    allies = {}
    corpses = {}  -- Clear corpses
    nearbyCorpse = nil
    Combat.clearProjectiles()
    game.stats.kills = 0
    game.stats.armySize = 0
    
    spawnEnemies()
    World.unstickEntity(player)
end

-- Love2D callbacks
function love.load()
    math.randomseed(os.time())
    love.graphics.setBackgroundColor(Colors.grass1)
    love.graphics.setLineStyle("smooth")
    
    -- Initialize player trail
    for i = 1, Config.visuals.trailLength do
        table.insert(player.trail, {x = player.x, y = player.y, alpha = 0})
    end
    
    World.generateObstacles()
    spawnEnemies()
    World.unstickEntity(player)
    
    local w, h = love.graphics.getDimensions()
    camera.x = player.x - w / 2
    camera.y = player.y - h / 2
end

function love.update(dt)
    game.time = game.time + dt
    local w, h = love.graphics.getDimensions()
    
    updatePlayer(dt)
    updateEnemies(dt)
    updateAllies(dt)
    updateCorpses(dt)
    Combat.updateProjectiles(dt, player, enemies, allies, game.time)
    Combat.updateAoeEffects(dt)
    
    -- Camera
    local targetCamX = player.x - w / 2
    local targetCamY = player.y - h / 2
    camera.x = camera.x + (targetCamX - camera.x) * camera.smoothing * dt
    camera.y = camera.y + (targetCamY - camera.y) * camera.smoothing * dt
    camera.x = Utils.clamp(camera.x, 0, Config.world.width - w)
    camera.y = Utils.clamp(camera.y, 0, Config.world.height - h)
end

-- Draw a corpse (dead enemy waiting for revival)
local function drawCorpse(corpse)
    local x, y = corpse.x, corpse.y + corpse.bobOffset
    local alpha = corpse.fadeAlpha * 0.7
    
    -- Pulsing revival indicator
    local pulseSize = 1 + math.sin(game.time * 6) * 0.1
    
    -- Shadow
    love.graphics.setColor(0, 0, 0, alpha * 0.3)
    love.graphics.circle("fill", x + 2, y + 3, corpse.radius * 0.8)
    
    -- Death glow (grayed out original color)
    local grayColor = {
        corpse.originalColor[1] * 0.4,
        corpse.originalColor[2] * 0.4,
        corpse.originalColor[3] * 0.4
    }
    
    love.graphics.setColor(grayColor[1], grayColor[2], grayColor[3], alpha * 0.5)
    love.graphics.circle("fill", x, y, corpse.radius * pulseSize)
    
    -- X mark to show it's dead
    love.graphics.setColor(1, 0.3, 0.3, alpha)
    love.graphics.setLineWidth(3)
    local markSize = corpse.radius * 0.5
    love.graphics.line(x - markSize, y - markSize, x + markSize, y + markSize)
    love.graphics.line(x + markSize, y - markSize, x - markSize, y + markSize)
    
    -- Spirit name above corpse
    if corpse.name then
        love.graphics.setColor(0.8, 0.6, 0.2, alpha)
        local font = love.graphics.getFont()
        local nameWidth = font:getWidth(corpse.name)
        love.graphics.print(corpse.name, x - nameWidth / 2, y - corpse.radius - 25)
    end
    
    -- Revival ring (if player is nearby)
    local distToPlayer = Utils.distance(corpse.x, corpse.y, player.x, player.y)
    if distToPlayer <= Config.revival.reviveRange then
        -- Glowing revival circle
        love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], 0.3 + math.sin(game.time * 8) * 0.2)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", x, y, corpse.radius + 10 + math.sin(game.time * 4) * 3)
    end
end

-- Draw revive prompt
local function drawRevivePrompt()
    if nearbyCorpse and player.isAlive then
        local w, h = love.graphics.getDimensions()
        
        -- Prompt box
        local promptText = "Press [E] to TAME"
        local promptW, promptH = 180, 50
        local promptX = w / 2 - promptW / 2
        local promptY = h - 120
        
        -- Background
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", promptX, promptY, promptW, promptH, 8, 8)
        
        -- Pulsing border
        local pulse = 0.6 + math.sin(game.time * 6) * 0.4
        love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], pulse)
        love.graphics.setLineWidth(3)
        love.graphics.rectangle("line", promptX, promptY, promptW, promptH, 8, 8)
        
        -- Text
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf(promptText, promptX, promptY + 15, promptW, "center")
        
        -- Timer bar showing corpse lifetime
        local timeRatio = nearbyCorpse.lifetime / Config.revival.corpseLifetime
        love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], 0.8)
        love.graphics.rectangle("fill", promptX + 10, promptY + promptH - 12, (promptW - 20) * timeRatio, 5, 2, 2)
    end
end

function love.draw()
    local w, h = love.graphics.getDimensions()
    
    love.graphics.push()
    love.graphics.translate(-camera.x, -camera.y)
    
    -- World
    World.drawBackground()
    World.drawGridLines()
    World.drawObstacles()
    
    -- Attack range indicator
    if player.isAlive and Config.debug.showAttackRange then
        love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], 0.1)
        love.graphics.circle("fill", player.x, player.y, Config.combat.attackRange)
        love.graphics.setColor(Colors.player[1], Colors.player[2], Colors.player[3], 0.2)
        love.graphics.setLineWidth(1)
        love.graphics.circle("line", player.x, player.y, Config.combat.attackRange)
    end
    
    -- Corpses (draw first, behind everything)
    for _, corpse in ipairs(corpses) do
        drawCorpse(corpse)
    end
    
    -- Projectiles
    Combat.drawProjectiles()
    
    -- Trail
    drawPlayerTrail()
    
    -- Allies (now RED like player!)
    for _, ally in ipairs(allies) do
        if ally.isAlive then
            drawUnit(ally, ally.baseColor, true)
        end
    end
    
    -- Enemies
    for _, enemy in ipairs(enemies) do
        if enemy.isAlive then
            drawUnit(enemy, enemy.color, false, true)  -- Show enemy names
        end
    end
    
    -- Player
    if player.isAlive then
        drawUnit(player, Colors.player, false)
    end
    
    love.graphics.pop()
    
    -- UI
    drawUI()
    drawPlayerHP()
    drawMinimap()
    drawRevivePrompt()
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    elseif key == "r" then
        resetGame()
    elseif key == Config.revival.reviveKey then
        -- Revive nearby corpse
        if nearbyCorpse then
            reviveCorpse(nearbyCorpse)
            nearbyCorpse = nil
        end
    end
end

function love.resize(w, h)
    camera.x = player.x - w / 2
    camera.y = player.y - h / 2
    camera.x = Utils.clamp(camera.x, 0, Config.world.width - w)
    camera.y = Utils.clamp(camera.y, 0, Config.world.height - h)
end
