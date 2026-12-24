-- Made by Nearflake
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local H = game:GetService("HttpService")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local hIdx, rIdx = 1, 1
local hunter, runner = nil, nil
local camMode = "none"
local arrowOn, lineOn, hHlOn, rHlOn, optOn, isolateOn, uiHidden, gameGuiHidden = true, true, true, true, false, false, false, false
local uiTrans = 0.15
local bd, lastRaw, bounties = nil, nil, {}
local savedParts, savedTex, savedL, savedGuis, savedChars, savedOpt = {}, {}, {}, {}, {}, {}

local function fmt(n)
	n = math.max(0, math.floor(tonumber(n) or 0))
	return "$" .. tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
end

local function getRoot(char)
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Head")
		or char.PrimaryPart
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

local function isPlayerPart(o)
	for _, p in Players:GetPlayers() do
		if p.Character and o:IsDescendantOf(p.Character) then return true end
	end
	return false
end

local function paintCharBlack(char)
	if not char then return end
	for _, o in char:GetDescendants() do
		if o:IsA("BasePart") then
			if not savedChars[o] then savedChars[o] = {c = o.Color, m = o.Material, t = o.LocalTransparencyModifier} end
			o.Color = Color3.new(0, 0, 0)
			o.Material = Enum.Material.SmoothPlastic
			o.LocalTransparencyModifier = 0
		elseif o:IsA("Decal") or o:IsA("Texture") then
			if savedTex[o] == nil then savedTex[o] = o.Transparency end
			o.Transparency = 1
		end
	end
end

local function toggleOpt()
	optOn = not optOn
	if optOn then
		savedOpt.Shadows = Lighting.GlobalShadows
		savedOpt.FogEnd = Lighting.FogEnd
		savedOpt.Brightness = Lighting.Brightness
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		pcall(function()
			savedOpt.Decor = workspace.Terrain.Decoration
			savedOpt.Water = workspace.Terrain.WaterTransparency
			workspace.Terrain.Decoration = false
			workspace.Terrain.WaterTransparency = 1
		end)
		for _, o in Lighting:GetChildren() do
			if o:IsA("PostEffect") or o:IsA("Atmosphere") or o:IsA("Clouds") then
				if savedOpt[o] == nil then savedOpt[o] = o:IsA("Atmosphere") and o.Density or o.Enabled end
				if o:IsA("Atmosphere") then o.Density = 0 else o.Enabled = false end
			end
		end
		for _, o in workspace:GetDescendants() do
			if o == lineBeam or o:IsDescendantOf(arrowM) then continue end
			if o:IsA("Texture") or o:IsA("Decal") then
				if savedOpt[o] == nil then savedOpt[o] = o.Transparency end
				o.Transparency = 1
			elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("Light") then
				if savedOpt[o] == nil then savedOpt[o] = o.Enabled end
				o.Enabled = false
			elseif o:IsA("BasePart") then
				if savedOpt[o] == nil then savedOpt[o] = {m = o.Material, cs = o.CastShadow} end
				o.Material = Enum.Material.SmoothPlastic
				o.CastShadow = false
				if o:IsA("MeshPart") then
					savedOpt["tex_" .. tostring(o)] = o.TextureID
					o.TextureID = ""
				end
			end
		end
	else
		Lighting.GlobalShadows = savedOpt.Shadows ~= false
		Lighting.FogEnd = savedOpt.FogEnd or 100000
		Lighting.Brightness = savedOpt.Brightness or 2
		pcall(function()
			workspace.Terrain.Decoration = savedOpt.Decor ~= false
			workspace.Terrain.WaterTransparency = savedOpt.Water or 0.3
		end)
		for o, v in savedOpt do
			if typeof(o) == "Instance" and o.Parent then
				if o:IsA("BasePart") and type(v) == "table" then
					o.Material = v.m
					o.CastShadow = v.cs
				elseif o:IsA("Decal") or o:IsA("Texture") then
					o.Transparency = v
				elseif o:IsA("Atmosphere") then
					o.Density = v
				else
					o.Enabled = v
				end
			end
		end
		table.clear(savedOpt)
	end
