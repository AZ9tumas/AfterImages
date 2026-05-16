local Players = game:GetService("Players")

local CollisionGroup = require(script.Parent.CollisionGroup)
CollisionGroup.createGroup("Character", false)


Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		CollisionGroup.setGroupOfCharacter(character, "Character")
	end)
end)