-- entities.lua
-- Onmyoji-themed spirit enemies
-- Define all entity types here!

local Entities = {}

--[[
    ENEMY TYPE TEMPLATE:
    {
        name = "Spirit Name",
        type = "melee" | "ranged" | "hybrid" | "boss",
        damageType = "single" | "aoe",
        hp = 100,
        damage = 20,
        speed = 80,
        radius = 24,
        collisionRadius = 20,
        attackCooldown = 1.0,
        attackRange = 50,        -- Melee range (close) or ranged range (far)
        aggroRange = 300,
        color = {r, g, b},
        groupSize = {min, max},  -- How many spawn together
        
        -- AoE specific
        aoeRadius = 60,          -- Radius of AoE damage
        
        -- Visual
        glowColor = {r, g, b},   -- Optional glow color
    }
]]

-- Spirit enemy definitions (Onmyoji theme)
-- ALL UNITS SCALED UP for better visibility and longer battles!
Entities.enemyTypes = {
    -- ═══════════════════════════════════════════════════════════
    -- WEAK SPIRITS (Swarm types) - SCALED UP
    -- ═══════════════════════════════════════════════════════════
    
    zashiki_warashi = {
        name = "Zashiki Warashi",
        description = "Mischievous child spirits that attack in large swarms",
        type = "melee",
        damageType = "single",
        hp = 80,                 -- Much more HP (was 18)
        damage = 6,              -- Lower damage
        speed = 140,
        radius = 35,             -- Much bigger (was 16)
        collisionRadius = 30,
        attackCooldown = 1.0,
        attackRange = 80,        -- Must get close
        aggroRange = 400,
        color = {0.95, 0.75, 0.85},  -- Soft pink
        glowColor = {1.0, 0.8, 0.9},
        groupSize = {6, 12}
    },
    
    onibi = {
        name = "Onibi",
        description = "Floating spirit flames that explode on contact",
        type = "ranged",
        damageType = "aoe",
        hp = 100,                -- Much more HP (was 22)
        damage = 10,
        speed = 90,
        radius = 40,             -- Much bigger (was 18)
        collisionRadius = 35,
        attackCooldown = 1.8,
        attackRange = 280,
        aggroRange = 400,
        aoeRadius = 80,
        color = {0.3, 0.7, 1.0},     -- Spirit blue flame
        glowColor = {0.4, 0.8, 1.0},
        groupSize = {3, 5}
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- MEDIUM SPIRITS (Small groups) - SCALED UP
    -- ═══════════════════════════════════════════════════════════
    
    kodama_shade = {
        name = "Kodama Shade",
        description = "Corrupted tree spirits, slow but sturdy",
        type = "melee",
        damageType = "single",
        hp = 180,                -- Much more HP (was 45)
        damage = 12,
        speed = 70,
        radius = 50,             -- Much bigger (was 22)
        collisionRadius = 44,
        attackCooldown = 1.4,
        attackRange = 90,
        aggroRange = 350,
        color = {0.3, 0.5, 0.3},     -- Dark forest green
        glowColor = {0.4, 0.6, 0.3},
        groupSize = {2, 3}
    },
    
    gaki = {
        name = "Gaki",
        description = "Hungry ghosts driven by endless hunger",
        type = "melee",
        damageType = "single",
        hp = 140,                -- Much more HP (was 30)
        damage = 14,
        speed = 120,
        radius = 45,             -- Much bigger (was 20)
        collisionRadius = 40,
        attackCooldown = 1.1,
        attackRange = 85,
        aggroRange = 450,
        color = {0.6, 0.5, 0.7},     -- Ghostly purple
        glowColor = {0.7, 0.5, 0.8},
        groupSize = {2, 4}
    },
    
    shikigami_archer = {
        name = "Shikigami Archer",
        description = "Paper spirit archers, fragile but precise",
        type = "ranged",
        damageType = "single",
        hp = 160,                -- Much more HP (was 40)
        damage = 16,
        speed = 85,
        radius = 45,             -- Much bigger (was 20)
        collisionRadius = 40,
        attackCooldown = 1.5,
        attackRange = 350,
        aggroRange = 450,
        color = {0.9, 0.9, 0.8},     -- Paper white/cream
        glowColor = {1.0, 1.0, 0.9},
        groupSize = {2, 3}
    },
    
    yurei_veil = {
        name = "Yurei Veil",
        description = "Vengeful spirits shrouded in darkness",
        type = "melee",
        damageType = "single",
        hp = 220,                -- Much more HP (was 60)
        damage = 18,
        speed = 100,
        radius = 55,             -- Much bigger (was 24)
        collisionRadius = 48,
        attackCooldown = 1.3,
        attackRange = 95,
        aggroRange = 400,
        color = {0.2, 0.2, 0.3},     -- Dark shadowy
        glowColor = {0.3, 0.3, 0.5},
        groupSize = {1, 2}
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- ELITE SPIRITS (Solo or pairs) - SCALED UP
    -- ═══════════════════════════════════════════════════════════
    
    tengu_scout = {
        name = "Tengu Scout",
        description = "Swift crow demons, deadly at any range",
        type = "hybrid",
        damageType = "single",
        hp = 300,                -- Much more HP (was 80)
        damage = 20,
        speed = 160,
        radius = 60,             -- Much bigger (was 26)
        collisionRadius = 52,
        attackCooldown = 1.2,
        attackRange = 250,       -- Can attack from medium range
        meleeRange = 100,        -- Or get close for more damage
        aggroRange = 500,
        color = {0.15, 0.15, 0.2},   -- Crow black
        glowColor = {0.3, 0.2, 0.4},
        groupSize = {1, 2}
    },
    
    noroi_nushi = {
        name = "Noroi-nushi",
        description = "Curse master, spreads corruption in an area",
        type = "ranged",
        damageType = "aoe",
        hp = 450,                -- Much more HP (was 120)
        damage = 22,
        speed = 60,
        radius = 70,             -- Much bigger (was 30)
        collisionRadius = 62,
        attackCooldown = 2.2,
        attackRange = 320,
        aggroRange = 480,
        aoeRadius = 100,
        color = {0.5, 0.1, 0.5},     -- Dark magenta curse
        glowColor = {0.7, 0.2, 0.7},
        groupSize = {1, 1}           -- Always solo
    },
    
    oni_brute = {
        name = "Oni Brute",
        description = "Massive demon, ground-shaking attacks",
        type = "melee",
        damageType = "aoe",
        hp = 700,                -- Much more HP (was 200)
        damage = 30,
        speed = 55,
        radius = 90,             -- Much bigger (was 40)
        collisionRadius = 80,
        attackCooldown = 2.8,
        attackRange = 120,
        aggroRange = 420,
        aoeRadius = 120,
        color = {0.8, 0.2, 0.2},     -- Demon red
        glowColor = {1.0, 0.3, 0.2},
        groupSize = {1, 1}           -- Always solo
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- BOSS SPIRIT - SCALED UP
    -- ═══════════════════════════════════════════════════════════
    
    ubusuna_no_kami = {
        name = "Ubusuna no Kami",
        description = "Ancient land god, protector turned destroyer",
        type = "boss",
        damageType = "aoe",
        hp = 1200,               -- Much more HP (was 350)
        damage = 35,
        speed = 50,
        radius = 120,            -- Much bigger (was 50)
        collisionRadius = 105,
        attackCooldown = 3.0,
        attackRange = 380,
        aggroRange = 600,
        aoeRadius = 150,
        color = {0.9, 0.8, 0.3},     -- Divine gold
        glowColor = {1.0, 0.9, 0.5},
        groupSize = {1, 1}           -- Always solo
    },
}

-- Spawn configuration
-- Groups will spawn at random locations across the map
Entities.spawnConfig = {
    -- How many groups of each type to spawn
    groupCounts = {
        zashiki_warashi = 3,   -- 3 swarms of 6-12
        onibi = 4,             -- 4 groups of 3-5
        kodama_shade = 5,      -- 5 groups of 2-3
        gaki = 4,              -- 4 groups of 2-4
        shikigami_archer = 4,  -- 4 groups of 2-3
        yurei_veil = 5,        -- 5 groups of 1-2
        tengu_scout = 3,       -- 3 groups of 1-2
        noroi_nushi = 2,       -- 2 solo
        oni_brute = 2,         -- 2 solo
        ubusuna_no_kami = 1,   -- 1 boss
    },
    
    -- Minimum distance from player spawn
    minDistanceFromSpawn = 600,
    
    -- Minimum distance between group spawn points
    minDistanceBetweenGroups = 250,
}

-- Ally conversion settings
Entities.allyConversion = {
    hpPercent = 0.8,
    damagePercent = 0.9,
    radiusScale = 0.95,
    speedMatchPlayer = true
}

return Entities
