-- sprites.lua
-- Sprite sheet loading and animation handling

local Config = require("src.config")

local Sprites = {}

-- Animation class
local Animation = {}
Animation.__index = Animation

function Animation:new(spritesheet, frameWidth, frameHeight, frameCount, columns, frameDuration)
    local anim = setmetatable({}, Animation)
    
    anim.spritesheet = spritesheet
    anim.frameWidth = frameWidth
    anim.frameHeight = frameHeight
    anim.frameCount = frameCount
    anim.columns = columns
    anim.frameDuration = frameDuration or 0.1
    anim.currentFrame = 1
    anim.timer = 0
    anim.playing = true
    anim.loop = true
    anim.finished = false
    
    -- Create quads for each frame
    anim.quads = {}
    local imgWidth = spritesheet:getWidth()
    local imgHeight = spritesheet:getHeight()
    
    for i = 0, frameCount - 1 do
        local col = i % columns
        local row = math.floor(i / columns)
        local x = col * frameWidth
        local y = row * frameHeight
        
        anim.quads[i + 1] = love.graphics.newQuad(x, y, frameWidth, frameHeight, imgWidth, imgHeight)
    end
    
    return anim
end

function Animation:update(dt)
    if not self.playing then return end
    
    self.timer = self.timer + dt
    
    if self.timer >= self.frameDuration then
        self.timer = self.timer - self.frameDuration
        self.currentFrame = self.currentFrame + 1
        
        if self.currentFrame > self.frameCount then
            if self.loop then
                self.currentFrame = 1
            else
                self.currentFrame = self.frameCount
                self.playing = false
                self.finished = true
            end
        end
    end
end

function Animation:draw(x, y, scale, flipX, rotation, originX, originY)
    scale = scale or 1
    flipX = flipX or false
    rotation = rotation or 0
    
    local scaleX = flipX and -scale or scale
    local scaleY = scale
    
    -- Default origin to center of frame
    originX = originX or self.frameWidth / 2
    originY = originY or self.frameHeight / 2
    
    love.graphics.draw(
        self.spritesheet,
        self.quads[self.currentFrame],
        x, y,
        rotation,
        scaleX, scaleY,
        originX, originY
    )
end

function Animation:reset()
    self.currentFrame = 1
    self.timer = 0
    self.playing = true
    self.finished = false
end

function Animation:setFrame(frame)
    self.currentFrame = math.max(1, math.min(frame, self.frameCount))
end

function Animation:getCurrentQuad()
    return self.quads[self.currentFrame]
end

-- Player sprite manager
Sprites.PlayerSprites = {}

function Sprites.loadPlayerSprites(basePath)
    basePath = basePath or "assets/main-player/"
    
    local sprites = {}
    local spriteConfig = Config.sprites or {}
    
    -- Get frame durations from config or use defaults
    local idleDuration = spriteConfig.idleFrameDuration or 0.12
    local walkDuration = spriteConfig.walkFrameDuration or 0.05
    local attackDuration = spriteConfig.attackFrameDuration or 0.06
    local deathDuration = spriteConfig.deathFrameDuration or 0.1
    
    -- Load sprite sheets
    local success, result
    
    -- Idle animation (8 frames, 3 columns)
    success, result = pcall(love.graphics.newImage, basePath .. "idle_spritesheet.png")
    if success then
        sprites.idleSheet = result
        sprites.idle = Animation:new(sprites.idleSheet, 512, 768, 8, 3, idleDuration)
        sprites.idle.loop = true
        print("Loaded idle spritesheet successfully")
    else
        print("Warning: Could not load idle spritesheet: " .. tostring(result))
    end
    
    -- Walk animation (16 frames, 4 columns)
    success, result = pcall(love.graphics.newImage, basePath .. "walk_spritesheet.png")
    if success then
        sprites.walkSheet = result
        sprites.walk = Animation:new(sprites.walkSheet, 512, 768, 16, 4, walkDuration)
        sprites.walk.loop = true
        print("Loaded walk spritesheet successfully")
    else
        print("Warning: Could not load walk spritesheet: " .. tostring(result))
    end
    
    -- Attack animation (12 frames, 4 columns)
    success, result = pcall(love.graphics.newImage, basePath .. "attack_spritesheet.png")
    if success then
        sprites.attackSheet = result
        sprites.attack = Animation:new(sprites.attackSheet, 512, 768, 12, 4, attackDuration)
        sprites.attack.loop = false
        print("Loaded attack spritesheet successfully")
    else
        print("Warning: Could not load attack spritesheet: " .. tostring(result))
    end
    
    -- Death animation (12 frames, 4 columns)
    success, result = pcall(love.graphics.newImage, basePath .. "death_spritesheet.png")
    if success then
        sprites.deathSheet = result
        sprites.death = Animation:new(sprites.deathSheet, 512, 768, 12, 4, deathDuration)
        sprites.death.loop = false
        print("Loaded death spritesheet successfully")
    else
        print("Warning: Could not load death spritesheet: " .. tostring(result))
    end
    
    -- Current state
    sprites.currentAnim = "idle"
    sprites.facingLeft = false
    sprites.isAttacking = false
    sprites.scale = spriteConfig.playerScale or 0.08  -- Scale from config
    
    return sprites
end

function Sprites.updatePlayerSprites(sprites, state, dt)
    if not sprites then return end
    
    local prevAnim = sprites.currentAnim
    
    -- Determine which animation to play based on state
    if state == "dead" then
        sprites.currentAnim = "death"
    elseif state == "attacking" then
        sprites.currentAnim = "attack"
        sprites.isAttacking = true
    elseif state == "walking" then
        sprites.currentAnim = "walk"
    else
        sprites.currentAnim = "idle"
    end
    
    -- Reset animation if changed
    if prevAnim ~= sprites.currentAnim then
        local anim = sprites[sprites.currentAnim]
        if anim then
            anim:reset()
        end
    end
    
    -- Update current animation
    local anim = sprites[sprites.currentAnim]
    if anim then
        anim:update(dt)
        
        -- Check if attack animation finished
        if sprites.currentAnim == "attack" and anim.finished then
            sprites.isAttacking = false
        end
    end
end

function Sprites.drawPlayerSprite(sprites, x, y, facingLeft)
    if not sprites then return false end
    
    local anim = sprites[sprites.currentAnim]
    if not anim then return false end
    
    sprites.facingLeft = facingLeft or false
    
    local spriteConfig = Config.sprites or {}
    local originYOffset = spriteConfig.originYOffset or 0.7
    
    -- Calculate shadow size based on sprite scale
    local shadowWidth = 50 * sprites.scale / 0.12
    local shadowHeight = 18 * sprites.scale / 0.12
    
    -- Draw shadow at feet position
    love.graphics.setColor(0, 0, 0, 0.4)
    love.graphics.ellipse("fill", x, y + 8, shadowWidth, shadowHeight)
    
    -- Draw sprite with custom origin (feet at entity position)
    love.graphics.setColor(1, 1, 1, 1)
    local originX = anim.frameWidth / 2
    local originY = anim.frameHeight * originYOffset  -- Feet position
    
    anim:draw(x, y, sprites.scale, sprites.facingLeft, 0, originX, originY)
    
    return true
end

function Sprites.isAttackAnimationPlaying(sprites)
    if not sprites then return false end
    return sprites.isAttacking and sprites.currentAnim == "attack"
end

function Sprites.getAttackAnimationProgress(sprites)
    if not sprites or not sprites.attack then return 1 end
    return sprites.attack.currentFrame / sprites.attack.frameCount
end

-- Export Animation class for other uses
Sprites.Animation = Animation

return Sprites

