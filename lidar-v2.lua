
--========================================
-- LIDAR SYSTEM V2
-- SIN LIMITE FIJO DE PUNTOS
-- ROBLOX STUDIO - LOCALSCRIPT
--========================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- CONFIGURACION
local SCAN_DISTANCE = 80
local MAX_RAYS_PER_SECOND = 120
local POINT_SIZE = 0.13

local lidarOn = false
local radarOpen = false
local selectedColor = Color3.fromRGB(0,255,180)

local savedPoints = {}
local radarPoints = {}

local accumulator = 0
local refresh = 0

-- LIMPIAR VERSION ANTERIOR
if _G.LidarV2Connection then
    _G.LidarV2Connection:Disconnect()
    _G.LidarV2Connection = nil
end

if _G.LidarV2InputConnection then
    _G.LidarV2InputConnection:Disconnect()
    _G.LidarV2InputConnection = nil
end

local oldGui = playerGui:FindFirstChild("LidarV2")
if oldGui then oldGui:Destroy() end

local oldFolder = Workspace:FindFirstChild("LidarV2Points")
if oldFolder then oldFolder:Destroy() end

-- FUNCIONES GUI
local function make(class, props, parent)
    local obj = Instance.new(class)

    for k,v in pairs(props) do
        obj[k] = v
    end

    obj.Parent = parent
    return obj
end

local function corner(obj)
    make("UICorner", {
        CornerRadius = UDim.new(0,10)
    },obj)
end

local function button(parent, txt, size, pos)
    local b = make("TextButton", {
        Size = size,
        Position = pos,
        Text = txt,
        TextScaled = true,
        TextColor3 = Color3.new(1,1,1),
        BackgroundColor3 = Color3.fromRGB(25,55,65),
        Font = Enum.Font.GothamBold
    },parent)

    corner(b)
    return b
end

-- GUI PRINCIPAL
local gui = make("ScreenGui", {
    Name = "LidarV2",
    ResetOnSpawn = false
},playerGui)

local menu = make("Frame", {
    Size = UDim2.fromOffset(250,245),
    Position = UDim2.new(0,12,0.25,0),
    BackgroundColor3 = Color3.fromRGB(10,17,24)
},gui)

corner(menu)

make("TextLabel", {
    Size = UDim2.new(1,0,0,40),
    BackgroundTransparency = 1,
    Text = "LIDAR SYSTEM V2",
    TextColor3 = selectedColor,
    TextScaled = true,
    Font = Enum.Font.GothamBold
},menu)

local power = button(
    menu,"LIDAR OFF",
    UDim2.new(.85,0,0,35),
    UDim2.new(.075,0,0,45)
)

local radarButton = button(
    menu,"ABRIR RADAR 3D",
    UDim2.new(.85,0,0,35),
    UDim2.new(.075,0,0,85)
)

local clearButton = button(
    menu,"LIMPIAR RADAR",
    UDim2.new(.85,0,0,35),
    UDim2.new(.075,0,0,125)
)

local hideButton = button(
    menu,"OCULTAR MENU",
    UDim2.new(.85,0,0,35),
    UDim2.new(.075,0,0,165)
)

local openMenu = button(
    gui,"LIDAR",
    UDim2.fromOffset(75,45),
    UDim2.new(1,-90,.5,0)
)

openMenu.Visible = false

hideButton.MouseButton1Click:Connect(function()
    menu.Visible = false
    openMenu.Visible = true
end)

openMenu.MouseButton1Click:Connect(function()
    menu.Visible = true
    openMenu.Visible = false
end)

-- CARPETA DE PUNTOS
local folder = Instance.new("Folder")
folder.Name = "LidarV2Points"
folder.Parent = Workspace

-- RADAR 3D
local radar = make("Frame", {
    Size = UDim2.new(.92,0,.75,0),
    Position = UDim2.new(.04,0,.12,0),
    BackgroundColor3 = Color3.fromRGB(5,12,18),
    Visible = false
},gui)

corner(radar)

make("TextLabel", {
    Size = UDim2.new(1,0,0,35),
    BackgroundTransparency = 1,
    Text = "LIDAR 3D RADAR",
    TextColor3 = selectedColor,
    TextScaled = true,
    Font = Enum.Font.GothamBold
},radar)

local viewport = make("ViewportFrame", {
    Size = UDim2.new(.96,0,.69,0),
    Position = UDim2.new(.02,0,.09,0),
    BackgroundColor3 = Color3.fromRGB(2,8,12)
},radar)

local world = Instance.new("WorldModel")
world.Parent = viewport

local viewCamera = Instance.new("Camera")
viewCamera.Parent = viewport
viewport.CurrentCamera = viewCamera

local closeRadar = button(
    radar,"CERRAR RADAR",
    UDim2.new(.38,0,0,32),
    UDim2.new(.31,0,.92,-32)
)

local function setRadar(open)
    radarOpen = open
    radar.Visible = open

    radarButton.Text = open
        and "CERRAR RADAR 3D"
        or "ABRIR RADAR 3D"
end

radarButton.MouseButton1Click:Connect(function()
    setRadar(not radarOpen)
end)

closeRadar.MouseButton1Click:Connect(function()
    setRadar(false)
end)

-- CAMARA DEL RADAR
local center = Vector3.zero
local yaw = 0
local pitch = 0
local zoom = 35
local panX = 0
local panY = 0

