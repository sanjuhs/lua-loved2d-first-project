-- combat.lua
-- Combat system, projectiles, melee attacks, and AoE damage

local Config = require("src.config")
local Colors = require("src.colors")
local Utils = require("src.utils")
local World = require("src.world")

local Combat = {}

-- Projectiles storage
Combat.projectiles = {}

-- AoE effects (visual)
Combat.aoeEffects = {}

-- Create a new projectile
function Combat.createProjectile(x, y, targetX, targetY, damage, isPlayerSide, color, isAoe, aoeRadius)
    local dx, dy = Utils.normalize(targetX - x, targetY - y)
    local proj = {
        x = x,
        y = y,
        vx = dx * Config.combat.projectileSpeed,
        vy = dy * Config.combat.projectileSpeed,
        radius = Config.combat.projectileRadius,
        damage = damage,
        isPlayerSide = isPlayerSide,
        color = color or Colors.player,
        lifetime = Config.combat.projectileLifetime,
        trail = {},
        -- AoE properties
        isAoe = isAoe or false,
        aoeRadius = aoeRadius or 0
    }
    table.insert(Combat.projectiles, proj)
    return proj
end

-- Create AoE visual effect
function Combat.createAoeEffect(x, y, radius, color, duration)
    table.insert(Combat.aoeEffects, {
        x = x,
        y = y,
        radius = radius,
        maxRadius = radius,
        color = color,
        lifetime = duration or 0.3,
        maxLifetime = duration or 0.3
    })
end

-- Deal AoE damage at a location
function Combat.dealAoeDamage(x, y, radius, damage, isPlayerSide, player, enemies, allies, gameTime)
    local targets = {}
    
    if isPlayerSide then
        -- Damage enemies
        for _, enemy in ipairs(enemies) do
            if enemy.isAlive then
                local dist = Utils.distance(x, y, enemy.x, enemy.y)
                if dist <= radius + enemy.radius then
                    table.insert(targets, enemy)
                end
            end
        end
    else
        -- Damage player and allies
        if player.isAlive then
            local dist = Utils.distance(x, y, player.x, player.y)
            if dist <= radius + player.radius then
                table.insert(targets, player)
            end
        end
        for _, ally in ipairs(allies) do
            if ally.isAlive then
                local dist = Utils.distance(x, y, ally.x, ally.y)
                if dist <= radius + ally.radius then
                    table.insert(targets, ally)
                end
            end
        end
    end
    
    -- Apply damage to all targets in AoE
    for _, target in ipairs(targets) do
        Combat.dealDamage(target, damage, gameTime)
    end
    
    return #targets
end

-- Update all projectiles
function Combat.updateProjectiles(dt, player, enemies, allies, gameTime)
    for i = #Combat.projectiles, 1, -1 do
        local proj = Combat.projectiles[i]
        
        -- Move
        proj.x = proj.x + proj.vx * dt
        proj.y = proj.y + proj.vy * dt
        proj.lifetime = proj.lifetime - dt
        
        -- Update trail
        table.insert(proj.trail, 1, {x = proj.x, y = proj.y, alpha = 1})
        if #proj.trail > 8 then
            table.remove(proj.trail)
        end
        for j, t in ipairs(proj.trail) do
            t.alpha = 1 - j / 8
        end
        
        local hit = false
        local hitX, hitY = proj.x, proj.y
        
        if proj.isPlayerSide then
            -- Hit enemies
            for _, enemy in ipairs(enemies) do
                if enemy.isAlive and Utils.circleCollision(
                    proj.x, proj.y, proj.radius,
                    enemy.x, enemy.y, enemy.radius
                ) then
                    hitX, hitY = enemy.x, enemy.y
                    
                    if proj.isAoe then
                        -- AoE damage
                        Combat.dealAoeDamage(hitX, hitY, proj.aoeRadius, proj.damage, true, player, enemies, allies, gameTime)
                        Combat.createAoeEffect(hitX, hitY, proj.aoeRadius, proj.color, 0.3)
                    else
                        -- Single target damage
                        Combat.dealDamage(enemy, proj.damage)
                    end
                    hit = true
                    break
                end
            end
        else
            -- Hit player
            if player.isAlive and Utils.circleCollision(
                proj.x, proj.y, proj.radius,
                player.x, player.y, player.radius
            ) then
                hitX, hitY = player.x, player.y
                
                if proj.isAoe then
                    Combat.dealAoeDamage(hitX, hitY, proj.aoeRadius, proj.damage, false, player, enemies, allies, gameTime)
                    Combat.createAoeEffect(hitX, hitY, proj.aoeRadius, proj.color, 0.3)
                else
                    Combat.dealDamage(player, proj.damage, gameTime)
                end
                hit = true
            end
            
            -- Hit allies
            if not hit then
                for _, ally in ipairs(allies) do
                    if ally.isAlive and Utils.circleCollision(
                        proj.x, proj.y, proj.radius,
                        ally.x, ally.y, ally.radius
                    ) then
                        hitX, hitY = ally.x, ally.y
                        
                        if proj.isAoe then
                            Combat.dealAoeDamage(hitX, hitY, proj.aoeRadius, proj.damage, false, player, enemies, allies, gameTime)
                            Combat.createAoeEffect(hitX, hitY, proj.aoeRadius, proj.color, 0.3)
                        else
                            Combat.dealDamage(ally, proj.damage)
                        end
                        hit = true
                        break
                    end
                end
            end
        end
        
        -- Check obstacle collision
        if not hit then
            for _, obs in ipairs(World.obstacles) do
                if Utils.circleRectCollision(proj.x, proj.y, proj.radius, obs.x, obs.y, obs.width, obs.height) then
                    hit = true
                    break
                end
            end
        end
        
        -- Remove if hit or expired
        if hit or proj.lifetime <= 0 or
           proj.x < 0 or proj.x > Config.world.width or
           proj.y < 0 or proj.y > Config.world.height then
            table.remove(Combat.projectiles, i)
        end
    end