end

local function toggleIsolate()
	isolateOn = not isolateOn
	if isolateOn then
		savedL.Shadows = Lighting.GlobalShadows
		savedL.FogEnd = Lighting.FogEnd
		savedL.Ambient = Lighting.Ambient
		savedL.OutdoorAmbient = Lighting.OutdoorAmbient
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 9e9
		Lighting.Ambient = Color3.new(1, 1, 1)
		Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
		pcall(function()
			local tr = workspace.Terrain
			savedL.Decor = tr.Decoration
			savedL.Water = tr.WaterTransparency
			savedL.WaterWave = tr.WaterWaveSize
			savedL.WaterRef = tr.WaterReflectance
			tr.Decoration = false
			tr.WaterTransparency = 1
			tr.WaterWaveSize = 0
			tr.WaterReflectance = 0
			tr.LocalTransparencyModifier = 1
		end)
		for _, o in Lighting:GetChildren() do
			if o:IsA("Sky") then
				savedL[o] = o.Parent
				o.Parent = nil
			elseif o:IsA("PostEffect") or o:IsA("Atmosphere") or o:IsA("Clouds") then
				if savedTex[o] == nil then savedTex[o] = o:IsA("Atmosphere") and o.Density or o.Enabled end
				if o:IsA("Atmosphere") then o.Density = 0 else o.Enabled = false end
			end
		end
		for _, o in workspace:GetDescendants() do
			if o:IsDescendantOf(arrowM) or o == lineBeam then continue end
			if isPlayerPart(o) then
				if o:IsA("BasePart") or o:IsA("Decal") or o:IsA("Texture") then continue end
			elseif o:IsA("Terrain") then
				pcall(function() o.LocalTransparencyModifier = 1 end)
			elseif o:IsA("BasePart") then
				if savedParts[o] == nil then savedParts[o] = o.LocalTransparencyModifier end
				o.LocalTransparencyModifier = 1
			elseif o:IsA("Decal") or o:IsA("Texture") then
				if savedTex[o] == nil then savedTex[o] = o.Transparency end
				o.Transparency = 1
			elseif o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("Light") then
				if savedTex[o] == nil then savedTex[o] = o.Enabled end
				o.Enabled = false
			end
		end
		for _, p in Players:GetPlayers() do paintCharBlack(p.Character) end
	else
		Lighting.GlobalShadows = savedL.Shadows ~= false
		Lighting.FogEnd = savedL.FogEnd or 100000
		if savedL.Ambient then Lighting.Ambient = savedL.Ambient end
		if savedL.OutdoorAmbient then Lighting.OutdoorAmbient = savedL.OutdoorAmbient end
		for o, parent in savedL do
			if typeof(o) == "Instance" and o:IsA("Sky") then o.Parent = parent end
		end
		pcall(function()
			local tr = workspace.Terrain
			tr.Decoration = savedL.Decor ~= false
			tr.WaterTransparency = savedL.Water or 0.3
			tr.WaterWaveSize = savedL.WaterWave or 0.15
			tr.WaterReflectance = savedL.WaterRef or 1
			tr.LocalTransparencyModifier = 0
		end)
		for p, t in savedParts do if p and p.Parent then p.LocalTransparencyModifier = t end end
		table.clear(savedParts)
		for o, v in savedTex do
			if o and o.Parent then
				if o:IsA("Decal") or o:IsA("Texture") then o.Transparency = v
				elseif o:IsA("Atmosphere") then o.Density = v
				else o.Enabled = v end
			end
		end
		table.clear(savedTex)
		for o, info in savedChars do
			if o and o.Parent then
				o.Color = info.c
				o.Material = info.m
				o.LocalTransparencyModifier = info.t
			end
		end
		table.clear(savedChars)
		table.clear(savedL)
	end
