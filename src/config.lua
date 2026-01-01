-- config.lua
-- Game configuration settings
-- Edit these values to tweak gameplay!

local Config = {}

-- World settings
Config.world = {
    width = 6400,       -- Much larger map!
    height = 4800,
    tileSize = 96,      -- Larger tiles
    hasObstacles = false  -- Set to true to enable obstacles
}

-- Camera settings
Config.camera = {
    smoothing = 5,      -- How quickly camera follows player (higher = faster)
    zoom = 0.6,         -- Starting camera zoom
    minZoom = 0.3,      -- Maximum zoom out
    maxZoom = 1.2,      -- Maximum zoom in
    zoomSpeed = 0.1     -- How fast to zoom per scroll
}

-- Player settings
Config.player = {
    startX = 200,
    startY = 200,
    radius = 50,            -- Larger collision area
    collisionRadius = 40,
    speed = 350,            -- Faster to cover larger map
    hp = 200,               -- More HP for longer battles
    maxHp = 200,
    damage = 15,            -- Lower damage = longer fights
    attackCooldown = 0.6,
    -- Health regeneration
    regenRate = 3,          -- HP regenerated per second
    regenDelay = 4          -- Seconds after taking damage before regen starts
}

-- Revival/Taming system
Config.revival = {
    corpseLifetime = 20,    -- Seconds before corpse disappears
    reviveRange = 120,      -- How close you need to be to revive (larger for bigger sprites)
    reviveKey = "e"         -- Key to press to revive/tame
}

-- Combat settings
Config.combat = {
    attackRange = 350,          -- Longer range for zoomed out view
    projectileSpeed = 500,      -- Faster projectiles
    projectileRadius = 10,      -- Larger projectiles
    projectileLifetime = 4,     -- Longer lifetime for larger map
    
    -- Ally settings
    allyAttackCooldown = 0.9,
    allyHpMultiplier = 0.8,     -- Allies get 80% of enemy's max HP when converted
    allyDamageMultiplier = 0.8, -- Allies do 80% of enemy's damage
    allySpeedMultiplier = 1.0,  -- Allies move at 100% of player speed
    allyFollowDistance = 200,   -- How close allies try to stay to player (increased)
    allyAttackRange = 300       -- Range at which allies engage enemies
}

-- Unit separation settings (prevents stacking) - INCREASED for less clustering
Config.separation = {
    allyToAlly = 400,           -- Much stronger push between allies (was 200)
    allyToPlayer = 450,         -- Stronger push from player (was 300)
    enemyToEnemy = 250,         -- Stronger enemy separation (was 180)
    minGap = 40                 -- Larger minimum gap (was 15)
}

-- Formation settings
Config.formations = {
    enabled = true,
    cycleKey = "f",             -- Key to cycle formations
    formations = {
        "circle",               -- Surround player in a circle
        "grid",                 -- Grid formation behind player (was "line")
        "wedge",                -- V-shape in front
        "spread",               -- Spread out wide
        "tight"                 -- Close formation
    },
    circleRadius = 180,         -- Distance for circle formation
    gridSpacing = 70,           -- Space between units in grid
    gridMaxCols = 5,            -- Maximum columns in grid formation
    gridStartDist = 120,        -- Distance behind player for first row
    wedgeAngle = 35,            -- Angle for wedge formation (degrees)
    wedgeSpacing = 80,          -- Space between wedge units
    spreadRadius = 300,         -- Distance for spread formation
    tightRadius = 100           -- Distance for tight formation
}

-- Visual settings
Config.visuals = {
    -- Player trail
    trailLength = 15,
    
    -- Bob animation
    playerBobSpeed = 10,
    playerBobAmount = 5,
    unitBobSpeed = 6,
    unitBobAmount = 4,
    
    -- Glow effects
    glowLayers = 4,
    glowSize = 10
}

-- Player sprite settings - SLOWER animations
Config.sprites = {
    playerScale = 0.35,         -- MUCH larger sprite! (~180x270 pixels in-game)
    idleFrameDuration = 0.18,   -- Slower idle (was 0.12)
    walkFrameDuration = 0.08,   -- Slower walk (was 0.05)
    attackFrameDuration = 0.10, -- Slower attack (was 0.06)
    deathFrameDuration = 0.15,  -- Slower death (was 0.1)
    originYOffset = 0.7         -- Feet position (higher = lower on sprite)
}

-- Minimap settings (smaller!)
Config.minimap = {
    width = 120,                -- Smaller width
    height = 90,                -- Smaller height
    fogOfWar = true,            -- Track explored areas
    explorationRadius = 400,    -- How far around player is revealed
    fogColor = {0.1, 0.1, 0.15, 0.9}  -- Color for unexplored areas
}

-- Environment decoration settings
Config.environment = {
    grassCount = 80,            -- Number of grass decorations
    treeCount = 15,             -- Number of trees (obstacles)
    rockCount = 20,             -- Number of rocks (small obstacles)
    grassScale = {0.08, 0.15},  -- Min/max scale for grass
    treeScale = {0.15, 0.25},   -- Min/max scale for trees
    rockScale = {0.12, 0.2},    -- Min/max scale for rocks
    treeCollisionRadius = 40,   -- Collision radius for trees
    rockCollisionRadius = 25,   -- Collision radius for rocks
    minDistFromSpawn = 300,     -- Min distance from player spawn
    minDistBetween = 100        -- Min distance between obstacles
}

-- Debug settings
Config.debug = {
    showCollisionRadius = false,
    showAttackRange = false,
    invincible = false
}

return Config
