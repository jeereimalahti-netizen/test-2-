--// Nitro-Cheats v14 Ultimate (Private Server / Educational Only) //--
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera

-- Settings
local FOV_RADIUS = 150
local AIMBOT_SMOOTHNESS = 0.15
local SNAP_SMOOTHNESS = 0.05

-- States
local holdingAim = false
local drawings = {}
local fovCircle

_G.espEnabled = false
_G.tracersEnabled = false
_G.predictionEnabled = false
_G.fovEnabled = false
_G.simAimbotEnabled = false
_G.snapMode = false
_G.skeletonESP = false
_G.darkTheme = true
_G.wallhack = false

-- GUI Setup
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "NitroCheatsUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 260, 0, 350)
MainFrame.Position = UDim2.new(0.05,0,0.05,0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25,25,25)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

-- Sidebar
local SidebarWidth = 100
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, SidebarWidth, 1, 0)
Sidebar.Position = UDim2.new(0,0,0,0)
Sidebar.BackgroundColor3 = Color3.fromRGB(30,30,30)
Sidebar.Parent = MainFrame

local ContentFrame = Instance.new("Frame")
ContentFrame.Size = UDim2.new(1,-SidebarWidth,1,0)
ContentFrame.Position = UDim2.new(0,SidebarWidth,0,0)
ContentFrame.BackgroundColor3 = Color3.fromRGB(20,20,20)
ContentFrame.Parent = MainFrame

-- Pages
local pages = {}
local function createPage(name, visible)
    local Page = Instance.new("Frame", ContentFrame)
    Page.Size = UDim2.new(1,0,1,0)
    Page.BackgroundTransparency = 1
    Page.Visible = visible or false
    pages[name] = Page
    return Page
end

local ESPPage = createPage("ESP", true)
local AimbotPage = createPage("Aimbot")
local SettingsPage = createPage("Settings")

-- Sidebar Buttons
local function createSidebarButton(name, order)
    local Btn = Instance.new("TextButton", Sidebar)
    Btn.Size = UDim2.new(1,0,0,35)
    Btn.Position = UDim2.new(0,0,0,order*35)
    Btn.Text = name
    Btn.BackgroundColor3 = Color3.fromRGB(40,40,40)
    Btn.TextColor3 = Color3.new(1,1,1)
    Btn.Font = Enum.Font.GothamBold
    Btn.TextSize = 16
    Btn.MouseButton1Click:Connect(function()
        for _,pg in pairs(pages) do pg.Visible = false end
        pages[name].Visible = true
    end)
end

createSidebarButton("ESP",0)
createSidebarButton("Aimbot",1)
createSidebarButton("Settings",2)

-- Toggle Button Creator
local function createToggle(parent,label,order,stateVar)
    local Btn = Instance.new("TextButton",parent)
    Btn.Size = UDim2.new(0,160,0,30)
    Btn.Position = UDim2.new(0,20,0,50+order*40)
    Btn.Text = label..": OFF"
    Btn.BackgroundColor3 = Color3.fromRGB(50,50,50)
    Btn.TextColor3 = Color3.new(1,1,1)
    Btn.Font = Enum.Font.Gotham
    Btn.TextSize = 14
    Btn.MouseButton1Click:Connect(function()
        _G[stateVar] = not _G[stateVar]
        Btn.Text = label..": "..(_G[stateVar] and "ON" or "OFF")
        if stateVar == "darkTheme" then
            local dark = _G[stateVar]
            Sidebar.BackgroundColor3 = dark and Color3.fromRGB(30,30,30) or Color3.fromRGB(200,200,200)
            ContentFrame.BackgroundColor3 = dark and Color3.fromRGB(20,20,20) or Color3.fromRGB(240,240,240)
        end
    end)
end

-- ESP Toggles
createToggle(ESPPage,"ESP",0,"espEnabled")
createToggle(ESPPage,"Tracers",1,"tracersEnabled")
createToggle(ESPPage,"Prediction",2,"predictionEnabled")
createToggle(ESPPage,"Skeleton ESP",3,"skeletonESP")
createToggle(ESPPage,"Wallhack",4,"wallhack")
createToggle(ESPPage,"FOV Circle",5,"fovEnabled")

