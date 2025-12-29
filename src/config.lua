-- config.lua
-- Game configuration settings
-- Edit these values to tweak gameplay!

local Config = {}

-- World settings
Config.world = {
    width = 3200,      -- Larger map!
    height = 2400,
    tileSize = 64,
    hasObstacles = false  -- Set to true to enable obstacles
}

-- Camera settings
Config.camera = {
    smoothing = 5  -- How quickly camera follows player (higher = faster)
}

-- Player settings
Config.player = {
    startX = 100,
    startY = 100,
    radius = 28,
    collisionRadius = 22,
    speed = 280,
    hp = 100,
    maxHp = 100,
    damage = 25,
    attackCooldown = 0.5,
    -- Health regeneration
    regenRate = 2,          -- HP regenerated per second
    regenDelay = 3          -- Seconds after taking damage before regen starts
}

-- Revival/Taming system
Config.revival = {
    corpseLifetime = 15,    -- Seconds before corpse disappears
    reviveRange = 80,       -- How close you need to be to revive
    reviveKey = "e"         -- Key to press to revive/tame
}

-- Combat settings
Config.combat = {
    attackRange = 200,          -- Range to start auto-attacking
    projectileSpeed = 400,      -- How fast projectiles travel
    projectileRadius = 6,
    projectileLifetime = 3,     -- Seconds before projectile disappears
    
    -- Ally settings
    allyAttackCooldown = 0.8,
    allyHpMultiplier = 0.8,     -- Allies get 80% of enemy's max HP when converted
    allyDamageMultiplier = 0.9, -- Allies do 90% of enemy's damage
    allySpeedMultiplier = 1.0,  -- Allies move at 100% of player speed (changed!)
    allyFollowDistance = 100,   -- How close allies try to stay to player
    allyAttackRange = 180       -- Range at which allies engage enemies
}

-- Unit separation settings (prevents stacking)
Config.separation = {
    allyToAlly = 150,           -- How hard allies push away from each other
    allyToPlayer = 200,         -- How hard allies push away from player
    enemyToEnemy = 120,         -- How hard enemies push away from each other
    minGap = 8                  -- Minimum gap between units
}

-- Visual settings
Config.visuals = {
    -- Player trail
    trailLength = 12,
    
    -- Bob animation
    playerBobSpeed = 12,
    playerBobAmount = 4,
    unitBobSpeed = 8,
    unitBobAmount = 3,
    
    -- Glow effects
    glowLayers = 3,
    glowSize = 6
}

-- Debug settings
Config.debug = {
    showCollisionRadius = false,
    showAttackRange = true,
    invincible = false
}

return Config