end

-- Update AoE visual effects
function Combat.updateAoeEffects(dt)
    for i = #Combat.aoeEffects, 1, -1 do
        local aoe = Combat.aoeEffects[i]
        aoe.lifetime = aoe.lifetime - dt
        
        if aoe.lifetime <= 0 then
            table.remove(Combat.aoeEffects, i)
        end
    end
end

-- Deal damage to an entity
function Combat.dealDamage(entity, damage, gameTime)
    if Config.debug.invincible and entity.isPlayer then
        return
    end
    
    entity.hp = entity.hp - damage
    
    if entity.isPlayer and gameTime then
        entity.lastDamageTime = gameTime
    end
    
    if entity.hp <= 0 then
        entity.hp = 0
        entity.isAlive = false
    end
end

-- Melee attack (instant damage, optionally AoE)
function Combat.meleeAttack(attacker, target, damage, isAoe, aoeRadius, isPlayerSide, player, enemies, allies, gameTime)
    if isAoe then
        Combat.dealAoeDamage(attacker.x, attacker.y, aoeRadius, damage, isPlayerSide, player, enemies, allies, gameTime)
        Combat.createAoeEffect(attacker.x, attacker.y, aoeRadius, attacker.color or Colors.player, 0.25)
    else
        Combat.dealDamage(target, damage, gameTime)
    end
end

-- Find nearest enemy for an entity
function Combat.findNearestTarget(fromX, fromY, isPlayerSide, player, enemies, allies)
    local nearest = nil
    local nearestDist = math.huge
    
    if isPlayerSide then
        for _, enemy in ipairs(enemies) do
            if enemy.isAlive then
                local dist = Utils.distance(fromX, fromY, enemy.x, enemy.y)
                if dist < nearestDist then
                    nearestDist = dist
                    nearest = enemy
                end
            end
        end
    else
        if player.isAlive then
            local dist = Utils.distance(fromX, fromY, player.x, player.y)
            if dist < nearestDist then
                nearestDist = dist
                nearest = player
            end
        end
        for _, ally in ipairs(allies) do
            if ally.isAlive then
                local dist = Utils.distance(fromX, fromY, ally.x, ally.y)
                if dist < nearestDist then
                    nearestDist = dist
                    nearest = ally
                end
            end
        end
    end
    
    return nearest, nearestDist
end

-- Draw a projectile
function Combat.drawProjectile(proj)
    -- Trail
    for i, t in ipairs(proj.trail) do
        local size = proj.radius * (1 - i / #proj.trail)
        love.graphics.setColor(proj.color[1], proj.color[2], proj.color[3], t.alpha * 0.5)
        love.graphics.circle("fill", t.x, t.y, size)
    end
    
    -- Main projectile
    love.graphics.setColor(proj.color)
    love.graphics.circle("fill", proj.x, proj.y, proj.radius)
    
    -- Glow (larger for AoE)
    local glowSize = proj.isAoe and 2.0 or 1.5
    love.graphics.setColor(proj.color[1], proj.color[2], proj.color[3], 0.3)
    love.graphics.circle("fill", proj.x, proj.y, proj.radius * glowSize)
    
    -- Core
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.circle("fill", proj.x, proj.y, proj.radius * 0.4)
end

-- Draw AoE effects
function Combat.drawAoeEffects()
    for _, aoe in ipairs(Combat.aoeEffects) do
        local progress = 1 - (aoe.lifetime / aoe.maxLifetime)
        local alpha = (1 - progress) * 0.4
        
        -- Expanding ring
        local ringRadius = aoe.maxRadius * (0.5 + progress * 0.5)
        love.graphics.setColor(aoe.color[1], aoe.color[2], aoe.color[3], alpha)
        love.graphics.circle("fill", aoe.x, aoe.y, ringRadius)
        
        -- Edge ring
        love.graphics.setColor(aoe.color[1], aoe.color[2], aoe.color[3], alpha * 1.5)
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", aoe.x, aoe.y, ringRadius)
    end
end

-- Draw all projectiles
function Combat.drawProjectiles()
    Combat.drawAoeEffects()
    for _, proj in ipairs(Combat.projectiles) do
        Combat.drawProjectile(proj)
    end
end

-- Clear all projectiles
function Combat.clearProjectiles()
    Combat.projectiles = {}
    Combat.aoeEffects = {}
end

return Combat
