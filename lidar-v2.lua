
--========================================
-- LIDAR SYSTEM V2
-- ROBLOX STUDIO - LOCALSCRIPT
--========================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera

-- CONFIGURACION
local MAX_POINTS = 800
local MAX_RAYS_PER_SECOND = 120
local POINT_SIZE = 0.13

local scanRate = 60
local lidarOn = false
local radarOpen = false
local selectedColor = Color3.fromRGB(0,255,180)

local savedPoints = {}
local nextPoint = 1
local accumulator = 0

-- LIMPIAR VERSION ANTERIOR
local old = player.PlayerGui:FindFirstChild("LidarV2")
if old then old:Destroy() end

local oldFolder = Workspace:FindFirstChild("LidarV2Points")
if oldFolder then oldFolder:Destroy() end

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "LidarV2"
gui.ResetOnSpawn = false
gui.Parent = player.PlayerGui

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props) do
        obj[k] = v
    end
    obj.Parent = parent
    return obj
end

local function button(parent, text, size, pos)
    return make("TextButton", {
        Size = size,
        Position = pos,
        Text = text,
        TextScaled = true,
        TextColor3 = Color3.new(1,1,1),
        BackgroundColor3 = Color3.fromRGB(25,55,65),
        Font = Enum.Font.GothamBold
    }, parent)
end

local function corner(obj)
    make("UICorner", {
        CornerRadius = UDim.new(0,10)
    },obj)
end

-- MENU
local menu = make("Frame", {
    Size = UDim2.fromOffset(250,190),
    Position = UDim2.new(0,12,0.3,0),
    BackgroundColor3 = Color3.fromRGB(10,17,24)
},gui)
corner(menu)

make("TextLabel", {
    Size = UDim2.new(1,0,0,40),
    BackgroundTransparency = 1,
    Text = "LIDAR SYSTEM V2",
    TextColor3 = Color3.fromRGB(0,255,180),
    TextScaled = true
},menu)

local power = button(menu,"LIDAR OFF",
    UDim2.new(0.85,0,0,38),
    UDim2.new(0.075,0,0,50))
corner(power)

local radarButton = button(menu,"ABRIR RADAR 3D",
    UDim2.new(0.85,0,0,38),
    UDim2.new(0.075,0,0,98))
corner(radarButton)

local hide = button(menu,"OCULTAR MENU",
    UDim2.new(0.85,0,0,30),
    UDim2.new(0.075,0,0,148))
corner(hide)

-- BOTON FLOTANTE
local openMenu = button(gui,"LIDAR",
    UDim2.fromOffset(75,45),
    UDim2.new(1,-90,0.5,0))
corner(openMenu)

hide.MouseButton1Click:Connect(function()
    menu.Visible = false
end)

openMenu.MouseButton1Click:Connect(function()
    menu.Visible = not menu.Visible
end)

-- RADAR 3D
local radar = make("Frame", {
    Size = UDim2.new(0.9,0,0.65,0),
    Position = UDim2.new(0.05,0,0.17,0),
    BackgroundColor3 = Color3.fromRGB(5,12,18),
    Visible = false
},gui)
corner(radar)

make("TextLabel", {
    Size = UDim2.new(1,0,0,35),
    BackgroundTransparency = 1,
    Text = "LIDAR 3D RADAR",
    TextColor3 = Color3.fromRGB(0,255,180),
    TextScaled = true
},radar)

local viewport = make("ViewportFrame", {
    Size = UDim2.new(0.95,0,0.75,0),
    Position = UDim2.new(0.025,0,0.12,0),
    BackgroundColor3 = Color3.fromRGB(2,8,12)
},radar)

local world = Instance.new("WorldModel")
world.Parent = viewport

local viewCamera = Instance.new("Camera")
viewCamera.Parent = viewport
viewport.CurrentCamera = viewCamera

local closeRadar = button(radar,"CERRAR RADAR",
    UDim2.new(0.4,0,0,32),
    UDim2.new(0.3,0,0.88,0))
corner(closeRadar)

radarButton.MouseButton1Click:Connect(function()
    radarOpen = not radarOpen
    radar.Visible = radarOpen
    radarButton.Text = radarOpen
        and "CERRAR RADAR 3D"
        or "ABRIR RADAR 3D"
end)

closeRadar.MouseButton1Click:Connect(function()
    radarOpen = false
    radar.Visible = false
    radarButton.Text = "ABRIR RADAR 3D"
end)

-- ESCANEO LOCAL
local folder = Instance.new("Folder")
folder.Name = "LidarV2Points"
folder.Parent = Workspace

