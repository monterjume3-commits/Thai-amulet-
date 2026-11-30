-- ถนนพระเครื่อง | Amulet Street v2.0 (merged edition)
if game.PlaceId ~= 116750055341696 then warn("[MoyXHub] Unsupported place"); return end
-- ถนนพระเครื่อง | Amulet Street Auto Gameplay + Profit Filter + Sell Fakes
-- F8 toggles. Exclusive Auto Play / DIG; VIP admission and temporary collision handling.
local P = game:GetService("Players").LocalPlayer
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local R = RS:WaitForChild("ShopRemotes")
local Act = R:WaitForChild("Act") :: RemoteFunction
local Push = R:WaitForChild("Push") :: RemoteEvent
local Look = R:WaitForChild("Look") :: RemoteEvent
local plot:any,counter:any,props:any,seat:any,tray:any,scanner:any,live:any,shelf:any,safe:any
local shopReady=false
local function refreshShop():boolean
    local id=P:GetAttribute("Plot")
    local plots=workspace:FindFirstChild("Plots")
    local assigned=if id~=nil and plots then plots:FindFirstChild("Plot"..tostring(id)) else nil
    plot=assigned and assigned:FindFirstChild("ShopScene")
    counter=plot and plot:FindFirstChild("Counter")
    props=plot and plot:FindFirstChild("Props")
    local function part(parent:any,group:string,name:string):any
        local g=parent and parent:FindFirstChild(group)
        local v=g and g:FindFirstChild(name)
        return if v and v:IsA("BasePart") then v else nil
    end
    seat=part(counter,"Chair","Seat");tray=part(counter,"PendingTray","Base")
    scanner=part(props,"Scanner","Body");live=part(props,"LiveSet","Table")
    shelf=part(counter,"ReturnShelf","Base");safe=part(props,"Safe","Body")
    shopReady=seat~=nil and tray~=nil
    return shopReady
end
refreshShop()
local cfg = {BuyTier = "common", BuyTierMode = "minimum", AutoNewPlayer = false, SmartStaff = true, MinBuy = 1, MaxBuy = 1000, AutoShowroom = false, AutoHaggle = false, HagglePct = 10, AutoBudget = false, Reserve = 2500, Buy = true, Sell = true, Open = true, Customer = true, Eye = true, Self = true, Scan = true, Cert = true, Store = true, AutoExpand = false, AutoGear = false, UpgradePriority = "ขยายร้านก่อน", Gear_scanSpeed = true, Gear_scanSlots = true, Gear_sign = true, Gear_tray = true, Gear_ringLight = true, Gear_liveSpeed = true, Gear_safeCap = true, AutoDig = false, AutoShovelBuy = false, AutoShovelEquip = false, AutoShovelRepair = false, AutoHire = false, Hire_host = true, Hire_runner = true, Hire_front = true, Hire_seller = true, Hire_clerk = true, FastLook = true, DirectWalk = true, UseProfitFilter = false, MinCond = 0, MinValue = 0, MinProfit = 0}
local loadModule: any = require
local lab = loadModule(RS:WaitForChild("AmuletLab"))
local shopConfig = loadModule(RS:WaitForChild("ShopConfig"))
local digConfig = loadModule(RS:WaitForChild("DigConfig"))
local function equal(a: any,b: any): boolean
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function classify(item: any): (boolean?,string)
    local model = lab.Models[item.Model]
    local spec = item.Spec
    if not model or not spec or type(spec.Features)~="table" then return nil,"ข้อมูลไม่ครบ" end
    local f = spec.Features
    local ref = lab.Genuine(item.Model).Features
    if model.Mesh then
        if type(f.Variant)~="string" then return nil,"ไม่พบพิมพ์" end
        if f.Variant ~= ref.Variant then return false,"พิมพ์ผิด: "..f.Variant end
        if f.Proc ~= nil and not equal(f.Proc,ref.Proc) then return false,"ตำหนิผิว/พิมพ์ผิด" end
    end
    for k,v in pairs(ref) do
        if f[k]==nil then return nil,"ขาดข้อมูล "..tostring(k) end
        if not equal(f[k],v) then return false,"ตำหนิผิด: "..tostring(k) end
    end
    for k in pairs(f) do
        if ref[k]==nil then return nil,"พบข้อมูลพิมพ์เพิ่มเติม "..tostring(k) end
    end
    return true,"ตรงกับพิมพ์แท้"
end
local env = getgenv()
-- Bundled mobile-ready MoyXHub dashboard.
local previous = env.MoyXHub
local previousCtl = env.MoyXCtl
local initialFarm = previous and previous.Flags and previous.Flags.Farm == true or false
local initialPaused = previous ~= nil -- pause on replacement; F8 resumes
if previous and previous.Flags then
    for k,v in pairs(cfg) do
        if type(previous.Flags[k]) == type(v) then (cfg :: any)[k] = previous.Flags[k] end
    end
end
if initialFarm then cfg.AutoDig=false end
cfg.HagglePct=10
-- The master switch exclusively owns all shop gameplay subfeatures.
local gameplayKeys={"Open","Customer","Eye","Self","Scan","Cert","Buy","Sell","Store","FastLook","DirectWalk","AutoHaggle","AutoShowroom"}
local function setGameplayFlags(v:boolean)
    for _,key in ipairs(gameplayKeys) do (cfg::any)[key]=v end
end
setGameplayFlags(initialFarm)
local function setDigFlags(v:boolean)
    cfg.AutoDig=v
    cfg.AutoShovelBuy=v
    cfg.AutoShovelEquip=v
    cfg.AutoShovelRepair=v
end
setDigFlags(cfg.AutoDig)
local gearKeys={"Gear_scanSlots","Gear_scanSpeed","Gear_liveSpeed","Gear_ringLight","Gear_sign","Gear_tray","Gear_safeCap"}
local function setGearFlags(v:boolean)
    cfg.AutoGear=v
    for _,key in ipairs(gearKeys) do (cfg::any)[key]=v end
end
setGearFlags(cfg.AutoGear)
local oldStats = {}
if previousCtl then
    for _,k in ipairs({"Real","Fake","Unknown","SelfCorrect","SelfWrong","UpgradeCount","Accepted","Attempts","LastVerdict","LastReason"}) do oldStats[k]=previousCtl[k] end
end
local UI: any = (function()
    local TS=game:GetService("TweenService")
    local Core=game:GetService("CoreGui")
    local preview=env.__PrismPreview
    if preview then pcall(function() preview:Destroy() end);env.__PrismPreview=nil end
    -- Prism UI library (embedded; no external download)
    local function loadPrism()
-- ==============================================================================
-- 2K PRISM // Shattered Prism Glass UI System for Roblox (Luau)
-- ==============================================================================

local genv = (getgenv and getgenv()) or _G
if genv.__TwoKPrism then
    pcall(function()
        genv.__TwoKPrism:Destroy()
    end)
    genv.__TwoKPrism = nil
end

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local StatsService = game:GetService("Stats")
local HttpService = game:GetService("HttpService")
local guiInset = game:GetService("GuiService"):GetGuiInset()

local localPlayer = Players.LocalPlayer
-- Phones/tablets: bigger window, taller rows and larger buttons so everything is tappable
local IS_TOUCH = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local PlayerGui = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")

pcall(function()
    for _, child in ipairs(CoreGui:GetChildren()) do
        if child.Name == "TwoKPrism" and child:IsA("ScreenGui") then
            child:Destroy()
        end
    end
end)

if PlayerGui then
    pcall(function()
        for _, child in ipairs(PlayerGui:GetChildren()) do
            if child.Name == "TwoKPrism" and child:IsA("ScreenGui") then
                child:Destroy()
            end
        end
    end)
end

pcall(function()
    local oldBlur = Lighting:FindFirstChild("TwoKPrismFrost")
    if oldBlur then
        oldBlur:Destroy()
    end
end)

-- ------------------------------------------------------------------------------
-- Maid Utility
-- ------------------------------------------------------------------------------
local Maid = {}
Maid.__index = Maid

function Maid.new()
    return setmetatable({ _tasks = {} }, Maid)
end

function Maid:GiveTask(taskItem)
    table.insert(self._tasks, taskItem)
    return taskItem
end

function Maid:DoCleaning()
    for i = #self._tasks, 1, -1 do
        local taskItem = self._tasks[i]
        self._tasks[i] = nil
        if typeof(taskItem) == "RBXScriptConnection" then
            taskItem:Disconnect()
        elseif typeof(taskItem) == "Instance" then
            taskItem:Destroy()
        elseif typeof(taskItem) == "function" then
            pcall(taskItem)
        elseif typeof(taskItem) == "thread" then
            pcall(task.cancel, taskItem)
        elseif typeof(taskItem) == "table" and type(taskItem.Destroy) == "function" then
            pcall(function()
                taskItem:Destroy()
            end)
        end
    end
end

function Maid:Destroy()
    self:DoCleaning()
end

local mainMaid = Maid.new()

-- ------------------------------------------------------------------------------
-- Parent Selection & ScreenGui Initialization
-- ------------------------------------------------------------------------------
local targetParent = nil
local canCoreGui = pcall(function()
    local testProbe = Instance.new("Folder")
    testProbe.Parent = CoreGui
    testProbe:Destroy()
    targetParent = CoreGui
end)

if not canCoreGui or not targetParent then
    targetParent = PlayerGui
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TwoKPrism"
screenGui.IgnoreGuiInset = true
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 9999
screenGui.Parent = targetParent
mainMaid:GiveTask(screenGui)

local camera = workspace.CurrentCamera

local blurEffect = Instance.new("BlurEffect")
blurEffect.Name = "TwoKPrismFrost"
blurEffect.Size = 0
blurEffect.Parent = Lighting
mainMaid:GiveTask(blurEffect)

-- ------------------------------------------------------------------------------
-- Themes and Palette Configuration
-- ------------------------------------------------------------------------------
local SAVE_FOLDER = "2KPrism"
local SAVE_PATH = SAVE_FOLDER .. "/settings.json"

local saved = {}
pcall(function()
    if isfile and isfile(SAVE_PATH) then
        saved = HttpService:JSONDecode(readfile(SAVE_PATH))
    end
end)

local CONFIG = {
    Title = "2K PRISM",
    Sub = "",
    Theme = "Ice",
    ToggleKey = Enum.KeyCode.RightControl,
}

local Themes = {
    Ice = {
        C1 = Color3.fromRGB(120, 230, 255),
        C2 = Color3.fromRGB(165, 135, 255),
        C3 = Color3.fromRGB(255, 135, 205),
    },
    Aurora = {
        C1 = Color3.fromRGB(90, 255, 190),
        C2 = Color3.fromRGB(90, 190, 255),
        C3 = Color3.fromRGB(170, 120, 255),
    },
    Ember = {
        C1 = Color3.fromRGB(255, 190, 90),
        C2 = Color3.fromRGB(255, 110, 110),
        C3 = Color3.fromRGB(255, 90, 190),
    },
    Mono = {
        C1 = Color3.fromRGB(255, 255, 255),
        C2 = Color3.fromRGB(190, 205, 225),
        C3 = Color3.fromRGB(255, 255, 255),
    },
}

local function buildColorSequence(theme)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.C1),
        ColorSequenceKeypoint.new(0.5, theme.C2),
        ColorSequenceKeypoint.new(1, theme.C3),
    })
end

local UI = {
    Visible = false,
    Frost = tonumber(saved.Frost) or 6,
    TintAlpha = tonumber(saved.TintAlpha) or 0.18,
    Parallax = saved.Parallax ~= false,
    ToggleKey = (type(saved.ToggleKey) == "string" and Enum.KeyCode:FromName(saved.ToggleKey)) or CONFIG.ToggleKey,
    CurrentThemeName = Themes[saved.Theme] and saved.Theme or CONFIG.Theme,
}

local userScaleMultiplier = tonumber(saved.UserScale) or 1.0
local currentTheme = Themes[UI.CurrentThemeName]

local saveQueued = false
local containerPos = Vector2.new(tonumber(saved.PosX) or 0, tonumber(saved.PosY) or 0)
local orbPos = Vector2.new(tonumber(saved.OrbX) or 74, tonumber(saved.OrbY) or 190)

local function saveSettings()
    if saveQueued or not writefile then return end
    saveQueued = true
    task.delay(0.5, function()
        saveQueued = false
        pcall(function()
            if makefolder and isfolder and not isfolder(SAVE_FOLDER) then
                makefolder(SAVE_FOLDER)
            end
            writefile(SAVE_PATH, HttpService:JSONEncode({
                Theme = UI.CurrentThemeName,
                Frost = UI.Frost,
                TintAlpha = UI.TintAlpha,
                Parallax = UI.Parallax,
                ToggleKey = UI.ToggleKey.Name,
                UserScale = userScaleMultiplier,
                PosX = containerPos.X,
                PosY = containerPos.Y,
                OrbX = orbPos.X,
                OrbY = orbPos.Y,
            }))
        end)
    end)
end
local currentColorSequence = buildColorSequence(currentTheme)
local accentCallbacks = {}

local function RegisterAccent(callback)
    table.insert(accentCallbacks, callback)
    pcall(callback, currentTheme, currentColorSequence)
    return function()
        local at = table.find(accentCallbacks, callback)
        if at then table.remove(accentCallbacks, at) end
    end
end

function UI:SetAccent(themeName)
    local selected = Themes[themeName]
    if not selected then return end
    UI.CurrentThemeName = themeName
    currentTheme = selected
    currentColorSequence = buildColorSequence(selected)
    for _, cb in ipairs(accentCallbacks) do
        pcall(cb, currentTheme, currentColorSequence)
    end
    saveSettings()
end

local function safeSpawn(fn, ...)
    if type(fn) ~= "function" then return end
    local params = { ... }
    task.spawn(function()
        local success, result = pcall(fn, unpack(params))
        if not success then
            warn("[2K PRISM Error]: " .. tostring(result))
        end
    end)
end

-- ------------------------------------------------------------------------------
-- Glass Slab Generator
-- ------------------------------------------------------------------------------
local allSlabs = {}
local allSurfaces = {}

local function makeGlass(parent, opts)
    opts = opts or {}
    local radius = opts.Radius or 10

    local root = Instance.new("Frame")
    root.Name = "SlabRoot"
    root.Size = opts.Size or UDim2.fromOffset(100, 100)
    root.Position = opts.Position or UDim2.fromOffset(0, 0)
    root.BackgroundTransparency = 1
    root.ClipsDescendants = false
    root.Parent = parent

    local slabScale = Instance.new("UIScale")
    slabScale.Scale = 1
    slabScale.Parent = root

    local surface = Instance.new("Frame")
    surface.Name = "Surface"
    surface.Size = UDim2.new(1, 0, 1, 0)
    surface.Position = UDim2.new(0, 0, 0, 0)
    surface.BackgroundColor3 = Color3.fromRGB(13, 17, 27)
    surface.BackgroundTransparency = UI.TintAlpha
    surface.BorderSizePixel = 0
    surface.Active = true -- sinks clicks so they never reach the game behind the glass
    surface.Parent = root

    local surfaceCorner = Instance.new("UICorner")
    surfaceCorner.CornerRadius = UDim.new(0, radius)
    surfaceCorner.Parent = surface

    local noise = Instance.new("ImageLabel")
    noise.Name = "Noise"
    noise.Size = UDim2.new(1, 0, 1, 0)
    noise.Position = UDim2.new(0, 0, 0, 0)
    noise.BackgroundTransparency = 1
    noise.Image = "rbxassetid://9968344227"
    noise.ScaleType = Enum.ScaleType.Tile
    noise.TileSize = UDim2.fromOffset(128, 128)
    noise.ImageTransparency = 0.93
    noise.Parent = surface

    local noiseCorner = Instance.new("UICorner")
    noiseCorner.CornerRadius = UDim.new(0, radius)
    noiseCorner.Parent = noise

    local sheen = Instance.new("Frame")
    sheen.Name = "Sheen"
    sheen.Size = UDim2.new(1, 0, 1, 0)
    sheen.Position = UDim2.new(0, 0, 0, 0)
    sheen.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    sheen.BackgroundTransparency = 0
    sheen.BorderSizePixel = 0
    sheen.Parent = surface

    local sheenCorner = Instance.new("UICorner")
    sheenCorner.CornerRadius = UDim.new(0, radius)
    sheenCorner.Parent = sheen

    local sheenGrad = Instance.new("UIGradient")
    sheenGrad.Rotation = 75
    sheenGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.86),
        NumberSequenceKeypoint.new(0.45, 0.97),
        NumberSequenceKeypoint.new(1, 1),
    })
    sheenGrad.Parent = sheen

    local specular = Instance.new("Frame")
    specular.Name = "Specular"
    specular.Size = UDim2.new(1, 0, 1, 0)
    specular.Position = UDim2.new(0, 0, 0, 0)
    specular.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    specular.BackgroundTransparency = 0
    specular.BorderSizePixel = 0
    specular.Parent = surface

    local specularCorner = Instance.new("UICorner")
    specularCorner.CornerRadius = UDim.new(0, radius)
    specularCorner.Parent = specular

    local specularGrad = Instance.new("UIGradient")
    specularGrad.Rotation = 115
    specularGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.42, 1),
        NumberSequenceKeypoint.new(0.50, 0.70),
        NumberSequenceKeypoint.new(0.58, 1),
        NumberSequenceKeypoint.new(1, 1),
    })
    specularGrad.Parent = specular

    local rim = Instance.new("Frame")
    rim.Name = "Rim"
    rim.Size = UDim2.new(1, 0, 1, 0)
    rim.Position = UDim2.new(0, 0, 0, 0)
    rim.BackgroundTransparency = 1
    rim.Parent = root

    local rimCorner = Instance.new("UICorner")
    rimCorner.CornerRadius = UDim.new(0, radius)
    rimCorner.Parent = rim

    local rimStroke = Instance.new("UIStroke")
    rimStroke.Thickness = 1.2
    rimStroke.Color = Color3.fromRGB(255, 255, 255)
    rimStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    rimStroke.Parent = rim

    local rimGrad = Instance.new("UIGradient")
    rimGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.05),
        NumberSequenceKeypoint.new(0.35, 0.75),
        NumberSequenceKeypoint.new(0.65, 0.90),
        NumberSequenceKeypoint.new(1, 0.45),
    })
    rimGrad.Parent = rimStroke

    local fringeGrads = {}
    local fringeStrokes = {}
    local fringeOffsets = { Vector2.new(1, 1), Vector2.new(-1, -1) }

    for idx, offsetVec in ipairs(fringeOffsets) do
        local fringeFrame = Instance.new("Frame")
        fringeFrame.Name = "Fringe_" .. idx
        fringeFrame.Size = UDim2.new(1, 0, 1, 0)
        fringeFrame.Position = UDim2.fromOffset(offsetVec.X, offsetVec.Y)
        fringeFrame.BackgroundTransparency = 1
        fringeFrame.Parent = root

        local fringeCorner = Instance.new("UICorner")
        fringeCorner.CornerRadius = UDim.new(0, radius)
        fringeCorner.Parent = fringeFrame

        local fringeStroke = Instance.new("UIStroke")
        fringeStroke.Thickness = 1
        fringeStroke.Transparency = 0.72
        fringeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        fringeStroke.Color = (idx == 1 and currentTheme.C1) or currentTheme.C3
        fringeStroke.Parent = fringeFrame

        local fGrad = Instance.new("UIGradient")
        fGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.35, 0.75),
            NumberSequenceKeypoint.new(0.65, 0.90),
            NumberSequenceKeypoint.new(1, 0.45),
        })
        fGrad.Parent = fringeStroke

        table.insert(fringeGrads, fGrad)
        table.insert(fringeStrokes, fringeStroke)
    end

    local unregisterFringe = RegisterAccent(function(theme)
        if fringeStrokes[1] then fringeStrokes[1].Color = theme.C1 end
        if fringeStrokes[2] then fringeStrokes[2].Color = theme.C3 end
    end)

    local inner = Instance.new("Frame")
    inner.Name = "Inner"
    inner.Position = UDim2.fromOffset(1, 1)
    inner.Size = UDim2.new(1, -2, 1, -2)
    inner.BackgroundTransparency = 1
    inner.Parent = root

    local innerCorner = Instance.new("UICorner")
    innerCorner.CornerRadius = UDim.new(0, math.max(0, radius - 1))
    innerCorner.Parent = inner

    local innerStroke = Instance.new("UIStroke")
    innerStroke.Thickness = 1
    innerStroke.Color = Color3.fromRGB(255, 255, 255)
    innerStroke.Transparency = 0.93
    innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    innerStroke.Parent = inner

    local content = Instance.new("Frame")
    content.Name = "Content"
    content.Size = UDim2.new(1, 0, 1, 0)
    content.Position = UDim2.new(0, 0, 0, 0)
    content.BackgroundTransparency = 1
    content.Visible = false
    content.Parent = root

    local slab = {
        Root = root,
        Scale = slabScale,
        Surface = surface,
        Content = content,
        Rim = rimGrad,
        RimStroke = rimStroke,
        Fringe = fringeGrads,
        FringeStrokes = fringeStrokes,
        Specular = specularGrad,
        Layers = { noise, sheen, specular },
        InnerStroke = innerStroke,
        Unaccent = unregisterFringe,
        Locked = true,
        Sweeping = false,
        Blend = 0,
        Depth = opts.Depth or 0,
        Lag = opts.Lag or 0,
        Base = opts.Position or UDim2.fromOffset(0, 0),
        Follow = Vector2.new(0, 0),
        LastOffset = Vector2.new(9999, 9999),
    }

    if opts.Track ~= false then
        table.insert(allSlabs, slab)
    end
    table.insert(allSurfaces, surface)
    return slab
end

-- ------------------------------------------------------------------------------
-- UI Layout Construction
-- ------------------------------------------------------------------------------
local container = Instance.new("Frame")
container.Name = "Container"
container.Size = UDim2.fromOffset(680, 440)
container.AnchorPoint = Vector2.new(0.5, 0.5)
container.Position = UDim2.new(0.5, 0, 0.5, 0)
container.BackgroundTransparency = 1
container.ClipsDescendants = false
container.Parent = screenGui

local containerScale = Instance.new("UIScale")
containerScale.Scale = 1
containerScale.Parent = container

local clampContainer = nil -- Forward declaration

local function updateViewportScaling()
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if vp.X <= 0 or vp.Y <= 0 then return end

    local isTouch = IS_TOUCH
    -- Touch: phones are small, so use most of the screen (leaving room for Roblox's top bar)
    local targetRatioW = isTouch and 0.94 or 0.85
    local targetRatioH = isTouch and 0.86 or 0.84

    local maxFitW = (vp.X * targetRatioW) / 680
    local maxFitH = (vp.Y * targetRatioH) / 440
    local baseFit = math.min(maxFitW, maxFitH)

    local minScale = isTouch and 0.50 or 0.50
    local maxScale = isTouch and 1.00 or 1.15
    local baseScale = math.clamp(baseFit, minScale, maxScale)

    local finalScale = math.clamp(baseScale * userScaleMultiplier, 0.35, 1.45)
    containerScale.Scale = finalScale

    if clampContainer then
        containerPos = clampContainer(containerPos)
        container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
    end
end

function UI:SetScale(multiplier)
    userScaleMultiplier = math.clamp(multiplier, 0.40, 1.60)
    updateViewportScaling()
    saveSettings()
end

function UI:GetScale()
    return containerScale.Scale, userScaleMultiplier
end

mainMaid:GiveTask(camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateViewportScaling))
updateViewportScaling()

local splinterLayer = Instance.new("Folder")
splinterLayer.Name = "SplinterLayer"
splinterLayer.Parent = screenGui

local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastStack"
toastContainer.Size = UDim2.fromOffset(280, 440)
toastContainer.AnchorPoint = Vector2.new(1, 1)
toastContainer.Position = UDim2.new(1, -20, 1, -20)
toastContainer.BackgroundTransparency = 1
toastContainer.ClipsDescendants = false
toastContainer.Parent = screenGui

local topSlab = makeGlass(container, {
    Size = UDim2.fromOffset(680, 62),
    Position = UDim2.fromOffset(0, 0),
    Radius = 10,
    Depth = 2,
    Lag = 0.32,
})

local dockSlab = makeGlass(container, {
    Size = UDim2.fromOffset(112, 370),
    Position = UDim2.fromOffset(0, 70),
    Radius = 10,
    Depth = 4,
    Lag = 0.22,
})

local mainSlab = makeGlass(container, {
    Size = UDim2.fromOffset(560, 330),
    Position = UDim2.fromOffset(120, 70),
    Radius = 10,
    Depth = 3,
    Lag = 0.27,
})

local statusSlab = makeGlass(container, {
    Size = UDim2.fromOffset(560, 32),
    Position = UDim2.fromOffset(120, 408),
    Radius = 8,
    Depth = 3,
    Lag = 0.17,
})

-- ------------------------------------------------------------------------------
-- Geometry Helpers
-- ------------------------------------------------------------------------------
local function makePrismMark(parent, size, pos)
    local wrapper = Instance.new("Frame")
    wrapper.Name = "PrismMark"
    wrapper.Size = size or UDim2.fromOffset(26, 26)
    wrapper.Position = pos or UDim2.fromOffset(0, 0)
    wrapper.BackgroundTransparency = 1
    wrapper.Parent = parent

    local diamond1 = Instance.new("Frame")
    diamond1.Size = UDim2.fromOffset(15, 15)
    diamond1.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond1.Position = UDim2.new(0.40, 0, 0.50, 0)
    diamond1.Rotation = 45
    diamond1.BackgroundTransparency = 1
    diamond1.Parent = wrapper

    local d1Corner = Instance.new("UICorner")
    d1Corner.CornerRadius = UDim.new(0, 2)
    d1Corner.Parent = diamond1

    local d1Stroke = Instance.new("UIStroke")
    d1Stroke.Thickness = 1.2
    d1Stroke.Color = currentTheme.C1
    d1Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    d1Stroke.Parent = diamond1

    local diamond2 = Instance.new("Frame")
    diamond2.Size = UDim2.fromOffset(12, 12)
    diamond2.AnchorPoint = Vector2.new(0.5, 0.5)
    diamond2.Position = UDim2.new(0.60, 0, 0.50, 0)
    diamond2.Rotation = 45
    diamond2.BackgroundTransparency = 1
    diamond2.Parent = wrapper

    local d2Corner = Instance.new("UICorner")
    d2Corner.CornerRadius = UDim.new(0, 2)
    d2Corner.Parent = diamond2

    local d2Stroke = Instance.new("UIStroke")
    d2Stroke.Thickness = 1.2
    d2Stroke.Color = currentTheme.C2
    d2Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    d2Stroke.Parent = diamond2

    RegisterAccent(function(theme)
        d1Stroke.Color = theme.C1
        d2Stroke.Color = theme.C2
    end)

    return wrapper
end

-- ------------------------------------------------------------------------------
-- TOP Slab Elements & Drag Mechanism
-- ------------------------------------------------------------------------------
makePrismMark(topSlab.Content, UDim2.fromOffset(26, 26), UDim2.fromOffset(16, 18))

