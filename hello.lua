local lp = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui", lp:WaitForChild("PlayerGui"))

local box = Instance.new("Frame", gui)
box.Size = UDim2.fromOffset(200, 200)
box.Position = UDim2.new(0.5, -100, 0.5, -100)
box.BackgroundColor3 = Color3.new(0, 0, 0)
