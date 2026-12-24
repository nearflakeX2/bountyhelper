local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local H = game:GetService("HttpService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local hIdx, rIdx = 1, 1
local hunter, runner = nil, nil
local camMode = "none"
local arrowOn, lineOn, hHlOn, rHlOn, optOn, uiHidden, gameGuiHidden = true, true, true, true, false, false, false
local bd, lastRaw, bounties = nil, nil, {}
local savedParts, savedTex, savedL, savedGuis = {}, {}, {}, {}

local function fmt(n)
	n = math.max(0, math.floor(tonumber(n) or 0))
	return "$" .. tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end
local function parseB()
	if not bd or bd.Value == lastRaw then return end
	lastRaw = bd.Value; table.clear(bounties)
	local ok, d = pcall(H.JSONDecode, H, lastRaw)
	if ok and type(d) == "table" then
		for _, e in d do
			if type(e) == "table" then
				if e.UserId then bounties[e.UserId] = e.Bounty end
				if e.Name then bounties[e.Name] = e.Bounty end
			end
		end
	end
end
local function bind(o)
	if bd or o.Name ~= "BountyData" or not o:IsA("StringValue") then return end
	bd = o; o:GetPropertyChangedSignal("Value"):Connect(parseB)
end
for _, o in RS:GetDescendants() do bind(o); if bd then break end end
if not bd then RS.DescendantAdded:Connect(bind) end

local hLight = Instance.new("Highlight")
hLight.FillColor, hLight.OutlineColor = Color3.fromRGB(60, 170, 255), Color3.new(1, 1, 1)
hLight.FillTransparency, hLight.DepthMode = 0.5, Enum.HighlightDepthMode.AlwaysOnTop

local rLight = Instance.new("Highlight")
rLight.FillColor, rLight.OutlineColor = Color3.fromRGB(255, 70, 70), Color3.new(1, 1, 1)
rLight.FillTransparency, rLight.DepthMode = 0.5, Enum.HighlightDepthMode.AlwaysOnTop

local arrowM = Instance.new("Model")
arrowM.Name = "HunterArrow"
local shaft = Instance.new("Part", arrowM)
shaft.Size, shaft.Color, shaft.Material = Vector3.new(0.4, 0.4, 3), Color3.fromRGB(255, 60, 60), Enum.Material.Neon
shaft.Anchored, shaft.CanCollide, shaft.CastShadow = true, false, false
local tip = Instance.new("WedgePart", arrowM)
tip.Size, tip.Color, tip.Material = Vector3.new(1.1, 0.5, 1.4), Color3.fromRGB(255, 220, 60), Enum.Material.Neon
tip.Anchored, tip.CanCollide, tip.CastShadow = true, false, false

local lineBeam = Instance.new("Beam")
lineBeam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 60))
lineBeam.Width0, lineBeam.Width1, lineBeam.FaceCamera = 0.25, 0.25, true
local att0, att1 = Instance.new("Attachment"), Instance.new("Attachment")
lineBeam.Attachment0, lineBeam.Attachment1 = att0, att1

local function distToSeg(p, a, b)
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / math.max(ab:Dot(ab), 0.001), 0, 1)
	return (p - (a + ab * t)).Magnitude
end
local function toggleOpt()
	optOn = not optOn
	if optOn then
		savedL.Shadows = Lighting.GlobalShadows
		pcall(function() savedL.Decor = workspace.Terrain.Decoration end)
		Lighting.GlobalShadows = false
		pcall(function() workspace.Terrain.Decoration = false; workspace.Terrain.WaterTransparency = 1 end)
		for _, o in workspace:GetDescendants() do
			if o:IsA("Texture") or o:IsA("Decal") then savedTex[o] = o.Transparency; o.Transparency = 1
			elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") then if o ~= lineBeam then savedTex[o] = o.Enabled; o.Enabled = false end
			elseif o:IsA("BasePart") then savedTex[o] = o.Material; o.Material = Enum.Material.SmoothPlastic end
		end
	else
		Lighting.GlobalShadows = savedL.Shadows ~= false
		pcall(function() workspace.Terrain.Decoration = savedL.Decor ~= false; workspace.Terrain.WaterTransparency = 0.3 end)
		for o, v in savedTex do
			if o and o.Parent then
				if o:IsA("BasePart") then o.Material = v
				elseif o:IsA("Decal") or o:IsA("Texture") then o.Transparency = v
				else o.Enabled = v end
			end
		end
		table.clear(savedTex)
		for p, t in savedParts do if p and p.Parent then p.LocalTransparencyModifier = t end end
		table.clear(savedParts)
	end
