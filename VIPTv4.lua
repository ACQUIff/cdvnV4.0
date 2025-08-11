local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local function getCharacter() return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait() end
local Character = getCharacter()
local HRP = Character:WaitForChild("HumanoidRootPart")
local Humanoid = Character:FindFirstChildOfClass("Humanoid") or Character:WaitForChild("Humanoid")

local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
local DamageRemote = remotesFolder and remotesFolder:FindFirstChild("Damage")

local CONFIG = {
	MIN_CLAMP = 0.05,
	SAFETY_THRESHOLD = math.huge,
	HUD_POSITION = "TopLeft",
}
local state = {
	silentAim = false,
	showHitbox = false,
	fastAttack = false,
	autoClick = false,
	noclip = false,
	speedHack = false,
	vehicleBoost = false,
	longRange = false,
	standSpin = false,
	underground = false,
	randomizeDelay = true,
	fastSwingInterval = 0.08,
	hitboxSize = 5,
	spinSpeed = 6,
	walkSpeed = 32,
	maxAttackRange = 30,
	undergroundDepth = -5000,
	blacklist = {}
}

local function make(parent, class, props)
	local o = Instance.new(class)
	for k,v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end

-- UI setup
local screenGui = make(LocalPlayer:WaitForChild("PlayerGui"), "ScreenGui", {Name="DevCombatUI_Safe_Full", ResetOnSpawn=false})
local mainFrame = make(screenGui, "Frame", {
	Size = UDim2.new(0, 480, 0, 640),
	Position = UDim2.new(0, 12, 0, 60),
	BackgroundColor3 = Color3.fromRGB(18,18,18),
	BorderSizePixel = 0,
	Active = true,
	Draggable = true
})
make(mainFrame, "TextLabel", {
	Size = UDim2.new(1,0,0,36),
	Position = UDim2.new(0,0,0,0),
	BackgroundTransparency = 1,
	Text = "DEV COMBAT UI — SAFE (PC)",
	TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.SourceSansBold,
	TextSize = 18
})

local toggles = {
	{"Silent Aim","silentAim"}, {"Show Hitbox","showHitbox"},
	{"Fast Attack","fastAttack"}, {"Auto Click","autoClick"},
	{"Noclip","noclip"}, {"Speed Hack","speedHack"},
	{"Vehicle Boost","vehicleBoost"}, {"Long Range","longRange"},
	{"Stand Spin","standSpin"}, {"Underground","underground"},
}
local btns = {}
local yStart = 44
for i=1,#toggles do
	local col = (i%2==1) and 1 or 2
	local idx = math.ceil(i/2)
	local btn = make(mainFrame, "TextButton", {
		Size = UDim2.new(0, (mainFrame.Size.X.Offset - 36)/2, 0, 34),
		Position = UDim2.new(0, 14 + (col-1)*(((mainFrame.Size.X.Offset - 36)/2) + 8), 0, yStart + (idx-1)*42),
		BackgroundColor3 = Color3.fromRGB(45,45,45),
		TextColor3 = Color3.new(1,1,1),
		Font = Enum.Font.SourceSans,
		TextSize = 14,
		Text = toggles[i][1].." [OFF]",
		BorderSizePixel = 0
	})
	btns[toggles[i][2]] = btn
end