local hasSub = CONFIG.Sub and CONFIG.Sub ~= ""

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.fromOffset(240, 22)
titleLabel.AnchorPoint = hasSub and Vector2.new(0, 0) or Vector2.new(0, 0.5)
titleLabel.Position = hasSub and UDim2.fromOffset(50, 11) or UDim2.new(0, 50, 0.5, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Font = Enum.Font.Michroma
titleLabel.Text = CONFIG.Title
titleLabel.TextSize = 18
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = topSlab.Content

local titleGrad = Instance.new("UIGradient")
titleGrad.Color = currentColorSequence
titleGrad.Parent = titleLabel
RegisterAccent(function(_, seq)
    titleGrad.Color = seq
end)

local subLabel = nil
if hasSub then
    subLabel = Instance.new("TextLabel")
    subLabel.Name = "Subtitle"
    subLabel.Size = UDim2.fromOffset(240, 16)
    subLabel.Position = UDim2.fromOffset(50, 34)
    subLabel.BackgroundTransparency = 1
    subLabel.Font = Enum.Font.GothamMedium
    subLabel.Text = CONFIG.Sub
    subLabel.TextSize = 11
    subLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.Parent = topSlab.Content
end

local rightControls = Instance.new("Frame")
rightControls.Name = "RightControls"
rightControls.Size = UDim2.fromOffset(330, 36)
rightControls.AnchorPoint = Vector2.new(1, 0.5)
rightControls.Position = UDim2.new(1, -12, 0.5, 0)
rightControls.BackgroundTransparency = 1
rightControls.Parent = topSlab.Content

local rightLayout = Instance.new("UIListLayout")
rightLayout.FillDirection = Enum.FillDirection.Horizontal
rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
rightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightLayout.Padding = UDim.new(0, 8)
rightLayout.Parent = rightControls

local function makeChip(name, initialText, order)
    local chip = Instance.new("Frame")
    chip.Name = name
    chip.Size = UDim2.fromOffset(68, 24)
    chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    chip.BackgroundTransparency = 0.95
    chip.LayoutOrder = order
    chip.Parent = rightControls

    local chipCorner = Instance.new("UICorner")
    chipCorner.CornerRadius = UDim.new(0, 6)
    chipCorner.Parent = chip

    local chipStroke = Instance.new("UIStroke")
    chipStroke.Thickness = 1
    chipStroke.Color = Color3.fromRGB(255, 255, 255)
    chipStroke.Transparency = 0.90
    chipStroke.Parent = chip

    local chipLabel = Instance.new("TextLabel")
    chipLabel.Name = "Label"
    chipLabel.Size = UDim2.new(1, 0, 1, 0)
    chipLabel.BackgroundTransparency = 1
    chipLabel.Font = Enum.Font.GothamMedium
    chipLabel.Text = initialText
    chipLabel.TextSize = 11
    chipLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    chipLabel.Parent = chip

    return chipLabel
end

local fpsChip = makeChip("FPSChip", "FPS 060", 1)
local pingChip = makeChip("PingChip", "PING 00", 2)
if IS_TOUCH then -- free the title bar for bigger buttons on phones
    fpsChip.Parent.Visible = false
    pingChip.Parent.Visible = false
end

local function makeTopButton(textChar, order, onClick)
    local btn = Instance.new("TextButton")
    btn.Name = "Button_" .. textChar
    btn.Size = IS_TOUCH and UDim2.fromOffset(34, 34) or UDim2.fromOffset(26, 26)
    btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    btn.BackgroundTransparency = 0.95
    btn.Font = Enum.Font.GothamMedium
    btn.Text = textChar
    btn.TextSize = IS_TOUCH and 16 or 13
    btn.TextColor3 = Color3.fromRGB(186, 198, 220)
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = rightControls

    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn

    local btnStroke = Instance.new("UIStroke")
    btnStroke.Thickness = 1
    btnStroke.Color = Color3.fromRGB(255, 255, 255)
    btnStroke.Transparency = 0.90
    btnStroke.Parent = btn

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.88, TextColor3 = Color3.fromRGB(236, 243, 255) }):Play()
    end)

    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundTransparency = 0.95, TextColor3 = Color3.fromRGB(186, 198, 220) }):Play()
    end)

    btn.MouseButton1Click:Connect(function()
        safeSpawn(onClick)
    end)

    return btn
end

makeTopButton("−", 1, function()
    userScaleMultiplier = math.clamp(userScaleMultiplier - 0.10, 0.40, 1.50)
    updateViewportScaling()
    saveSettings()
    UI:SetStatus("ปรับขนาดหน้าต่าง: " .. math.round(userScaleMultiplier * 100) .. "%")
end)

makeTopButton("+", 2, function()
    userScaleMultiplier = math.clamp(userScaleMultiplier + 0.10, 0.40, 1.50)
    updateViewportScaling()
    saveSettings()
    UI:SetStatus("ปรับขนาดหน้าต่าง: " .. math.round(userScaleMultiplier * 100) .. "%")
end)

local minimizeBtn = makeTopButton("▁", 3, function()
    UI:Minimize()
end)

makeTopButton("▾", 4, function()
    UI:Toggle(false)
end)

makeTopButton("✕", 5, function()
    UI:Destroy()
end)

-- Container Drag Logic via TOP slab
clampContainer = function(wanted)
    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    local s = containerScale.Scale
    local halfW, halfH = 340 * s, 220 * s
    local maxX = math.max(10, (vp.X / 2) - halfW - 10)
    local maxY = math.max(10, (vp.Y / 2) - halfH - 10)
    return Vector2.new(
        math.clamp(wanted.X, -maxX, maxX),
        math.clamp(wanted.Y, -maxY, maxY)
    )
end

containerPos = clampContainer(containerPos)
container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
for _, slab in ipairs(allSlabs) do
    slab.Follow = containerPos
end

local isDraggingContainer = false
local dragOrigin = Vector2.new(0, 0)
local containerOrigin = Vector2.new(0, 0)

topSlab.Surface.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingContainer = true
        dragOrigin = Vector2.new(input.Position.X, input.Position.Y)
        containerOrigin = containerPos
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isDraggingContainer and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local currentMouse = Vector2.new(input.Position.X, input.Position.Y)
        containerPos = clampContainer(containerOrigin + (currentMouse - dragOrigin))
        container.Position = UDim2.new(0.5, containerPos.X, 0.5, containerPos.Y)
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isDraggingContainer and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isDraggingContainer = false
        saveSettings()
    end
end))

-- ------------------------------------------------------------------------------
-- Interactive Corner Resize Grip Handle & Touch Pinch
-- ------------------------------------------------------------------------------
local resizeGrip = Instance.new("Frame")
resizeGrip.Name = "ResizeGrip"
resizeGrip.Size = UDim2.fromOffset(32, 32)
resizeGrip.AnchorPoint = Vector2.new(1, 1)
resizeGrip.Position = UDim2.new(1, 0, 1, 0)
resizeGrip.BackgroundTransparency = 1
resizeGrip.ZIndex = 80
resizeGrip.Parent = container

local gripLabel = Instance.new("TextLabel")
gripLabel.Name = "GripIcon"
gripLabel.Size = UDim2.new(1, 0, 1, 0)
gripLabel.BackgroundTransparency = 1
gripLabel.Text = "◢"
gripLabel.TextColor3 = Color3.fromRGB(180, 200, 230)
gripLabel.TextTransparency = 0.50
gripLabel.Font = Enum.Font.GothamBold
gripLabel.TextSize = 18
gripLabel.TextXAlignment = Enum.TextXAlignment.Right
gripLabel.TextYAlignment = Enum.TextYAlignment.Bottom
gripLabel.ZIndex = 81
gripLabel.Parent = resizeGrip

local isResizing = false
local resizeStartPos = Vector2.zero
local resizeStartMultiplier = 1.0

resizeGrip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isResizing = true
        resizeStartPos = Vector2.new(input.Position.X, input.Position.Y)
        resizeStartMultiplier = userScaleMultiplier
        gripLabel.TextColor3 = currentTheme.C2
        gripLabel.TextTransparency = 0.10
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isResizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local curPos = Vector2.new(input.Position.X, input.Position.Y)
        local delta = curPos - resizeStartPos
        local scaleDelta = (delta.X + delta.Y) / 450
        userScaleMultiplier = math.clamp(resizeStartMultiplier + scaleDelta, 0.40, 1.50)
        updateViewportScaling()
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isResizing and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isResizing = false
        gripLabel.TextColor3 = Color3.fromRGB(180, 200, 230)
        gripLabel.TextTransparency = 0.50
        saveSettings()
        UI:SetStatus("ปรับขนาดหน้าต่างเป็น: " .. math.round(userScaleMultiplier * 100) .. "%")
    end
end))

-- Minimize / Expand: collapse to the title bar and back
local isMinimized = false
function UI:Minimize(state)
    if state == nil then state = not isMinimized end
    isMinimized = state
    for _, s in ipairs({ dockSlab, mainSlab, statusSlab }) do
        s.Root.Visible = not state
    end
    resizeGrip.Visible = not state
    minimizeBtn.Text = state and "▢" or "▁"
end
function UI:IsMinimized()
    return isMinimized
end

-- Mobile Two-Finger Pinch to Zoom
mainMaid:GiveTask(UserInputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
    if not UI.Visible then return end
    if state == Enum.UserInputState.Change then
        local delta = (scale - 1) * 0.05
        userScaleMultiplier = math.clamp(userScaleMultiplier + delta, 0.40, 1.50)
        updateViewportScaling()
    elseif state == Enum.UserInputState.End then
        saveSettings()
        UI:SetStatus("ปรับขนาดหน้าต่างเป็น: " .. math.round(userScaleMultiplier * 100) .. "%")
    end
end))

-- ------------------------------------------------------------------------------
-- DOCK Slab & Lens Mechanism
-- ------------------------------------------------------------------------------
local dockLens = Instance.new("Frame")
dockLens.Name = "DockLens"
dockLens.Size = UDim2.new(1, -16, 0, 30)
dockLens.Position = UDim2.fromOffset(8, 14)
dockLens.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
dockLens.BackgroundTransparency = 0.94
dockLens.Parent = dockSlab.Content

local lensCorner = Instance.new("UICorner")
lensCorner.CornerRadius = UDim.new(0, 6)
lensCorner.Parent = dockLens

local lensStroke = Instance.new("UIStroke")
lensStroke.Thickness = 1.2
lensStroke.Color = currentTheme.C1
lensStroke.Transparency = 0.35
lensStroke.Parent = dockLens

RegisterAccent(function(theme)
    lensStroke.Color = theme.C1
end)

local sessionStart = os.clock()

local dockPlayer = Instance.new("TextLabel")
dockPlayer.Name = "DockPlayer"
dockPlayer.AnchorPoint = Vector2.new(0, 1)
dockPlayer.Position = UDim2.new(0, 10, 1, -28)
dockPlayer.Size = UDim2.new(1, -20, 0, 16)
dockPlayer.BackgroundTransparency = 1
dockPlayer.Font = Enum.Font.GothamMedium
dockPlayer.Text = localPlayer and localPlayer.DisplayName or ""
dockPlayer.TextSize = 12
dockPlayer.TextColor3 = Color3.fromRGB(236, 243, 255)
dockPlayer.TextXAlignment = Enum.TextXAlignment.Left
dockPlayer.TextTruncate = Enum.TextTruncate.AtEnd
dockPlayer.Parent = dockSlab.Content

local dockClock = Instance.new("TextLabel")
dockClock.Name = "DockClock"
dockClock.AnchorPoint = Vector2.new(0, 1)
dockClock.Position = UDim2.new(0, 10, 1, -10)
dockClock.Size = UDim2.new(1, -20, 0, 16)
dockClock.BackgroundTransparency = 1
dockClock.Font = Enum.Font.Michroma
dockClock.Text = "00:00:00"
dockClock.TextSize = 11
dockClock.TextColor3 = currentTheme.C1
dockClock.TextXAlignment = Enum.TextXAlignment.Left
dockClock.Parent = dockSlab.Content
RegisterAccent(function(theme)
    dockClock.TextColor3 = theme.C1
end)

local tabButtonsList = {}
local registeredTabs = {}
local activeTab = nil

-- ------------------------------------------------------------------------------
-- STATUS Slab Elements
-- ------------------------------------------------------------------------------
local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusText"
statusLabel.Size = UDim2.new(0.65, 0, 1, 0)
statusLabel.Position = UDim2.fromOffset(14, 0)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.Text = "IDLE"
statusLabel.TextSize = 12
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Parent = statusSlab.Content

function UI:SetStatus(message)
    statusLabel.Text = tostring(message)
end

local activeCounterFrame = Instance.new("Frame")
activeCounterFrame.Name = "ActiveCounter"
activeCounterFrame.Size = UDim2.new(0.32, 0, 1, 0)
activeCounterFrame.AnchorPoint = Vector2.new(1, 0)
activeCounterFrame.Position = UDim2.new(1, -14, 0, 0)
activeCounterFrame.BackgroundTransparency = 1
activeCounterFrame.Parent = statusSlab.Content

local activeCounterLayout = Instance.new("UIListLayout")
activeCounterLayout.FillDirection = Enum.FillDirection.Horizontal
activeCounterLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
activeCounterLayout.VerticalAlignment = Enum.VerticalAlignment.Center
activeCounterLayout.SortOrder = Enum.SortOrder.LayoutOrder
activeCounterLayout.Padding = UDim.new(0, 8)
activeCounterLayout.Parent = activeCounterFrame

local pulseDot = Instance.new("Frame")
pulseDot.Name = "PulseDot"
pulseDot.Size = UDim2.fromOffset(7, 7)
pulseDot.BackgroundColor3 = currentTheme.C1
pulseDot.BackgroundTransparency = 0.2
pulseDot.LayoutOrder = 1
pulseDot.Parent = activeCounterFrame

local dotCorner = Instance.new("UICorner")
dotCorner.CornerRadius = UDim.new(1, 0)
dotCorner.Parent = pulseDot

RegisterAccent(function(theme)
    pulseDot.BackgroundColor3 = theme.C1
end)

local activeCountLabel = Instance.new("TextLabel")
activeCountLabel.Name = "CountLabel"
activeCountLabel.Size = UDim2.fromOffset(80, 20)
activeCountLabel.BackgroundTransparency = 1
activeCountLabel.Font = Enum.Font.Michroma
activeCountLabel.Text = "0 ACTIVE"
activeCountLabel.TextSize = 10
activeCountLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
activeCountLabel.TextXAlignment = Enum.TextXAlignment.Right
activeCountLabel.LayoutOrder = 2
activeCountLabel.Parent = activeCounterFrame

local rimState = "Idle"

local function applyRimState()
    local color = Color3.fromRGB(255, 255, 255)
    if rimState == "Running" then
        color = currentTheme.C1
    elseif rimState == "Error" then
        color = Color3.fromRGB(255, 80, 90)
    end
    for _, slab in ipairs(allSlabs) do
        slab.RimStroke.Color = color
        if rimState == "Idle" and not slab.Locked then
            slab.RimStroke.Transparency = 0
        end
    end
end
RegisterAccent(applyRimState)

-- "Idle", "Running" or "Error". Toggles drive Idle/Running; Error sticks until cleared.
function UI:SetState(stateName)
    rimState = stateName
    applyRimState()
end

local totalActiveToggles = 0
local function updateActiveCounter(delta)
    totalActiveToggles = math.max(0, totalActiveToggles + delta)
    activeCountLabel.Text = string.format("%d ACTIVE", totalActiveToggles)
    if rimState ~= "Error" then
        UI:SetState(totalActiveToggles > 0 and "Running" or "Idle")
    end
end

-- ------------------------------------------------------------------------------
-- Floating 2K Button (always on screen, opens and closes the menu)
-- ------------------------------------------------------------------------------
local crackBurst -- assigned below, the button fires it on press

local ORB_SIZE = 60

local orb = Instance.new("Frame")
orb.Name = "PrismOrb"
orb.Size = UDim2.fromOffset(ORB_SIZE, ORB_SIZE)
orb.AnchorPoint = Vector2.new(0.5, 0.5)
orb.BackgroundColor3 = Color3.fromRGB(8, 11, 19)
orb.BackgroundTransparency = 0.10
orb.Active = true
orb.ZIndex = 40
orb.Parent = screenGui
mainMaid:GiveTask(orb)

local function placeOrb(wanted)
    local vp = camera.ViewportSize
    orbPos = Vector2.new(math.clamp(wanted.X, 34, vp.X - 34), math.clamp(wanted.Y, 34, vp.Y - 34))
    orb.Position = UDim2.fromOffset(orbPos.X, orbPos.Y)
end
placeOrb(orbPos)

local orbCorner = Instance.new("UICorner")
orbCorner.CornerRadius = UDim.new(1, 0)
orbCorner.Parent = orb

local orbScale = Instance.new("UIScale")
orbScale.Parent = orb

-- Shockwave rings
local orbRings = {}
for index = 1, 2 do
    local ring = Instance.new("Frame")
    ring.Name = "Ring" .. index
    ring.AnchorPoint = Vector2.new(0.5, 0.5)
    ring.Position = UDim2.new(0.5, 0, 0.5, 0)
    ring.Size = UDim2.fromOffset(ORB_SIZE, ORB_SIZE)
    ring.BackgroundTransparency = 1
    ring.Parent = orb

    local ringCorner = Instance.new("UICorner")
    ringCorner.CornerRadius = UDim.new(1, 0)
    ringCorner.Parent = ring

    local ringStroke = Instance.new("UIStroke")
    ringStroke.Thickness = 1.5
    ringStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    ringStroke.Parent = ring

    orbRings[index] = { Frame = ring, Stroke = ringStroke, Phase = (index - 1) / 2 }
end
RegisterAccent(function(theme)
    orbRings[1].Stroke.Color = theme.C1
    orbRings[2].Stroke.Color = theme.C3
end)

local orbNoise = Instance.new("ImageLabel")
orbNoise.Name = "OrbNoise"
orbNoise.Size = UDim2.new(1, 0, 1, 0)
orbNoise.BackgroundTransparency = 1
orbNoise.Image = "rbxassetid://9968344227"
orbNoise.ScaleType = Enum.ScaleType.Tile
orbNoise.TileSize = UDim2.fromOffset(64, 64)
orbNoise.ImageTransparency = 0.90
orbNoise.Parent = orb

local orbNoiseCorner = Instance.new("UICorner")
orbNoiseCorner.CornerRadius = UDim.new(1, 0)
orbNoiseCorner.Parent = orbNoise

-- Diagonal shine that crosses the glass
local orbShine = Instance.new("Frame")
orbShine.Name = "Shine"
orbShine.Size = UDim2.new(1, 0, 1, 0)
orbShine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
orbShine.BorderSizePixel = 0
orbShine.Parent = orb

local orbShineCorner = Instance.new("UICorner")
orbShineCorner.CornerRadius = UDim.new(1, 0)
orbShineCorner.Parent = orbShine

local orbShineGrad = Instance.new("UIGradient")
orbShineGrad.Rotation = 35
orbShineGrad.Transparency = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.42, 1),
    NumberSequenceKeypoint.new(0.50, 0.55),
    NumberSequenceKeypoint.new(0.58, 1),
    NumberSequenceKeypoint.new(1, 1),
})
orbShineGrad.Parent = orbShine

local orbStroke = Instance.new("UIStroke")
orbStroke.Thickness = 2
orbStroke.Color = Color3.fromRGB(255, 255, 255)
orbStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
orbStroke.Parent = orb

local orbStrokeGrad = Instance.new("UIGradient")
orbStrokeGrad.Color = currentColorSequence
orbStrokeGrad.Parent = orbStroke
RegisterAccent(function(_, seq)
    orbStrokeGrad.Color = seq
end)

-- "2K": two colour-split copies behind a metallic face
local function makeOrbText(name, transparency)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.Michroma
    label.Text = "2K"
    label.TextSize = 20
    label.TextColor3 = Color3.fromRGB(255, 255, 255)
    label.TextTransparency = transparency
    label.Parent = orb
    return label
end

local orbSplitA = makeOrbText("SplitA", 0.30)
local orbSplitB = makeOrbText("SplitB", 0.30)
local orbFace = makeOrbText("Face", 0)

local orbFaceGrad = Instance.new("UIGradient")
orbFaceGrad.Parent = orbFace

RegisterAccent(function(theme)
    orbSplitA.TextColor3 = theme.C1
    orbSplitB.TextColor3 = theme.C3
    orbFaceGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, theme.C1),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
end)

-- Spark circling the rim
local orbOrbit = Instance.new("Frame")
orbOrbit.Name = "Orbit"
orbOrbit.Size = UDim2.new(1, 0, 1, 0)
orbOrbit.BackgroundTransparency = 1
orbOrbit.Parent = orb

local orbSpark = Instance.new("Frame")
orbSpark.Name = "Spark"
orbSpark.AnchorPoint = Vector2.new(0.5, 0.5)
orbSpark.Position = UDim2.new(0.5, 0, 0, 0)
orbSpark.Size = UDim2.fromOffset(7, 7)
orbSpark.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
orbSpark.BorderSizePixel = 0
orbSpark.Parent = orbOrbit

local orbSparkCorner = Instance.new("UICorner")
orbSparkCorner.CornerRadius = UDim.new(1, 0)
orbSparkCorner.Parent = orbSpark

local orbSparkStroke = Instance.new("UIStroke")
orbSparkStroke.Thickness = 2
orbSparkStroke.Transparency = 0.45
orbSparkStroke.Parent = orbSpark
RegisterAccent(function(theme)
    orbSparkStroke.Color = theme.C1
end)

local function updateOrb(dt)
    local clock = os.clock()
    orbStrokeGrad.Rotation = (orbStrokeGrad.Rotation + dt * 120) % 360
    orbFaceGrad.Rotation = (orbFaceGrad.Rotation + dt * 90) % 360
    orbOrbit.Rotation = (orbOrbit.Rotation + dt * 150) % 360
    orbShineGrad.Offset = Vector2.new(((clock * 0.35) % 1) * 4 - 2, 0)

    for _, ring in ipairs(orbRings) do
        local phase = (clock / 1.9 + ring.Phase) % 1
        local size = ORB_SIZE + 34 * phase
        ring.Frame.Size = UDim2.fromOffset(size, size)
        ring.Stroke.Transparency = 0.25 + 0.75 * phase
    end

    local glitching = (clock % 3.2) < 0.14
    local split = glitching and (2 + math.random() * 2) or 1
    local lift = glitching and 1 or 0
    orbSplitA.Position = UDim2.fromOffset(-split, lift)
    orbSplitB.Position = UDim2.fromOffset(split, -lift)
end

local function tweenOrbScale(value)
    TweenService:Create(orbScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Scale = value,
    }):Play()
end

local isDraggingOrb = false
local isHoveringOrb = false
local orbDragStart = Vector2.new(0, 0)
local orbOrigin = Vector2.new(0, 0)
local orbTravelDist = 0

orb.MouseEnter:Connect(function()
    isHoveringOrb = true
    if not isDraggingOrb then tweenOrbScale(1.12) end
end)

orb.MouseLeave:Connect(function()
    isHoveringOrb = false
    if not isDraggingOrb then tweenOrbScale(1) end
end)

orb.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDraggingOrb = true
        orbTravelDist = 0
        orbDragStart = Vector2.new(input.Position.X, input.Position.Y)
        orbOrigin = orbPos
        tweenOrbScale(0.9)
    end
end)

mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
    if isDraggingOrb and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local diff = Vector2.new(input.Position.X, input.Position.Y) - orbDragStart
        orbTravelDist = math.max(orbTravelDist, diff.Magnitude)
        if orbTravelDist > 6 then
            placeOrb(orbOrigin + diff)
        end
    end
end))

mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
    if isDraggingOrb and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        isDraggingOrb = false
        tweenOrbScale(isHoveringOrb and 1.12 or 1)
        if orbTravelDist <= 6 then
            crackBurst(orb.AbsolutePosition + orb.AbsoluteSize / 2)
            UI:Toggle()
        else
            saveSettings()
        end
    end
end))

-- ------------------------------------------------------------------------------
-- Glass Crack Burst
-- ------------------------------------------------------------------------------
crackBurst = function(origin)
    for _ = 1, 4 do
        local pos = origin
        local angle = math.random() * math.pi * 2
        for step = 1, 6 do
            angle = angle + (math.random() - 0.5) * 1.1
            local length = math.random(18, 46)
            local nextPos = pos + Vector2.new(math.cos(angle), math.sin(angle)) * length
            local mid = (pos + nextPos) / 2

            local seg = Instance.new("Frame")
            seg.Name = "Crack"
            seg.AnchorPoint = Vector2.new(0.5, 0.5)
            seg.Size = UDim2.fromOffset(length, 2)
            seg.Position = UDim2.fromOffset(mid.X, mid.Y + guiInset.Y)
            seg.Rotation = math.deg(angle)
            seg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            seg.BackgroundTransparency = 1
            seg.BorderSizePixel = 0
            seg.ZIndex = 50
            seg.Parent = splinterLayer

            local grad = Instance.new("UIGradient")
            grad.Color = currentColorSequence
            grad.Parent = seg

            task.delay(step * 0.018, function()
                seg.BackgroundTransparency = 0.05
                local fade = TweenService:Create(seg, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    BackgroundTransparency = 1,
                })
                fade.Completed:Connect(function()
                    seg:Destroy()
                end)
                fade:Play()
            end)

            pos = nextPos
        end
    end
end

-- ------------------------------------------------------------------------------
-- Toast Notification System
-- ------------------------------------------------------------------------------
local activeToasts = {}

local function reflowToastStack()
    for index, toastRecord in ipairs(activeToasts) do
        local targetY = 440 - (#activeToasts - index + 1) * 72
        TweenService:Create(toastRecord.Slab.Root, TweenInfo.new(0.40, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.fromOffset(0, targetY)
        }):Play()
    end
end

local function removeToast(toastRecord)
    local foundIndex = table.find(activeToasts, toastRecord)
    if not foundIndex then return end
    table.remove(activeToasts, foundIndex)

    local exitTween = TweenService:Create(toastRecord.Slab.Root, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
        Position = UDim2.fromOffset(320, toastRecord.Slab.Root.Position.Y.Offset)
    })
    exitTween:Play()
    exitTween.Completed:Connect(function()
        local slab = toastRecord.Slab
        slab.Unaccent()
        toastRecord.Unaccent()
        local at = table.find(allSurfaces, slab.Surface)
        if at then table.remove(allSurfaces, at) end
        slab.Root:Destroy()
    end)

    reflowToastStack()
end