end

local pg = lp:WaitForChild("PlayerGui")
local gui = Instance.new("ScreenGui", pg)
gui.Name, gui.ResetOnSpawn = "SpectateTrackerGui", false
local hideList = {}

local function mkBox(size, pos)
	local f = Instance.new("Frame", gui)
	f.Size, f.Position, f.BackgroundColor3, f.BackgroundTransparency = size, pos, Color3.fromRGB(20, 22, 28), uiTrans
	f.BorderSizePixel = 0
	return f
end
local function mkBtn(txt, size, pos, parent, bg, hideable)
	local b = Instance.new("TextButton", parent)
	b.Text, b.Size, b.Position = txt, size, pos
	b.BackgroundColor3 = bg or Color3.fromRGB(44, 48, 58)
	b.BorderSizePixel = 0
	b.TextColor3, b.Font, b.TextSize = Color3.new(1, 1, 1), Enum.Font.GothamBold, 11
	if hideable ~= false then table.insert(hideList, b) end
	return b
end
local function mkLbl(size, pos, parent, col, textSz)
	local l = Instance.new("TextLabel", parent)
	l.Size, l.Position, l.BackgroundTransparency = size, pos, 1
	l.TextColor3, l.Font, l.TextSize, l.RichText = col or Color3.new(1, 1, 1), Enum.Font.GothamBold, textSz or 12, true
	l.TextTruncate = Enum.TextTruncate.AtEnd
	return l
end
local function mkSearch(pos, parent)
	local t = Instance.new("TextBox", parent)
	t.Size, t.Position = UDim2.fromOffset(179, 24), pos
	t.BackgroundColor3, t.TextColor3 = Color3.fromRGB(32, 35, 44), Color3.new(1, 1, 1)
	t.BorderSizePixel = 0
	t.PlaceholderText, t.Text = "Search player...", ""
	t.Font, t.TextSize = Enum.Font.Gotham, 11
	table.insert(hideList, t)
	return t
end
local function mkList(pos, size, parent)
	local sf = Instance.new("ScrollingFrame", parent)
	sf.Position, sf.Size = pos, size
	sf.BackgroundColor3, sf.BackgroundTransparency = Color3.fromRGB(14, 16, 20), 0.35
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 4
	sf.CanvasSize = UDim2.new(0, 0, 0, 0)
	local lay = Instance.new("UIListLayout", sf)
	lay.Padding = UDim.new(0, 3)
	table.insert(hideList, sf)
	return sf
end

-- Full-height Left Panel (Runner)
local leftF = mkBox(UDim2.new(0, 195, 1, -16), UDim2.new(0, 8, 0, 8))
local lCredit = mkLbl(UDim2.fromOffset(179, 14), UDim2.fromOffset(8, 4), leftF, Color3.fromRGB(150, 160, 180), 9)
lCredit.Text = "Made by Nearflake"
local rTitle = mkLbl(UDim2.fromOffset(179, 20), UDim2.fromOffset(8, 18), leftF, Color3.fromRGB(255, 105, 105))
local rInfo = mkLbl(UDim2.fromOffset(179, 42), UDim2.fromOffset(8, 38), leftF, Color3.fromRGB(235, 238, 245))
rInfo.TextWrapped = true
local rPrev = mkBtn("<", UDim2.fromOffset(30, 24), UDim2.fromOffset(8, 86), leftF)
local rView = mkBtn("View", UDim2.fromOffset(107, 24), UDim2.fromOffset(44, 86), leftF)
local rNext = mkBtn(">", UDim2.fromOffset(30, 24), UDim2.fromOffset(157, 86), leftF)
local highBtn = mkBtn("Highest $", UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 116), leftF, Color3.fromRGB(50, 120, 75))
local rHlBtn = mkBtn("Runner HL: ON", UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 146), leftF, Color3.fromRGB(160, 50, 50))
local isoBtn = mkBtn("Isolate Mode: OFF", UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 176), leftF, Color3.fromRGB(30, 30, 38))
local rSearch = mkSearch(UDim2.fromOffset(8, 206), leftF)
local rList = mkList(UDim2.fromOffset(8, 236), UDim2.new(0, 179, 1, -280), leftF)
local gameGuiBtn = mkBtn("Hide Game GUI", UDim2.fromOffset(179, 24), UDim2.new(0, 8, 1, -34), leftF, Color3.fromRGB(90, 60, 60))