end
local function runIsolate()
	if not optOn then return end
	local hR = hunter and hunter.Character and hunter.Character:FindFirstChild("HumanoidRootPart")
	local rR = runner and runner.Character and runner.Character:FindFirstChild("HumanoidRootPart")
	local specR = (camMode == "runner" and rR) or (camMode == "hunter" and hR) or nil
	if not (hR and rR) then return end
	for _, o in workspace:GetDescendants() do
		if o:IsA("BasePart") and not o:IsDescendantOf(arrowM) and (not hunter.Character or not o:IsDescendantOf(hunter.Character)) and (not runner.Character or not o:IsDescendantOf(runner.Character)) then
			local nearLine = distToSeg(o.Position, hR.Position, rR.Position) <= 110
			local nearSpec = specR and (o.Position - specR.Position).Magnitude <= 120
			if not nearLine and not nearSpec then
				if savedParts[o] == nil then savedParts[o] = o.LocalTransparencyModifier end
				o.LocalTransparencyModifier = 1
			elseif savedParts[o] ~= nil then
				o.LocalTransparencyModifier = savedParts[o]; savedParts[o] = nil
			end
		end
	end
end

local pg = lp:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui", pg)
gui.Name, gui.ResetOnSpawn = "SpectateTrackerGui", false
local hideList = {}

local function mkBox(size, pos)
	local f = Instance.new("Frame", gui)
	f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency = size, pos, Color3.fromRGB(20, 22, 28), 0.15
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 8)
	return f
end
local function mkBtn(txt, size, pos, parent, bg, hideable)
	local b = Instance.new("TextButton", parent)
	b.Text, b.Size, b.Position = txt, size, pos
	b.BackgroundColor3 = bg or Color3.fromRGB(44, 48, 58)
	b.TextColor3, b.Font, b.TextSize = Color3.new(1, 1, 1), Enum.Font.GothamBold, 11
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	if hideable ~= false then table.insert(hideList, b) end
	return b
end
local function mkLbl(size, pos, parent, col)
	local l = Instance.new("TextLabel", parent)
	l.Size, l.Position, l.BackgroundTransparency = size, pos, 1
	l.TextColor3, l.Font, l.TextSize, l.RichText = col or Color3.new(1, 1, 1), Enum.Font.GothamBold, 12, true
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
end

-- Full-height Left Panel (Runner)
local leftF = mkBox(UDim2.new(0, 195, 1, -16), UDim2.new(0, 8, 0, 8))
local rTitle = mkLbl(UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 12), leftF, Color3.fromRGB(255, 105, 105))
local rInfo = mkLbl(UDim2.fromOffset(179, 48), UDim2.fromOffset(8, 38), leftF, Color3.fromRGB(235, 238, 245))
rInfo.TextWrapped = true
local rPrev = mkBtn("<", UDim2.fromOffset(30, 26), UDim2.fromOffset(8, 96), leftF)
local rView = mkBtn("View", UDim2.fromOffset(107, 26), UDim2.fromOffset(44, 96), leftF)
local rNext = mkBtn(">", UDim2.fromOffset(30, 26), UDim2.fromOffset(157, 96), leftF)
local highBtn = mkBtn("Highest $", UDim2.fromOffset(179, 26), UDim2.fromOffset(8, 130), leftF, Color3.fromRGB(50, 120, 75))
local rHlBtn = mkBtn("Runner HL: ON", UDim2.fromOffset(179, 26), UDim2.fromOffset(8, 164), leftF, Color3.fromRGB(160, 50, 50))
local gameGuiBtn = mkBtn("Hide Game GUI", UDim2.fromOffset(179, 26), UDim2.new(0, 8, 1, -36), leftF, Color3.fromRGB(90, 60, 60))