-- Aimbot Toggles
createToggle(AimbotPage,"Aimbot Simulation",0,"simAimbotEnabled")
createToggle(AimbotPage,"Snap Mode",1,"snapMode")

-- Settings Toggle
createToggle(SettingsPage,"Dark Theme",0,"darkTheme")

-- Utility Functions
local function clearDrawings()
    for _,d in ipairs(drawings) do d:Remove() end
    drawings = {}
end

local function smoothAim(targetPos)
    local current = Camera.CFrame
    local goal = CFrame.new(Camera.CFrame.Position, targetPos)
    local smooth = _G.snapMode and SNAP_SMOOTHNESS or AIMBOT_SMOOTHNESS
    return current:Lerp(goal,1-smooth)
end

local function getClosestPlayer()
    local closest,shortestDist = nil,math.huge
    local mousePos = UIS:GetMouseLocation()
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
            local pos,onScreen = Camera:WorldToViewportPoint(plr.Character.HumanoidRootPart.Position)
            if onScreen then
                local dist = (Vector2.new(pos.X,pos.Y)-mousePos).Magnitude
                if dist < shortestDist and dist <= FOV_RADIUS then
                    shortestDist = dist
                    closest = plr
                end
            end
        end
    end
    return closest
end

local function drawSkeleton(char)
    local bones = {
        {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
        {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
        {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
        {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
        {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
    }
    for _,bone in ipairs(bones) do
        local p1 = char:FindFirstChild(bone[1])
        local p2 = char:FindFirstChild(bone[2])
        if p1 and p2 then
            local s1,s2 = Camera:WorldToViewportPoint(p1.Position), Camera:WorldToViewportPoint(p2.Position)
            if s1 and s2 then
                local line = Drawing.new("Line")
                line.From = Vector2.new(s1.X,s1.Y)
                line.To = Vector2.new(s2.X,s2.Y)
                line.Color = Color3.fromRGB(0,255,255)
                line.Thickness = 1.5
                line.Visible = true
                table.insert(drawings,line)
            end
        end
    end
end

-- Input
UIS.InputBegan:Connect(function(input,gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then holdingAim = true end
end)

UIS.InputEnded:Connect(function(input,gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton2 then holdingAim = false end
end)

-- Render Loop
RunService.RenderStepped:Connect(function()
    clearDrawings()
    
    -- FOV Circle
    if _G.fovEnabled then
        if not fovCircle then
            fovCircle = Drawing.new("Circle")
            fovCircle.Color = Color3.fromRGB(0,255,0)
            fovCircle.Thickness = 2
            fovCircle.Filled = false
        end
        fovCircle.Position = UIS:GetMouseLocation()
        fovCircle.Radius = FOV_RADIUS
        fovCircle.Visible = true
    elseif fovCircle then
        fovCircle.Visible = false
    end

    -- ESP
    if _G.espEnabled then
        for _,plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
                local hrp = plr.Character.HumanoidRootPart
                local pos,onScreen = Camera:WorldToViewportPoint(hrp.Position)
                if onScreen or _G.wallhack then
                    local size = Vector2.new(50,90)
                    local box = Drawing.new("Square")
                    box.Size = size
                    box.Position = Vector2.new(pos.X-size.X/2,pos.Y-size.Y/2)
                    box.Color = _G.wallhack and Color3.fromRGB(0,255,0) or Color3.fromRGB(255,0,0)
                    box.Thickness = 2
                    box.Visible = true
                    table.insert(drawings,box)

                    -- Tracers
                    if _G.tracersEnabled then
                        local line = Drawing.new("Line")
                        line.From = Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y)
                        line.To = Vector2.new(pos.X,pos.Y)
                        line.Color = Color3.fromRGB(255,255,0)
                        line.Thickness = 1.5
                        line.Visible = true
                        table.insert(drawings,line)
                    end

                    -- Skeleton
                    if _G.skeletonESP then drawSkeleton(plr.Character) end
                end
            end
        end
    end

    -- Aimbot
    if _G.simAimbotEnabled and holdingAim then
        local target = getClosestPlayer()
        if target then
            Camera.CFrame = smoothAim(target.Character.HumanoidRootPart.Position)
        end
    end
end)

print("[Nitro-Cheats v14] UI and Features Loaded!")