-- Full-height Right Panel (Hunter)
local rightF = mkBox(UDim2.new(0, 195, 1, -16), UDim2.new(1, -203, 0, 8))
local rCredit = mkLbl(UDim2.fromOffset(179, 14), UDim2.fromOffset(8, 4), rightF, Color3.fromRGB(150, 160, 180), 9)
rCredit.Text = "Made by Nearflake"
local hTitle = mkLbl(UDim2.fromOffset(179, 20), UDim2.fromOffset(8, 18), rightF, Color3.fromRGB(100, 185, 255))
local hInfo = mkLbl(UDim2.fromOffset(179, 30), UDim2.fromOffset(8, 40), rightF, Color3.fromRGB(235, 238, 245))
local hPrev = mkBtn("<", UDim2.fromOffset(30, 24), UDim2.fromOffset(8, 76), rightF)
local hView = mkBtn("View Hunter", UDim2.fromOffset(107, 24), UDim2.fromOffset(44, 76), rightF)
local hNext = mkBtn(">", UDim2.fromOffset(30, 24), UDim2.fromOffset(157, 76), rightF)
local arrBtn = mkBtn("Arrow: ON", UDim2.fromOffset(86, 24), UDim2.fromOffset(8, 106), rightF, Color3.fromRGB(40, 130, 80))
local lineBtn = mkBtn("Line: ON", UDim2.fromOffset(87, 24), UDim2.fromOffset(100, 106), rightF, Color3.fromRGB(40, 130, 80))
local hHlBtn = mkBtn("Hunter HL: ON", UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 136), rightF, Color3.fromRGB(40, 100, 160))
local optBtn = mkBtn("Optimize: OFF", UDim2.fromOffset(179, 24), UDim2.fromOffset(8, 166), rightF, Color3.fromRGB(70, 50, 110))

-- Transparency Slider
local slLbl = mkLbl(UDim2.fromOffset(179, 14), UDim2.fromOffset(8, 195), rightF, Color3.fromRGB(200, 210, 225), 10)
slLbl.Text = "Transparency: 15%"
local slTrack = Instance.new("Frame", rightF)
slTrack.Size, slTrack.Position = UDim2.fromOffset(179, 10), UDim2.fromOffset(8, 211)
slTrack.BackgroundColor3, slTrack.BorderSizePixel = Color3.fromRGB(44, 48, 58), 0
local slFill = Instance.new("Frame", slTrack)
slFill.Size, slFill.BackgroundColor3, slFill.BorderSizePixel = UDim2.new(uiTrans, 0, 1, 0), Color3.fromRGB(80, 160, 255), 0
local draggingSlider = false
local function setAlphaFromX(xPos)
	local rel = math.clamp((xPos - slTrack.AbsolutePosition.X) / math.max(slTrack.AbsoluteSize.X, 1), 0, 1)
	uiTrans = rel
	slFill.Size = UDim2.new(rel, 0, 1, 0)
	leftF.BackgroundTransparency = rel
	rightF.BackgroundTransparency = rel
	slLbl.Text = string.format("Transparency: %d%%", math.floor(rel * 100))
end
slTrack.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = true
		setAlphaFromX(inp.Position.X)
	end
end)
UIS.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
		draggingSlider = false
	end
end)
UIS.InputChanged:Connect(function(inp)
	if draggingSlider and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
		setAlphaFromX(inp.Position.X)
	end
end)
table.insert(hideList, slLbl)
table.insert(hideList, slTrack)