-- Full-height Right Panel (Hunter)
local rightF = mkBox(UDim2.new(0, 195, 1, -16), UDim2.new(1, -203, 0, 8))
local hTitle = mkLbl(UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 12), rightF, Color3.fromRGB(100, 185, 255))
local hInfo = mkLbl(UDim2.fromOffset(179, 36), UDim2.fromOffset(8, 38), rightF, Color3.fromRGB(235, 238, 245))
local hPrev = mkBtn("<", UDim2.fromOffset(30, 26), UDim2.fromOffset(8, 84), rightF)
local hView = mkBtn("View Hunter", UDim2.fromOffset(107, 26), UDim2.fromOffset(44, 84), rightF)
local hNext = mkBtn(">", UDim2.fromOffset(30, 26), UDim2.fromOffset(157, 84), rightF)
local arrBtn = mkBtn("Arrow: ON", UDim2.fromOffset(86, 26), UDim2.fromOffset(8, 118), rightF, Color3.fromRGB(40, 130, 80))
local lineBtn = mkBtn("Line: ON", UDim2.fromOffset(87, 26), UDim2.fromOffset(100, 118), rightF, Color3.fromRGB(40, 130, 80))
local hHlBtn = mkBtn("Hunter HL: ON", UDim2.fromOffset(179, 26), UDim2.fromOffset(8, 152), rightF, Color3.fromRGB(40, 100, 160))
local optBtn = mkBtn("Optimize Both: OFF", UDim2.fromOffset(179, 26), UDim2.fromOffset(8, 186), rightF, Color3.fromRGB(70, 50, 110))
local uiBtn = mkBtn("Hide Controls", UDim2.fromOffset(179, 26), UDim2.new(0, 8, 1, -36), rightF, Color3.fromRGB(90, 90, 100), false)

-- Larger 1500m Minimap
local mapF = mkBox(UDim2.fromOffset(260, 260), UDim2.new(0.5, -130, 1, -270))
mapF.ClipsDescendants = true
local dots = {}

local function refresh()
	local plrs = Players:GetPlayers()
	if #plrs == 0 then return end
	hIdx, rIdx = ((hIdx - 1) % #plrs) + 1, ((rIdx - 1) % #plrs) + 1
	hunter, runner = plrs[hIdx], plrs[rIdx]
	hTitle.Text, rTitle.Text = "Hunter: " .. hunter.DisplayName, "Runner: " .. runner.DisplayName
	hLight.Parent, hLight.Adornee = (hHlOn and hunter.Character) or nil, hunter.Character
	rLight.Parent, rLight.Adornee = (rHlOn and runner.Character) or nil, runner.Character
	arrowM.Parent = arrowOn and workspace or nil
	lineBeam.Enabled = lineOn
	if camMode == "hunter" and hunter.Character then cam.CameraSubject = hunter.Character:FindFirstChildOfClass("Humanoid")
	elseif camMode == "runner" and runner.Character then cam.CameraSubject = runner.Character:FindFirstChildOfClass("Humanoid")
	elseif lp.Character then cam.CameraSubject = lp.Character:FindFirstChildOfClass("Humanoid") end
end

local function toggleGameGuis()
	gameGuiHidden = not gameGuiHidden
	gameGuiBtn.Text = gameGuiHidden and "Show Game GUI" or "Hide Game GUI"
	gameGuiBtn.BackgroundColor3 = gameGuiHidden and Color3.fromRGB(40, 130, 80) or Color3.fromRGB(90, 60, 60)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, not gameGuiHidden) end)
	if gameGuiHidden then
		table.clear(savedGuis)
		for _, g in pg:GetChildren() do
			if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
				savedGuis[g] = true
				g.Enabled = false
			end
		end
	else
		for g, _ in savedGuis do
			if g and g.Parent then g.Enabled = true end
		end
		table.clear(savedGuis)
	end
end