function UI:Notify(options)
    options = options or {}
    local toastTitle = string.upper(options.Title or "SYSTEM")
    local toastDesc = options.Text or ""
    local duration = options.Duration or 3

    if #activeToasts >= 4 then
        removeToast(activeToasts[1])
    end

    local toastSlab = makeGlass(toastContainer, {
        Size = UDim2.fromOffset(280, 64),
        Position = UDim2.fromOffset(320, 368),
        Radius = 8,
        Depth = 0,
        Lag = 0,
        Track = false,
    })

    toastSlab.Content.Visible = true
    toastSlab.Specular.Offset = Vector2.new(-1, 0)

    local toastTitleLabel = Instance.new("TextLabel")
    toastTitleLabel.Size = UDim2.new(1, -24, 0, 18)
    toastTitleLabel.Position = UDim2.fromOffset(12, 10)
    toastTitleLabel.BackgroundTransparency = 1
    toastTitleLabel.Font = Enum.Font.Michroma
    toastTitleLabel.Text = toastTitle
    toastTitleLabel.TextSize = 12
    toastTitleLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
    toastTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    toastTitleLabel.Parent = toastSlab.Content

    local toastBodyLabel = Instance.new("TextLabel")
    toastBodyLabel.Size = UDim2.new(1, -24, 0, 24)
    toastBodyLabel.Position = UDim2.fromOffset(12, 28)
    toastBodyLabel.BackgroundTransparency = 1
    toastBodyLabel.Font = Enum.Font.GothamMedium
    toastBodyLabel.Text = toastDesc
    toastBodyLabel.TextSize = 12
    toastBodyLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
    toastBodyLabel.TextXAlignment = Enum.TextXAlignment.Left
    toastBodyLabel.TextWrapped = true
    toastBodyLabel.Parent = toastSlab.Content

    local progressBar = Instance.new("Frame")
    progressBar.Size = UDim2.new(1, 0, 0, 2)
    progressBar.Position = UDim2.new(0, 0, 1, -2)
    progressBar.BackgroundColor3 = currentTheme.C1
    progressBar.BorderSizePixel = 0
    progressBar.Parent = toastSlab.Content

    local unregisterBar = RegisterAccent(function(theme)
        progressBar.BackgroundColor3 = theme.C1
    end)

    TweenService:Create(progressBar, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
        Size = UDim2.new(0, 0, 0, 2)
    }):Play()

    TweenService:Create(toastSlab.Specular, TweenInfo.new(0.50, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Offset = Vector2.new(1, 0)
    }):Play()

    local record = { Slab = toastSlab, Unaccent = unregisterBar }
    table.insert(activeToasts, record)
    reflowToastStack()

    task.delay(duration, function()
        removeToast(record)
    end)
end

-- ------------------------------------------------------------------------------
-- Tab Switching & Row Entry Transition
-- ------------------------------------------------------------------------------
local isKeybindListeningGlobal = false

local function switchTab(tabRecord)
    if activeTab == tabRecord then return end
    local previousTab = activeTab
    activeTab = tabRecord

    local targetY = tabRecord.Button.Position.Y.Offset
    TweenService:Create(dockLens, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Position = UDim2.fromOffset(8, targetY)
    }):Play()

    TweenService:Create(dockLens, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = UDim2.new(1, -16, 0, 40)
    }):Play()

    task.delay(0.18, function()
        TweenService:Create(dockLens, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = UDim2.new(1, -16, 0, 30)
        }):Play()
    end)

    for _, registered in ipairs(registeredTabs) do
        local isCurrent = (registered == tabRecord)
        TweenService:Create(registered.Button, TweenInfo.new(0.2), {
            TextColor3 = isCurrent and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(214, 224, 240)
        }):Play()
    end

    if previousTab then
        previousTab.Page.Visible = false
    end

    tabRecord.Page.Visible = true

    local rowCount = math.min(#tabRecord.Rows, 8)
    for idx = 1, rowCount do
        local row = tabRecord.Rows[idx]
        row.Wrapper.Position = UDim2.new(0, 0, 0, 8)
        row.Wrapper.BackgroundTransparency = 1
        row.Stroke.Transparency = 1
        if row.Title then row.Title.TextTransparency = 1 end
        if row.Desc then row.Desc.TextTransparency = 1 end

        task.delay((idx - 1) * 0.02, function()
            TweenService:Create(row.Wrapper, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Position = UDim2.new(0, 0, 0, 0),
                BackgroundTransparency = 0.95,
            }):Play()
            TweenService:Create(row.Stroke, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Transparency = 0.93,
            }):Play()
            if row.Title then
                TweenService:Create(row.Title, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    TextTransparency = 0,
                }):Play()
            end
            if row.Desc then
                TweenService:Create(row.Desc, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    TextTransparency = 0,
                }):Play()
            end
        end)
    end

    for idx = 9, #tabRecord.Rows do
        local row = tabRecord.Rows[idx]
        row.Wrapper.Position = UDim2.new(0, 0, 0, 0)
        row.Wrapper.BackgroundTransparency = 0.95
        row.Stroke.Transparency = 0.93
        if row.Title then row.Title.TextTransparency = 0 end
        if row.Desc then row.Desc.TextTransparency = 0 end
    end
end

-- ------------------------------------------------------------------------------
-- Widget Builder Implementation
-- ------------------------------------------------------------------------------
local function createRowBase(parent, hasDesc, customHeight)
    local baseHeight = customHeight or (hasDesc and 52 or 40)
    if IS_TOUCH and not customHeight then baseHeight = baseHeight + 8 end

    local rowContainer = Instance.new("Frame")
    rowContainer.Name = "RowContainer"
    rowContainer.Size = UDim2.new(1, 0, 0, baseHeight)
    rowContainer.BackgroundTransparency = 1
    rowContainer.ClipsDescendants = false
    rowContainer.Parent = parent

    local inner = Instance.new("Frame")
    inner.Name = "Inner"
    inner.Size = UDim2.new(1, 0, 1, 0)
    inner.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    inner.BackgroundTransparency = 0.95
    inner.Parent = rowContainer

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 6)
    corner.Parent = inner

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = 0.93
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = inner

    inner.MouseEnter:Connect(function()
        TweenService:Create(inner, TweenInfo.new(0.15), { BackgroundTransparency = 0.90 }):Play()
    end)

    inner.MouseLeave:Connect(function()
        TweenService:Create(inner, TweenInfo.new(0.15), { BackgroundTransparency = 0.95 }):Play()
    end)

    return rowContainer, inner, stroke
end

local function attachLabels(inner, nameText, descText)
    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.Text = nameText or ""
    title.TextSize = 13
    title.TextColor3 = Color3.fromRGB(236, 243, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.TextTruncate = Enum.TextTruncate.AtEnd
    title.Parent = inner

    local desc = nil
    if descText and descText ~= "" then
        title.Size = UDim2.new(1, -75, 0, 18)
        title.Position = UDim2.fromOffset(12, 8)

        desc = Instance.new("TextLabel")
        desc.Name = "Desc"
        desc.Size = UDim2.new(1, -75, 0, 16)
        desc.Position = UDim2.fromOffset(12, 28)
        desc.BackgroundTransparency = 1
        desc.Font = Enum.Font.GothamMedium
        desc.Text = descText
        desc.TextSize = 11
        desc.TextColor3 = Color3.fromRGB(186, 198, 220)
        desc.TextXAlignment = Enum.TextXAlignment.Left
        desc.TextTruncate = Enum.TextTruncate.AtEnd
        desc.Parent = inner
    else
        title.Size = UDim2.new(1, -75, 1, 0)
        title.Position = UDim2.fromOffset(12, 0)
    end

    return title, desc
end

-- ------------------------------------------------------------------------------
-- Tab / Section Construction
-- ------------------------------------------------------------------------------
function UI:Tab(tabTitle)
    tabTitle = string.upper(tabTitle or "TAB")
    local tabIndex = #registeredTabs + 1

    local tabButton = Instance.new("TextButton")
    tabButton.Name = "TabBtn_" .. tabTitle
    tabButton.Size = UDim2.new(1, -16, 0, 30)
    tabButton.Position = UDim2.fromOffset(8, 14 + (tabIndex - 1) * 36)
    tabButton.BackgroundTransparency = 1
    tabButton.Font = Enum.Font.Michroma
    tabButton.Text = tabTitle
    tabButton.TextSize = 12
    tabButton.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    tabButton.TextStrokeTransparency = 0.55
    tabButton.TextColor3 = Color3.fromRGB(214, 224, 240)
    tabButton.AutoButtonColor = false
    tabButton.Parent = dockSlab.Content

    local pageFrame = Instance.new("ScrollingFrame")
    pageFrame.Name = "Page_" .. tabTitle
    pageFrame.Size = UDim2.new(1, 0, 1, 0)
    pageFrame.BackgroundTransparency = 1
    pageFrame.BorderSizePixel = 0
    pageFrame.ScrollBarThickness = 2
    pageFrame.ScrollBarImageColor3 = Color3.fromRGB(186, 198, 220)
    pageFrame.ScrollBarImageTransparency = 0.50
    pageFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    pageFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    pageFrame.Visible = false
    pageFrame.Parent = mainSlab.Content

    local pageLayout = Instance.new("UIListLayout")
    pageLayout.FillDirection = Enum.FillDirection.Vertical
    pageLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
    pageLayout.Padding = UDim.new(0, 8)
    pageLayout.Parent = pageFrame

    local pagePadding = Instance.new("UIPadding")
    pagePadding.PaddingTop = UDim.new(0, 12)
    pagePadding.PaddingBottom = UDim.new(0, 12)
    pagePadding.PaddingLeft = UDim.new(0, 12)
    pagePadding.PaddingRight = UDim.new(0, 12)
    pagePadding.Parent = pageFrame

    local tabRecord = {
        Button = tabButton,
        Page = pageFrame,
        Rows = {},
    }

    table.insert(registeredTabs, tabRecord)

    tabButton.MouseButton1Click:Connect(function()
        switchTab(tabRecord)
    end)

    if #registeredTabs == 1 then
        switchTab(tabRecord)
    end

    local TabApi = {}

    function TabApi:Section(sectionTitle)
        sectionTitle = string.upper(sectionTitle or "SECTION")

        local secFrame = Instance.new("Frame")
        secFrame.Name = "Section_" .. sectionTitle
        secFrame.Size = UDim2.new(1, 0, 0, 22)
        secFrame.BackgroundTransparency = 1
        secFrame.Parent = pageFrame

        local secLabel = Instance.new("TextLabel")
        secLabel.Name = "SecLabel"
        secLabel.Size = UDim2.fromOffset(200, 22)
        secLabel.BackgroundTransparency = 1
        secLabel.Font = Enum.Font.Michroma
        secLabel.Text = sectionTitle
        secLabel.TextSize = 10
        secLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
        secLabel.TextXAlignment = Enum.TextXAlignment.Left
        secLabel.Parent = secFrame

        local hairline = Instance.new("Frame")
        hairline.Name = "Hairline"
        hairline.AnchorPoint = Vector2.new(0, 0.5)
        hairline.Position = UDim2.new(0, 204, 0.5, 0)
        hairline.Size = UDim2.new(1, -208, 0, 1)
        hairline.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        hairline.BorderSizePixel = 0
        hairline.Parent = secFrame

        local hairGrad = Instance.new("UIGradient")
        hairGrad.Color = currentColorSequence
        hairGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0),
            NumberSequenceKeypoint.new(1, 0.85),
        })
        hairGrad.Parent = hairline
        RegisterAccent(function(_, seq)
            hairGrad.Color = seq
        end)

        local SecApi = {}

        local function registerRow(wrapper, stroke, titleObj, descObj)
            table.insert(tabRecord.Rows, {
                Wrapper = wrapper,
                Stroke = stroke,
                Title = titleObj,
                Desc = descObj,
            })
        end

        -- Widget: Toggle
        function SecApi:Toggle(opts)
            opts = opts or {}
            local state = (opts.Default == true)
            local hasDesc = (opts.Desc and opts.Desc ~= "")
            local row, inner, stroke = createRowBase(pageFrame, hasDesc)
            local titleObj, descObj = attachLabels(inner, opts.Name, opts.Desc)
            registerRow(inner, stroke, titleObj, descObj)

            local capsule = Instance.new("Frame")
            capsule.Name = "Capsule"
            capsule.Size = UDim2.fromOffset(44, 22)
            capsule.AnchorPoint = Vector2.new(1, 0.5)
            capsule.Position = UDim2.new(1, -12, 0.5, 0)
            capsule.BackgroundColor3 = Color3.fromRGB(20, 24, 35)
            capsule.BackgroundTransparency = 0.30
            capsule.Parent = inner

            local capCorner = Instance.new("UICorner")
            capCorner.CornerRadius = UDim.new(0, 11)
            capCorner.Parent = capsule

            local capStroke = Instance.new("UIStroke")
            capStroke.Thickness = 1
            capStroke.Color = Color3.fromRGB(255, 255, 255)
            capStroke.Transparency = 0.88
            capStroke.Parent = capsule

            local capFill = Instance.new("Frame")
            capFill.Name = "Fill"
            capFill.Size = UDim2.new(1, 0, 1, 0)
            capFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            capFill.BackgroundTransparency = state and 0 or 1
            capFill.BorderSizePixel = 0
            capFill.Parent = capsule

            local capFillCorner = Instance.new("UICorner")
            capFillCorner.CornerRadius = UDim.new(0, 11)
            capFillCorner.Parent = capFill

            local capFillGrad = Instance.new("UIGradient")
            capFillGrad.Color = currentColorSequence
            capFillGrad.Parent = capFill
            RegisterAccent(function(_, seq)
                capFillGrad.Color = seq
            end)

            local bead = Instance.new("Frame")
            bead.Name = "Bead"
            bead.Size = UDim2.fromOffset(16, 16)
            bead.AnchorPoint = Vector2.new(0, 0.5)
            bead.Position = state and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
            bead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            bead.BorderSizePixel = 0
            bead.Parent = capsule

            local beadCorner = Instance.new("UICorner")
            beadCorner.CornerRadius = UDim.new(0, 8)
            beadCorner.Parent = bead

            local counts = opts.Count ~= false
            if state and counts then
                updateActiveCounter(1)
            end

            local function applyToggleVisual(isOn)
                TweenService:Create(capFill, TweenInfo.new(0.20), {
                    BackgroundTransparency = isOn and 0 or 1
                }):Play()

                TweenService:Create(bead, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.fromOffset(24, 16)
                }):Play()

                local targetPos = isOn and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0)
                TweenService:Create(bead, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    Position = targetPos
                }):Play()

                task.delay(0.10, function()
                    TweenService:Create(bead, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        Size = UDim2.fromOffset(16, 16)
                    }):Play()
                end)
            end

            local toggleApi = {}

            function toggleApi:Set(val, suppressCallback)
                val = (val == true)
                if state == val then return end
                state = val
                if counts then updateActiveCounter(state and 1 or -1) end
                applyToggleVisual(state)
                if state and opts.Crack ~= false then
                    crackBurst(capsule.AbsolutePosition + capsule.AbsoluteSize / 2)
                end
                if not suppressCallback then
                    safeSpawn(opts.Callback, state)
                end
            end

            function toggleApi:Get()
                return state
            end

            local clickDetector = Instance.new("TextButton")
            clickDetector.Size = UDim2.new(1, 0, 1, 0)
            clickDetector.BackgroundTransparency = 1
            clickDetector.Text = ""
            clickDetector.Parent = inner

            clickDetector.MouseButton1Click:Connect(function()
                toggleApi:Set(not state)
            end)

            return toggleApi
        end

        -- Widget: Slider
        function SecApi:Slider(opts)
            opts = opts or {}
            local minVal = opts.Min or 0
            local maxVal = opts.Max or 100
            local step = opts.Step or 1
            local suffix = opts.Suffix or ""
            local currentVal = math.clamp(opts.Default or minVal, minVal, maxVal)

            local row, inner, stroke = createRowBase(pageFrame, false, 50)
            local titleObj = attachLabels(inner, opts.Name, nil)
            titleObj.Size = UDim2.new(1, -135, 0, 20)
            titleObj.Position = UDim2.fromOffset(12, 6)
            registerRow(inner, stroke, titleObj, nil)

            local valLabel = Instance.new("TextLabel")
            valLabel.Name = "ValueLabel"
            valLabel.Size = UDim2.fromOffset(120, 20)
            valLabel.AnchorPoint = Vector2.new(1, 0)
            valLabel.Position = UDim2.new(1, -12, 0, 6)
            valLabel.BackgroundTransparency = 1
            valLabel.Font = Enum.Font.GothamMedium
            valLabel.Text = tostring(currentVal) .. suffix
            valLabel.TextSize = 12
            valLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
            valLabel.TextXAlignment = Enum.TextXAlignment.Right
            valLabel.Parent = inner

            local tube = Instance.new("Frame")
            tube.Name = "Tube"
            tube.Size = UDim2.new(1, -24, 0, 6)
            tube.Position = UDim2.fromOffset(12, 32)
            tube.BackgroundColor3 = Color3.fromRGB(30, 35, 48)
            tube.BackgroundTransparency = 0.50
            tube.Parent = inner

            local tubeCorner = Instance.new("UICorner")
            tubeCorner.CornerRadius = UDim.new(0, 3)
            tubeCorner.Parent = tube

            local tubeStroke = Instance.new("UIStroke")
            tubeStroke.Thickness = 1
            tubeStroke.Color = Color3.fromRGB(255, 255, 255)
            tubeStroke.Transparency = 0.94
            tubeStroke.Parent = tube

            local range = (maxVal > minVal) and (maxVal - minVal) or 1
            local initialPct = (currentVal - minVal) / range

            local fill = Instance.new("Frame")
            fill.Name = "Fill"
            fill.Size = UDim2.new(initialPct, 0, 1, 0)
            fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            fill.BorderSizePixel = 0
            fill.Parent = tube

            local fillCorner = Instance.new("UICorner")
            fillCorner.CornerRadius = UDim.new(0, 3)
            fillCorner.Parent = fill

            local fillGrad = Instance.new("UIGradient")
            fillGrad.Color = currentColorSequence
            fillGrad.Parent = fill
            RegisterAccent(function(_, seq)
                fillGrad.Color = seq
            end)

            local thumb = Instance.new("Frame")
            thumb.Name = "Thumb"
            thumb.Size = UDim2.fromOffset(14, 14)
            thumb.AnchorPoint = Vector2.new(0.5, 0.5)
            thumb.Position = UDim2.new(initialPct, 0, 0.5, 0)
            thumb.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            thumb.BackgroundTransparency = 0.15
            thumb.Parent = tube

            local thumbCorner = Instance.new("UICorner")
            thumbCorner.CornerRadius = UDim.new(0, 7)
            thumbCorner.Parent = thumb

            local thumbStroke = Instance.new("UIStroke")
            thumbStroke.Thickness = 1.2
            thumbStroke.Color = currentTheme.C1
            thumbStroke.Transparency = 0.35
            thumbStroke.Parent = thumb
            RegisterAccent(function(theme)
                thumbStroke.Color = theme.C1
            end)

            local isDraggingSlider = false

            local function updateSliderPct(pct, suppressCallback)
                pct = math.clamp(pct, 0, 1)
                local snapped = minVal + math.floor(pct * range / step + 0.5) * step
                snapped = math.clamp(tonumber(string.format("%.4f", snapped)), minVal, maxVal)
                local changed = snapped ~= currentVal
                currentVal = snapped

                local clampedPct = (currentVal - minVal) / range
                valLabel.Text = tostring(currentVal) .. suffix

                TweenService:Create(fill, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = UDim2.new(clampedPct, 0, 1, 0)
                }):Play()

                TweenService:Create(thumb, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Position = UDim2.new(clampedPct, 0, 0.5, 0)
                }):Play()

                if changed and not suppressCallback then
                    safeSpawn(opts.Callback, currentVal)
                end
            end

            inner.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    isDraggingSlider = true
                    pageFrame.ScrollingEnabled = false
                    local mouseX = input.Position.X
                    local tubeLeft = tube.AbsolutePosition.X
                    local tubeWidth = tube.AbsoluteSize.X
                    updateSliderPct((mouseX - tubeLeft) / tubeWidth)
                end
            end)

            mainMaid:GiveTask(UserInputService.InputChanged:Connect(function(input)
                if isDraggingSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                    local mouseX = input.Position.X
                    local tubeLeft = tube.AbsolutePosition.X
                    local tubeWidth = tube.AbsoluteSize.X
                    updateSliderPct((mouseX - tubeLeft) / tubeWidth)
                end
            end))

            mainMaid:GiveTask(UserInputService.InputEnded:Connect(function(input)
                if isDraggingSlider and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
                    isDraggingSlider = false
                    pageFrame.ScrollingEnabled = true
                end
            end))

            local sliderApi = {}

            function sliderApi:Set(val, suppressCallback)
                val = math.clamp(val, minVal, maxVal)
                local pct = (val - minVal) / range
                updateSliderPct(pct, suppressCallback)
            end

            function sliderApi:Get()
                return currentVal
            end

            return sliderApi
        end

        -- Widget: Button
        function SecApi:Button(opts)
            opts = opts or {}
            local hasDesc = (opts.Desc and opts.Desc ~= "")
            local row, inner, stroke = createRowBase(pageFrame, hasDesc)
            local titleObj, descObj = attachLabels(inner, opts.Name, opts.Desc)
            registerRow(inner, stroke, titleObj, descObj)

            local sweepFrame = Instance.new("Frame")
            sweepFrame.Name = "Sweep"
            sweepFrame.Size = UDim2.new(1, 0, 1, 0)
            sweepFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            sweepFrame.BackgroundTransparency = 0
            sweepFrame.BorderSizePixel = 0
            sweepFrame.Parent = inner

            local sweepCorner = Instance.new("UICorner")
            sweepCorner.CornerRadius = UDim.new(0, 6)
            sweepCorner.Parent = sweepFrame

            local sweepGrad = Instance.new("UIGradient")
            sweepGrad.Offset = Vector2.new(-1, 0)
            sweepGrad.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.40, 1),
                NumberSequenceKeypoint.new(0.50, 0.75),
                NumberSequenceKeypoint.new(0.60, 1),
                NumberSequenceKeypoint.new(1, 1),
            })
            sweepGrad.Parent = sweepFrame

            local btnClick = Instance.new("TextButton")
            btnClick.Size = UDim2.new(1, 0, 1, 0)
            btnClick.BackgroundTransparency = 1
            btnClick.Text = ""
            btnClick.Parent = inner

            btnClick.MouseButton1Click:Connect(function()
                inner.Position = UDim2.fromOffset(0, 1)
                task.delay(0.08, function()
                    inner.Position = UDim2.fromOffset(0, 0)
                end)

                sweepGrad.Offset = Vector2.new(-1, 0)
                local sweepTween = TweenService:Create(sweepGrad, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Offset = Vector2.new(1, 0)
                })
                sweepTween:Play()
                sweepTween.Completed:Connect(function()
                    sweepGrad.Offset = Vector2.new(-1, 0)
                end)

                safeSpawn(opts.Callback)
            end)
        end

        -- Widget: Dropdown
        function SecApi:Dropdown(opts)
            opts = opts or {}
            local optionsList = opts.Options or {}
            local selectedVal = opts.Default or optionsList[1] or ""
            local isOpen = false
            local baseHeight = 40

            local row, inner, stroke = createRowBase(pageFrame, false, baseHeight)
            row.ClipsDescendants = true
            inner.ClipsDescendants = true

            local titleObj = attachLabels(inner, opts.Name, nil)
            titleObj.Size = UDim2.new(0.50, 0, 0, baseHeight)
            registerRow(inner, stroke, titleObj, nil)

            local dropdownDisplay = Instance.new("Frame")
            dropdownDisplay.Name = "DropdownDisplay"
            dropdownDisplay.Size = UDim2.new(0.46, 0, 0, baseHeight)
            dropdownDisplay.AnchorPoint = Vector2.new(1, 0)
            dropdownDisplay.Position = UDim2.new(1, -12, 0, 0)
            dropdownDisplay.BackgroundTransparency = 1
            dropdownDisplay.Parent = inner

            local selectedLabel = Instance.new("TextLabel")
            selectedLabel.Name = "SelectedLabel"
            selectedLabel.Size = UDim2.new(1, -22, 1, 0)
            selectedLabel.BackgroundTransparency = 1
            selectedLabel.Font = Enum.Font.GothamMedium
            selectedLabel.Text = tostring(selectedVal)
            selectedLabel.TextSize = 12
            selectedLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
            selectedLabel.TextXAlignment = Enum.TextXAlignment.Right
            selectedLabel.Parent = dropdownDisplay

            local arrowLabel = Instance.new("TextLabel")
            arrowLabel.Name = "Arrow"
            arrowLabel.Size = UDim2.fromOffset(16, 16)
            arrowLabel.AnchorPoint = Vector2.new(1, 0.5)
            arrowLabel.Position = UDim2.new(1, 0, 0.5, 0)
            arrowLabel.BackgroundTransparency = 1
            arrowLabel.Font = Enum.Font.GothamMedium
            arrowLabel.Text = "v"
            arrowLabel.TextSize = 11
            arrowLabel.TextColor3 = Color3.fromRGB(186, 198, 220)
            arrowLabel.Parent = dropdownDisplay

            local optionsHolder = Instance.new("Frame")
            optionsHolder.Name = "OptionsHolder"
            optionsHolder.Position = UDim2.fromOffset(8, baseHeight + 4)
            optionsHolder.Size = UDim2.new(1, -16, 0, #optionsList * 30)
            optionsHolder.BackgroundTransparency = 1
            optionsHolder.Parent = inner

            local optionsLayout = Instance.new("UIListLayout")
            optionsLayout.FillDirection = Enum.FillDirection.Vertical
            optionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
            optionsLayout.Padding = UDim.new(0, 2)
            optionsLayout.Parent = optionsHolder

            local function toggleDropdown(openState)
                isOpen = openState
                local expandedHeight = baseHeight + 8 + (#optionsList * 30)
                local targetHeight = isOpen and expandedHeight or baseHeight

                TweenService:Create(row, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Size = UDim2.new(1, 0, 0, targetHeight)
                }):Play()

                TweenService:Create(arrowLabel, TweenInfo.new(0.30, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Rotation = isOpen and 180 or 0
                }):Play()
            end

            local dropdownApi = {}

            local function rebuildOptionButtons()
                for _, child in ipairs(optionsHolder:GetChildren()) do
                    if child:IsA("TextButton") then
                        child:Destroy()
                    end
                end

                for idx, optName in ipairs(optionsList) do
                    local optBtn = Instance.new("TextButton")
                    optBtn.Name = "Opt_" .. tostring(optName)
                    optBtn.Size = UDim2.new(1, 0, 0, 28)
                    optBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
                    optBtn.BackgroundTransparency = 0.97
                    optBtn.Font = Enum.Font.GothamMedium
                    optBtn.Text = "   " .. tostring(optName)
                    optBtn.TextSize = 12
                    optBtn.TextColor3 = (optName == selectedVal) and Color3.fromRGB(236, 243, 255) or Color3.fromRGB(186, 198, 220)
                    optBtn.TextXAlignment = Enum.TextXAlignment.Left
                    optBtn.AutoButtonColor = false
                    optBtn.LayoutOrder = idx
                    optBtn.Parent = optionsHolder

                    local optCorner = Instance.new("UICorner")
                    optCorner.CornerRadius = UDim.new(0, 4)
                    optCorner.Parent = optBtn

                    optBtn.MouseEnter:Connect(function()
                        TweenService:Create(optBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.90 }):Play()
                    end)

                    optBtn.MouseLeave:Connect(function()
                        TweenService:Create(optBtn, TweenInfo.new(0.15), { BackgroundTransparency = 0.97 }):Play()
                    end)

                    optBtn.MouseButton1Click:Connect(function()
                        dropdownApi:Set(optName)
                        toggleDropdown(false)
                    end)
                end
            end

            rebuildOptionButtons()

            local headerClick = Instance.new("TextButton")
            headerClick.Size = UDim2.new(1, 0, 0, baseHeight)
            headerClick.BackgroundTransparency = 1
            headerClick.Text = ""
            headerClick.Parent = inner

            headerClick.MouseButton1Click:Connect(function()
                toggleDropdown(not isOpen)
            end)

            function dropdownApi:Set(val, suppressCallback)
                selectedVal = val
                selectedLabel.Text = tostring(val)
                rebuildOptionButtons()
                if not suppressCallback then
                    safeSpawn(opts.Callback, selectedVal)
                end
            end

            function dropdownApi:Get()
                return selectedVal
            end

            function dropdownApi:SetOptions(newOpts)
                optionsList = newOpts or {}
                if not table.find(optionsList, selectedVal) then
                    selectedVal = optionsList[1] or ""
                    selectedLabel.Text = tostring(selectedVal)
                end
                optionsHolder.Size = UDim2.new(1, -16, 0, #optionsList * 30)
                rebuildOptionButtons()
                if isOpen then
                    toggleDropdown(true)
                end
            end

            return dropdownApi
        end

        -- Widget: Keybind
        function SecApi:Keybind(opts)
            opts = opts or {}
            local boundKey = opts.Default or Enum.KeyCode.F
            local isListening = false

            local row, inner, stroke = createRowBase(pageFrame, false)
            local titleObj = attachLabels(inner, opts.Name, nil)
            registerRow(inner, stroke, titleObj, nil)

            local chip = Instance.new("Frame")
            chip.Name = "KeyChip"
            chip.Size = UDim2.fromOffset(78, 24)
            chip.AnchorPoint = Vector2.new(1, 0.5)
            chip.Position = UDim2.new(1, -12, 0.5, 0)
            chip.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            chip.BackgroundTransparency = 0.95
            chip.Parent = inner

            local chipCorner = Instance.new("UICorner")
            chipCorner.CornerRadius = UDim.new(0, 6)
            chipCorner.Parent = chip

            local chipStroke = Instance.new("UIStroke")
            chipStroke.Thickness = 1
            chipStroke.Color = Color3.fromRGB(255, 255, 255)
            chipStroke.Transparency = 0.88
            chipStroke.Parent = chip

            local chipLabel = Instance.new("TextLabel")
            chipLabel.Size = UDim2.new(1, 0, 1, 0)
            chipLabel.BackgroundTransparency = 1
            chipLabel.Font = Enum.Font.GothamMedium
            chipLabel.Text = boundKey.Name
            chipLabel.TextSize = 11
            chipLabel.TextColor3 = Color3.fromRGB(236, 243, 255)
            chipLabel.Parent = chip

            local chipButton = Instance.new("TextButton")
            chipButton.Size = UDim2.new(1, 0, 1, 0)
            chipButton.BackgroundTransparency = 1
            chipButton.Text = ""
            chipButton.Parent = chip

            chipButton.MouseButton1Click:Connect(function()
                if isListening then return end
                isListening = true
                isKeybindListeningGlobal = true
                chipLabel.Text = "..."
                TweenService:Create(chipStroke, TweenInfo.new(0.2), { Color = currentTheme.C1, Transparency = 0.3 }):Play()
            end)

            mainMaid:GiveTask(UserInputService.InputBegan:Connect(function(input, gpe)
                if isListening then
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        if input.KeyCode == Enum.KeyCode.Escape then
                            chipLabel.Text = boundKey.Name
                        else
                            boundKey = input.KeyCode
                            chipLabel.Text = boundKey.Name
                            safeSpawn(opts.Changed, boundKey)
                        end
                        isListening = false
                        task.defer(function()
                            isKeybindListeningGlobal = false
                        end)
                        TweenService:Create(chipStroke, TweenInfo.new(0.2), { Color = Color3.fromRGB(255, 255, 255), Transparency = 0.88 }):Play()
                    end
                else
                    if not gpe and input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == boundKey then
                        safeSpawn(opts.Callback, boundKey)
                    end
                end
            end))

            local keybindApi = {}

            function keybindApi:Set(newKey)
                boundKey = newKey
                chipLabel.Text = boundKey.Name
            end

            function keybindApi:Get()
                return boundKey
            end

            return keybindApi
        end

        -- Widget: Label
        function SecApi:Label(textString)
            local row, inner, stroke = createRowBase(pageFrame, false)
            local titleObj = attachLabels(inner, textString, nil)
            titleObj.TextColor3 = Color3.fromRGB(186, 198, 220)
            registerRow(inner, stroke, titleObj, nil)
        end

        return SecApi
    end

    return TabApi
end

-- ------------------------------------------------------------------------------
-- Open / Close Transition & Splinter Physics
-- ------------------------------------------------------------------------------
local isAnimatingTransition = false

function UI:Toggle(targetState)
    if isAnimatingTransition then return end
    if targetState == nil then
        targetState = not UI.Visible
    end
    if targetState == UI.Visible then return end

    isAnimatingTransition = true

    if targetState then
        UI.Visible = true
        container.Visible = true

        TweenService:Create(blurEffect, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UI.Frost
        }):Play()

        local containerCenter = Vector2.new(340, 220)
        local totalSlabs = #allSlabs
        local landedCount = 0

        for idx, slab in ipairs(allSlabs) do
            local slabCenter = Vector2.new(slab.Base.X.Offset + slab.Root.Size.X.Offset / 2, slab.Base.Y.Offset + slab.Root.Size.Y.Offset / 2)
            local outward = slabCenter - containerCenter
            outward = (outward.Magnitude < 1) and Vector2.new(0, -1) or outward.Unit

            local startOffset = outward * 220
            local rotSign = (idx % 2 == 1) and 1 or -1

            slab.Locked = true
            slab.Sweeping = true
            slab.Root.Position = UDim2.new(slab.Base.X.Scale, slab.Base.X.Offset + startOffset.X, slab.Base.Y.Scale, slab.Base.Y.Offset + startOffset.Y)
            slab.Root.Rotation = rotSign * 14
            slab.Scale.Scale = 0.90
            slab.Surface.BackgroundTransparency = UI.TintAlpha
            for _, layer in ipairs(slab.Layers) do
                layer.Visible = true
            end
            slab.Content.Visible = false
            slab.RimStroke.Transparency = 0
            slab.InnerStroke.Transparency = 0.93
            for _, fStroke in ipairs(slab.FringeStrokes) do
                fStroke.Transparency = 0.72
            end
            slab.Specular.Offset = Vector2.new(-1, 0)

            task.delay((idx - 1) * 0.06, function()
                local moveTween = TweenService:Create(slab.Root, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Position = slab.Base,
                    Rotation = 0,
                })
                TweenService:Create(slab.Scale, TweenInfo.new(0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
                    Scale = 1,
                }):Play()

                moveTween.Completed:Connect(function()
                    slab.Content.Visible = true
                    slab.Locked = false
                    slab.Blend = 0
                    slab.LastOffset = Vector2.new(9999, 9999)

                    local sweep = TweenService:Create(slab.Specular, TweenInfo.new(0.50, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        Offset = Vector2.new(1, 0)
                    })
                    sweep.Completed:Connect(function()
                        slab.Sweeping = false
                    end)
                    sweep:Play()

                    landedCount = landedCount + 1
                    if landedCount == totalSlabs then
                        isAnimatingTransition = false
                    end
                end)
                moveTween:Play()
            end)
        end
    else
        for sIdx = 1, 26 do
            local randomSlab = allSlabs[math.random(1, #allSlabs)]
            local absP = randomSlab.Root.AbsolutePosition
            local absS = randomSlab.Root.AbsoluteSize

            local randX = absP.X + math.random(8, math.max(10, absS.X - 8))
            local randY = absP.Y + math.random(8, math.max(10, absS.Y - 8))

            local splinter = Instance.new("Frame")
            splinter.Name = "Splinter"
            splinter.AnchorPoint = Vector2.new(0.5, 0.5)
            splinter.Size = UDim2.fromOffset(math.random(3, 7), math.random(18, 60))
            splinter.Position = UDim2.fromOffset(randX, randY + guiInset.Y)
            splinter.ZIndex = 50
            splinter.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            splinter.BackgroundTransparency = 0.50
            splinter.Rotation = math.random(-180, 180)
            splinter.BorderSizePixel = 0
            splinter.Parent = splinterLayer

            local sCorner = Instance.new("UICorner")
            sCorner.CornerRadius = UDim.new(0, 2)
            sCorner.Parent = splinter

            local sStroke = Instance.new("UIStroke")
            sStroke.Thickness = 1
            sStroke.Color = currentTheme.C1
            sStroke.Transparency = 0.50
            sStroke.Parent = splinter

            local scatterAngle = math.rad(math.random(0, 360))
            local scatterDist = math.random(180, 340)
            local endPos = UDim2.fromOffset(randX + math.cos(scatterAngle) * scatterDist, randY + guiInset.Y + math.sin(scatterAngle) * scatterDist)
            local endRot = splinter.Rotation + math.random(-180, 180)

            local spinTween = TweenService:Create(splinter, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Position = endPos,
                Rotation = endRot,
                BackgroundTransparency = 1,
            })
            local strokeFade = TweenService:Create(sStroke, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
                Transparency = 1,
            })

            spinTween:Play()
            strokeFade:Play()

            spinTween.Completed:Connect(function()
                splinter:Destroy()
            end)
        end

        local fade = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        for _, slab in ipairs(allSlabs) do
            slab.Locked = true
            slab.Content.Visible = false
            for _, layer in ipairs(slab.Layers) do
                layer.Visible = false
            end
            TweenService:Create(slab.Surface, fade, { BackgroundTransparency = 1 }):Play()
            TweenService:Create(slab.RimStroke, fade, { Transparency = 1 }):Play()
            TweenService:Create(slab.InnerStroke, fade, { Transparency = 1 }):Play()
            for _, fStroke in ipairs(slab.FringeStrokes) do
                TweenService:Create(fStroke, fade, { Transparency = 1 }):Play()
            end
        end

        TweenService:Create(blurEffect, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = 0
        }):Play()

        task.delay(0.26, function()
            container.Visible = false
            UI.Visible = false
            isAnimatingTransition = false
        end)
    end