local function updateCamera()
    local target = center + Vector3.new(panX,panY,0)

    local rotation =
        CFrame.Angles(0,yaw,0) *
        CFrame.Angles(pitch,0,0)

    local position = target +
        rotation:VectorToWorldSpace(Vector3.new(0,0,zoom))

    viewCamera.CFrame = CFrame.lookAt(position,target)
end

-- FLECHAS DE MOVIMIENTO
local arrows = {
    {"↑",0,-1},
    {"←",-1,0},
    {"→",1,0},
    {"↓",0,1}
}

local arrowPositions = {
    UDim2.new(.43,0,.79,0),
    UDim2.new(.25,0,.84,0),
    UDim2.new(.61,0,.84,0),
    UDim2.new(.43,0,.84,0)
}

for i,data in ipairs(arrows) do
    local b = button(
        radar,
        data[1],
        UDim2.fromOffset(38,28),
        arrowPositions[i]
    )

    b.MouseButton1Click:Connect(function()
        panX += data[2] * 3
        panY += data[3] * 3
        updateCamera()
    end)
end

-- ROTACION TACTIL
local rotating = false
local lastPosition = nil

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
        lastPosition = nil
    end
end)

_G.LidarV2InputConnection = UIS.InputChanged:Connect(function(input)
    if rotating and radarOpen and lastPosition then
        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

            local delta = input.Position - lastPosition

            yaw -= delta.X * .008
            pitch = math.clamp(
                pitch - delta.Y * .008,
                -1.4,1.4
            )

            lastPosition = input.Position
            updateCamera()
        end
    end

    if radarOpen and input.UserInputType ==
        Enum.UserInputType.MouseWheel then

        zoom = math.clamp(
            zoom - input.Position.Z * 3,
            5,150
        )

        updateCamera()
    end
end)

-- AGREGAR PUNTOS SIN LIMITE FIJO
local function addPoint(position)
    local point = Instance.new("Part")

    point.Shape = Enum.PartType.Ball
    point.Size = Vector3.new(
        POINT_SIZE,
        POINT_SIZE,
        POINT_SIZE
    )

    point.Anchored = true
    point.CanCollide = false
    point.CanTouch = false
    point.CanQuery = false
    point.Material = Enum.Material.Neon
    point.Color = selectedColor
    point.Position = position
    point.Parent = folder

    table.insert(savedPoints,point)
end

-- ACTUALIZAR RADAR
local function updateRadar()
    if not radarOpen then return end

    if #savedPoints > 0 then
        local total = Vector3.zero

        for _,p in ipairs(savedPoints) do
            if p.Parent then
                total += p.Position
            end
        end

        center = total / #savedPoints
    end

    for i,point in ipairs(savedPoints) do
        if point.Parent then
            local copy = radarPoints[i]

            if not copy then
                copy = Instance.new("Part")
                copy.Shape = Enum.PartType.Ball
                copy.Size = Vector3.new(.2,.2,.2)
                copy.Anchored = true
                copy.CanCollide = false
                copy.CanTouch = false
                copy.CanQuery = false
                copy.Material = Enum.Material.Neon
                copy.Parent = world

                radarPoints[i] = copy
            end

            copy.Position = point.Position
            copy.Color = point.Color
        end
    end

    updateCamera()
end

-- LIMPIAR TODOS LOS PUNTOS
clearButton.MouseButton1Click:Connect(function()
    for _,point in ipairs(savedPoints) do
        point:Destroy()
    end

    table.clear(savedPoints)

    for _,point in ipairs(radarPoints) do
        point:Destroy()
    end

    table.clear(radarPoints)

    center = Vector3.zero
    panX = 0
    panY = 0

    updateCamera()
end)

-- ENCENDER / APAGAR
power.MouseButton1Click:Connect(function()
    lidarOn = not lidarOn

    power.Text = lidarOn
        and "LIDAR ON"
        or "LIDAR OFF"

    power.BackgroundColor3 = lidarOn
        and Color3.fromRGB(10,130,75)
        or Color3.fromRGB(25,55,65)
end)

-- ESCANEO
_G.LidarV2Connection = RunService.Heartbeat:Connect(function(dt)

    if lidarOn then
        accumulator = math.min(
            accumulator + dt * MAX_RAYS_PER_SECOND,
            MAX_RAYS_PER_SECOND
        )

        local count = math.min(
            math.floor(accumulator),
            4
        )

        accumulator -= count

        local character = player.Character
        local camera = Workspace.CurrentCamera

        if character and camera then
            local params = RaycastParams.new()

            params.FilterType =
                Enum.RaycastFilterType.Exclude

            params.FilterDescendantsInstances = {
                character,
                folder
            }

            for i = 1,count do
                local x = math.random(-100,100)/100
                local y = math.random(-100,100)/100

                local direction = (
                    camera.CFrame.LookVector
                    + camera.CFrame.RightVector * x * .6
                    + camera.CFrame.UpVector * y * .6
                ).Unit * SCAN_DISTANCE

                local result = Workspace:Raycast(
                    camera.CFrame.Position,
                    direction,
                    params
                )

                if result then
                    addPoint(result.Position)
                end
            end
        end
    end

    refresh += dt

    if refresh >= .2 then
        refresh = 0
        updateRadar()
    end
end)

updateCamera()

print("LIDAR V2 iniciado correctamente")
