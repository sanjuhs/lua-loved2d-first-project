-- colors.lua
-- Color palette for Onmyoji Spirit Tamer
-- All colors are in RGB format (0-1)

local Colors = {}

-- Mystical grassland background (slightly desaturated, ethereal)
Colors.grass1 = {0.15, 0.22, 0.18}      -- Dark mystical grass
Colors.grass2 = {0.18, 0.26, 0.21}      -- Light mystical grass
Colors.grassAccent = {0.12, 0.18, 0.14} -- Shadow/variation

-- Alternative background (uncomment to use purple theme)
-- Colors.bg1 = {0.12, 0.11, 0.18}
-- Colors.bg2 = {0.18, 0.16, 0.24}

-- Player colors
Colors.player = {0.98, 0.36, 0.35}      -- Coral red
Colors.playerGlow = {1.0, 0.5, 0.4, 0.3}
Colors.playerTrail = {0.98, 0.36, 0.35}

-- Ally colors
Colors.ally = {0.3, 0.9, 0.5}           -- Green tint for ally indicator
Colors.allyRing = {0.3, 0.95, 0.5, 0.6} -- Ally ring glow

-- Enemy colors (defaults - can be overridden in entities.lua)
Colors.purple = {0.65, 0.3, 0.85}
Colors.blue = {0.3, 0.5, 0.95}
Colors.black = {0.25, 0.25, 0.3}

-- Projectile colors
Colors.playerProjectile = {0.98, 0.36, 0.35}
Colors.allyProjectile = {0.3, 0.9, 0.5}

-- UI colors
Colors.accent = {0.4, 0.9, 0.8}         -- Cyan accent
Colors.hpBar = {0.2, 0.8, 0.3}          -- Green HP
Colors.hpBarMid = {0.9, 0.7, 0.2}       -- Yellow HP (medium)
Colors.hpBarLow = {0.9, 0.2, 0.2}       -- Red HP (low)
Colors.hpBarBg = {0.3, 0.1, 0.1}        -- HP bar background

-- Obstacle colors (wooden crates)
Colors.obstacle = {0.45, 0.28, 0.15}
Colors.obstacleDark = {0.32, 0.2, 0.1}
Colors.obstacleLight = {0.58, 0.38, 0.2}
Colors.obstacleAccent = {0.35, 0.22, 0.1}

-- Generic colors
Colors.shadow = {0, 0, 0, 0.3}
Colors.white = {1, 1, 1}
Colors.black_solid = {0, 0, 0}

-- Helper function to create color with alpha
function Colors.withAlpha(color, alpha)
    return {color[1], color[2], color[3], alpha}
end

-- Helper function to lighten a color
function Colors.lighten(color, amount)
    amount = amount or 0.2
    return {
        math.min(1, color[1] + amount),
        math.min(1, color[2] + amount),
        math.min(1, color[3] + amount),
        color[4] or 1
    }
end

-- Helper function to darken a color
function Colors.darken(color, amount)
    amount = amount or 0.2
    return {
        math.max(0, color[1] - amount),
        math.max(0, color[2] - amount),
        math.max(0, color[3] - amount),
        color[4] or 1
    }
end

return Colors

