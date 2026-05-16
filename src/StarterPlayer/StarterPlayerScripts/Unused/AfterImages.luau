local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local createNextOrder = require(ReplicatedStorage.Shared.Utils.createNextOrder)

local createOrder = createNextOrder()

local Player = Players.LocalPlayer
local PlayerGui = Player.PlayerGui



local ViewportUi = Instance.new("ScreenGui")
ViewportUi.Name = "ViewportUI"
ViewportUi.ResetOnSpawn = false
ViewportUi.IgnoreGuiInset = true
ViewportUi.Parent = PlayerGui

local TemplateViewportFrame = Instance.new("ViewportFrame")
TemplateViewportFrame.Name = "TemplateViewportFrame"
TemplateViewportFrame.Size = UDim2.new(1, 0, 1, 0)
TemplateViewportFrame.AnchorPoint = Vector2.new(0.5, 0.5)
TemplateViewportFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
TemplateViewportFrame.BackgroundTransparency = 1
TemplateViewportFrame.Visible = false
TemplateViewportFrame.CurrentCamera = workspace.CurrentCamera

TemplateViewportFrame.Parent = ViewportUi

--- Clones an instance.
-- @param instance object to clone
-- @return ViewportFrame frame containing the clone 
local function cloneInstance(instance: Instance): ViewportFrame
	local clonedInstance = instance:Clone()
	local viewportFrame = TemplateViewportFrame:Clone()
	
	viewportFrame.CurrentCamera = workspace.CurrentCamera
	viewportFrame.Name = "AfterImageFrame"
	viewportFrame.Visible = true
	
	viewportFrame.ZIndex = -createOrder()
	viewportFrame.Parent = ViewportUi
	clonedInstance.Parent = viewportFrame
	
	return viewportFrame
end

--- Activates afterimages for a time.
-- Repeatedly clones instance and renders it through a ViewportFrame.
-- @param instance object to clone
-- @param activeTime time to do afterimages for
-- @param timeBetweenImages time waited before creating afterimages
-- @param transparency base transparency of the afterimages
-- @param fadeInTime time the afterimages take to get to their base transparency
-- @param timeBeforeFadeOut time before afterimages start fading out
-- @param fadeOutTime time it takes for afterimages to fade out
-- @param imageColor color of the afterimages (255, 255, 255 by default)
-- @return nil
return function(
	instance: Instance, 
	activeTime: number, 
	timeBetweenImages: number, 
	transparency: number, 
	imageColor: Color3?
)
	local archivable = instance.Archivable
	
	-- Make sure object is archivable
	if not archivable then
		instance.Archivable = true
	end
	
	local doAfterImages = true
	
	local color = imageColor or Color3.fromRGB(255, 255, 255)
	task.spawn(function()
		while doAfterImages do
			local clonedInstance = cloneInstance(instance)
			-- clonedInstance.Parent = workspace
			
			if imageColor ~= nil then
				clonedInstance.ImageColor3 = color
				clonedInstance.LightColor = color
			end
			
			task.spawn(function()
				clonedInstance.ImageTransparency = 0
				
				task.wait(3)
				
				TweenService:Create(clonedInstance, TweenInfo.new(0.5), {
					ImageTransparency = 1
				}):Play()
				Debris:AddItem(clonedInstance, 0.5)
			end)
			
			task.wait(timeBetweenImages)
		end
	end)
	
	task.wait(activeTime)
	
	doAfterImages = false
	
	instance.Archivable = archivable
end