local function createSlider(parent, labelText, minVal, maxVal, initial, posY)
	local lbl = make(parent, "TextLabel", {
		Size = UDim2.new(0, 320, 0, 18),
		Position = UDim2.new(0,16,0,posY),
		BackgroundTransparency = 1,
		Text = labelText,
		TextColor3 = Color3.new(1,1,1),
		Font = Enum.Font.SourceSans,
		TextSize = 14
	})
	local track = make(parent, "Frame", {
		Size = UDim2.new(0, 320, 0, 18),
		Position = UDim2.new(0,16,0,posY+20),
		BackgroundColor3 = Color3.fromRGB(60,60,60),
		BorderSizePixel = 0
	})
	local fill = make(track, "Frame", {
		Size = UDim2.new(0, math.clamp((initial - minVal)/(maxVal - minVal),0,1) * 320, 0, 18),
		Position = UDim2.new(0,0,0,0),
		BackgroundColor3 = Color3.fromRGB(120,180,120)
	})
	local knob = make(track, "ImageLabel", {
		Size = UDim2.new(0, 18, 0, 18),
		Position = UDim2.new(0, math.clamp(fill.Size.X.Offset - 9, -9, 320-9), 0, 0),
		BackgroundTransparency = 1,
		Image = "rbxassetid://3570695787"
	})
	local valLabel = make(parent, "TextLabel", {
		Size = UDim2.new(0, 110, 0, 18),
		Position = UDim2.new(0, 16 + 330, 0, posY+20),
		BackgroundTransparency = 1,
		Text = tostring(initial),
		TextColor3 = Color3.new(1,1,1),
		Font = Enum.Font.SourceSans,
		TextSize = 14
	})

	local dragging = false
	knob.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
	end)
	knob.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
	UIS.InputChanged:Connect(function(inp)
		if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
			local x = math.clamp(inp.Position.X - track.AbsolutePosition.X, 0, track.AbsoluteSize.X)
			local percent = x / track.AbsoluteSize.X
			fill.Size = UDim2.new(0, percent * track.Size.X.Offset, 0, 18)
			knob.Position = UDim2.new(0, math.clamp(percent * track.Size.X.Offset - 9, -9, track.Size.X.Offset-9), 0, 0)
			local v = minVal + percent * (maxVal - minVal)
			valLabel.Text = string.format("%.3f", v)
		end
	end)
	track.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			local x = math.clamp(inp.Position.X - track.AbsolutePosition.X, 0, track.AbsoluteSize.X)
			local percent = x / track.AbsoluteSize.X
			fill.Size = UDim2.new(0, percent * track.Size.X.Offset, 0, 18)
			knob.Position = UDim2.new(0, math.clamp(percent * track.Size.X.Offset - 9, -9, track.Size.X.Offset-9), 0, 0)
			local v = minVal + percent * (maxVal - minVal)
			valLabel.Text = string.format("%.3f", v)
		end
	end)

	local function getValue()
		local percent = fill.Size.X.Offset / track.Size.X.Offset
		return minVal + percent * (maxVal - minVal)
	end
	local function setValue(v)
		local p = (v - minVal)/(maxVal-minVal)
		p = math.clamp(p,0,1)
		fill.Size = UDim2.new(0, p * track.Size.X.Offset, 0, 18)
		knob.Position = UDim2.new(0, math.clamp(p * track.Size.X.Offset - 9, -9, track.Size.X.Offset-9), 0, 0)
		valLabel.Text = string.format("%.3f", v)
	end

	setValue(initial)
	return { getValue = getValue, setValue = setValue, element = track, valueLabel = valLabel }
end

