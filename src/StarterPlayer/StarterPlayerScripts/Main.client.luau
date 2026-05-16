local Players = game:GetService("Players")

-- local AfterImages = require(script.Parent.AfterImages)
local Sandevistan = require(script.Parent.Sandevistan)
-- local WorldAfterImages = require(script.Parent.WorldAfterImages)

local localPlayer = Players.LocalPlayer

localPlayer.CharacterAdded:Connect(function(character)  
    task.wait(1)
    -- AfterImages(character, 20, 0.2, 1, Color3.fromRGB(255, 0, 0))
    -- WorldAfterImages(character, 20, 0.2, 1, Color3.fromRGB(150, 0, 0))
    Sandevistan(character)
end)