local hSearch = mkSearch(UDim2.fromOffset(8, 228), rightF)
local hList = mkList(UDim2.fromOffset(8, 258), UDim2.new(0, 179, 1, -302), rightF)
local uiBtn = mkBtn("Hide Controls", UDim2.fromOffset(179, 24), UDim2.new(0, 8, 1, -34), rightF, Color3.fromRGB(90, 90, 100), false)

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
	if camMode == "hunter" and hunter.Character then cam.CameraSubject = hunter.Character:FindFirstChildOfClass("Humanoid") or getRoot(hunter.Character)
	elseif camMode == "runner" and runner.Character then cam.CameraSubject = runner.Character:FindFirstChildOfClass("Humanoid") or getRoot(runner.Character)
	elseif lp.Character then cam.CameraSubject = lp.Character:FindFirstChildOfClass("Humanoid") end
end

local function rebuildLists()
	parseB()
	local plrs = Players:GetPlayers()
	local rQ = string.lower(rSearch.Text or "")
	local hQ = string.lower(hSearch.Text or "")

	for _, c in rList:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end
	for _, c in hList:GetChildren() do if c:IsA("TextButton") then c:Destroy() end end

	local rSorted = table.clone(plrs)
	table.sort(rSorted, function(a, b)
		local ba = bounties[a.UserId] or bounties[a.Name] or 0
		local bb = bounties[b.UserId] or bounties[b.Name] or 0
		if ba ~= bb then return ba > bb end
		return string.lower(a.DisplayName) < string.lower(b.DisplayName)
	end)
	local rCount = 0
	for _, p in rSorted do
		local hay = string.lower((p.DisplayName or "") .. " " .. (p.Name or ""))
		if rQ == "" or string.find(hay, rQ, 1, true) then
			rCount += 1
			local bVal = bounties[p.UserId] or bounties[p.Name] or 0
			local btn = mkBtn(string.format("%s %s", p.DisplayName, fmt(bVal)), UDim2.fromOffset(170, 24), UDim2.new(), rList, (p == runner) and Color3.fromRGB(160, 50, 50) or Color3.fromRGB(36, 40, 48), false)
			btn.MouseButton1Click:Connect(function()
				local idx = table.find(Players:GetPlayers(), p)
				if idx then rIdx = idx; refresh(); rebuildLists() end
			end)
		end
	end
	rList.CanvasSize = UDim2.fromOffset(0, rCount * 27)

	local hSorted = table.clone(plrs)
	table.sort(hSorted, function(a, b) return string.lower(a.DisplayName) < string.lower(b.DisplayName) end)
	local hCount = 0
	for _, p in hSorted do
		local hay = string.lower((p.DisplayName or "") .. " " .. (p.Name or ""))
		if hQ == "" or string.find(hay, hQ, 1, true) then
			hCount += 1
			local btn = mkBtn(p.DisplayName, UDim2.fromOffset(170, 24), UDim2.new(), hList, (p == hunter) and Color3.fromRGB(40, 100, 160) or Color3.fromRGB(36, 40, 48), false)
			btn.MouseButton1Click:Connect(function()
				local idx = table.find(Players:GetPlayers(), p)
				if idx then hIdx = idx; refresh(); rebuildLists() end
			end)
		end
	end
	hList.CanvasSize = UDim2.fromOffset(0, hCount * 27)
end

local function selectHighest()
	parseB()
	local plrs = Players:GetPlayers()
	local bestIdx, bestVal = rIdx, -1
	for i, p in plrs do
		local v = bounties[p.UserId] or bounties[p.Name] or 0
		if v > bestVal then bestVal, bestIdx = v, i end
	end
	rIdx = bestIdx; refresh(); rebuildLists()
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

local function toggleOptBtn()
	toggleOpt()
	optBtn.Text = optOn and "Optimize: ON" or "Optimize: OFF"
	optBtn.BackgroundColor3 = optOn and Color3.fromRGB(160, 90, 30) or Color3.fromRGB(70, 50, 110)