local slidersY = yStart + math.ceil(#toggles/2)*42 + 10
local swingSlider = createSlider(mainFrame, "Fast Swing Interval (s) — LOWER = FASTER", 0.05, 1.0, state.fastSwingInterval, slidersY)
local hitboxSlider = createSlider(mainFrame, "Hitbox Size (studs) — visual only", 1, 100, state.hitboxSize, slidersY + 56)
local spinSlider = createSlider(mainFrame, "Stand Spin Speed (client)", 0.5, 999, state.spinSpeed, slidersY + 112)

local randBtn = make(mainFrame, "TextButton", {
	Size = UDim2.new(0, 120, 0, 28),
	Position = UDim2.new(0, 16 + 330, 0, slidersY + 30),
	BackgroundColor3 = Color3.fromRGB(20,120,20),
	Text = "Randomize ON",
	TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.SourceSans,
	TextSize = 14,
	BorderSizePixel = 0
})
local clampNote = make(mainFrame, "TextLabel", {
	Size = UDim2.new(0, 140, 0, 18),
	Position = UDim2.new(0,16+330,0,slidersY+66),
	BackgroundTransparency = 1,
	Text = "Min clamp: "..tostring(CONFIG.MIN_CLAMP).."s",
	TextColor3 = Color3.fromRGB(200,200,200),
	Font = Enum.Font.SourceSans,
	TextSize = 12
})

randBtn.MouseButton1Click:Connect(function()
	state.randomizeDelay = not state.randomizeDelay
	randBtn.Text = state.randomizeDelay and "Randomize ON" or "Randomize OFF"
	randBtn.BackgroundColor3 = state.randomizeDelay and Color3.fromRGB(20,120,20) or Color3.fromRGB(120,20,20)
end)

-- Blacklist UI
local blLabel = make(mainFrame, "TextLabel", {
	Size = UDim2.new(0, 200, 0, 18),
	Position = UDim2.new(0,16,0, slidersY + 190),
	BackgroundTransparency = 1,
	Text = "Blacklist (click to toggle)",
	TextColor3 = Color3.new(1,1,1),
	Font = Enum.Font.SourceSans,
	TextSize = 14
})
local scroll = make(mainFrame, "ScrollingFrame", {
	Size = UDim2.new(0, 440, 0, 120),
	Position = UDim2.new(0,16,0, slidersY + 212),
	CanvasSize = UDim2.new(0,0,0,0),
	BackgroundColor3 = Color3.fromRGB(28,28,28),
	BorderSizePixel = 0
})
local listLayout = make(scroll, "UIListLayout", { Padding = UDim.new(0,4) })

local function refreshBlacklistUI()
	for _,c in ipairs(scroll:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
	local yoff = 0
	for _,plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local checked = state.blacklist[plr.UserId] and "[X] " or "[ ] "
			local btn = make(scroll, "TextButton", {
				Size = UDim2.new(1, -8, 0, 24),
				Position = UDim2.new(0,4,0,yoff),
				BackgroundColor3 = Color3.fromRGB(40,40,40),
				TextColor3 = Color3.new(1,1,1),
				Text = checked .. plr.Name,
				Font = Enum.Font.SourceSans,
				TextSize = 14,
				BorderSizePixel = 0
			})
			btn.MouseButton1Click:Connect(function()
				if state.blacklist[plr.UserId] then state.blacklist[plr.UserId] = nil; btn.Text = "[ ] "..plr.Name
				else state.blacklist[plr.UserId] = true; btn.Text = "[X] "..plr.Name end
			end)
			yoff = yoff + 28
		end
	end
	scroll.CanvasSize = UDim2.new(0,0,0,yoff)
end
Players.PlayerAdded:Connect(refreshBlacklistUI)
Players.PlayerRemoving:Connect(refreshBlacklistUI)
refreshBlacklistUI()

-- HUD
local hud = make(screenGui, "Frame", {
	Size = UDim2.new(0,200,0,80),
	Position = UDim2.new(0,8,0,8),
	BackgroundTransparency = 0.4,
	BackgroundColor3 = Color3.fromRGB(10,10,10),
	BorderSizePixel = 0
})
local hudTitle = make(hud, "TextLabel", {
	Size=UDim2.new(1,0,0,20),
	Position=UDim2.new(0,0,0,0),
	BackgroundTransparency=1,
	Text="DEV HUD",
	TextColor3=Color3.new(1,1,1),
	Font=Enum.Font.SourceSansBold,
	TextSize=14
})
local hudInfo = make(hud, "TextLabel", {
	Size=UDim2.new(1,0,0,60),
	Position=UDim2.new(0,0,0,20),
	BackgroundTransparency=1,
	Text="",
	TextColor3=Color3.fromRGB(200,200,200),
	Font=Enum.Font.SourceSans,
	TextSize=14,
	TextWrapped=true
})

-- Toggle Visual Helper
local function setToggleVisual(key)
	local btn = btns[key]
	if not btn then return end
	local on = state[key]
	local label = key:gsub("^%l", string.upper)
	btn.Text = label .. " [" .. (on and "ON" or "OFF") .. "]"
	btn.BackgroundColor3 = on and Color3.fromRGB(20,120,20) or Color3.fromRGB(120,20,20)
end

-- Hook buttons
for k,_ in pairs(btns) do
	btns[k].MouseButton1Click:Connect(function()
		state[k] = not state[k]
		setToggleVisual(k)

		if k == "speedHack" and Humanoid then
			-- Không set nhanh mà dùng speed hack cũ bên dưới
		end
	end)
	setToggleVisual(k)
end

-- Targeting helper (closest target within range & not blacklisted)
local function getClosestTarget()
	local closest, closestDist = nil, math.huge
	for _, plr in pairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and not state.blacklist[plr.UserId] then
			local char = plr.Character
			if char and char:FindFirstChild("HumanoidRootPart") and char:FindFirstChildOfClass("Humanoid") then
				if char.Humanoid.Health > 0 then
					local dist = (HRP.Position - char.HumanoidRootPart.Position).Magnitude
					local maxDist = state.longRange and state.maxAttackRange or 8
					if dist < closestDist and dist <= maxDist then
						closest = plr
						closestDist = dist
					end
				end
			end
		end
	end
	return closest
end

-- Damage Remote Send
local function sendDamage(target)
	if not (DamageRemote and target and target.Character) then return end
	local targetHRP = target.Character:FindFirstChild("HumanoidRootPart")
	local targetHum = target.Character:FindFirstChildOfClass("Humanoid")
	if not (targetHRP and targetHum) then return end

	local success, err = pcall(function()
		DamageRemote:FireServer(targetHRP, HRP.Position, targetHRP.Position, targetHum)
	end)
	if not success then
		warn("DamageRemote failed:", err)
	end
end

local lastClick = 0
local lastAttack = 0

-- Main loop
RunService.Heartbeat:Connect(function()
	Character = getCharacter()
	HRP = Character:FindFirstChild("HumanoidRootPart")
	Humanoid = Character:FindFirstChildOfClass("Humanoid")

	-- Noclip
	if Character then
		for _, part in pairs(Character:GetChildren()) do
			if part:IsA("BasePart") then
				part.CanCollide = not state.noclip
			end
		end
	end

	RunService.RenderStepped:Connect(function()
		local char = getCharacter()
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if state.speedHack then
				local targetSpeed = state.walkSpeed or 32
				if hum.WalkSpeed ~= targetSpeed then
					hum.WalkSpeed = targetSpeed
				end
			elseif hum.WalkSpeed ~= 16 then
				hum.WalkSpeed = 16
			end
		end
	end)

	-- Underground
	if state.underground and HRP then
		HRP.CFrame = CFrame.new(HRP.Position.X, state.undergroundDepth, HRP.Position.Z)
	end

	-- Stand spin
	if state.standSpin and HRP then
		HRP.CFrame = HRP.CFrame * CFrame.Angles(0, math.rad(spinSlider.getValue()), 0)
	end

	-- Silent aim (NO aim camera or character, just silently hit target in range)
	if state.silentAim and tick() - lastAttack >= (state.fastSwingInterval or 0.1) then
		local target = getClosestTarget()
		if target then
			sendDamage(target)
			lastAttack = tick()
		end
	end

	-- Fast attack + auto click
	if state.fastAttack and tick() - lastAttack >= (state.fastSwingInterval or 0.1) then
		lastAttack = tick()
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
		task.wait(0.03)
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
	end
	if state.autoClick then
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
		task.wait(0.05)
		VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
	end

	-- Vehicle boost
	if state.vehicleBoost and Character then
		local seat = Character:FindFirstChildOfClass("VehicleSeat")
		if seat then
			seat.MaxSpeed = 800
			seat.Torque = 999999
		end
	end

	-- Update UI slider values to state (read sliders)
	state.fastSwingInterval = math.clamp(swingSlider.getValue(), 0.05, 1)
	state.hitboxSize = math.clamp(hitboxSlider.getValue(), 1, 100)
	state.spinSpeed = math.clamp(spinSlider.getValue(), 0.5, 999)
	state.walkSpeed = math.clamp(state.walkSpeed, 16, 500)
end)

-- Keyboard shortcuts: Z to toggle menu, F to toggle stand spin
UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.Z then
		screenGui.Enabled = not screenGui.Enabled
	elseif input.KeyCode == Enum.KeyCode.F then
		state.standSpin = not state.standSpin
		setToggleVisual("standSpin")
	end
end)

-- Initially hide menu if wanted
-- screenGui.Enabled = false