local function addPoint(position)
    local point

    if #savedPoints < MAX_POINTS then
        point = Instance.new("Part")
        point.Shape = Enum.PartType.Ball
        point.Size = Vector3.new(
            POINT_SIZE,POINT_SIZE,POINT_SIZE
        )
        point.Anchored = true
        point.CanCollide = false
        point.CanTouch = false
        point.CanQuery = false
        point.Material = Enum.Material.Neon
        point.Parent = folder

        table.insert(savedPoints,point)
    else
        point = savedPoints[nextPoint]
        nextPoint = nextPoint % MAX_POINTS + 1
    end

    point.Position = position
    point.Color = selectedColor
end

-- CONTROL DE ESCANEO
power.MouseButton1Click:Connect(function()
    lidarOn = not lidarOn
    power.Text = lidarOn and "LIDAR ON" or "LIDAR OFF"
    power.BackgroundColor3 = lidarOn
        and Color3.fromRGB(10,130,75)
        or Color3.fromRGB(25,55,65)
end)

-- CAMARA 3D
local center = Vector3.zero
local yaw = 0
local pitch = 0
local zoom = 35
local panX = 0
local panY = 0

local function updateCamera()
    local offset = Vector3.new(panX,panY,0)
    local rotation =
        CFrame.Angles(0,yaw,0)
        * CFrame.Angles(pitch,0,0)

    local position =
        center + offset + rotation:VectorToWorldSpace(
            Vector3.new(0,0,zoom)
        )

    viewCamera.CFrame = CFrame.lookAt(
        position,
        center + offset
    )
end

-- FLECHAS DE MOVIMIENTO
local controls = {
    {"↑",0,-1},
    {"←",-1,0},
    {"↓",0,1},
    {"→",1,0}
}

for i,data in ipairs(controls) do
    local x = (i == 2 and 0.05)
        or (i == 4 and 0.65) or 0.35
    local y = (i == 1 and 0.78)
        or (i == 3 and 0.78) or 0.88

    local b = button(radar,data[1],
        UDim2.new(0,38,0,30),
        UDim2.new(x,0,y,0))
    corner(b)

    b.MouseButton1Down:Connect(function()
        panX += data[2]*2
        panY += data[3]*2
        updateCamera()
    end)
end

-- ROTACION TACTIL
local rotating = false
local lastPosition

viewport.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        rotating = true
        lastPosition = input.Position
    end
end)

viewport.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch
    or input.UserInputType == Enum.UserInputType.MouseButton1 then
        rotating = false
    end
end)

UIS.InputChanged:Connect(function(input)
    if rotating and radarOpen and lastPosition then
        local delta = input.Position-lastPosition
        yaw -= delta.X*0.008
        pitch = math.clamp(
            pitch-delta.Y*0.008,-1.4,1.4
        )
        lastPosition = input.Position
        updateCamera()
    end
end)

-- ZOOM
viewport.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseWheel then
        zoom = math.clamp(
            zoom-input.Position.Z*3,5,150
        )
        updateCamera()
    end
end)

-- RADAR: ACTUALIZAR PUNTOS
local radarPoints = {}

local function updateRadar()
    if not radarOpen then return end

    for i,point in ipairs(savedPoints) do
        local copy = radarPoints[i]

        if not copy then
            copy = Instance.new("Part")
            copy.Shape = Enum.PartType.Ball
            copy.Size = Vector3.new(0.2,0.2,0.2)
            copy.Anchored = true
            copy.CanCollide = false
            copy.Material = Enum.Material.Neon
            copy.Parent = world
            radarPoints[i] = copy
        end

        copy.Position = point.Position
        copy.Color = point.Color
    end

    for i = #savedPoints+1,#radarPoints do
        radarPoints[i]:Destroy()
        radarPoints[i] = nil
    end
end

-- LOOP
local refresh = 0

RunService.Heartbeat:Connect(function(dt)
    if lidarOn then
        accumulator += dt*scanRate

        local count = math.min(
            math.floor(accumulator),4
        )

        accumulator -= count

        local character = player.Character
        if character and camera then
            local params = RaycastParams.new()
            params.FilterType =
                Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {
                character,folder
            }

            for i=1,count do
                local x = math.random(-100,100)/100
                local y = math.random(-100,100)/100

                local direction = (
                    camera.CFrame.LookVector
                    + camera.CFrame.RightVector*x*0.6
                    + camera.CFrame.UpVector*y*0.6
                ).Unit*80

                local result = Workspace:Raycast(
                    camera.CFrame.Position,
                    direction,params
                )

                if result then
                    addPoint(result.Position)
                end
            end
        end
    end

    refresh += dt
    if refresh >= 0.1 then
        refresh = 0
        updateRadar()
    end
end)

updateCamera()

print("LIDAR SYSTEM V2 iniciado")
