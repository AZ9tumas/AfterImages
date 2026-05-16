local Debris = game:GetService("Debris")

local afterImagesFolder = Instance.new("Folder")
afterImagesFolder.Name = "AfterImages"
afterImagesFolder.Parent = workspace

--- Activates afterimages for a time.
-- Repeatedly clones instance and renders it through a ViewportFrame.
-- @param instance object to clone
-- @param activeTime time to do afterimages for
-- @param timeBetweenImages time waited before creating afterimages
-- @param transparency base transparency of the afterimages
return function(
	instance: Instance, 
	activeTime: number, 
	timeBetweenImages: number, 
	transparency: number,
	newColor: Color3?
)
	instance.Archivable = true
	
	local doAfterImages = true
	
	local color = newColor or Color3.fromRGB(255, 255, 255):Lerp(Color3.new(0, 0, 0), 0.5)
	task.spawn(function()
		while doAfterImages do
			local clonedInstance = instance:Clone()
			local humanoid = clonedInstance:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid:Destroy()
			end
			-- clonedInstance.Parent = workspace

			local transparencies = {} :: { [BasePart]: number }
			for _, child in ipairs(clonedInstance:GetDescendants()) do
				if child:IsA("Script") or child:IsA("LocalScript") then
					child:Destroy()
					continue
				end

				if child:IsA("BasePart") then
					transparencies[child] = child.Transparency

					child.CanCollide = false
					child.CanQuery = false
					child.CanTouch = false
					child.CastShadow = false
					child.Anchored = true
					child.Material = Enum.Material.Neon
					child.Color = color

				end

				if child:IsA("Decal") then
					child:Destroy()
				elseif child:IsA("MeshPart") then
					child.TextureID = ""
				end
			end
			clonedInstance.Archivable = false
			clonedInstance.Parent = afterImagesFolder
			
			task.spawn(function()
				task.wait(3)
				
				-- local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Circular, Enum.EasingDirection.Out)
				-- for part, transparency in pairs(transparencies) do
				-- 	TweenService:Create(part, tweenInfo, { 
				-- 		Transparency = 1 
				-- 	}):Play()
				-- end
				Debris:AddItem(clonedInstance, 0.5)
			end)
			
			task.wait(timeBetweenImages)
		end
	end)
	
	task.wait(activeTime)
	doAfterImages = false
end