hPrev.MouseButton1Click:Connect(function() hIdx -= 1; refresh() end)
hNext.MouseButton1Click:Connect(function() hIdx += 1; refresh() end)
rPrev.MouseButton1Click:Connect(function() rIdx -= 1; refresh() end)
rNext.MouseButton1Click:Connect(function() rIdx += 1; refresh() end)
highBtn.MouseButton1Click:Connect(function()
	parseB()
	local plrs = Players:GetPlayers()
	local bestIdx, bestVal = rIdx, -1
	for i, p in plrs do
		local v = bounties[p.UserId] or bounties[p.Name] or 0
		if v > bestVal then bestVal, bestIdx = v, i end
	end
	rIdx = bestIdx; refresh()
end)
hView.MouseButton1Click:Connect(function()
	camMode = (camMode == "hunter") and "none" or "hunter"
	hView.BackgroundColor3 = (camMode == "hunter") and Color3.fromRGB(40, 130, 80) or Color3.fromRGB(44, 48, 58)
	rView.BackgroundColor3 = Color3.fromRGB(44, 48, 58); refresh()
end)
rView.MouseButton1Click:Connect(function()
	camMode = (camMode == "runner") and "none" or "runner"
	rView.BackgroundColor3 = (camMode == "runner") and Color3.fromRGB(160, 50, 50) or Color3.fromRGB(44, 48, 58)
	hView.BackgroundColor3 = Color3.fromRGB(44, 48, 58); refresh()
end)
arrBtn.MouseButton1Click:Connect(function()
	arrowOn = not arrowOn; arrBtn.Text = arrowOn and "Arrow: ON" or "Arrow: OFF"
	arrBtn.BackgroundColor3 = arrowOn and Color3.fromRGB(40, 130, 80) or Color3.fromRGB(44, 48, 58); refresh()
end)
lineBtn.MouseButton1Click:Connect(function()
	lineOn = not lineOn; lineBtn.Text = lineOn and "Line: ON" or "Line: OFF"
	lineBtn.BackgroundColor3 = lineOn and Color3.fromRGB(40, 130, 80) or Color3.fromRGB(44, 48, 58); refresh()
end)
hHlBtn.MouseButton1Click:Connect(function()
	hHlOn = not hHlOn; hHlBtn.Text = hHlOn and "Hunter HL: ON" or "Hunter HL: OFF"
	hHlBtn.BackgroundColor3 = hHlOn and Color3.fromRGB(40, 100, 160) or Color3.fromRGB(44, 48, 58); refresh()
end)
rHlBtn.MouseButton1Click:Connect(function()
	rHlOn = not rHlOn; rHlBtn.Text = rHlOn and "Runner HL: ON" or "Runner HL: OFF"
	rHlBtn.BackgroundColor3 = rHlOn and Color3.fromRGB(160, 50, 50) or Color3.fromRGB(44, 48, 58); refresh()
end)
optBtn.MouseButton1Click:Connect(function()
	toggleOpt(); optBtn.Text = optOn and "Optimize Both: ON" or "Optimize Both: OFF"
	optBtn.BackgroundColor3 = optOn and Color3.fromRGB(160, 90, 30) or Color3.fromRGB(70, 50, 110)
	if optOn then runIsolate() end
end)
gameGuiBtn.MouseButton1Click:Connect(toggleGameGuis)
uiBtn.MouseButton1Click:Connect(function()
	uiHidden = not uiHidden; uiBtn.Text = uiHidden and "Show Controls" or "Hide Controls"
	for _, b in hideList do b.Visible = not uiHidden end
end)

Run.RenderStepped:Connect(function()
	parseB()
	local hR = hunter and hunter.Character and hunter.Character:FindFirstChild("HumanoidRootPart")
	local rR = runner and runner.Character and runner.Character:FindFirstChild("HumanoidRootPart")
	local hH = hunter and hunter.Character and hunter.Character:FindFirstChildOfClass("Humanoid")
	local rH = runner and runner.Character and runner.Character:FindFirstChildOfClass("Humanoid")
	local dist = (hR and rR) and math.floor((rR.Position - hR.Position).Magnitude) or 0
	local bVal = runner and (bounties[runner.UserId] or bounties[runner.Name] or 0) or 0
	hInfo.Text = string.format("HP: %s | Dist: %dm", hH and math.floor(hH.Health) or "?", dist)
	rInfo.Text = string.format("<font color='#5FDC7D'>%s</font>\nHP: %s | Dist: %dm", fmt(bVal), rH and math.floor(rH.Health) or "?", dist)
	if arrowOn and hR and rR and dist > 1 then
		local dir = (rR.Position - hR.Position).Unit
		shaft.CFrame = CFrame.lookAt(hR.Position + dir * 5.5 + Vector3.new(0, 2.5, 0), rR.Position)
		tip.CFrame = shaft.CFrame * CFrame.new(0, 0, -2.1) * CFrame.Angles(0, math.pi, 0)
	end
	if lineOn and hR and rR then
		att0.Parent, att1.Parent, lineBeam.Parent = hR, rR, hR
		lineBeam.Enabled = true
	else
		lineBeam.Enabled = false
	end
	if hR then
		for p, d in dots do if not p.Parent then d:Destroy(); dots[p] = nil end end
		for _, p in Players:GetPlayers() do
			local pr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local d = dots[p]
			if not d then
				d = Instance.new("Frame", mapF)
				d.Size, d.AnchorPoint = UDim2.fromOffset(7, 7), Vector2.new(0.5, 0.5)
				Instance.new("UICorner", d).CornerRadius = UDim.new(1, 0)
				dots[p] = d
			end
			if pr then
				d.Visible = true
				local off = (pr.Position - hR.Position) / 6
				d.Position = UDim2.new(0.5, math.clamp(off.X, -125, 125), 0.5, math.clamp(off.Z, -125, 125))
				d.BackgroundColor3 = (p == hunter and Color3.fromRGB(80, 180, 255)) or (p == runner and Color3.fromRGB(255, 70, 70)) or Color3.fromRGB(180, 180, 190)
			else
				d.Visible = false
			end
		end
	end
end)

task.spawn(function()
	while task.wait(0.8) do
		if optOn then runIsolate() end
	end
end)

refresh()