end

-- ------------------------------------------------------------------------------
-- Toggle Key Listener
-- ------------------------------------------------------------------------------
mainMaid:GiveTask(UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or isKeybindListeningGlobal then return end
    if input.KeyCode == UI.ToggleKey then
        UI:Toggle()
    end
end))

-- ------------------------------------------------------------------------------
-- Per-Frame Update (RenderStepped)
-- ------------------------------------------------------------------------------
local virtualLight = Vector2.new(0, 0)
local fpsFrameCount = 0
local fpsTimeElapsed = 0

mainMaid:GiveTask(RunService.RenderStepped:Connect(function(dt)
    updateOrb(dt)
    if not UI.Visible then return end

    local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
    if vp.X <= 0 or vp.Y <= 0 then return end

    fpsFrameCount = fpsFrameCount + 1
    fpsTimeElapsed = fpsTimeElapsed + dt
    if fpsTimeElapsed >= 0.50 then
        local currentFPS = math.floor(fpsFrameCount / fpsTimeElapsed)
        fpsFrameCount = 0
        fpsTimeElapsed = 0

        local currentPing = 0
        pcall(function()
            currentPing = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)

        fpsChip.Text = string.format("FPS %03d", math.clamp(currentFPS, 0, 999))
        pingChip.Text = string.format("PING %02d", math.clamp(currentPing, 0, 999))

        local up = math.floor(os.clock() - sessionStart)
        dockClock.Text = string.format("%02d:%02d:%02d", up // 3600, (up % 3600) // 60, up % 60)
    end

    local mousePos = UserInputService:GetMouseLocation() - guiInset
    local clampedDt = math.clamp(dt, 0, 0.10)
    local lightLerpFactor = 1 - (1 - 0.18) ^ (clampedDt * 60)
    virtualLight = virtualLight:Lerp(mousePos, lightLerpFactor)

    local vpCenter = vp / 2
    local norm = Vector2.new((mousePos.X - vpCenter.X) / vpCenter.X, (mousePos.Y - vpCenter.Y) / vpCenter.Y)
    local activeScale = containerScale.Scale

    local wave = 0.50 + 0.50 * math.sin(os.clock() * 4.5)
    pulseDot.BackgroundTransparency = 0.20 + 0.55 * wave

    for _, slab in ipairs(allSlabs) do
        local lagAlpha = 1 - (1 - slab.Lag) ^ (clampedDt * 60)
        slab.Follow = slab.Follow:Lerp(containerPos, lagAlpha)

        if not slab.Locked then
            if rimState ~= "Idle" then
                slab.RimStroke.Transparency = 0.05 + 0.45 * wave
            end
            slab.Blend = math.min(1, slab.Blend + clampedDt * 5)
            local inertia = (slab.Follow - containerPos) / activeScale
            local parallax = UI.Parallax and (norm * slab.Depth) or Vector2.new(0, 0)
            local totalOffset = (parallax + inertia) * slab.Blend

            if (totalOffset - slab.LastOffset).Magnitude >= 0.05 then
                slab.LastOffset = totalOffset
                slab.Root.Position = UDim2.new(
                    slab.Base.X.Scale,
                    slab.Base.X.Offset + totalOffset.X,
                    slab.Base.Y.Scale,
                    slab.Base.Y.Offset + totalOffset.Y
                )
            end
        end

        local slabAbsCentre = slab.Root.AbsolutePosition + slab.Root.AbsoluteSize / 2
        local slabAbsWidth = math.max(1, slab.Root.AbsoluteSize.X)

        if not slab.Sweeping then
            local specOffset = math.clamp((virtualLight.X - slabAbsCentre.X) / slabAbsWidth, -1, 1)
            slab.Specular.Offset = Vector2.new(specOffset, 0)
        end

        local deltaX = virtualLight.X - slabAbsCentre.X
        local deltaY = virtualLight.Y - slabAbsCentre.Y
        local angleDeg = math.deg(math.atan2(deltaY, deltaX))

        slab.Rim.Rotation = angleDeg
        for _, fGrad in ipairs(slab.Fringe) do
            fGrad.Rotation = angleDeg
        end
    end
end))

-- ------------------------------------------------------------------------------
-- Teardown API
-- ------------------------------------------------------------------------------
function UI:Destroy()
    mainMaid:Destroy()
    genv.__TwoKPrism = nil
end

genv.__TwoKPrism = UI

container.Visible = false

-- ==============================================================================
-- Library API (served by 2K AI as /prism.luau)
-- local UI = <embedded Prism>
-- UI:SetTitle("2K | Game")  local T = UI:Tab("FARM")  local S = T:Section("AUTO")
-- S:Toggle / S:Slider / S:Dropdown / S:Button / S:Keybind / S:Label   then UI:Toggle(true)
-- ==============================================================================
function UI:SetTitle(text)
    titleLabel.Text = tostring(text or CONFIG.Title)
end

-- Ready-made SETTINGS tab: theme, scale, frost, glass, parallax, toggle key, destroy
function UI:AddSettingsTab()
    local settingsTab = UI:Tab("SETTINGS")
    local settingsSection = settingsTab:Section("WINDOW")

    settingsSection:Dropdown({
        Name = "ชุดสีธีม (THEME)",
        Options = { "Ice", "Aurora", "Ember", "Mono" },
        Default = UI.CurrentThemeName,
        Callback = function(themeName)
            UI:SetAccent(themeName)
            UI:SetStatus("เปลี่ยนชุดสีธีมเป็น: " .. themeName)
            UI:Notify({
                Title = "THEME CHANGED",
                Text = "ใช้โทนสี " .. themeName .. " กับทุกองค์ประกอบแล้ว",
                Duration = 3,
            })
        end,
    })

    settingsSection:Slider({
        Name = "ขนาดหน้าต่าง UI (UI SCALE)",
        Min = 40,
        Max = 150,
        Step = 5,
        Default = math.floor(userScaleMultiplier * 100 + 0.5),
        Suffix = "%",
        Callback = function(val)
            userScaleMultiplier = val / 100
            updateViewportScaling()
            saveSettings()
            UI:SetStatus("ปรับขนาด UI เป็น: " .. val .. "%")
        end,
    })

    settingsSection:Slider({
        Name = "ระดับความเบลอ (FROST)",
        Min = 0,
        Max = 24,
        Step = 1,
        Default = UI.Frost,
        Suffix = " px",
        Callback = function(val)
            UI.Frost = val
            saveSettings()
            if blurEffect and UI.Visible then
                blurEffect.Size = val
            end
            UI:SetStatus("ปรับค่าความเบลอพื้นหลังเป็น: " .. val .. " px")
        end,
    })

    settingsSection:Slider({
        Name = "ความโปร่งใสกระจก (GLASS)",
        Min = 5,
        Max = 70,
        Step = 1,
        Default = math.floor(UI.TintAlpha * 100 + 0.5),
        Suffix = "%",
        Callback = function(val)
            UI.TintAlpha = val / 100
            saveSettings()
            for _, surf in ipairs(allSurfaces) do
                surf.BackgroundTransparency = UI.TintAlpha
            end
            UI:SetStatus("ปรับระดับความเข้มกระจกเป็น: " .. val .. "%")
        end,
    })

    settingsSection:Toggle({
        Name = "เอฟเฟกต์พารัลแลกซ์ 3 มิติ (PARALLAX)",
        Desc = "เปิด/ปิด การเคลื่อนไหวมิติตามตำแหน่งเคอร์เซอร์",
        Default = UI.Parallax,
        Count = false,
        Crack = false,
        Callback = function(val)
            UI.Parallax = val
            saveSettings()
            UI:SetStatus("ระบบพารัลแลกซ์ 3 มิติ: " .. (val and "เปิดใช้งาน" or "ปิดการทำงาน"))
        end,
    })

    settingsSection:Keybind({
        Name = "ปุ่มเปิด/ปิดเมนู (TOGGLE KEY)",
        Default = UI.ToggleKey,
        Changed = function(newKey)
            UI.ToggleKey = newKey
            saveSettings()
            UI:Notify({
                Title = "TOGGLE KEY",
                Text = "เปลี่ยนปุ่มเปิด/ปิดเมนูเป็น " .. newKey.Name,
                Duration = 3,
            })
        end,
    })

    settingsSection:Button({
        Name = "ทำลายสคริปต์ (DESTROY UI)",
        Desc = "ปิดการทำงาน ลบอินเทอร์เฟซ และคืนค่าทรัพยากรทั้งหมด",
        Callback = function()
            UI:Destroy()
        end,
    })
    return settingsTab
end

return UI
    end
    local u:any=loadPrism()
    local root=Core:WaitForChild("TwoKPrism",5)
    assert(root,"Prism UI root unavailable")
    local c=root:WaitForChild("Container") :: Frame
    local orb=root:WaitForChild("PrismOrb") :: Frame
    local purple=Color3.fromRGB(177,91,255)
    local cyan=Color3.fromRGB(66,220,255)
    local white=Color3.fromRGB(247,239,255)
    local con:{RBXScriptConnection}={}
    local function bind(signal:RBXScriptSignal,fn:any) table.insert(con,signal:Connect(fn)) end
    local function gradient(obj:Instance)
        local gr=Instance.new("UIGradient");gr.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,white),ColorSequenceKeypoint.new(.48,purple),ColorSequenceKeypoint.new(1,cyan)});gr.Rotation=25;gr.Parent=obj
    end
    local function mark(parent:GuiObject,name:string,n:number,z:number)
        local l=Instance.new("TextLabel");l.Name=name;l.BackgroundTransparency=1;l.Size=UDim2.fromScale(1,1);l.Text="MH";l.Font=Enum.Font.GothamBlack;l.TextSize=n;l.TextColor3=Color3.new(1,1,1);l.ZIndex=z;l.Parent=parent;gradient(l)
    end
    local function style(v:Instance)
        if v:IsA("GuiObject") and (v.Name=="Sheen" or v.Name=="Specular" or v.Name=="Noise") then v.Visible=false
        elseif v:IsA("Frame") and v.Name=="Surface" then v.BackgroundColor3=Color3.fromRGB(22,14,39);v.BackgroundTransparency=.09
        elseif v:IsA("UIGradient") and (v.Parent and (v.Parent:IsA("UIStroke") or v.Parent.Name=="Title")) then v.Color=ColorSequence.new(purple,cyan)
        elseif v:IsA("TextLabel") or v:IsA("TextButton") then
            local v:any=v
            if v.Font==Enum.Font.Michroma or v.Name=="SecLabel" then v.Font=Enum.Font.SourceSansSemibold end
            if v.Name=="SecLabel" then v.TextSize=16 end
            if v.Name=="Desc" then v.Font=Enum.Font.SourceSans;v.TextSize=13 end
            if v.Name=="Title" and v.Parent and v.Parent.Name=="Inner" then v.Font=Enum.Font.SourceSansSemibold;v.TextSize=15 end
        end
    end
    u:SetAccent(purple);u.Parallax=false;u.ToggleKey=Enum.KeyCode.LeftAlt
    local title=root:FindFirstChild("Title",true) :: TextLabel
    local hdr=title.Parent :: Frame
    local prismMark=hdr:FindFirstChild("PrismMark") :: Frame
    for _,v in ipairs(prismMark:GetChildren()) do if v:IsA("GuiObject") then v.Visible=false end end
    mark(prismMark,"MoyMark",19,prismMark.ZIndex+4)
    for _,name in ipairs({"SplitA","SplitB","Face","Orbit","OrbNoise","Shine"}) do local v=orb:FindFirstChild(name);if v and v:IsA("GuiObject") then v.Visible=false end end
    mark(orb,"MoyOrbLogo",25,orb.ZIndex+12)
    local setTitle=u.SetTitle
    u.SetTitle=function(self:any,_name:string)
        setTitle(self,"ถนนพระเครื่อง")
        title.Font=Enum.Font.SourceSansBold;title.TextSize=20;title.TextColor3=white;title.TextScaled=false;title.TextTruncate=Enum.TextTruncate.AtEnd
    end
    u:SetTitle("MoyXHub")
    local effects=root:FindFirstChild("SplinterLayer")
    if effects then
        local function quiet(v:Instance) if v:IsA("GuiObject") then v.Visible=false end end
        for _,v in ipairs(effects:GetDescendants()) do quiet(v) end;bind(effects.DescendantAdded,quiet)
    end
    local rc=hdr:FindFirstChild("RightControls") :: Frame
    local ll=rc:FindFirstChildOfClass("UIListLayout")
    if ll then ll.Padding=UDim.new(0,6) end
    rc.Size=UDim2.fromOffset(330,38)
    local function line(parent:GuiObject,x:number,y:number,w:number,h:number,rot:number,col:Color3)
        local a=Instance.new("Frame");a.BackgroundColor3=col;a.BorderSizePixel=0;a.AnchorPoint=Vector2.new(.5,.5);a.Position=UDim2.fromOffset(x,y);a.Size=UDim2.fromOffset(w,h);a.Rotation=rot;a.ZIndex=parent.ZIndex+2;a.Parent=parent;local cr=Instance.new("UICorner");cr.CornerRadius=UDim.new(0,2);cr.Parent=a
    end
    local minus=rc:FindFirstChild("Button_−") :: GuiObject;local plus=rc:FindFirstChild("Button_+") :: GuiObject;minus.Visible=false;plus.Visible=false
    local defs:any={{"Button_▁","ย่อ","min",Color3.fromRGB(191,175,255)},{"Button_▾","ซ่อน","hide",Color3.fromRGB(110,226,255)},{"Button_✕","ปิด UI","close",Color3.fromRGB(255,145,175)}}
    for _,d in ipairs(defs) do
        local b=rc:FindFirstChild(d[1]) :: TextButton
        b.Size=UDim2.fromOffset(54,36);b.Text="";b.BackgroundColor3=Color3.fromRGB(39,28,62);b.BackgroundTransparency=.08;b.AutoButtonColor=false
        local f=Instance.new("Frame");f.Name="MoyControlDesign";f.Size=UDim2.fromScale(1,1);f.BackgroundTransparency=1;f.ZIndex=b.ZIndex+1;f.Active=false;f.Parent=b
        local col=d[4];local l=Instance.new("TextLabel");l.BackgroundTransparency=1;l.Size=UDim2.new(1,0,0,15);l.Position=UDim2.new(0,0,1,-17);l.Text=d[2];l.Font=Enum.Font.SourceSansSemibold;l.TextSize=13;l.TextColor3=col;l.ZIndex=f.ZIndex+2;l.Parent=f
        if d[3]=="min" then line(f,27,10,13,2,0,col) elseif d[3]=="hide" then line(f,23.5,9,10,2,45,col);line(f,30.5,9,10,2,-45,col) else line(f,27,10,13,2,45,col);line(f,27,10,13,2,-45,col) end
        local st=b:FindFirstChildOfClass("UIStroke");if st then st.Color=col;st.Transparency=.55 end
        bind(b.MouseEnter,function() if b.Parent then TS:Create(b,TweenInfo.new(.15),{BackgroundColor3=Color3.fromRGB(72,43,98)}):Play() end end)
        bind(b.MouseLeave,function() if b.Parent then TS:Create(b,TweenInfo.new(.15),{BackgroundColor3=Color3.fromRGB(39,28,62)}):Play() end end)
    end
    for _,v in ipairs(root:GetDescendants()) do style(v) end
    bind(root.DescendantAdded,function(v) task.defer(function() if v.Parent then style(v) end end) end)
    local base=c.Position
    local tween:Tween?=nil
    local opening=false
    local originalToggle=u.Toggle
    u.Toggle=function(self:any,show:boolean?)
        local yes=if show==nil then not self.Visible else show
        if tween then tween:Cancel();tween=nil end
        if yes then
            if c.Visible and self.Visible and not opening then return end
            self.Visible=true;c.Visible=true
            for _,v in ipairs(c:GetChildren()) do local x=v:FindFirstChild("Content");if x and x:IsA("GuiObject") then x.Visible=true end end
            opening=true;c.Position=base+UDim2.fromOffset(0,42)
            local t=TS:Create(c,TweenInfo.new(.42,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Position=base});tween=t;t:Play()
            t.Completed:Once(function() if tween==t then opening=false;tween=nil end end)
        else
            if not opening then base=c.Position end
            opening=false;self.Visible=false;c.Visible=false;c.Position=base
        end
    end
    u.Root=root
    local status=u.SetStatus
    local last=""
    u.Update=function(self:any,s:any,ctl:any,paused:boolean,_cfg:any)
        local cash=s and tonumber(s.Cash) or 0
        local text=(paused and "พักระบบ" or tostring(ctl.Status)).." | ฿"..string.format("%.0f",cash).." | ขุด "..tostring(ctl.DigSuccess or 0)
        if text~=last then last=text;status(self,text) end
    end
    local oldDestroy=u.Destroy
    u.Destroy=function(self:any)
        for _,v in ipairs(con) do v:Disconnect() end
        if tween then tween:Cancel() end
        oldDestroy(self)
    end
    -- Keep the library's responsive settings; fit smaller displays when possible.
    local cam=workspace.CurrentCamera
    local function fit()
        if not cam then return end
        local v=cam.ViewportSize
        if v.X<760 or v.Y<500 then pcall(function() u:SetScale(math.max(.48,math.min(.95,(v.X-20)/680,(v.Y-20)/440))) end) end
    end
    if cam then bind(cam:GetPropertyChangedSignal("ViewportSize"),fit);fit() end
    u.Visible=false;c.Visible=false
    return u
