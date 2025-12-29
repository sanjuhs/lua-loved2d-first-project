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
Entities.enemyTypes = {
    -- ═══════════════════════════════════════════════════════════
    -- WEAK SPIRITS (Swarm types)
    -- ═══════════════════════════════════════════════════════════
    
    zashiki_warashi = {
        name = "Zashiki Warashi",
        description = "Mischievous child spirits that attack in large swarms",
        type = "melee",
        damageType = "single",
        hp = 18,
        damage = 8,
        speed = 110,
        radius = 16,
        collisionRadius = 14,
        attackCooldown = 0.8,
        attackRange = 45,        -- Must get close
        aggroRange = 250,
        color = {0.95, 0.75, 0.85},  -- Soft pink
        glowColor = {1.0, 0.8, 0.9},
        groupSize = {8, 15}
    },
    
    onibi = {
        name = "Onibi",
        description = "Floating spirit flames that explode on contact",
        type = "ranged",
        damageType = "aoe",
        hp = 22,
        damage = 12,
        speed = 70,
        radius = 18,
        collisionRadius = 15,
        attackCooldown = 1.5,
        attackRange = 180,
        aggroRange = 280,
        aoeRadius = 50,
        color = {0.3, 0.7, 1.0},     -- Spirit blue flame
        glowColor = {0.4, 0.8, 1.0},
        groupSize = {3, 6}
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- MEDIUM SPIRITS (Small groups)
    -- ═══════════════════════════════════════════════════════════
    
    kodama_shade = {
        name = "Kodama Shade",
        description = "Corrupted tree spirits, slow but sturdy",
        type = "melee",
        damageType = "single",
        hp = 45,
        damage = 15,
        speed = 55,
        radius = 22,
        collisionRadius = 19,
        attackCooldown = 1.2,
        attackRange = 50,
        aggroRange = 200,
        color = {0.3, 0.5, 0.3},     -- Dark forest green
        glowColor = {0.4, 0.6, 0.3},
        groupSize = {2, 3}
    },
    
    gaki = {
        name = "Gaki",
        description = "Hungry ghosts driven by endless hunger",
        type = "melee",
        damageType = "single",
        hp = 30,
        damage = 18,
        speed = 95,
        radius = 20,
        collisionRadius = 17,
        attackCooldown = 0.9,
        attackRange = 48,
        aggroRange = 320,
        color = {0.6, 0.5, 0.7},     -- Ghostly purple
        glowColor = {0.7, 0.5, 0.8},
        groupSize = {2, 4}
    },
    
    shikigami_archer = {
        name = "Shikigami Archer",
        description = "Paper spirit archers, fragile but precise",
        type = "ranged",
        damageType = "single",
        hp = 40,
        damage = 22,
        speed = 65,
        radius = 20,
        collisionRadius = 17,
        attackCooldown = 1.3,
        attackRange = 220,
        aggroRange = 300,
        color = {0.9, 0.9, 0.8},     -- Paper white/cream
        glowColor = {1.0, 1.0, 0.9},
        groupSize = {2, 3}
    },
    
    yurei_veil = {
        name = "Yurei Veil",
        description = "Vengeful spirits shrouded in darkness",
        type = "melee",
        damageType = "single",
        hp = 60,
        damage = 25,
        speed = 75,
        radius = 24,
        collisionRadius = 20,
        attackCooldown = 1.1,
        attackRange = 55,
        aggroRange = 280,
        color = {0.2, 0.2, 0.3},     -- Dark shadowy
        glowColor = {0.3, 0.3, 0.5},
        groupSize = {1, 2}
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- ELITE SPIRITS (Solo or pairs)
    -- ═══════════════════════════════════════════════════════════
    
    tengu_scout = {
        name = "Tengu Scout",
        description = "Swift crow demons, deadly at any range",
        type = "hybrid",
        damageType = "single",
        hp = 80,
        damage = 28,
        speed = 130,
        radius = 26,
        collisionRadius = 22,
        attackCooldown = 1.0,
        attackRange = 150,       -- Can attack from medium range
        meleeRange = 60,         -- Or get close for more damage
        aggroRange = 350,
        color = {0.15, 0.15, 0.2},   -- Crow black
        glowColor = {0.3, 0.2, 0.4},
        groupSize = {1, 3}
    },
    
    noroi_nushi = {
        name = "Noroi-nushi",
        description = "Curse master, spreads corruption in an area",
        type = "ranged",
        damageType = "aoe",
        hp = 120,
        damage = 30,
        speed = 45,
        radius = 30,
        collisionRadius = 26,
        attackCooldown = 2.0,
        attackRange = 200,
        aggroRange = 320,
        aoeRadius = 70,
        color = {0.5, 0.1, 0.5},     -- Dark magenta curse
        glowColor = {0.7, 0.2, 0.7},
        groupSize = {1, 1}           -- Always solo
    },
    
    oni_brute = {
        name = "Oni Brute",
        description = "Massive demon, ground-shaking attacks",
        type = "melee",
        damageType = "aoe",
        hp = 200,
        damage = 45,
        speed = 40,
        radius = 40,
        collisionRadius = 35,
        attackCooldown = 2.5,
        attackRange = 70,
        aggroRange = 280,
        aoeRadius = 80,
        color = {0.8, 0.2, 0.2},     -- Demon red
        glowColor = {1.0, 0.3, 0.2},
        groupSize = {1, 1}           -- Always solo
    },
    
    -- ═══════════════════════════════════════════════════════════
    -- BOSS SPIRIT
    -- ═══════════════════════════════════════════════════════════
    
    ubusuna_no_kami = {
        name = "Ubusuna no Kami",
        description = "Ancient land god, protector turned destroyer",
        type = "boss",
        damageType = "aoe",
        hp = 350,
        damage = 55,
        speed = 35,
        radius = 50,
        collisionRadius = 45,
        attackCooldown = 2.8,
        attackRange = 250,
        aggroRange = 400,
        aoeRadius = 100,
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
        zashiki_warashi = 2,   -- 2 swarms of 8-15
        onibi = 3,             -- 3 groups of 3-6
        kodama_shade = 4,      -- 4 groups of 2-3
        gaki = 3,              -- 3 groups of 2-4
        shikigami_archer = 3,  -- 3 groups of 2-3
        yurei_veil = 4,        -- 4 groups of 1-2
        tengu_scout = 2,       -- 2 groups of 1-3
        noroi_nushi = 2,       -- 2 solo
        oni_brute = 2,         -- 2 solo
        ubusuna_no_kami = 1,   -- 1 boss
    },
    
    -- Minimum distance from player spawn
    minDistanceFromSpawn = 400,
    
    -- Minimum distance between group spawn points
    minDistanceBetweenGroups = 150,
}

-- Ally conversion settings
Entities.allyConversion = {
    hpPercent = 0.8,
    damagePercent = 0.9,
    radiusScale = 0.95,
    speedMatchPlayer = true
}

return Entities
