local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Trove = require(ReplicatedStorage.Shared.Classes.Trove)
local ripple = require(ReplicatedStorage.Shared.Classes.ripple)
local Curve = require(ReplicatedStorage.Shared.Utils.Curve)

local afterImagesFolder = Instance.new("Folder")
afterImagesFolder.Name = "AfterImages"
afterImagesFolder.Parent = workspace

local highlightTemplate = Instance.new("Highlight")
highlightTemplate.DepthMode = Enum.HighlightDepthMode.Occluded
highlightTemplate.OutlineTransparency = 1

local GRADIENTS = {
	Color3.fromRGB(83, 255, 103),
	Color3.fromRGB(83, 255, 226),
	Color3.fromRGB(0, 34, 255),
	Color3.fromRGB(255, 42, 74),
}
local NUMBER_OF_GRADIENTS = #GRADIENTS
local FULL_TRANSITION_TIME = 6.0

local NUMBER_OF_CACHED_CLONES = 20
local FADE_OUT_TIME = 1.5

local walkSpeedCurve: Curve.Curve = {
    {Position = 100, Value = 0.15},
    {Position = 40, Value = 0.18},
    {Position = 16, Value = 0.2},
    {Position = 0, Value = 0.3},
}


type TransparencyMap = { [BasePart | Decal]: number }
type CacheRecord = {
    inUse: boolean,
    model: Model,
    highlight: Highlight,
    descendants: { Instance },
    transparencyMap: TransparencyMap,
    motion: ripple.Motion<number>,
    effectTrove: Trove.Trove,
}


local function createCharacterTemplate(character: Model): Model?
    character.Archivable = true
    local characterTemplate = character:Clone()
    character.Archivable = false

    local humanoid = characterTemplate:FindFirstChildOfClass("Humanoid")
    if humanoid == nil then
        return nil
    end

    for _, state in pairs(Enum.HumanoidStateType:GetEnumItems()) do
        if state.Name == "None" then continue end
        humanoid:SetStateEnabled(state, false)
    end

    local humanoidRootPart = humanoid.RootPart
    if humanoidRootPart then
        humanoidRootPart.Anchored = true
    end

    local animator = humanoid:FindFirstChildOfClass("Animator")
    if animator then
        for _, animationTrack in ipairs(animator:GetPlayingAnimationTracks()) do
            animationTrack:Stop(0)
            animationTrack:Destroy()
        end
    end

    for _, child in ipairs(characterTemplate:GetDescendants()) do
        if child:IsA("Script") or child:IsA("LocalScript") then
            child:Destroy()
            continue
        end

        if child:IsA("BasePart") then
            child.CanCollide = false
            child.CanQuery = false
            child.CanTouch = false
            child.CastShadow = false
        elseif child:IsA("Motor6D") then
            child.Transform = CFrame.identity
        end
    end

    return characterTemplate
end

local function createCacheRecord(characterTemplate: Model, trove: Trove.Trove)
    local model = characterTemplate:Clone()
    model.Archivable = false

    local highlight = highlightTemplate:Clone()
    highlight.Parent = model

    local transparencyMap: TransparencyMap = {}
    local descendants = model:GetDescendants()
    for _, child in ipairs(descendants) do
        if child:IsA("BasePart") or child:IsA("Decal") then
            transparencyMap[child] = child.Transparency
        end
    end

    local motion = ripple.createMotion(0)
    motion:onStep(function(value)  
        for part, originalTransparency in pairs(transparencyMap) do
            part.Transparency = math.lerp(originalTransparency, 1, value)
        end
        highlight.FillTransparency = 0.4 + (0.6 * value)
    end)
    trove:Add(motion.stop :: any)

    local effectTrove = trove:Extend()
    return {
        inUse = false,
        model = model,
        transparencyMap = transparencyMap,
        descendants = descendants,
        highlight = highlight,
        motion = motion,
        effectTrove = effectTrove,
    }
end

return function(character: Model)
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid == nil then
        return
    end

    local characterTemplate = createCharacterTemplate(character)
    if characterTemplate == nil then
        return
    end

    local trove = Trove.new()

    -- local colorCorrection = Instance.new("ColorCorrectionEffect")
    -- colorCorrection.Parent = Lighting
    -- trove:Add(colorCorrection)

    -- TweenService:Create(colorCorrection, TweenInfo.new(1), {
    --     TintColor = Color3.fromRGB(121, 255, 119),
    -- }):Play()

    -- Store joints to reuse transforms
    local originalJointsMap = {} :: { [string]: Motor6D? }
    for _, joint in ipairs(character:GetDescendants()) do
        if not joint:IsA("Motor6D") then
            continue
        end
        originalJointsMap[joint.Name] = joint
    end


    local cloneCacheList = {} :: { CacheRecord }
    for i = 1, NUMBER_OF_CACHED_CLONES do
        table.insert(cloneCacheList, createCacheRecord(characterTemplate, trove))
    end

    local startTime = os.clock()
    local function createClone()
        local cacheRecord = cloneCacheList[1]
        if cacheRecord.inUse then
            return
        end
        table.remove(cloneCacheList, 1)
        table.insert(cloneCacheList, cacheRecord)

        cacheRecord.inUse = true
        
        local model = cacheRecord.model
        model:PivotTo(character:GetPivot())
        
        local now = os.clock()
        local timePassed = now - startTime
        local position = ((timePassed % FULL_TRANSITION_TIME) / FULL_TRANSITION_TIME) * NUMBER_OF_GRADIENTS
        local index = math.floor(position) + 1
        local alpha = position - math.floor(position)
        local nextIndex = (index % NUMBER_OF_GRADIENTS) + 1
        local startColor = GRADIENTS[index]
        local nextColor = GRADIENTS[nextIndex]
        cacheRecord.highlight.FillColor = startColor:Lerp(nextColor, alpha)
        cacheRecord.highlight.FillTransparency = 0.4

        for _, joint in ipairs(cacheRecord.descendants) do
            if not joint:IsA("Motor6D") then
                continue
            end
            local jointName = joint.Name
            local originalJoint = originalJointsMap[jointName]
            if originalJoint == nil then
                continue
            end
            joint.Transform = originalJoint.Transform
        end


        local motion = cacheRecord.motion
        motion:set(1)
        motion:forceStep()
        

        model.Parent = afterImagesFolder

        local effectTrove = cacheRecord.effectTrove
        effectTrove:Clean()
        effectTrove:Add(task.spawn(function()
            task.wait(0.01) -- Let it trail a bit so it doesn't spawn on the player
            motion:set(0)
            motion:forceStep()

            task.wait(FADE_OUT_TIME)

            motion:spring(1, { frequency = 0.3, tension = 1000, friction = 30, damping = 1 })
            effectTrove:Add(task.delay(0.3, function()
                model.Parent = nil
                cacheRecord.inUse = false
                effectTrove:Clean()
            end))
        end))
    end


    local walkSpeed = humanoid.WalkSpeed
    trove:Add(humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()  
        walkSpeed = humanoid.WalkSpeed
    end))

    local lastCreationTime = -1
    trove:Add(RunService.Heartbeat:Connect(function()
        local waitTime = Curve.getValueAtPosition(walkSpeedCurve, walkSpeed)

        local now = os.clock()
        if now - lastCreationTime < waitTime then
            return
        end
        lastCreationTime = now

        createClone()
    end))
end