end)()
assert(UI and UI.Tab and UI.Toggle and UI.SetTitle, "MoyXHub UI unavailable")
if env.MoyXHub and env.MoyXHub.Stop then pcall(env.MoyXHub.Stop) end
if env.TwoK and env.TwoK.Stop then pcall(env.TwoK.Stop) end -- legacy hub cleanup
local old = env.MoyXCtl
if old and old.Stop then old.Stop() end
local Hub: any = {Running=true, Flags=cfg, Conns={}, UI=UI}
Hub.Flags.Farm = initialFarm
env.MoyXHub = Hub
UI:SetTitle("MoyXHub")
local alive = true
local connections: {RBXScriptConnection} = {}
local cleanup: (() -> ())? = nil
local STATE = {
    connect = function(signal: RBXScriptSignal, fn: (...any) -> ()) table.insert(connections,signal:Connect(fn)) end,
    onCleanup = function(fn: () -> ()) cleanup = fn end,
    alive = function() return alive end,
}
local function rare(v: any): boolean
    local m = lab.Models[v.Model]
    return not m or m.Tier=="legend" or m.Tier=="ancient"
end
local running = initialFarm
local data: any = nil
local lastStateAt=0
local helloPending=false
local function tutorialActive():boolean return data~=nil and data.Tutorial~=nil and data.Tutorial.Active==true end
local function readyToPlay():boolean return data~=nil and shopReady and not tutorialActive() end
local status = "Starting"
local attempts = oldStats.Attempts or 0
local accepted = oldStats.Accepted or 0
local lastAction = ""
local lastError = ""
local ctl: any = {Enabled=running and not initialPaused, Status=status, Accepted=accepted, Attempts=attempts, LastAction="", LastError=""}
env.MoyXCtl = ctl
ctl.Classify = classify
ctl.Real = oldStats.Real or 0
ctl.Fake = oldStats.Fake or 0
ctl.Unknown = oldStats.Unknown or 0
ctl.SelfCorrect = oldStats.SelfCorrect or 0
ctl.SelfWrong = oldStats.SelfWrong or 0
ctl.LastVerdict = oldStats.LastVerdict or ""
ctl.LastReason = oldStats.LastReason or ""
ctl.Stop = function()
    alive = false
    Hub.Running = false
    for _,conn in ipairs(connections) do conn:Disconnect() end
    if cleanup then cleanup() end
end
local function report(s: string)
    local changed = status ~= s
    status = s
    ctl.Status = s
    if changed and Hub.Running then pcall(function() UI:SetStatus(s) end) end
end
local paused = initialPaused
local modeEpoch=0
local tutorialEpoch=0
local tutorialRunEpoch=-1
local returnPending=false
local returnNext=0
ctl.ReturnShop={Pending=false,Attempts=0,Arrivals=0,LastSeconds=0,Speed=0}
local farmToggle:any=nil
local newPlayerToggle:any=nil
local smartStaffToggle:any=nil
local digToggle:any=nil
local featureToggles:any={}
local gearToggle:any=nil
local function setGear(v:boolean)
    setGearFlags(v)
    if gearToggle then gearToggle:Set(v,true) end
end
ctl.SetGear=setGear
local function setNewPlayer(v:boolean)
    if cfg.AutoNewPlayer~=v then
        tutorialEpoch+=1
        cfg.AutoNewPlayer=v
        if v and not running and not cfg.AutoDig and not cfg.AutoGear and not cfg.AutoExpand and not cfg.AutoHire then paused=false end
    end
    ctl.NewPlayerEnabled=cfg.AutoNewPlayer
    if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
end
ctl.SetNewPlayer=setNewPlayer
ctl.NewPlayerEnabled=cfg.AutoNewPlayer
local function setSmartStaff(v:boolean)
    cfg.SmartStaff=v
    ctl.SmartStaffEnabled=v
    if smartStaffToggle then smartStaffToggle:Set(v,true) end
end
ctl.SetSmartStaff=setSmartStaff
ctl.SmartStaffEnabled=cfg.SmartStaff
local cancelDigInput:()->()=function() end
local function setFarm(v: boolean)
    modeEpoch+=1
    if v then
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        returnPending=seat~=nil and (cfg.AutoDig or (rt~=nil and rt:IsA("BasePart") and (rt.Position-seat.Position).Magnitude>35))
        returnNext=0
        ctl.ReturnShop.Pending=returnPending
        setDigFlags(false)
        cancelDigInput()
        if digToggle then digToggle:Set(false,true) end
        paused=false
    end
    running = v
    ctl.Enabled = v and not paused
    Hub.Flags.Farm = v
    setGameplayFlags(v)
    ctl.HaggleStatus=v and "เปิด • รอลูกค้า" or "ปิด Auto Play"
    ctl.ShowroomStatus=v and "เปิด • รอตรวจตู้โชว์" or "ปิด Auto Play"
    if not v then
        returnPending=false;ctl.ReturnShop.Pending=false
        if not (cfg.AutoNewPlayer and tutorialActive()) then
            local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
            local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
            if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
        end
    end
    if farmToggle then farmToggle:Set(v,true) end
    report(v and "กำลังทำงาน" or "หยุดการทำงาน")
end
local function setDig(v:boolean)
    modeEpoch+=1
    if v then setFarm(false);paused=false end
    setDigFlags(v)
    if not v then
        cancelDigInput()
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local root=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and root and root:IsA("BasePart") then h:MoveTo(root.Position);h:Move(Vector3.zero) end
    end
    if digToggle then digToggle:Set(v,true) end
end
ctl.SetDig=setDig
-- Diagnostic controls share the same pause and FARM state as the UI.
ctl.SetFarm = setFarm
ctl.SetPaused = function(v:boolean)
    modeEpoch+=1
    if paused~=v then tutorialEpoch+=1 end
    paused=v
    if v then cancelDigInput() end
    ctl.Enabled=running and not paused
    if paused then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
        if h and rt and rt:IsA("BasePart") then h:MoveTo(rt.Position);h:Move(Vector3.zero) end
    end
    report(paused and "พักระบบ • F8 เล่นต่อ" or "กำลังทำงาน")
end
ctl.Snapshot=function() return data end
ctl.ActionOK={}
ctl.ActionRejected={}
Hub.Stop = function()
    if not Hub.Running then return end
    ctl.Stop()
    pcall(function() UI:Destroy() end)
end
STATE.connect(Push.OnClientEvent,function(kind, payload)
    if kind == "state" and type(payload)=="table" then data = payload;lastStateAt=os.clock()
    elseif kind == "verdict" and type(payload)=="table" then
        if payload.Right then ctl.SelfCorrect += 1 else ctl.SelfWrong += 1 end
        print("[Moy Eye] Server verdict",payload.Right,payload.Genuine)
    end
end)
STATE.connect(UIS.InputBegan,function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F8 then
        if running or cfg.AutoNewPlayer or cfg.AutoExpand or cfg.AutoGear or cfg.AutoDig or cfg.AutoHire or cfg.AutoShovelBuy or cfg.AutoShovelEquip or cfg.AutoShovelRepair or cfg.AutoShowroom then
            ctl.SetPaused(not paused)
        end
    end
end)
STATE.onCleanup(function()
    running = false
    ctl.Enabled = false
    Hub.Flags.Farm=false
    setGameplayFlags(false)
    setDigFlags(false)
    setGearFlags(false)
    report("Stopped")
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h then h:Move(Vector3.zero) end
end)
local tutorialBusy=false
local function tutorialCanRun():boolean
    return cfg.AutoNewPlayer and not paused and STATE.alive() and shopReady and tutorialActive()
end
local function active(): boolean
    if tutorialBusy then return tutorialCanRun() and tutorialRunEpoch==tutorialEpoch end
    return running and ctl.Enabled and not paused and STATE.alive() and readyToPlay()
end
-- Acknowledge only the game's daily profit report while Auto Play is active.
ctl.ReportsClosed=0
local lastReportClick=-100
local function closeDailyReport():boolean
    if not active() or os.clock()-lastReportClick<1 then return false end
    local shop=P.PlayerGui:FindFirstChild("ShopClient")
    local canvas=shop and shop:FindFirstChild("UIKitCanvas")
    local panel=canvas and canvas:FindFirstChild("Report")
    if not panel or not panel:IsA("GuiObject") or not panel.Visible then return false end
    if shop and shop:IsA("ScreenGui") and not shop.Enabled then return false end
    local body=panel:FindFirstChild("Body")
    local button=body and body:FindFirstChild("OK")
    local label=button and button:FindFirstChild("Label")
    if not button or not button:IsA("GuiButton") or not button.Visible or not label or not label:IsA("TextLabel") or label.Text~="รับทราบ" then return false end
    lastReportClick=os.clock()
    local listeners:any=(getconnections::any)(button.Activated)
    local invoked=false
    for _,conn in ipairs(listeners) do
        if not active() then break end
        if conn.Function then
            local ok=pcall(conn.Function)
            invoked=invoked or ok
        end
    end
    if invoked then
        task.wait(.3)
        if not panel.Visible then ctl.ReportsClosed+=1;return true end
    end
    return false
end
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(closeDailyReport)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.4)
    end
end)
local function upgradeActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoExpand or cfg.AutoGear)
end
local function extraActive(): boolean
    return not paused and STATE.alive() and readyToPlay() and (cfg.AutoDig or cfg.AutoHire)
end
local function waitFor(t: number): boolean
    local start = os.clock()
    repeat task.wait(0.1) until not active() or os.clock()-start >= t
    return active()
end
local remotePending=false
local customerVerbs={self=true,machine=true,handBack=true,buy=true,buyPost=true,pass=true,haggle=true}
ctl.FastTiming={Confirmed=0,Fallback=0,LastWait=0,TotalWait=0,Count=0}
local function captureCustomerAction(name:string,arg:any):any
    if not customerVerbs[name] or tutorialBusy or type(arg)~="table" or type(arg.i)~="number" then return nil end
    local c=data and data.Customer
    local v=c and c.Items and c.Items[arg.i]
    if not c or not v then return nil end
    return {customer=c.Id,index=arg.i,id=v.Id,stage=v.Stage,ask=v.Ask,postAsk=v.PostAsk}
end
local function customerAcknowledged(old:any):boolean
    local c=data and data.Customer
    if not data then return false end
    if not c or c.Id~=old.customer then return true end
    local v=c.Items and c.Items[old.index]
    return not v or v.Id~=old.id or v.Stage~=old.stage or v.Ask~=old.ask or v.PostAsk~=old.postAsk
end
local function waitCustomerUpdate(old:any)
    local started=os.clock()
    repeat
        if not active() then break end
        if customerAcknowledged(old) then break end
        task.wait(.05)
    until os.clock()-started>=.8
    local elapsed=os.clock()-started
    local m=ctl.FastTiming
    m.Count+=1;m.LastWait=elapsed;m.TotalWait+=elapsed
    if customerAcknowledged(old) then m.Confirmed+=1 else m.Fallback+=1 end
end
local function action(name: string, arg: any?): boolean
    if remotePending or helloPending then return false end
    local isUpgrade = name=="upgrade" or name=="buyUp"
    local isDig = name=="digBuy" or name=="digEquip" or name=="digRepair"
    if isDig and not cfg.AutoDig then return false end
    local isExtra = name=="hire" or isDig
    if isUpgrade then
        if not upgradeActive() then return false end
    elseif isExtra then
        local requiredTutorialHire=name=="hire" and arg=="host" and tutorialBusy and active() and data and data.Tutorial and data.Tutorial.Step==6
        if not extraActive() and not requiredTutorialHire then return false end
    elseif not active() then return false end
    attempts += 1
    lastAction = name
    ctl.Attempts = attempts
    ctl.LastAction = name
    local customerBefore=captureCustomerAction(name,arg)
    remotePending=true
    local ok, yes, why = pcall(function() return Act:InvokeServer(name,arg) end)
    remotePending=false
    if ok and yes then
        accepted += 1
        ctl.ActionOK[name]=(ctl.ActionOK[name] or 0)+1
        ctl.Accepted = accepted
        ctl.LastError = ""
        print("[Moy Auto] OK",name)
        if customerBefore and cfg.FastLook then waitCustomerUpdate(customerBefore)
        elseif isUpgrade or isExtra then task.wait(0.8) else waitFor(0.8) end
        return true
    end
    ctl.ActionRejected[name]=(ctl.ActionRejected[name] or 0)+1
    lastError = tostring(ok and why or yes)
    ctl.LastError = lastError
    warn("[Moy Auto] Rejected",name,lastError)
    if isUpgrade or isExtra then task.wait(3) else waitFor(3) end
    return false
end
-- Normal Humanoid navigation. No teleport or speed modification.
local Pathfinding=game:GetService("PathfindingService")
local function walkNearImpl(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not hum or not rt or not rt:IsA("BasePart") or hum.Health<=0 then return false end
    local root=rt :: BasePart
    local function valid():boolean
        return enabled() and P.Character==ch and root.Parent~=nil and hum.Health>0
    end
    local function stop()
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
    end
    if hum.Sit then
        hum.Sit=false
        local deadline=os.clock()+1.5
        repeat task.wait(.1) until not valid() or not hum.Sit or os.clock()>=deadline
        if not valid() or hum.Sit then return false end
    end
    local targetRange=math.max(2,math.min(reach-0.7,6.5))
    if (root.Position-point).Magnitude<=targetRange then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local height=hum.HipHeight+root.Size.Y/2
    if hum.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    -- Direct movement first. Only use pathfinding if the direct trip cannot finish.
    local useDirect=normalOnly==true or cfg.DirectWalk
    if useDirect and valid() then
        local begin=root.Position
        local saved:{[BasePart]:boolean}={}
        local connection:RBXScriptConnection?=nil
        local ok=pcall(function()
            connection=game:GetService("RunService").Stepped:Connect(function()
                if not valid() or not useDirect then return end
                for _,v in ipairs(ch:GetDescendants()) do
                    if v:IsA("BasePart") and v.CanCollide then
                        if saved[v]==nil then saved[v]=true end
                        v.CanCollide=false
                    end
                end
            end)
            local timeout=os.clock()+math.clamp((begin-point).Magnitude/math.max(hum.WalkSpeed,1)*1.6+3,3,60)
            local nextMove=0
            local progressAt=os.clock()
            local progress=root.Position
            repeat
                if os.clock()>=nextMove then hum:MoveTo(point);nextMove=os.clock()+4 end
                task.wait(.08)
                if (root.Position-progress).Magnitude>=1 then progress=root.Position;progressAt=os.clock() end
                if (root.Position-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(root.Position),Vector3.new(2.2,3.8,2.2),overlap)) do
                        if ob.CanCollide then blocked=true;break end
                    end
                    if not blocked then break end
                end
            until not valid() or not useDirect or os.clock()>timeout or os.clock()-progressAt>2.2 or root.Position.Y<math.min(begin.Y,point.Y)-5
        end)
        if connection then connection:Disconnect() end
        for part,value in pairs(saved) do if part.Parent then part.CanCollide=value end end
        stop()
        task.wait(.2)
        if ok and valid() and (root.Position-point).Magnitude<=targetRange then
            ctl.DirectWalkCount=(ctl.DirectWalkCount or 0)+1
            return true
        end
        ctl.DirectWalkFailed=(ctl.DirectWalkFailed or 0)+1
        if not valid() then return false end
    end
    -- Leaving a seat can place the avatar above the walkable floor. Walk off it normally first.
    local under=workspace:Raycast(root.Position,-Vector3.yAxis*(height+1),ray)
    if under and (under.Instance:IsA("Seat") or under.Instance.Name=="Seat") then
        local exits:{{pos:Vector3,score:number}}={}
        for i=0,7 do
            local angle=i*math.pi/4
            local dir=Vector3.new(math.cos(angle),0,math.sin(angle))
            local x=root.Position+dir*5
            local hit=workspace:Raycast(x+Vector3.yAxis*2,-Vector3.yAxis*14,ray)
            if hit and hit.Normal.Y>.85 and hit.Instance.Name:lower():find("floor",1,true) and not workspace:Raycast(root.Position,dir*5,ray) then
                local pos=hit.Position+Vector3.yAxis*.1
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked then table.insert(exits,{pos=pos,score=(standing-point).Magnitude}) end
            end
        end
        table.sort(exits,function(a,b) return a.score<b.score end)
        if exits[1] then
            hum:MoveTo(exits[1].pos)
            local t=os.clock()+2.5
            repeat task.wait(.1) until not valid() or os.clock()>t or ((root.Position-exits[1].pos)*Vector3.new(1,0,1)).Magnitude<1.5
            stop()
            if not valid() then return false end
            task.wait(.2)
        end
    end
    local candidates:{ {pos:Vector3,score:number} }={}
    for _,radius in ipairs({3.5,4.5,5.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local x=point+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(x+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local standing=hit.Position+Vector3.yAxis*(height+.08)
                if (standing-point).Magnitude<=targetRange then
                    local blocked=false
                    for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                        if ob~=hit.Instance then blocked=true;break end
                    end
                    if not blocked then table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(standing-root.Position).Magnitude}) end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.score<b.score end)
    local deadline=os.clock()+math.clamp((root.Position-point).Magnitude/math.max(hum.WalkSpeed,1)*3+15,18,90)
    for i=1,math.min(#candidates,10) do
        if not valid() or os.clock()>deadline then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function() path:ComputeAsync(root.Position,candidates[i].pos) end)
        if ok and path.Status==Enum.PathStatus.Success then
            local waypoints=path:GetWaypoints()
            local blocked=false
            local index=1
            local conn=path.Blocked:Connect(function(n) if n>=index then blocked=true end end)
            for j,wp in ipairs(waypoints) do
                index=j
                if not valid() or blocked or os.clock()>deadline then break end
                if (root.Position-point).Magnitude<=targetRange then break end
                if wp.Action==Enum.PathWaypointAction.Jump then hum.Jump=true end
                hum:MoveTo(wp.Position)
                local t=os.clock()+math.clamp((root.Position-wp.Position).Magnitude/math.max(hum.WalkSpeed,1)*2+1,2,7)
                repeat
                    task.wait(.1)
                    local d=root.Position-wp.Position
                    if Vector3.new(d.X,0,d.Z).Magnitude<=2 and math.abs(d.Y)<=height+3 then break end
                until not valid() or blocked or os.clock()>t or os.clock()>deadline or (root.Position-point).Magnitude<=targetRange
                local d=root.Position-wp.Position
                if Vector3.new(d.X,0,d.Z).Magnitude>2.5 and (root.Position-point).Magnitude>targetRange then break end
            end
            conn:Disconnect()
            path:Destroy()
            if valid() and (root.Position-point).Magnitude<=targetRange then
                stop();ctl.WalkCount=(ctl.WalkCount or 0)+1;return true
            end
        else
            path:Destroy()
        end
        stop()
    end
    stop()
    return false
end
-- Temporary auto-travel speed; restore the player's original speed after every trip.
local AUTO_WALK_BONUS=2
local function walkNear(point:Vector3,reach:number,enabled:()->boolean,normalOnly:boolean?):boolean
    if not enabled() then return false end
    local ch=P.Character
    local hum=ch and ch:FindFirstChildOfClass("Humanoid")
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    if (root.Position-point).Magnitude<=math.max(2,math.min(reach-.7,6.5)) and not hum.Sit then return true end
    local oldSpeed=hum.WalkSpeed
    hum.WalkSpeed=oldSpeed+AUTO_WALK_BONUS
    ctl.LastAutoWalkSpeed=hum.WalkSpeed
    local ok,result=pcall(walkNearImpl,point,reach,enabled,normalOnly==true)
    if hum.Parent then hum.WalkSpeed=oldSpeed end
    if not ok then
        if root.Parent and hum.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.LastError=tostring(result)
        return false
    end
    return result==true
end
local walkCleanup:(()->())?=nil
local function shopWalk(part:BasePart):boolean
    if not active() then return false end
    local char=P.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not char or not h or not r or not r:IsA("BasePart") then return false end
    if h.SeatPart then h.Sit=false;h.Jump=true;task.wait(.4) end
    local radius=if part==shelf then 10 else 6.5
    local target=part.Position
    if (r.Position-target).Magnitude<=radius and not h.SeatPart then return true end
    local flat=Vector3.new(r.Position.X-target.X,0,r.Position.Z-target.Z)
    if flat.Magnitude<.01 then return false end
    local dest=Vector3.new(target.X,r.Position.Y,target.Z)+flat.Unit*(radius-1)
    local original:{[BasePart]:boolean}={}
    for _,v in ipairs(char:GetDescendants()) do
        if v:IsA("BasePart") then original[v]=v.CanCollide end
    end
    local conn:RBXScriptConnection?=nil
    local function restore()
        if conn then conn:Disconnect();conn=nil end
        for v,value in pairs(original) do if v.Parent then v.CanCollide=value end end
        if r.Parent and h.Parent then h:MoveTo(r.Position);h:Move(Vector3.zero) end
    end
    walkCleanup=restore
    local ok,err=pcall(function()
        conn=game:GetService("RunService").Stepped:Connect(function()
            for v in pairs(original) do if v.Parent then v.CanCollide=false end end
        end)
        h:MoveTo(dest)
        local t=os.clock()
        while active() and P.Character==char and os.clock()-t<4 do
            if (shelf and r.Position.Y<shelf.Position.Y-1.4) or (r.Position-target).Magnitude<=radius then break end
            task.wait(.1)
        end
    end)
    restore()
    walkCleanup=nil
    task.wait(.25)
    if not ok then ctl.LastError=tostring(err) end
    return ok and active() and not h.SeatPart and (r.Position-target).Magnitude<=radius
end
local priorWalkStop=ctl.Stop
ctl.Stop=function() if walkCleanup then walkCleanup() end;priorWalkStop() end
local guard=R:FindFirstChild("GuardAlert")
if guard and guard:IsA("RemoteEvent") then
    STATE.connect(guard.OnClientEvent,function()
        if active() or (cfg.AutoDig and extraActive()) then
            if walkCleanup then walkCleanup() end
            setFarm(false)
            setDig(false)
            report("หยุด • เกมแจ้งเตือน")
        end
    end)
end
local function near(part:BasePart):boolean
    if not active() or not part or not part.Parent then return false end
    local ok=walkNear(part.Position,7,active,true)
    if not ok and active() then report("ไม่พบทางเดินไป "..part.Name) end
    return ok
end
local function returnShopStep():boolean
    if not active() or not returnPending or not seat then return false end
    if os.clock()<returnNext then return true end
    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
    if not rt or not rt:IsA("BasePart") then return true end
    if (rt.Position-seat.Position).Magnitude<=8 then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
        return false
    end
    ctl.ReturnShop.Attempts+=1
    report("กำลังเดินกลับร้าน")
    local epoch=modeEpoch
    local started=os.clock()
    local ok=walkNear(seat.Position,9,function() return active() and modeEpoch==epoch and returnPending end,true)
    ctl.ReturnShop.LastSeconds=os.clock()-started
    ctl.ReturnShop.Speed=ctl.LastAutoWalkSpeed or 0
    if not active() or modeEpoch~=epoch then return true end
    if ok then
        returnPending=false;ctl.ReturnShop.Pending=false;ctl.ReturnShop.Arrivals+=1
        report("กลับถึงร้านแล้ว")
    else
        returnNext=os.clock()+2
        report("กลับร้านไม่ถึง • รอลองเส้นทางใหม่")
    end
    return true
end
local function approachPrompt(part:BasePart,pr:ProximityPrompt,name:string):boolean
    local ch=P.Character
    local h=ch and ch:FindFirstChildOfClass("Humanoid")
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    if not ch or not h or not rt or not rt:IsA("BasePart") then return false end
    local root=rt :: BasePart
    local function valid():boolean return active() and P.Character==ch and pr.Parent~=nil and pr.Enabled and h.Health>0 end
    local function shown():boolean
        local gui=P.PlayerGui:FindFirstChild("Prompt_"..name)
        return gui~=nil and (root.Position-part.Position).Magnitude<=pr.MaxActivationDistance
    end
    if shown() and not h.Sit then return true end
    if h.SeatPart or h.Sit then h.Sit=false;h.Jump=true;task.wait(.5) end
    if not valid() then return false end
    if shown() then return true end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={ch};ray.RespectCanCollide=true
    local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Exclude;overlap.FilterDescendantsInstances={ch};overlap.RespectCanCollide=true
    local candidates:{{pos:Vector3,score:number}}={}
    local height=h.HipHeight+root.Size.Y/2
    if h.RigType==Enum.HumanoidRigType.R6 then local leg=ch:FindFirstChild("Left Leg");if leg and leg:IsA("BasePart") then height+=leg.Size.Y end end
    for _,radius in ipairs({4.5,5.5,3.5}) do
        for i=0,7 do
            local angle=i*math.pi/4
            local pt=part.Position+Vector3.new(math.cos(angle)*radius,0,math.sin(angle)*radius)
            local hit=workspace:Raycast(pt+Vector3.yAxis*5,-Vector3.yAxis*16,ray)
            if hit and hit.Normal.Y>.85 then
                local stand=hit.Position+Vector3.yAxis*(height+.08)
                local blocked=false
                for _,ob in ipairs(workspace:GetPartBoundsInBox(CFrame.new(hit.Position+Vector3.yAxis*(height+.35)),Vector3.new(2.6,math.max(4.5,height*2-.5),2.6),overlap)) do
                    if ob~=hit.Instance then blocked=true;break end
                end
                if not blocked and (stand-part.Position).Magnitude<=pr.MaxActivationDistance-.5 then
                    local competitor=seat and (stand-seat.Position).Magnitude or math.huge
                    local targetDist=(stand-part.Position).Magnitude
                    local penalty=if competitor<targetDist+1 then 30 else 0
                    table.insert(candidates,{pos=hit.Position+Vector3.yAxis*.1,score=(root.Position-stand).Magnitude+penalty})
                end
            end
        end
    end
    table.sort(candidates,function(a,b)return a.score<b.score end)
    local untilAt=os.clock()+18
    for i=1,math.min(6,#candidates) do
        if not valid() or os.clock()>=untilAt then break end
        local dest=candidates[i].pos+Vector3.yAxis*height
        walkNear(dest,2.8,function() return valid() and not shown() end,true)
        if valid() and shown() then return true end
        if not valid() or os.clock()>=untilAt then break end
        local path=Pathfinding:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=true,WaypointSpacing=4})
        local ok=pcall(function()path:ComputeAsync(root.Position,candidates[i].pos)end)
        if ok and path.Status==Enum.PathStatus.Success then
            for _,wp in ipairs(path:GetWaypoints()) do
                if not valid() or shown() or os.clock()>=untilAt then break end
                if wp.Action==Enum.PathWaypointAction.Jump then h.Jump=true end
                h:MoveTo(wp.Position)
                local t=os.clock()+3
                repeat task.wait(.1) until not valid() or shown() or os.clock()>=t or ((root.Position-wp.Position)*Vector3.new(1,0,1)).Magnitude<1.5
            end
        end
        path:Destroy()
        if root.Parent then h:MoveTo(root.Position);h:Move(Vector3.zero) end
        if valid() and shown() then return true end
    end
    return valid() and shown()
end
local function prompt(part: BasePart, name: string): boolean
    if not part or not part.Parent then return false end
    local pr = part:FindFirstChild(name,true)
    if not pr or not pr:IsA("ProximityPrompt") or not pr.Enabled then return false end
    if not approachPrompt(part,pr,name) or not active() then return false end
    if name=="TakePrompt" and not tutorialBusy and ctl.StaffDelegation and ctl.StaffDelegation(data).Runner then return false end
    pr:InputHoldBegin()
    local ok=waitFor(math.max(.1,pr.HoldDuration)+.4)
    pcall(function() pr:InputHoldEnd() end)
    if not ok then return false end
    return waitFor(.5)