end

local function toggleIsoBtn()
	toggleIsolate()
	isoBtn.Text = isolateOn and "Isolate Mode: ON" or "Isolate Mode: OFF"
	isoBtn.BackgroundColor3 = isolateOn and Color3.fromRGB(160, 90, 30) or Color3.fromRGB(30, 30, 38)
end

local function toggleUiBtn()
	uiHidden = not uiHidden
	uiBtn.Text = uiHidden and "Show Controls" or "Hide Controls"
	for _, b in hideList do b.Visible = not uiHidden end
end

hPrev.MouseButton1Click:Connect(function() hIdx -= 1; refresh(); rebuildLists() end)
hNext.MouseButton1Click:Connect(function() hIdx += 1; refresh(); rebuildLists() end)
rPrev.MouseButton1Click:Connect(function() rIdx -= 1; refresh(); rebuildLists() end)
rNext.MouseButton1Click:Connect(function() rIdx += 1; refresh(); rebuildLists() end)
highBtn.MouseButton1Click:Connect(selectHighest)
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
optBtn.MouseButton1Click:Connect(toggleOptBtn)
isoBtn.MouseButton1Click:Connect(toggleIsoBtn)
gameGuiBtn.MouseButton1Click:Connect(toggleGameGuis)
uiBtn.MouseButton1Click:Connect(toggleUiBtn)
rSearch:GetPropertyChangedSignal("Text"):Connect(rebuildLists)
hSearch:GetPropertyChangedSignal("Text"):Connect(rebuildLists)

Players.PlayerAdded:Connect(function() refresh(); rebuildLists() end)
Players.PlayerRemoving:Connect(function() task.defer(function() refresh(); rebuildLists() end) end)

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.Q then rIdx -= 1; refresh(); rebuildLists()
	elseif input.KeyCode == Enum.KeyCode.E then rIdx += 1; refresh(); rebuildLists()
	elseif input.KeyCode == Enum.KeyCode.Z then hIdx -= 1; refresh(); rebuildLists()
	elseif input.KeyCode == Enum.KeyCode.C then hIdx += 1; refresh(); rebuildLists()
	elseif input.KeyCode == Enum.KeyCode.F then selectHighest()
	elseif input.KeyCode == Enum.KeyCode.H then toggleUiBtn()
	elseif input.KeyCode == Enum.KeyCode.G then toggleGameGuis()
	elseif input.KeyCode == Enum.KeyCode.X then toggleIsoBtn()
	elseif input.KeyCode == Enum.KeyCode.O then toggleOptBtn() end
end)

Run.RenderStepped:Connect(function()
	parseB()
	local hR = hunter and getRoot(hunter.Character)
	local rR = runner and getRoot(runner.Character)
	local hH = hunter and hunter.Character and hunter.Character:FindFirstChildOfClass("Humanoid")
	local rH = runner and runner.Character and runner.Character:FindFirstChildOfClass("Humanoid")
	local distStr = (hR and rR) and (math.floor((rR.Position - hR.Position).Magnitude) .. "m") or "N/A"
	local bVal = runner and (bounties[runner.UserId] or bounties[runner.Name] or 0) or 0
	hInfo.Text = string.format("HP: %s | Dist: %s", hH and math.floor(hH.Health) or "?", distStr)
	rInfo.Text = string.format("<font color='#5FDC7D'>%s</font>\nHP: %s | Dist: %s", fmt(bVal), rH and math.floor(rH.Health) or "?", distStr)
	if arrowOn and hR and rR and (rR.Position - hR.Position).Magnitude > 1 then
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
end)

task.spawn(function()
	while task.wait(1.5) do
		rebuildLists()
		if isolateOn then
			for _, p in Players:GetPlayers() do paintCharBlack(p.Character) end
		end
	end
end)

refresh()
rebuildLists()