end
local function sit(): boolean
    local h = P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not seat or not seat.Parent then return false end
    if h and h.SeatPart == seat then return true end
    if not near(seat) then report("Cannot reach chair"); return false end
    local pr = seat:FindFirstChild("SitPrompt",true)
    if not pr then pr = counter.Chair:FindFirstChild("SitPrompt",true) end
    if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
        pr:InputHoldBegin()
        local held=waitFor(math.max(.1,pr.HoldDuration)+.2)
        pcall(function() pr:InputHoldEnd() end)
        if not held then return false end
    elseif h then
        h:MoveTo(seat.Position)
    end
    waitFor(1)
    return h ~= nil and h.SeatPart == seat
end
local function idsWhere(items: any, pred: (any)->boolean): {any}
    local ids = {}
    for _,v in pairs(items or {}) do
        if v.Id and pred(v) then table.insert(ids,v.Id) end
    end
    return ids
end
local function atStation(part: BasePart, verb: string, ids: {any})
    if #ids > 0 then
        if near(part) then
            if verb=="collectScanner" then
                local wanted={}
                for _,id in ipairs(ids) do wanted[id]=true end
                ids=idsWhere(data and data.Scans,function(v) return v.Done and wanted[v.Id]==true and (tutorialBusy or not ctl.StaffOwnsScan or not ctl.StaffOwnsScan(data,v)) end)
            end
            if #ids>0 then action(verb,{ids=ids}) end
        else report("Cannot reach "..verb) end
        return true
    end
    return false
end
local upgradeCooldown = 0
ctl.UpgradeCount = oldStats.UpgradeCount or 0
ctl.UpgradeStatus = "ปิดระบบอัปเกรด"
local gearOrder = {"scanSlots","scanSpeed","liveSpeed","ringLight","sign","tray","safeCap"}
-- Auto budget: manual values stay intact; effective limits follow the latest cash.
local starterReserveDefault=cfg.Reserve==2500
local function budgetPlan(s:any):any
    if not cfg.AutoBudget then
        local cash=s and tonumber(s.Cash)
        local starter=starterReserveDefault and cfg.Reserve==2500 and s and (tonumber(s.Level) or 0)<=2 and cash~=nil and cash>=0
        local reserve=if starter then math.min(cfg.Reserve,math.ceil((cash or 0)*.30)) else cfg.Reserve
        return {min=cfg.MinBuy,max=cfg.MaxBuy,reserve=reserve,ready=true,starter=starter==true}
    end
    local cash=s and tonumber(s.Cash)
    if not cash or cash~=cash or cash==math.huge or cash==-math.huge then return {min=1,max=0,reserve=0,ready=false} end
    cash=math.max(0,math.floor(cash))
    local reserve=math.min(5000000,math.ceil(cash*.30))
    local max=math.max(0,math.min(5000000,math.floor(cash*.50),cash-reserve))
    return {min=1,max=max,reserve=reserve,cash=cash,ready=true}
end
ctl.BudgetPlan=budgetPlan
local function reserveFor(s:any):number
    local p=budgetPlan(s)
    return p.ready and p.reserve or math.huge
end

local function upgradePlan(s: any): (string?,any?,string)
    if not s or (s.Tutorial and s.Tutorial.Active) then return nil,nil,"รอผ่านบทสอน" end
    local budget = math.max(0,(s.Cash or 0)-reserveFor(s))
    local nextStage = s.Next
    local stageReady = cfg.AutoExpand and nextStage and not nextStage.Blocked and (s.Level or 0)>= (nextStage.Level or math.huge)
    local function gearPlan(): (string?,any?,string)
        if not cfg.AutoGear then return nil,nil,"ปิดอัปเกรดอุปกรณ์" end
        for _,id in ipairs(gearOrder) do
            local u = shopConfig.UpgradeById[id]
            if u and Hub.Flags["Gear_"..id] then
                local level = (s.Up or {})[id] or 0
                if level < shopConfig.UpgradeCap(u,s.Stage) then
                    local cost = shopConfig.UpgradePrice(u,level)
                    if cost<=budget then return "buyUp",id,u.Name.." ฿"..tostring(cost) end
                end
            end
        end
        return nil,nil,"อุปกรณ์เต็มหรือเงินไม่พอ"
    end
    if cfg.UpgradePriority=="อุปกรณ์ก่อน" then
        local verb,arg,desc=gearPlan()
        if verb then return verb,arg,desc end
    end
    if stageReady then
        if nextStage.Cost<=budget then return "upgrade",nil,nextStage.Name.." ฿"..tostring(nextStage.Cost) end
        if cfg.UpgradePriority=="ขยายร้านก่อน" then
            return nil,nil,"เก็บเงินขยายร้าน: ขาด ฿"..tostring(math.max(0,nextStage.Cost-budget))
        end
    end
    local verb,arg,desc=gearPlan()
    if verb then return verb,arg,desc end
    if cfg.AutoExpand then
        if not nextStage then return nil,nil,"ร้านขั้นสูงสุดแล้ว" end
        if nextStage.Blocked then return nil,nil,"ยังไม่ผ่านเงื่อนไขตู้โชว์" end
        if not stageReady then return nil,nil,"เลเวลยังไม่ถึง" end
        return nil,nil,"เก็บเงินขยายร้าน"
    end
    return nil,nil,desc
end
ctl.UpgradePlan = upgradePlan
local function tryUpgrade(s: any): boolean
    if not upgradeActive() then return false end
    if os.clock()<upgradeCooldown then return false end
    local verb,arg,desc=upgradePlan(s)
    ctl.UpgradeStatus=desc
    if not verb then return false end
    upgradeCooldown=os.clock()+12
    report("อัปเกรด: "..desc)
    if action(verb,arg) then
        ctl.UpgradeCount+=1
        UI:Notify({Title="อัปเกรดสำเร็จ",Text=desc,Duration=4})
        upgradeCooldown=os.clock()+5
    end
    return true
end
-- Staff and excavation, sharing the same main worker.
local extraNext,digNext,staffNext,shovelNext=0,0,0,0
local digFails=0
local digCooldown:{[Instance]:number}={}
local activeDigPrompt:ProximityPrompt?=nil
local digKeyHeld=false
ctl.DigStatus="ปิดระบบขุด";ctl.DigSuccess=0;ctl.DigAttempts=0;ctl.HireCount=0;ctl.ShovelStatus="รอข้อมูล";ctl.Boxes=0
STATE.connect(Push.OnClientEvent,function(kind,payload)
    if kind=="digChest" then ctl.Boxes+=1;ctl.DigStatus="ได้รับผลขุด / กล่อง" end
end)
local digWalkCleanup:(()->())?=nil
ctl.DigWalk={Attempts=0,Reached=0,Restored=0,Active=false}
local function stopDigInput()
    if activeDigPrompt then pcall(function() (activeDigPrompt :: ProximityPrompt):InputHoldEnd() end);activeDigPrompt=nil end
    if digKeyHeld then pcall(function() keyrelease(0x45) end);digKeyHeld=false end
end
cancelDigInput=function()
    stopDigInput()
    if digWalkCleanup then digWalkCleanup() end
end
local priorStop=ctl.Stop
ctl.Stop=function() cancelDigInput();priorStop() end
local function extraWait(t:number,digOnly:boolean?):boolean
    local deadline=os.clock()+t
    repeat
        if not extraActive() or (digOnly and not cfg.AutoDig) then stopDigInput();return false end
        task.wait(.08)
    until os.clock()>=deadline
    return true
end
local function promptPoint(pr:ProximityPrompt):Vector3?
    local a=pr.Parent
    if a and a:IsA("Attachment") then return a.WorldPosition end
    if a and a:IsA("BasePart") then return a.Position end
    return nil
end
-- DIG uses regular pathfinding and the same temporary +2 walking bonus as FARM.
local function walkExtra(point:Vector3,reach:number,onlyDig:boolean?):boolean
    local epoch=modeEpoch
    local function enabled() return extraActive() and modeEpoch==epoch and (not onlyDig or cfg.AutoDig) end
    if not enabled() then return false end
    if not onlyDig then return walkNear(point,reach,enabled,true) end
    local char=P.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not root:IsA("BasePart") or hum.Health<=0 then return false end
    ctl.DigWalk.Attempts+=1
    ctl.DigWalk.Active=true
    ctl.DigWalk.Speed=hum.WalkSpeed+2
    local originalSpeed=hum.WalkSpeed
    local cancelled=false
    local function restore()
        if cancelled then return end
        cancelled=true
        if hum.Parent then hum.WalkSpeed=originalSpeed end
        if hum.Parent and root.Parent then hum:MoveTo(root.Position);hum:Move(Vector3.zero) end
        ctl.DigWalk.Active=false
        ctl.DigWalk.Restored+=1
    end
    digWalkCleanup=restore
    local ok=walkNear(point,reach,function() return not cancelled and enabled() end,true)
    local arrived=ok and not cancelled and enabled()
    restore()
    digWalkCleanup=nil
    if arrived then ctl.DigWalk.Reached+=1 end
    return arrived
end
local function staffPlan(s:any):any
    if not s or not s.Staff or not cfg.AutoHire then return nil end
    local wages=0
    for _,v in ipairs(shopConfig.Staff) do if (s.Staff.Hired or {})[v.Id] then wages+=shopConfig.StaffWage(v,s.Stage) end end
    local budget=(s.Cash or 0)-reserveFor(s)-(s.Staff.Owed or 0)-wages*2
    for _,id in ipairs({"host","runner","seller","front","clerk"}) do
        for _,v in ipairs(shopConfig.Staff) do
            if v.Id==id and Hub.Flags["Hire_"..id] and not (s.Staff.Hired or {})[id] and (s.Stage or 0)>=(v.Stage or 1) and (s.Level or 0)>=(v.Level or 1) and budget>=shopConfig.StaffWage(v,s.Stage)*2 then return v end
        end
    end
    return nil
end
ctl.StaffPlan=staffPlan
local function staffTick(s:any):boolean
    if not cfg.AutoHire or os.clock()<staffNext then return false end
    local v=staffPlan(s);if not v then return false end
    staffNext=os.clock()+12;report("จ้างพนักงาน: "..v.Name)
    if action("hire",v.Id) then ctl.HireCount+=1;UI:Notify({Title="จ้างสำเร็จ",Text=v.Name.." • "..v.Role,Duration=4}) end
    return true
end
local function shovelPlan(s:any):(string?,string?,string)
    if not s or not s.Dig then return nil,nil,"รอข้อมูลพลั่ว" end
    local d=s.Dig;local owned=d.Own or {};local best:any=nil
    for _,v in ipairs(digConfig.Shovels) do if owned[v.Key] and (not best or v.Index>best.Index) then best=v end end
    if cfg.AutoShovelBuy then for i=#digConfig.Shovels,1,-1 do local v=digConfig.Shovels[i];if not v.Robux and v.Price>0 and not owned[v.Key] and (not best or v.Index>best.Index) and (s.Cash or 0)-v.Price>=reserveFor(s) then return "digBuy",v.Key,"ซื้อ "..v.Name end end end
    if cfg.AutoShovelEquip and best and d.Equip~=best.Key then return "digEquip",best.Key,"สวม "..best.Name end
    local equipped=d.Equip and digConfig.ByKey[d.Equip]
    if cfg.AutoShovelRepair and equipped and equipped.Repair>0 and (d.Dur or {})[equipped.Key]==0 and (s.Cash or 0)-equipped.Repair>=reserveFor(s) then return "digRepair",equipped.Key,"ซ่อม "..equipped.Name end
    return nil,nil,equipped and equipped.Name or "ยังไม่ได้ใส่พลั่ว"
end
ctl.ShovelPlan=shovelPlan
local function shovelTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<shovelNext then return false end
    local verb,id,desc=shovelPlan(s);ctl.ShovelStatus=desc
    if not verb or not id then return false end
    shovelNext=os.clock()+12
    local uncle=workspace:FindFirstChild("DigUncle");local pr=uncle and uncle:FindFirstChild("UnclePrompt",true)
    if not pr or not pr:IsA("ProximityPrompt") then report("ไม่พบร้านพลั่ว");return false end
    local pt=promptPoint(pr)
    if not pt or not walkExtra(pt,pr.MaxActivationDistance,true) then report("เข้าร้านพลั่วไม่ได้");return true end
    report(desc)
    if action(verb,id) then shovelNext=os.clock()+5;UI:Notify({Title="พลั่ว",Text=desc.." สำเร็จ",Duration=4}) end
    return true
end
local function diggingGui():Instance?
    local g=P.PlayerGui:FindFirstChild("DigGui");return g and g:FindFirstChild("DigPanel",true)
end
local digClicked:{[Instance]:number}={}
local digRewardUntil=0
local function activateDigButton(button:GuiButton)
    if not cfg.AutoDig or not extraActive() or not button.Visible then return end
    if os.clock()-(digClicked[button] or -100)<.7 then return end
    digClicked[button]=os.clock()
    local signals:any={button.Activated,button.MouseButton1Click}
    for _,signal in ipairs(signals) do
        local found=false
        local listeners:any=(getconnections::any)(signal)
        for _,conn in ipairs(listeners) do
            if conn.Function then found=true;pcall(conn.Function) end
        end
        if found then return end
    end
end
local function digResultStep()
    if not cfg.AutoDig or not extraActive() then return end
    local g=P.PlayerGui:FindFirstChild("DigGui")
    local chest=g and g:FindFirstChild("DigChest",true)
    local reveal=g and g:FindFirstChild("DigReveal",true)
    if chest then
        digRewardUntil=os.clock()+35
        if chest:IsA("GuiButton") then
            for _,v in ipairs(chest:GetDescendants()) do
                if v:IsA("TextLabel") and v.Text=="แตะที่ไหนก็ได้เพื่อเปิด!" then activateDigButton(chest);break end
            end
        end
    end
    if reveal then
        digRewardUntil=os.clock()+35
        if reveal:IsA("GuiButton") then activateDigButton(reveal) end
    end
    if os.clock()<digRewardUntil then
        for _,name in ipairs({"CaseOpen","ShopCaseOpen"}) do
            local case=P.PlayerGui:FindFirstChild(name)
            if case then
                for _,v in ipairs(case:GetDescendants()) do
                    if v:IsA("TextButton") and v.Text=="เยี่ยม!" then activateDigButton(v);break end
                    if v:IsA("TextLabel") and v.Text=="เยี่ยม!" and v.Parent and v.Parent:IsA("GuiButton") then activateDigButton(v.Parent);break end
                end
            end
        end
    end
    for v in pairs(digClicked) do if not v.Parent then digClicked[v]=nil end end
end
local function resultGui():boolean
    local g=P.PlayerGui:FindFirstChild("DigGui")
    return (g~=nil and (g:FindFirstChild("DigChest",true)~=nil or g:FindFirstChild("DigReveal",true)~=nil)) or P.PlayerGui:FindFirstChild("CaseOpen")~=nil
end
-- DIG: choose a real reachable prompt and count only confirmed state updates.
local function digState(s:any):(number?,number?,string?)
    local d=s and s.Dig
    if not d or type(d.Equip)~="string" then return nil,nil,nil end
    return tonumber(d.Stats and d.Stats.Digs),tonumber(d.Dur and d.Dur[d.Equip]),d.Equip
end
local function digReady(s:any):boolean
    local n,dur,equip=digState(s)
    return n~=nil and equip~=nil and dur~=nil and (dur==-1 or dur>0)
end
local function digDelta(before:number?,after:number?):number
    if before==nil or after==nil or after<=before then return 0 end
    return after-before
end
local function selectDig()
    local folder=workspace:FindFirstChild("DigMounds")
    local ch=P.Character
    local rt=ch and ch:FindFirstChild("HumanoidRootPart")
    local counts={total=0,eligible=0,rejectedGround=0,cooldown=0}
    if not folder or not ch or not rt or not rt:IsA("BasePart") then return nil,nil,nil,counts end
    local ray=RaycastParams.new()
    ray.FilterType=Enum.RaycastFilterType.Exclude
    ray.FilterDescendantsInstances={ch,folder}
    ray.RespectCanCollide=true
    local target:ProximityPrompt?=nil
    local targetPt:Vector3?=nil
    local targetMound:Instance?=nil
    local best=math.huge
    for _,m in ipairs(folder:GetChildren()) do
        local pr=m:FindFirstChild("DigPrompt",true)
        if pr and pr:IsA("ProximityPrompt") and pr.Enabled then
            counts.total+=1
            local pt=promptPoint(pr)
            local hit=pt and workspace:Raycast(pt+Vector3.yAxis*40,-Vector3.yAxis*100,ray)
            if not pt or not hit or pt.Y-hit.Position.Y < -2 or pt.Y-hit.Position.Y > 8 then
                counts.rejectedGround+=1
            elseif (digCooldown[m] or 0)>os.clock() then
                counts.cooldown+=1
            else
                counts.eligible+=1
                local d=(pt-rt.Position).Magnitude
                if d<best then target=pr;targetPt=pt;targetMound=m;best=d end
            end
        end
    end
    return target,targetPt,targetMound,counts
end
ctl.DigQA=function(testWalk:boolean?)
    local pr,pt,m,counts=selectDig()
    local walkOK:boolean?=nil
    if testWalk and pr and pt and not cfg.AutoDig and not active() then
        walkOK=walkNearImpl(pt,pr.MaxActivationDistance,function() return STATE.alive() and not cfg.AutoDig and not active() end,true)
    end
    local n,dur,equip=digState(data)
    return {version="DIG-QA-2",counts=counts,target=m and m:GetAttribute("Id"),hold=pr and pr.HoldDuration,range=pr and pr.MaxActivationDistance,walkOK=walkOK,
        ready=digReady(data),digs=n,durability=dur,equip=equip,autoEnabled=cfg.AutoDig,
        tests={confirmed=digDelta(76,77)==1,unchanged=digDelta(76,76)==0,missing=digDelta(76,nil)==0,
        exhausted=not digReady({Dig={Equip="stone",Dur={stone=0},Stats={Digs=76}}}),
        unlimited=digReady({Dig={Equip="wood",Dur={wood=-1},Stats={Digs=76}}})}}
end
local useKeyboardNext=false
ctl.DigAdvance={Attempts=0,Reached=0,Overlap=0}
local function digAdvance(previousMound:Instance)
    if not cfg.AutoDig or not extraActive() or not digReady(data) then return end
    if shovelPlan(data) then return end
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if not h or h.WalkSpeed<=0 or diggingGui() then return end
    if previousMound.Parent then digCooldown[previousMound]=os.clock()+10 end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then return end
    ctl.DigAdvance.Attempts+=1
    if resultGui() then ctl.DigAdvance.Overlap+=1 end
    ctl.DigStatus="เดินไปกองดินถัดไป";report(ctl.DigStatus)
    if walkExtra(pt,pr.MaxActivationDistance,true) then
        ctl.DigAdvance.Reached+=1
    elseif cfg.AutoDig and extraActive() and m.Parent then
        digCooldown[m]=os.clock()+8
    end
end
local function digTick(s:any):boolean
    if not cfg.AutoDig or os.clock()<digNext then return false end
    if resultGui() then ctl.DigStatus="รอเปิดกล่อง / ผลขุดอัตโนมัติ";return true end
    if not digReady(data or s) then ctl.DigStatus="รอข้อมูล / พลั่วหมด";digNext=os.clock()+5;return false end
    for old in pairs(digCooldown) do if old.Parent==nil then digCooldown[old]=nil end end
    local pr,pt,m=selectDig()
    if not pr or not pt or not m then ctl.DigStatus="รอกองดินที่เข้าถึงได้";digNext=os.clock()+3;return false end
    ctl.DigStatus="เดินไปกองดิน";report(ctl.DigStatus)
    if not walkExtra(pt,pr.MaxActivationDistance,true) then
        digCooldown[m]=os.clock()+8;digNext=os.clock()+1;ctl.DigStatus="เดินไม่ถึงกองดิน";return true
    end
    local ch=P.Character
    local root=ch and ch:FindFirstChild("HumanoidRootPart")
    local current=promptPoint(pr)
    if not root or not root:IsA("BasePart") or not current or not pr.Parent or not pr.Enabled or not cfg.AutoDig or not extraActive() or not digReady(data) then return true end
    if (root.Position-current).Magnitude>pr.MaxActivationDistance-.2 then
        digCooldown[m]=os.clock()+3;digNext=os.clock()+1;ctl.DigStatus="อยู่นอกระยะขุด";return true
    end
    local before=digState(data)
    if before==nil then return true end
    ctl.DigAttempts+=1;ctl.DigStatus="กำลังขุด";report(ctl.DigStatus)
    local started=false
    local triggered=false
    local id=m:GetAttribute("Id")
    local promptConn=pr.Triggered:Connect(function() triggered=true end)
    local focus=false
    pcall(function() focus=isrbxactive() end)
    if useKeyboardNext and focus then
        digKeyHeld=pcall(function() keypress(0x45) end)
    end
    if not digKeyHeld then
        activeDigPrompt=pr
        pcall(function() pr:InputHoldBegin() end)
    end
    local holdEnd=os.clock()+math.max(.2,pr.HoldDuration)+.35
    repeat
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not cfg.AutoDig or not extraActive() or P.Character~=ch then break end
        task.wait(.08)
    until os.clock()>=holdEnd or not pr.Parent
    stopDigInput()
    promptConn:Disconnect()
    local deadline=os.clock()+15
    local success=false
    repeat
        local after=digState(data)
        local delta=digDelta(before,after)
        if delta>0 then
            ctl.DigSuccess+=delta;success=true;ctl.DigStatus="ขุดสำเร็จ";report(ctl.DigStatus);break
        end
        if ch and ch:GetAttribute("Digging")==id then started=true end
        if not STATE.alive() or not cfg.AutoDig or not extraActive() then break end
        task.wait(.15)
    until os.clock()>=deadline
    if success then
        digFails=0;useKeyboardNext=false
        digAdvance(m)
    else
        digFails+=1
        useKeyboardNext=not started and not triggered
        ctl.DigStatus=(started or triggered) and "ยังไม่พบผลจากเกม" or "ปุ่มขุดไม่เริ่มทำงาน"
        report(ctl.DigStatus)
        if m.Parent then digCooldown[m]=os.clock()+5 end
    end
    digNext=os.clock()+(success and 0 or (digFails>=2 and 8 or 2))
    if resultGui() then ctl.DigStatus="รอเกมเปิดกล่องและปิดผลขุด" end
    return true
end
local Market = loadModule(RS:WaitForChild("ShopMarket"))
local showroomNext=0
local function showroomWorth(s:any,v:any):number?
    if not v or not v.Model or not lab.Models[v.Model] then return nil end
    local ok,price=pcall(Market.price,s.Market,v.Model)
    if not ok or type(price)~="number" then price=lab.Models[v.Model].Price end
    if type(price)~="number" then return nil end
    return math.floor(price*shopConfig.CondMult(v.Condition or 60)/10+.5)*10
end
local function showroomPlan(s:any):any
    local sr=s and s.Showroom
    if not sr or not sr.Unlocked then return {status="ตู้โชว์ยังไม่ปลดล็อก"} end
    if type(sr.Groups)~="table" or type(sr.Items)~="table" or type(s.Safe)~="table" then return {status="รอข้อมูลตู้โชว์"} end
    local best:any=nil
    local safeCount=0
    for _,v in pairs(s.Safe) do
        safeCount+=1
        if v.Genuine==true and not v.Raw and not v.Lock and type(v.Id)=="string" then
            local price=showroomWorth(s,v)
            if price and price>0 and (not best or price>best.price or (price==best.price and v.Id<best.id)) then best={id=v.Id,price=price,model=v.Model} end
        end
    end
    if not best then return {status="รอพระแท้ที่ผ่านเครื่องตรวจในเซฟ"} end
    local occupied={}
    local lowest:any=nil
    for _,v in pairs(sr.Items) do
        if type(v.Slot)=="number" then
            occupied[v.Slot]=true
            if sr.Groups[v.Slot]=="main" and not v.Lock then
                local price=showroomWorth(s,v)
                if price and (not lowest or price<lowest.price or (price==lowest.price and v.Slot<lowest.slot)) then lowest={slot=v.Slot,price=price,id=v.Id} end
            end
        end
    end
    local free=0
    for i=1,sr.Slots or 0 do if sr.Groups[i]=="main" and not occupied[i] then free+=1 end end
    if free>0 then return {verb="showPut",arg={Ids={best.id},Group="main"},price=best.price,status="นำพระ ฿"..best.price.." เข้าตู้",id=best.id} end
    if lowest and best.price>lowest.price and safeCount<(s.SafeCap or 0) then
        return {verb="showTake",arg=lowest.slot,status="สลับ ฿"..lowest.price.." เป็น ฿"..best.price,price=best.price,oldPrice=lowest.price,id=lowest.id}
    end
    return {status="ตู้หลักจัดพระราคาสูงสุดแล้ว หรือเซฟเต็ม"}
end
ctl.ShowroomPlan=showroomPlan
ctl.ShowroomStatus="ปิดระบบจัดตู้โชว์"
local function showroomTick(s:any):boolean
    if not active() or not cfg.AutoShowroom or os.clock()<showroomNext then return false end
    local plan=showroomPlan(s)
    ctl.ShowroomStatus=plan.status
    if not plan.verb then showroomNext=os.clock()+5;return false end
    showroomNext=os.clock()+5
    report(plan.status)
    if action(plan.verb,plan.arg) then
        showroomNext=os.clock()+2
        ctl.ShowroomStatus="ส่งคำสั่งสำเร็จ • ตรวจข้อมูลใหม่"
    else
        showroomNext=os.clock()+10
        ctl.ShowroomStatus="เกมไม่อนุญาต • รอลองใหม่"
    end
    return true
end

local function extraTick(s:any):boolean
    if not extraActive() or not s or (s.Tutorial and s.Tutorial.Active) then return false end
    if resultGui() and cfg.AutoDig then ctl.DigStatus="รอเกมเปิดกล่องอัตโนมัติ";return true end
    if diggingGui() and cfg.AutoDig then report("รอจบมินิเกมขุด");return true end
    if os.clock()<extraNext then return false end
    if staffTick(s) then extraNext=os.clock()+2;return true end
    if shovelTick(s) then extraNext=os.clock()+2;return true end
    return digTick(s)
end
local haggleSeen={}
local haggleCustomer=nil
ctl.HaggleStatus="ปิดระบบต่อราคา"
local buyTierOrder:{[string]:number}={common=1,good=2,rare=3,vrare=4,legend=5,ancient=6}
local function buyTierAllowed(item:any):boolean
    local model=item and lab.Models[item.Model]
    local rank=model and buyTierOrder[model.Tier]
    local selected=buyTierOrder[cfg.BuyTier]
    if not rank or not selected then return false end
    if cfg.BuyTierMode=="exact" then return rank==selected end
    return cfg.BuyTierMode=="minimum" and rank>=selected
end
ctl.BuyTierAllowed=buyTierAllowed
local COMMISSION=tonumber(shopConfig.Commission) or 0.1
local function itemWorth(s:any,item:any):(number?,number?)
    local cond=tonumber(item and item.Condition) or tonumber(item and item.Spec and item.Spec.Condition)
    local model=item and item.Model
    if not model or not lab.Models[model] then return nil,cond end
    local ok,price=pcall(Market.price,s.Market,model)
    if not ok or type(price)~="number" then price=lab.Models[model].Price end
    if type(price)~="number" then return nil,cond end
    return price*shopConfig.CondMult(cond or 60),cond
end
local function profitAllowed(s:any,item:any,price:number?):boolean
    if not cfg.UseProfitFilter then return true end
    if not price then return false end
    local worth,cond=itemWorth(s,item)
    if not worth then return false end
    if cond and cond<cfg.MinCond then return false end
    if worth<cfg.MinValue then return false end
    return worth*(1-COMMISSION)-price>=cfg.MinProfit
end
ctl.ProfitAllowed=profitAllowed
local function buyAllowed(s:any,verdict:boolean?,price:number?,item:any):boolean
    local p=budgetPlan(s)
    return p.ready and cfg.Buy and verdict==true and buyTierAllowed(item) and profitAllowed(s,item,price) and price~=nil and price>=p.min and price<=p.max and (s.Cash or 0)-price>=p.reserve
end
local function hagglePlan(s:any,c:any,v:any,i:number,verdict:boolean?,attempted:boolean):number?
    if not cfg.AutoHaggle or attempted or not cfg.Buy or verdict~=true or not s.Cases or not s.Cases.Unlocked then return nil end
    if c.Intent=="cert" or c.Intent=="pickup" or (v.Stage~="post" and (v.Stage~="offer" or c.Intent~="sell")) then return nil end
    if type(c.Patience)=="number" and c.Patience<=1 then return nil end
    local price=tonumber(if v.Stage=="post" then v.PostAsk else v.Ask)
    local pct=tonumber(cfg.HagglePct)
    if not price or (pct~=5 and pct~=10 and pct~=20) then return nil end
    local allowed=false
    for _,n in ipairs(s.Cases.Haggle or {5,10,20}) do if n==pct then allowed=true end end
    if not allowed then return nil end
    local proposed=math.floor(price*(1-pct/100)/10+.5)*10
    if proposed>=price or not buyAllowed(s,verdict,proposed,v) then return nil end
    return pct
end
ctl.HagglePlan=hagglePlan

local vipRetry=0
local function vipWaiting(s:any):boolean
    if not s or not s.Cases or s.Cases.Accepting==false then return false end
    for _,v in pairs(s.Cases.Lounge or {}) do
        if (v.Kind=="vip" or v.Kind=="escalated") and (v.Left or 0)>0 then return true end
    end
    return false
end
local function leaveSeat()
    local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
    if h and (h.SeatPart or h.Sit) then h.Sit=false;h.Jump=true;task.wait(.4) end
end
local function admitVIP()
    if os.clock()<vipRetry then return end
    vipRetry=os.clock()+12
    report("รับลูกค้า VIP / ลูกค้าส่งต่อ")
    sit()
    local t=os.clock()
    repeat
        if data and data.Customer and data.Customer.Id then break end
        task.wait(.15)
    until not active() or os.clock()-t>8
    if data and data.Customer then report("รับลูกค้าแล้ว • นั่งตรวจพระ") end
end
local trayRetry=0
ctl.Tray={Attempts=0,Success=0,Failures=0,Status="รอถาด"}
local function takePending(s:any):boolean
    if os.clock()<trayRetry then return false end
    if not tray or not tray.Parent then ctl.Tray.Status="รอถาดโหลด";trayRetry=os.clock()+4;return false end
    local before=#(s.Pending or {})
    local carryBefore=#(s.Carry and s.Carry.Items or {})
    ctl.Tray.Attempts+=1
    report("รับถาดพระ")
    local held=prompt(tray,"TakePrompt")
    local untilAt=os.clock()+2
    repeat
        local now=data
        if now and (#(now.Pending or {})<before or #(now.Carry and now.Carry.Items or {})>carryBefore) then
            ctl.Tray.Success+=1;ctl.Tray.Status="รับถาดสำเร็จ";trayRetry=0;return true
        end
        if not held or not active() then break end
        task.wait(.15)
    until os.clock()>=untilAt
    ctl.Tray.Failures+=1;trayRetry=os.clock()+5
    ctl.Tray.Status=held and "ยังไม่ได้รับถาด • รอลองใหม่" or "ยังเข้าถึงถาดไม่ได้ • รอลองใหม่"
    report(ctl.Tray.Status)
    return true
end
local function staffReady(s:any,id:string):boolean
    if not cfg.SmartStaff then return false end
    local staff=s and s.Staff
    if not staff or not (staff.Hired or {})[id] then return false end
    if (tonumber(staff.Owed) or 0)>0 then return false end
    if id=="clerk" then return s.Clerk~=nil and s.Clerk.Active==true end
    local status=(staff.Status or {})[id]
    if type(status)~="string" or status=="" then return false end
    local lower=string.lower(status)
    for _,word in ipairs({"หยุด","พัก","ไม่ทำงาน","ไม่พอ","ค้างจ่าย","ลาออก","เลิกงาน","ปิดร้าน","ไม่ได้จ้าง","paused","inactive","unpaid","disabled","off duty"}) do
        if string.find(lower,word,1,true) then return false end
    end
    return true
end
local function staffOwnsPending(s:any):boolean
    return staffReady(s,"runner") and s.Staff.RunnerRaw==true
end
local function staffOwnsScan(s:any,v:any):boolean
    if not v or not v.Done then return false end
    if v.Kind=="cert" then return staffReady(s,"front") end
    if v.Kind=="buy" then return staffReady(s,"seller") end
    return false
end
ctl.StaffDelegation=function(s:any)
    return {Runner=staffOwnsPending(s),Front=staffReady(s,"front"),Seller=staffReady(s,"seller"),Clerk=staffReady(s,"clerk"),Host=staffReady(s,"host")}
end
ctl.StaffOwnsScan=staffOwnsScan
local function needsOwner(s:any):boolean
    -- A staffed counter is distinct from the owner queue; escalated cases use vipWaiting.
    return not (s and s.Staff and (s.Staff.Hired or {}).clerk and s.Clerk and s.Clerk.Active==true)
end
ctl.NeedsOwner=needsOwner
ctl.SeatedOwnerMode=true
ctl.SeatStatus=function() local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid");return {Seated=h~=nil and seat~=nil and h.SeatPart==seat,HasSeat=seat~=nil} end
local function tick()
    local s = data
    if not s then report("Waiting for state"); return end
    if s.Tutorial and s.Tutorial.Active then
        report("Tutorial "..tostring(s.Tutorial.Step).."/"..tostring(s.Tutorial.Total)..": "..tostring(s.Tutorial.Text))
        return
    end
    if not s.Open then
        report("ร้านปิด")
        if cfg.Open then action("setOpen",true) end
        return
    end
    if cfg.Customer and not s.Customer and vipWaiting(s) and os.clock()>=vipRetry then
        admitVIP()
        return
    end
    if cfg.Customer and s.Customer then
        -- Customer is the owner queue, distinct from Clerk.
        if not sit() then report("รอนั่งส่องพระ");return end
        if not data or not data.Customer or data.Customer.Id~=s.Customer.Id then return end
        s=data
        local c=s.Customer
        if haggleCustomer~=c.Id then haggleCustomer=c.Id;table.clear(haggleSeen) end
        for i,v in ipairs(c.Items or {}) do
            if v.Stage == "offer" or v.Stage == "return" or v.Stage == "post" then
                local intent = c.Intent
                local verdict: boolean?, reason: string = nil,"ปิดระบบแยกพระ"
                if cfg.Eye then verdict,reason = classify(v) end
                local word = if verdict==nil then "ไม่แน่ใจ" elseif verdict then "แท้" else "เก๊"
                ctl.LastVerdict = word
                ctl.LastReason = reason
                if verdict==nil then ctl.Unknown+=1 elseif verdict then ctl.Real+=1 else ctl.Fake+=1 end
                local model = lab.Models[v.Model]
                local know = (s.Know or {})[v.Model] or 0
                local bookNeed = model and shopConfig.BookNeed(model) or math.huge
                local canSelf = cfg.Self and verdict~=nil and know>=bookNeed and ctl.SelfWrong==0
                local verb = nil
                local ask = if v.Stage=="post" then v.PostAsk else v.Ask
                local price = tonumber(ask)
                local affordable = buyAllowed(s,verdict,price,v)
                local haggleKey=tostring(v.Id or i)
                local discount=hagglePlan(s,c,v,i,verdict,haggleSeen[haggleKey]==true)
                if v.Stage == "return" then
                    if not cfg.Cert then report("รอเปิดระบบคืนใบเซอร์"); return end
                    verb="handBack"
                elseif v.Stage == "offer" and intent ~= "sell" then
                    if canSelf then verb="self" elseif cfg.Scan then verb="machine" else report("รอเปิดระบบเครื่องตรวจ"); return end
                elseif discount then verb="haggle"
                elseif affordable then verb=if v.Stage=="post" then "buyPost" else "buy"
                else verb="pass" end
                print("[Moy Eye]",v.Model,word,reason,"book",know,bookNeed,"->",verb)
                report("Inspect "..tostring(v.Model).." | "..word.." -> "..verb)
                Look:FireServer(i)
                local t = os.clock()
                if not waitFor(cfg.FastLook and 3.1 or 3.25) then return end
                local now = data and data.Customer
                if not now or now.Id~=c.Id or not now.Items[i] or now.Items[i].Stage~=v.Stage then return end
                local args: any = {i=i,dt=os.clock()-t}
                local currentItem=now.Items[i]
                if verb=="haggle" then
                    local pct=hagglePlan(data,now,currentItem,i,verdict,haggleSeen[haggleKey]==true)
                    if not pct then return end
                    haggleSeen[haggleKey]=true
                    args={i=i,pct=pct}
                    ctl.HaggleStatus="เสนอส่วนลด "..pct.."%"
                    local success=action("haggle",args)
                    ctl.HaggleStatus=success and "ส่งข้อเสนอแล้ว • ตรวจราคาล่าสุด" or "ข้อเสนอไม่สำเร็จ • ไม่ต่อซ้ำ"
                    return
                elseif verb=="buy" or verb=="buyPost" then
                    local currentPrice=tonumber(if currentItem.Stage=="post" then currentItem.PostAsk else currentItem.Ask)
                    if not buyAllowed(data,verdict,currentPrice,currentItem) then return end
                end
                if verb=="self" then args.v=verdict end
                local ok = action(verb,args)
                if not ok and verb=="self" and cfg.Scan and active() then
                    local latest = data and data.Customer
                    if latest and latest.Id==c.Id and latest.Items[i] and latest.Items[i].Stage=="offer" then
                        action("machine",{i=i,dt=os.clock()-t})
                    end
                end
                return
            end
        end
        local done=true
        for _,v in pairs(c.Items or {}) do if v.Stage~="done" then done=false;break end end
        if done then report("Customer finished");action("dismiss");return end
    end
    local carry = s.Carry and s.Carry.Items or {}
    local raw = idsWhere(carry,function(v) return not v.Done end)
    local ready = idsWhere(s.Scans,function(v) return v.Done and not staffOwnsScan(s,v) end)
    local cert = idsWhere(carry,function(v) return v.Done and v.Kind=="cert" end)
    local sell = idsWhere(carry,function(v)
        return cfg.Sell and v.Done and v.Kind=="buy" and v.Genuine==true and not v.Lock and not rare(v)
    end)
    local store = idsWhere(carry,function(v)
        return v.Done and v.Kind=="buy" and (v.Genuine~=true or not cfg.Sell or rare(v)) and not v.Lock
    end)
    if shelf and cfg.Cert and #cert > 0 then report("Return shelf"); atStation(shelf,"toShelf",cert); return end
    if live and #sell > 0 then report("List live"); atStation(live,"listLive",sell); return end
    if safe and cfg.Store and #store > 0 and #(s.Safe or {}) < (s.SafeCap or 20) then report("Store scanned items"); atStation(safe,"toSafe",store); return end
    if scanner and cfg.Scan and #raw > 0 and #(s.Scans or {}) < (s.Slots or 1) then report("Load scanner"); atStation(scanner,"loadScanner",raw); return end
    if scanner and cfg.Scan and #ready > 0 and #carry < (s.CarryMax or 6) then report("Collect scanner"); atStation(scanner,"collectScanner",ready); return end
    if cfg.Scan and not staffOwnsPending(s) and #(s.Pending or {}) > 0 and #carry < (s.CarryMax or 6) then if takePending(s) then return end end
    if #carry >= (s.CarryMax or 6) then report("Carry full; pause for manual review"); return end
    if showroomTick(data or s) then return end
    if cfg.Customer then
        if not sit() then report("รอเข้าถึงเก้าอี้ส่องพระ");return end
        if vipWaiting(s) then report("นั่งรอลูกค้า VIP")
        elseif s.Customer then report("นั่งรอลูกค้า / ผลตรวจ")
        elseif #(s.Scans or {})>0 then report("นั่งรอผลเครื่องตรวจ "..tostring(#s.Scans).." องค์")
        elseif #carry>0 then report("นั่งรอช่องว่างสำหรับพระที่ถือ")
        else report("นั่งรอส่องพระ • พนักงานทำงานของตนเอง") end
    else report("หยุดรับลูกค้า") end
end
-- Single worker. Watchdog observes it without duplicating in-flight requests.
local watchdog:any={Checks=0,Restarts=0,Recoveries=0,LastBeat=os.clock(),BusySince=0,Status="พร้อม",Stale=false}
ctl.Watchdog=watchdog
local worker:thread?=nil
local recoveryPending=false
local recoveryEpoch=-1
local recoveryMode=""
local lastMode=""
local tutorialNext=0
ctl.TutorialAuto={Attempts=0,Accepted=0,Last=""}
local function tutorialAction(verb:string,arg:any?):boolean
    if not tutorialActive() or not active() then return false end
    ctl.TutorialAuto.Attempts+=1;ctl.TutorialAuto.Last=verb
    local ok=action(verb,arg)
    if ok then ctl.TutorialAuto.Accepted+=1 end
    return ok
end
local function tutorialTick(s:any)
    if not active() or os.clock()<tutorialNext then return end
    tutorialNext=os.clock()+2
    local t=s.Tutorial
    local step=tonumber(t.Step)
    local button=t.Button
    local carry=s.Carry and s.Carry.Items or {}
    local customer=s.Customer
    local item=customer and customer.Items and customer.Items[1]
    if step==1 then
        ctl.TutorialAuto.Last="sit";sit();return
    end
    if step==2 and item and item.Stage~="done" then
        Look:FireServer(1);tutorialAction("tutorialInspect",1);return
    end
    if (step==3 or step==4) and item and item.Stage~="done" then
        if button=="สมุด" then
            Look:FireServer(1);tutorialAction("tutorialBook");return
        end
        local verb=if step==3 and button=="รับเช่า" then "buy" elseif step==4 and button=="ไม่เอา" then "pass" else nil
        if verb then
            local id=customer.Id;Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==step and now.Tutorial.Button==button and now.Customer and now.Customer.Id==id then
                tutorialAction(verb,{i=1,dt=os.clock()-started})
            end
        end
        return
    end
    if step==5 or step==6 or step==7 then
        if step==6 and s.Staff and not (s.Staff.Hired or {}).host then
            for _,v in ipairs(shopConfig.Staff) do
                if v.Id=="host" and (s.Level or 0)>=(v.Level or 1) and (s.Stage or 0)>=(v.Stage or 1) and (s.Cash or 0)>=shopConfig.StaffWage(v,s.Stage)*2 then
                    tutorialAction("hire","host");return
                end
            end
            ctl.TutorialAuto.Last="waitHost";return
        end
        local raw=idsWhere(carry,function(v)return not v.Done end)
        local ready=idsWhere(s.Scans,function(v)return v.Done end)
        local sell=idsWhere(carry,function(v)return v.Done and v.Kind=="buy" and v.Genuine==true end)
        local cert=idsWhere(carry,function(v)return v.Done and v.Kind=="cert" end)
        if step==7 and shelf and #cert>0 then ctl.TutorialAuto.Last="toShelf";atStation(shelf,"toShelf",cert);return end
        if step==6 and live and #sell>0 then ctl.TutorialAuto.Last="listLive";atStation(live,"listLive",sell);return end
        if scanner and #raw>0 and #(s.Scans or {})<(s.Slots or 1) then ctl.TutorialAuto.Last="loadScanner";atStation(scanner,"loadScanner",raw);return end
        if scanner and #ready>0 then ctl.TutorialAuto.Last="collectScanner";atStation(scanner,"collectScanner",ready);return end
        if tray and #(s.Pending or {})>0 and #carry<(s.CarryMax or 6) then ctl.TutorialAuto.Last="TakePrompt";takePending(s);return end
        if step<7 then return end
        if not sit() then return end
        if not item or item.Stage=="done" then return end
        local verb=if button=="ส่งคืน" and item.Stage=="return" then "handBack" elseif item.Stage=="offer" and customer.Intent~="sell" then "machine" else nil
        if verb then
            Look:FireServer(1);local started=os.clock()
            if not waitFor(3.3) then return end
            local now=data
            if now and now.Tutorial and now.Tutorial.Step==7 and now.Customer and now.Customer.Id==customer.Id then tutorialAction(verb,{i=1,dt=os.clock()-started}) end
        end
    end
end
local function startWorker()
    worker=task.spawn(function()
        local waiting=false
        watchdog.LastBeat=os.clock()
        while STATE.alive() do
            watchdog.LastBeat=os.clock()
            refreshShop()
            ctl.ShopReady=shopReady;ctl.TutorialActive=tutorialActive();ctl.NewPlayerSupport=true
            if not data or tutorialActive() or not shopReady then
                waiting=true
                if not data then report("รอโหลดข้อมูลผู้เล่น")
                elseif tutorialActive() then local t=data.Tutorial;report("บทสอน "..tostring(t.Step).."/"..tostring(t.Total).." | "..tostring(t.Text))
                    if tutorialCanRun() then
                        tutorialRunEpoch=tutorialEpoch
                        tutorialBusy=true
                        local ok,err=pcall(tutorialTick,data)
                        tutorialBusy=false
                        if not ok then ctl.LastError=tostring(err);task.wait(2) end
                    end
                else report("รอร้านและอุปกรณ์โหลด") end
            elseif waiting then
                waiting=false;report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
            end
            if readyToPlay() and (active() or upgradeActive() or extraActive()) then
                watchdog.BusySince=os.clock()
                local ok, err = pcall(function()
                    if active() and returnShopStep() then return end
                    if active() and data and cfg.Customer and (data.Customer or vipWaiting(data)) then tick();return end
                    if extraActive() and data and extraTick(data) then return end
                    if upgradeActive() and data and tryUpgrade(data) then return end
                    if active() then tick() end
                end)
                watchdog.BusySince=0
                if not ok then ctl.LastError = tostring(err);stopDigInput();warn("[Moy Auto]",err);task.wait(3) end
            end
            watchdog.LastBeat=os.clock()
            if recoveryPending then
                recoveryPending=false
                if modeEpoch==recoveryEpoch and ((recoveryMode=="DIG" and cfg.AutoDig and not running) or (recoveryMode=="FARM" and running and not cfg.AutoDig)) then
                    ctl.SetPaused(false);watchdog.Recoveries+=1
                end
            end
            task.wait(cfg.FastLook and 0.2 or 0.6)
        end
    end)
end
local function workSignature(s:any): (string,boolean)
    if not s then return "no-state",false end
    local parts={tostring(s.Open),"staff:"..tostring(staffOwnsPending(s))..":"..tostring(staffReady(s,"front"))..":"..tostring(staffReady(s,"seller"))}
    local actionable=not s.Open or vipWaiting(s)
    if cfg.Customer then
        local h=P.Character and P.Character:FindFirstChildOfClass("Humanoid")
        if not h or h.SeatPart~=seat then actionable=true end
    end
    if s.Customer then
        table.insert(parts,tostring(s.Customer.Id))
        for _,v in pairs(s.Customer.Items or {}) do
            table.insert(parts,tostring(v.Id or v.Model)..":"..tostring(v.Stage))
            if v.Stage=="offer" or v.Stage=="return" or v.Stage=="post" then actionable=true end
        end
    end
    for _,v in pairs(s.Scans or {}) do
        table.insert(parts,"scan:"..tostring(v.Id)..":"..tostring(v.Done))
        if v.Done and not staffOwnsScan(s,v) and cfg.Scan then actionable=true end
    end
    for _,v in pairs(s.Carry and s.Carry.Items or {}) do
        table.insert(parts,"carry:"..tostring(v.Id)..":"..tostring(v.Done))
        actionable=true
    end
    for _,v in pairs(s.Pending or {}) do
        table.insert(parts,"pending:"..tostring(v.Id))
        if cfg.Scan and not staffOwnsPending(s) then actionable=true end
    end
    table.sort(parts)
    return table.concat(parts,"|"),actionable
end
ctl.WatchdogPlan=workSignature
local function digSignature(s:any):(string,boolean,string)
    if not s or not s.Dig then return "no-state",false,"รอข้อมูลขุด" end
    local n,dur,equip=digState(s)
    local verb=shovelPlan(s)
    local reward=resultGui()
    local panel=diggingGui()~=nil
    local signature=table.concat({tostring(n),tostring(dur),tostring(equip),tostring(reward),tostring(panel)}, "|")
    if reward then return signature,true,"รอเปิด / ปิดผลขุด" end
    if panel then return signature,true,"รอผลมินิเกมขุด" end
    if verb then return signature,true,"จัดการพลั่ว" end
    if not digReady(s) then return signature,false,"รอพลั่วพร้อม" end
    local pr=selectDig()
    if not pr then return signature,false,"รอกองดินที่เข้าถึงได้" end
    return signature,true,"ขุดต่อเนื่อง"
end
ctl.DigWatchdogPlan=digSignature
local lastSignature=""
local lastProgress=os.clock()
startWorker()
task.spawn(function()
    local nextHello=0
    while STATE.alive() do
        if not helloPending and not remotePending and os.clock()>=nextHello and (not data or os.clock()-lastStateAt>45) then
            nextHello=os.clock()+8;helloPending=true
            task.spawn(function()
                pcall(function() Act:InvokeServer("hello") end)
                helloPending=false
            end)
        end
        task.wait(1)
    end
end)
task.spawn(function()
    while STATE.alive() do
        task.wait(5)
        if not STATE.alive() then break end
        watchdog.Checks+=1
        local now=os.clock()
        local mode=if cfg.AutoDig then "DIG" elseif running then "FARM" else "OFF"
        watchdog.Mode=mode
        if mode~=lastMode then lastMode=mode;lastSignature="";lastProgress=now end
        if not readyToPlay() then
            lastProgress=now;lastSignature="";watchdog.Stale=false
            watchdog.Status=if tutorialActive() then "รอผ่านบทสอน" else "รอข้อมูล / ร้าน"
            continue
        end
        if mode=="OFF" or (paused and not recoveryPending) then
            lastProgress=now
            watchdog.Status="หยุด / พัก"
            watchdog.Stale=false
            continue
        end
        if worker and coroutine.status(worker)=="dead" and not remotePending then
            watchdog.Restarts+=1
            watchdog.Status="เริ่มลูปใหม่หลังลูปเดิมจบ"
            startWorker()
        elseif watchdog.BusySince>0 and now-watchdog.BusySince>(mode=="DIG" and 50 or 45) then
            watchdog.Stale=true
            if remotePending then
                watchdog.Status="รอเซิร์ฟเวอร์ตอบ • ไม่ส่งคำสั่งซ้ำ"
            elseif not recoveryPending then
                recoveryPending=true
                recoveryMode=mode
                if walkCleanup then walkCleanup() end
                ctl.SetPaused(true)
                recoveryEpoch=modeEpoch
                watchdog.Status="หยุดการเดิน / ขุด • รอลูปเดิมคืนการควบคุม"
            end
        else
            local signature,work,detail
            if mode=="DIG" then signature,work,detail=digSignature(data)
            else signature,work=workSignature(data);detail="มีงาน • ลูปทำงาน"
                if returnPending and seat then
                    local rt=P.Character and P.Character:FindFirstChild("HumanoidRootPart")
                    signature="return:"..tostring(rt and rt:IsA("BasePart") and math.floor((rt.Position-seat.Position).Magnitude/4) or -1)
                    work=true;detail="ตรวจการเดินกลับร้าน"
                end
            end
            if signature~=lastSignature then lastSignature=signature;lastProgress=now end
            watchdog.Stale=work and now-lastProgress>30
            if watchdog.Stale then
                watchdog.Status="มีงานค้าง • ตรวจซ้ำตามลูป"
                if mode=="DIG" and watchdog.BusySince==0 and not remotePending and not resultGui() and not diggingGui() then
                    -- Retry selection, not an unconfirmed server-side action.
                    digNext=0
                    lastProgress=now
                    watchdog.Recoveries+=1
                end
            elseif work then watchdog.Status=detail
            else watchdog.Status=mode=="DIG" and detail or "รอตามปกติ" end
        end
    end
end)
local Farm = UI:Tab("FARM")
local Main = Farm:Section("ระบบเล่นอัตโนมัติ")
farmToggle=Main:Toggle({Name="เล่นอัตโนมัติ",Default=running,Callback=setFarm})
newPlayerToggle=Main:Toggle({Name="ช่วยผู้เล่นใหม่อัตโนมัติ",Default=cfg.AutoNewPlayer,Callback=setNewPlayer})
smartStaffToggle=Main:Toggle({Name="แบ่งงานพนักงานอัตโนมัติ",Default=cfg.SmartStaff,Callback=setSmartStaff})
local function flag(section: any, name: string, desc: string, key: string)
    featureToggles[key]=section:Toggle({Name=name,Default=Hub.Flags[key],Callback=function(v: boolean) Hub.Flags[key]=v end})
end
local Trade = UI:Tab("TRADE")
local T = Trade:Section("รับเช่าและปล่อยเช่า")
local buyTierLabels={"Common","Good","Rare","Very Rare","Legend","Ancient"}
local buyTierKeys={Common="common",Good="good",Rare="rare",["Very Rare"]="vrare",Legend="legend",Ancient="ancient"}
local defaultBuyTier="Common"
for label,key in pairs(buyTierKeys) do if key==cfg.BuyTier then defaultBuyTier=label end end
if not buyTierOrder[cfg.BuyTier] then cfg.BuyTier="common" end
if cfg.BuyTierMode~="exact" then cfg.BuyTierMode="minimum" end
T:Dropdown({Name="ระดับพระที่จะรับซื้อ",Options=buyTierLabels,Default=defaultBuyTier,Callback=function(v:string)
    if buyTierKeys[v] then cfg.BuyTier=buyTierKeys[v] end
end})
T:Dropdown({Name="เงื่อนไขระดับรับซื้อ",Options={"ระดับที่เลือกขึ้นไป","เฉพาะระดับที่เลือก"},Default=cfg.BuyTierMode=="exact" and "เฉพาะระดับที่เลือก" or "ระดับที่เลือกขึ้นไป",Callback=function(v:string)
    if v=="เฉพาะระดับที่เลือก" then cfg.BuyTierMode="exact" elseif v=="ระดับที่เลือกขึ้นไป" then cfg.BuyTierMode="minimum" end
end})
T:Toggle({Name="กรองตามกำไร/สภาพ/มูลค่า",Default=cfg.UseProfitFilter,Callback=function(v:boolean) cfg.UseProfitFilter=v end})
T:Slider({Name="สภาพขั้นต่ำ",Min=0,Max=100,Step=1,Default=cfg.MinCond,Suffix="",Callback=function(v:number) cfg.MinCond=v end})
T:Slider({Name="มูลค่าขั้นต่ำ",Min=0,Max=300000,Step=1000,Default=cfg.MinValue,Suffix=" ฿",Callback=function(v:number) cfg.MinValue=v end})
T:Slider({Name="กำไรขั้นต่ำ (หลังคอมมิชชัน)",Min=-100000,Max=300000,Step=1000,Default=cfg.MinProfit,Suffix=" ฿",Callback=function(v:number) cfg.MinProfit=v end})
local function sellFakes()
    local ok,res=pcall(function() return Act:InvokeServer("sellFakes") end)
    print("[MoyXHub] sellFakes ->",ok and tostring(res) or ("error: "..tostring(res)))
    pcall(function() UI:Notify({Title="ขายพระเก๊",Text=ok and tostring(res) or "ไม่สำเร็จ",Duration=4}) end)
end
ctl.SellFakes=sellFakes
if not pcall(function() T:Button({Name="ขายพระเก๊ในเซฟ",Callback=sellFakes}) end) then
    local sellToggle:any=nil
    sellToggle=T:Toggle({Name="ขายพระเก๊ในเซฟ (กดแล้วเด้งกลับ)",Default=false,Callback=function(v:boolean)
        if v then sellFakes();task.defer(function() if sellToggle then sellToggle:Set(false,true) end end) end
    end})
end
local budgetSliders={}
local function manualBudget(key:string,v:number)
    if not cfg.AutoBudget then if key=="Reserve" then starterReserveDefault=false end;cfg[key]=math.clamp(math.floor(v),key=="Reserve" and 0 or 1,5000000) end
end
budgetSliders.MinBuy=T:Slider({Name="ราคาซื้อขั้นต่ำ",Min=1,Max=5000000,Step=1,Default=cfg.MinBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MinBuy",v) end})
budgetSliders.MaxBuy=T:Slider({Name="ราคาซื้อสูงสุด",Min=1,Max=5000000,Step=1,Default=cfg.MaxBuy,Suffix=" ฿",Callback=function(v:number) manualBudget("MaxBuy",v) end})
budgetSliders.Reserve=T:Slider({Name="เงินสำรองขั้นต่ำ",Min=0,Max=5000000,Step=1,Default=cfg.Reserve,Suffix=" ฿",Callback=function(v:number) manualBudget("Reserve",v) end})
local function syncBudget()
    local p=budgetPlan(data)
    if not p.ready then return end
    local vals={MinBuy=p.min,MaxBuy=math.max(1,p.max),Reserve=p.reserve}
    for k,v in pairs(vals) do local slider=budgetSliders[k];if slider:Get()~=v then slider:Set(v,true) end end
end
ctl.BudgetSliders=budgetSliders
T:Dropdown({Name="รูปแบบงบซื้อ",Options={"กำหนดเอง","คำนวณตามยอดเงิน"},Default=cfg.AutoBudget and "คำนวณตามยอดเงิน" or "กำหนดเอง",Callback=function(v:string) cfg.AutoBudget=v=="คำนวณตามยอดเงิน";syncBudget() end})
task.spawn(function()
    while STATE.alive() do
        if cfg.AutoBudget then pcall(syncBudget) end
        task.wait(.5)
    end
end)
local Upgrade = UI:Tab("UPGRADE")
local U = Upgrade:Section("อัปเกรดอัตโนมัติ")
flag(U,"ขยายร้านอัตโนมัติ","ตรวจเงิน เลเวล และเงื่อนไขตู้โชว์","AutoExpand")
gearToggle=U:Toggle({Name="อัปเกรดอุปกรณ์อัตโนมัติ",Default=cfg.AutoGear,Callback=setGear})
U:Dropdown({Name="ลำดับความสำคัญ",Options={"ขยายร้านก่อน","อุปกรณ์ก่อน"},Default=cfg.UpgradePriority,Callback=function(v: string) cfg.UpgradePriority=v end})
local Dig=UI:Tab("DIG")
local D=Dig:Section("ขุดพระและเปิดกล่อง")
digToggle=D:Toggle({Name="ขุดพระอัตโนมัติ",Default=cfg.AutoDig,Callback=setDig})
task.spawn(function()
    while STATE.alive() do
        local ok,err=pcall(digResultStep)
        if not ok then ctl.LastError=tostring(err) end
        task.wait(.25)
    end
end)
local Staff=UI:Tab("STAFF")
local ST=Staff:Section("ระบบจ้างพนักงาน")
flag(ST,"จ้างพนักงานอัตโนมัติ","ตรวจเลเวลและเงินสำรองก่อนจ้าง","AutoHire")
local SJ=Staff:Section("เลือกพนักงาน")
flag(SJ,"น้องแพร • คนไลฟ์","ดูแลการไลฟ์ขายพระ","Hire_host")
flag(SJ,"น้องต้น • คนยกถาด","ปลดล็อกร้านระดับ 2","Hire_runner")
flag(SJ,"เจ๊แต๋ว • ผู้ช่วยไลฟ์","ปลดล็อกร้านระดับ 2","Hire_seller")
flag(SJ,"น้องมิว • เด็กหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_front")
flag(SJ,"น้องเมย์ • ลูกน้องหน้าร้าน","ปลดล็อกร้านระดับ 3","Hire_clerk")
-- ESP: attach client-only highlights and labels to actual customer tray models.
;(function()
    local E=UI:Tab("ESP"):Section("Amulet ESP")
    local enabled=false
    local rareOnly=false
    local labels=true
    local folder=Instance.new("Folder")
    folder.Name="MoyAmuletESP3D"
    folder.Parent=workspace
    local active:any={}
    local rows:any={}
    local rank={common=1,good=2,rare=3,vrare=4,legend=5,ancient=6}
    local rarity:any=loadModule(RS:WaitForChild("ShopRarity"))
    local dark=Color3.fromRGB(18,18,24)
    local stopped=false
    local function remove(i:any)
        local x=active[i]
        if not x then return end
        x.highlight:Destroy()
        x.billboard:Destroy()
        active[i]=nil
    end
    local function clear()
        for i in pairs(active) do remove(i) end
        rows={}
    end
    local function describe(item:any,i:number):any
        if type(item)~="table" or item.Stage=="done" then return nil end
        local model=lab.Models[item.Model]
        if not model or (rareOnly and (rank[model.Tier] or 0)<3) then return nil end
        local verdict:any=item.Genuine
        local why="ข้อมูลจากเกม"
        if type(verdict)~="boolean" then
            verdict=nil
            if item.Spec and type(item.Spec.Features)=="table" then
                local ok,result,detail=pcall(classify,item)
                if ok then verdict=result;why=tostring(detail) else why="ข้อมูลพิมพ์ไม่ครบ" end
            else why="ยังไม่มีข้อมูลยืนยัน" end
        end
        local price=tonumber(item.PostAsk or item.Ask)
        local priceText=if price then ("฿%.0f"):format(price) elseif tonumber(model.Price) then ("อ้างอิง ฿%.0f"):format(model.Price) else "ไม่ทราบราคา"
        return {index=i,model=item.Model,name=model.Name,tier=model.TierName or model.Tier,tierKey=model.Tier,verdict=verdict,why=why,price=priceText}
    end
    local function create(i:number,body:BasePart):any
        local h=Instance.new("Highlight")
        h.Name="AmuletHighlight_"..i
        h.Adornee=body
        h.FillTransparency=.32
        h.OutlineTransparency=.04
        h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent=folder
        local b=Instance.new("BillboardGui")
        b.Name="AmuletLabel_"..i
        b.Adornee=body
        b.Size=UDim2.fromOffset(106,44)
        b.StudsOffset=Vector3.new(0,.74,0)
        b.AlwaysOnTop=true
        b.LightInfluence=0
        b.MaxDistance=24
        b.Parent=folder
        local frame=Instance.new("Frame")
        frame.Size=UDim2.fromScale(1,1)
        frame.BackgroundColor3=Color3.fromRGB(23,18,36)
        frame.BackgroundTransparency=.08
        frame.BorderSizePixel=0
        frame.Parent=b
        local corner=Instance.new("UICorner")
        corner.CornerRadius=UDim.new(0,6);corner.Parent=frame
        local stroke=Instance.new("UIStroke")
        stroke.Thickness=1.1;stroke.Parent=frame
        local bar=Instance.new("Frame")
        bar.Name="RarityBar";bar.Size=UDim2.new(0,4,1,-4);bar.Position=UDim2.fromOffset(2,2);bar.BorderSizePixel=0;bar.Parent=frame
        local barCorner=Instance.new("UICorner");barCorner.CornerRadius=UDim.new(0,2);barCorner.Parent=bar
        local dot=Instance.new("Frame")
        dot.Name="VerdictDot";dot.Size=UDim2.fromOffset(7,7);dot.Position=UDim2.new(1,-12,0,7);dot.BorderSizePixel=0;dot.Parent=frame
        local dotCorner=Instance.new("UICorner");dotCorner.CornerRadius=UDim.new(1,0);dotCorner.Parent=dot
        local function line(y:number,height:number,size:number):TextLabel
            local t=Instance.new("TextLabel")
            t.BackgroundTransparency=1
            t.Position=UDim2.new(0,9,0,y)
            t.Size=UDim2.new(1,-17,0,height)
            t.TextSize=size;t.Font=Enum.Font.SourceSansSemibold
            t.TextColor3=Color3.fromRGB(246,239,255)
            t.TextTruncate=Enum.TextTruncate.AtEnd
            t.Parent=frame
            return t
        end
        local title=line(2,16,11)
        title.Name="Rarity";title.Size=UDim2.new(1,-25,0,16);title.TextXAlignment=Enum.TextXAlignment.Left
        local price=line(18,24,17);price.Name="Price";price.Font=Enum.Font.SourceSansBold
        return {body=body,highlight=h,billboard=b,frame=frame,stroke=stroke,title=title,price=price,bar=bar,dot=dot}
    end
    local function refresh()
        if stopped or not enabled then clear();return end
        local customer=data and data.Customer
        local char=P.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local plots=workspace:FindFirstChild("Plots")
        local id=P:GetAttribute("Plot")
        local own=plots and id~=nil and plots:FindFirstChild("Plot"..tostring(id))
        local scene=own and own:FindFirstChild("ShopScene")
        local desk=scene and scene:FindFirstChild("Counter")
        if not customer or not desk or not root or not root:IsA("BasePart") then clear();return end
        local seen={}
        local nextRows={}
        for i,item in ipairs(customer.Items or {}) do
            local row=describe(item,i)
            local model=desk:FindFirstChild("Tray"..tostring(i))
            local body=model and model:FindFirstChild("Body")
            if row and model and model:IsA("Model") and model:GetAttribute("TrayHidden")~=true
                and model:GetAttribute("AmuletModel")==item.Model and body and body:IsA("BasePart")
                and body:GetAttribute("TrayIndex")==i and body.LocalTransparencyModifier<.95
                and body.Transparency<.95 and (root.Position-body.Position).Magnitude<=24 then
                local color=if row.verdict==true then Color3.fromRGB(45,224,115) elseif row.verdict==false then Color3.fromRGB(255,65,76) else Color3.fromRGB(170,177,188)
                local x=active[i]
                if x and x.body~=body then remove(i);x=nil end
                if not x then x=create(i,body);active[i]=x end
                x.highlight.FillColor=color;x.highlight.OutlineColor=color
                local style=rarity[row.tierKey] or rarity.common
                local tierColor=style.Color
                x.stroke.Color=tierColor
                x.title.TextColor3=tierColor
                x.frame.BackgroundColor3=dark:Lerp(style.B,.25)
                x.bar.BackgroundColor3=tierColor
                x.dot.BackgroundColor3=color
                local names={common="COMMON",good="GOOD",rare="RARE",vrare="VERY RARE",legend="LEGEND",ancient="ANCIENT"}
                x.title.Text=names[row.tierKey] or tostring(row.tier)
                x.price.Text=row.price
                local amount=tonumber(row.price:match("^฿(%d+)$"))
                if amount then local formatted=tostring(math.floor(amount)):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","");x.price.Text="฿"..formatted end
                local cam=workspace.CurrentCamera
                local small=cam and (cam.ViewportSize.X<760 or cam.ViewportSize.Y<500)
                x.billboard.Size=if small then UDim2.fromOffset(88,37) else UDim2.fromOffset(106,44)
                x.title.TextSize=if small then 10 else 11
                x.price.TextSize=if small then 14 else 17
                x.price.Position=UDim2.fromOffset(9,if small then 14 else 18)
                x.price.Size=UDim2.new(1,-17,0,if small then 21 else 24)
                x.billboard.Enabled=labels
                seen[i]=true
                row.adornee=body:GetFullName()
                table.insert(nextRows,row)
            end
        end
        for i in pairs(active) do if not seen[i] then remove(i) end end
        rows=nextRows
    end
    local toggle=E:Toggle({Name="ESP ดูพระลูกค้า",Default=false,Callback=function(v:boolean)
        enabled=v;if not v then clear() else refresh() end
    end})
    local filter=E:Toggle({Name="แสดงเฉพาะ Rare ขึ้นไป",Default=false,Callback=function(v:boolean)
        rareOnly=v;refresh()
    end})
    local labelToggle=E:Toggle({Name="ป้ายข้อมูลเหนือองค์พระ",Default=true,Callback=function(v:boolean)
        labels=v;refresh()
    end})
    ctl.AmuletESP={Toggle=toggle,Filter=filter,Labels=labelToggle,State=function()
        return {enabled=enabled,rareOnly=rareOnly,labels=labels,shown=#rows,rows=rows,status=if not enabled then "Off" elseif #rows>0 then "Highlighting tray amulets" else "Waiting for visible tray amulets"}
    end}
    local prior=ctl.Stop
    ctl.Stop=function()
        if not stopped then stopped=true;enabled=false;clear();folder:Destroy() end
        prior()
    end
    task.spawn(function()
        while STATE.alive() and not stopped do
            local ok,err=pcall(refresh)
            if not ok then warn("[Moy ESP]",err);clear() end
            task.wait(.25)
        end
    end)
end)()
-- Settings: cross-platform idle response; no simulated OS keyboard/mouse.
;(function()
    local settings=UI:AddSettingsTab()
    local section=settings:Section("ANTI-AFK")
    local enabled=false
    local stopped=false
    local count=0
    local lastError=""
    local lastIdle=0
    local busy=false
    local vu=game:GetService("VirtualUser")
    local function onIdle(seconds:number)
        if stopped or not enabled or not STATE.alive() or busy then return end
        busy=true
        lastIdle=seconds
        local ok,err=pcall(function()
            vu:CaptureController()
            vu:ClickButton2(Vector2.zero)
        end)
        if ok then count+=1;lastError="" else lastError=tostring(err) end
        busy=false
    end
    local connection=P.Idled:Connect(onIdle)
    local toggle=section:Toggle({Name="กันหลุด AFK (Anti-AFK)",Default=false,Callback=function(v:boolean)
        enabled=v
    end})
    ctl.AntiAFK={Toggle=toggle,State=function()
        return {enabled=enabled,connected=connection.Connected,attempts=count,lastIdle=lastIdle,lastError=lastError,mode="Player.Idled / VirtualUser"}
    end}
    local prior=ctl.Stop
    ctl.Stop=function()
        if not stopped then stopped=true;enabled=false;connection:Disconnect() end
        prior()
    end
end)()
local prismRoot = UI.Root
if prismRoot then
    STATE.connect(prismRoot.AncestryChanged,function(_, parent)
        if parent==nil and alive then ctl.Stop() end
    end)
end
report(paused and "พักระบบ • F8 เล่นต่อ" or (running and "กำลังทำงาน" or "พร้อมใช้งาน"))
task.spawn(function()
    while STATE.alive() do
        if UI.Visible then
            local ok,err=pcall(function() UI:Update(data,ctl,paused,cfg) end)
            if not ok then warn("[MoyXHub UI]",err) end
        end
        task.wait(.5)
    end
end)
-- Reconcile after Prism applies its saved widget settings.
setGameplayFlags(running)
setDigFlags(cfg.AutoDig and not running)
setGearFlags(cfg.AutoGear)
if gearToggle then gearToggle:Set(cfg.AutoGear,true) end
if digToggle then digToggle:Set(cfg.AutoDig,true) end
if newPlayerToggle then newPlayerToggle:Set(cfg.AutoNewPlayer,true) end
if smartStaffToggle then smartStaffToggle:Set(cfg.SmartStaff,true) end
UI:Toggle(true)

do
    local ok,err=pcall(function()
        local E=getgenv()
        local C=E.MoyXCtl
        local Root=game:GetService("CoreGui"):FindFirstChild("TwoKPrism")
        if not C or not Root then return end
        local prior=Root:FindFirstChild("MoyLiveStats")
        if prior then prior:Destroy() end
        local UIS=game:GetService("UserInputService")
        local cam=workspace.CurrentCamera
        local color={
            bg=Color3.fromRGB(22,14,39), surface=Color3.fromRGB(39,28,62),
            purple=Color3.fromRGB(177,91,255), cyan=Color3.fromRGB(66,220,255),
            white=Color3.fromRGB(247,239,255), muted=Color3.fromRGB(179,166,204),
            green=Color3.fromRGB(110,236,179), amber=Color3.fromRGB(255,198,109)
        }
        local links={}
        local alive=true
        local function new(class, parent, props)
            local obj=Instance.new(class)
            for k,v in pairs(props or {}) do obj[k]=v end
            obj.Parent=parent
            return obj
        end
        local function connect(signal, fn)
            local conn=signal:Connect(fn); links[#links+1]=conn; return conn
        end
        local function rounded(obj,n)
            new("UICorner",obj,{CornerRadius=UDim.new(0,n)})
        end
        local W,H=300,365
        local panel=new("Frame",Root,{
            Name="MoyLiveStats",Size=UDim2.fromOffset(W,H),
            Position=UDim2.fromOffset(8,36),BackgroundColor3=color.bg,
            BackgroundTransparency=.04,BorderSizePixel=0,Active=true,ZIndex=100
        })
        rounded(panel,12)
        local stroke=new("UIStroke",panel,{Color=color.purple,Thickness=1.2,Transparency=.2})
        new("UIGradient",stroke,{Color=ColorSequence.new(color.purple,color.cyan),Rotation=25})
        local scale=new("UIScale",panel,{Scale=1})
        local function syncVisibility()
            local hub=E.MoyXHub
            local visible=E.MoyXCtl==C and hub~=nil and hub.Flags~=nil and hub.Flags.Farm==true
            if panel.Visible~=visible then panel.Visible=visible end
        end
        syncVisibility()
        connect(game:GetService("RunService").Heartbeat,syncVisibility)
        local function label(parent,name,txt,x,y,w,h,sz,col,bold)
            return new("TextLabel",parent,{
                Name=name,Text=txt,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
                BackgroundTransparency=1,Font=bold and Enum.Font.SourceSansSemibold or Enum.Font.SourceSans,
                TextSize=sz,TextColor3=col,TextXAlignment=Enum.TextXAlignment.Left,
                TextYAlignment=Enum.TextYAlignment.Center,ZIndex=103,TextTruncate=Enum.TextTruncate.AtEnd
            })
        end
        local header=new("Frame",panel,{Name="StatsHeader",Size=UDim2.fromOffset(W,38),BackgroundColor3=color.surface,BorderSizePixel=0,Active=true,ZIndex=101})
        rounded(header,10)
        label(header,"MonitorHeading","MH  |  AUTO PLAY LIVE",12,0,235,38,19,color.white,true)
        local toggle=new("TextButton",header,{Name="CollapseStats",Text="−",Position=UDim2.fromOffset(260,6),Size=UDim2.fromOffset(32,26),BackgroundColor3=color.bg,TextColor3=color.cyan,Font=Enum.Font.SourceSansBold,TextSize=23,ZIndex=105,AutoButtonColor=true})
        rounded(toggle,6)
        local body=new("Frame",panel,{Name="StatsBody",Position=UDim2.fromOffset(0,39),Size=UDim2.fromOffset(W,H-39),BackgroundTransparency=1,ZIndex=101})
        local live=label(body,"LiveState","● กำลังตรวจสอบ",12,3,276,23,17,color.green,true)
        local work=label(body,"CurrentWork","รอสถานะ",12,27,276,42,17,color.white,true)
        work.TextWrapped=true;work.TextTruncate=Enum.TextTruncate.None;work.TextYAlignment=Enum.TextYAlignment.Top
        local info=label(body,"HealthInfo","",12,69,276,19,14,color.muted,false)
        local function metric(name,caption,x,y)
            local box=new("Frame",body,{Name=name.."Tile",Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(134,51),BackgroundColor3=color.surface,BackgroundTransparency=.12,BorderSizePixel=0,ZIndex=102})
            rounded(box,7)
            label(box,name.."Caption",caption,9,3,116,17,14,color.muted,false)
            return label(box,name.."Value","—",9,19,116,28,22,color.white,true)
        end
        local done=metric("Accepted","คำสั่งสำเร็จ",12,94)
        local eye=metric("Inspected","ตรวจเองผ่าน",154,94)
        local bought=metric("Bought","ซื้อพระ",12,151)
        local returned=metric("Returned","คืนพระ",154,151)
        local queues=label(body,"QueueInfo","ถาด 0  |  ตรวจ 0  |  ถือ 0",12,208,276,21,15,color.cyan,true)
        local workers=label(body,"StaffInfo","พนักงาน —",12,231,276,19,14,color.muted,false)
        local last=label(body,"LastActionInfo","ล่าสุด: —",12,252,276,19,15,color.white,false)
        local errors=label(body,"ErrorInfo","คำเตือน: 0",12,273,276,20,14,color.muted,false)
        local watch=label(body,"WatchdogInfo","Watchdog —",12,295,276,20,14,color.muted,false)
        local collapsed=false
        local function bounds(x,y)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            local sc=scale.Scale
            return math.clamp(x,4,math.max(4,v.X-W*sc-4)),math.clamp(y,4,math.max(4,v.Y-(collapsed and 38 or H)*sc-44))
        end
        local function move(x,y)
            x,y=bounds(x,y);panel.Position=UDim2.fromOffset(x,y)
        end
        local function fit(initial)
            local v=cam and cam.ViewportSize or Vector2.new(800,600)
            scale.Scale=math.min(1,math.max(.55,(v.X-12)/W),math.max(.55,(v.Y-55)/H))
            if initial then move(v.X-W*scale.Scale-12,44)
            else move(panel.Position.X.Offset,panel.Position.Y.Offset) end
        end
        fit(true)
        if cam then connect(cam:GetPropertyChangedSignal("ViewportSize"),function() fit(false) end) end
        connect(toggle.Activated,function()
            collapsed=not collapsed;body.Visible=not collapsed
            panel.Size=UDim2.fromOffset(W,collapsed and 38 or H)
            toggle.Text=collapsed and "+" or "−"
            fit(false)
        end)
        local dragging, dragInput, startPos, origin=false,nil,nil,nil
        connect(header.InputBegan,function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
                dragging=true;dragInput=input;startPos=input.Position;origin=panel.Position
            end
        end)
        connect(UIS.InputChanged,function(input)
            if not dragging then return end
            if input==dragInput or (dragInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then
                local d=input.Position-startPos;move(origin.X.Offset+d.X,origin.Y.Offset+d.Y)
            end
        end)
        connect(UIS.InputEnded,function(input)
            if dragging and (input==dragInput or input.UserInputType==Enum.UserInputType.MouseButton1) then dragging=false;dragInput=nil end
        end)
        connect(panel.Destroying,function()
            alive=false
            for _,cn in ipairs(links) do cn:Disconnect() end
            table.clear(links)
        end)
        local names={self="ตรวจพระเอง",machine="ส่งเข้าเครื่องตรวจ",handBack="คืนพระ",buy="ซื้อพระ",buyPost="ซื้อหลังตรวจ",pass="ผ่านรายการ",haggle="ต่อราคา",dismiss="จบลูกค้า",loadScanner="ใส่เครื่องตรวจ",collectScanner="เก็บผลตรวจ",toShelf="คืนเข้าชั้น",listLive="ส่งโต๊ะไลฟ์",toSafe="เก็บเข้าตู้"}
        local function number(n) return math.max(0,tonumber(n) or 0) end
        local elapsed,lastTick,updates=0,os.clock(),0
        local function timefmt(t)
            t=math.floor(t);return string.format("%02d:%02d:%02d",math.floor(t/3600),math.floor(t/60)%60,t%60)
        end
        local function update()
            local t=os.clock()
            local enabled=C.Enabled==true
            if enabled then elapsed+=math.max(0,t-lastTick) end
            lastTick=t;updates+=1
            local wd=C.Watchdog or {}
            local stale=wd.Stale==true
            local state=C.Snapshot and C.Snapshot()
            local seat=C.SeatStatus and C.SeatStatus()
            local acts=C.ActionOK or {}
            local denied=0
            for _,v in pairs(C.ActionRejected or {}) do denied+=number(v) end
            live.Text=not enabled and "● พัก / ปิด Auto Play" or stale and "● ตรวจพบงานค้าง" or "● AUTO PLAY กำลังทำงาน"
            live.TextColor3=not enabled and color.muted or stale and color.amber or color.green
            work.Text=tostring(C.Status or "รอข้อมูล")
            info.Text=(seat and seat.Seated and "นั่งส่องพระ" or "ไม่ได้อยู่บนเก้าอี้").."  •  "..timefmt(elapsed)
            done.Text=tostring(number(C.Accepted)).." / "..tostring(number(C.Attempts))
            eye.Text=tostring(number(acts.self))
            bought.Text=tostring(number(acts.buy)+number(acts.buyPost))
            returned.Text=tostring(number(acts.handBack))
            if state then
                queues.Text=string.format("ถาด %d  |  ตรวจ %d  |  ถือ %d",#(state.Pending or {}),#(state.Scans or {}),#(state.Carry and state.Carry.Items or {}))
                local count=0
                if C.StaffDelegation then
                    local staff=C.StaffDelegation(state)
                    for _,v in pairs(staff or {}) do if v==true then count+=1 end end
                end
                workers.Text="พนักงานรับผิดชอบ "..count.."/5  •  เงิน "..string.format("%.0f",number(state.Cash))
            else queues.Text="รอข้อมูลร้าน";workers.Text="พนักงาน —" end
            local verb=tostring(C.LastAction or "")
            last.Text="ล่าสุด: "..(names[verb] or (verb~="" and verb or "—"))
            errors.Text="คำสั่งถูกปฏิเสธ: "..denied..(C.LastError and C.LastError~="" and " • "..tostring(C.LastError) or "")
            errors.TextColor3=denied>0 and color.amber or color.muted
            local beat=wd.LastBeat and math.max(0,t-wd.LastBeat)
            watch.Text="Watchdog: "..(stale and "ค้าง" or "ปกติ").."  •  "..(beat and string.format("Beat %.1fs",beat) or "—")
            watch.TextColor3=stale and color.amber or color.muted
            panel:SetAttribute("Updates",updates)
            panel:SetAttribute("EnabledNow",enabled)
            panel:SetAttribute("MonitorStatus",tostring(C.Status))
            panel:SetAttribute("AcceptedNow",number(C.Accepted))
        end
        task.spawn(function()
            while alive and panel.Parent and E.MoyXCtl==C do
                local success=pcall(update)
                if not success then
                    live.Text="● รออ่านข้อมูลใหม่";live.TextColor3=color.amber
                end
                task.wait(.5)
            end
            if panel.Parent then panel:Destroy() end
        end)
    end)
    if not ok then warn("[Moy Stats]",err) end
end
