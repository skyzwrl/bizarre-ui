local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PoolManager = require(Shared.Framework:WaitForChild("PoolManager"))
local StandStorageConfig = require(Shared.Config:WaitForChild("StandStorageConfig"))
local StandData = require(Shared.Modules:WaitForChild("StandData"))

local AppBase = require(script.Parent.AppBase)
local UIValidator = require(script.Parent.Parent.Controllers:WaitForChild("UIValidator"))

local InventoryApp = {}
InventoryApp.__index = InventoryApp
setmetatable(InventoryApp, AppBase)

InventoryApp.Declaration = {
	Name = "Inventory",
	RootName = "InventoryHolder",
	Layer = "Menu",
	Lazy = true,
	StartsOpen = false,
	CanStack = false,
	ClosesOnEscape = true,
	BlocksMovement = true,
}

local CATEGORY_BY_BUTTON = {
	StandsButton = "Stands",
	AbilitiesButton = "Abilities",
	AccessoriesButton = "Accessories",
	SkinsButton = "Skins",
}

local function sortedButtons(container)
	local buttons = {}
	if not container then
		return buttons
	end

	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("GuiButton") then
			table.insert(buttons, child)
		end
	end

	table.sort(buttons, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then
			return a.LayoutOrder < b.LayoutOrder
		end
		return a.Name < b.Name
	end)

	return buttons
end

local function prettifyStandName(standName)
	return (standName:gsub("(%l)(%u)", "%1 %2"))
end

local function setFirstText(root, labelName, text)
	local label = root and root:FindFirstChild(labelName, true)
	if label and label:IsA("TextLabel") then
		label.Text = text or ""
	end
end

local function setSelectedLayer(root, selected)
	local selectedLayer = root and root:FindFirstChild("SelectedLayer", true)
	if selectedLayer and selectedLayer:IsA("GuiObject") then
		selectedLayer.Visible = selected == true
	end
end

local function setButtonTitle(button, text)
	if not button then
		return
	end

	for _, descendant in ipairs(button:GetDescendants()) do
		if descendant:IsA("TextLabel") and descendant.Name == "Title" then
			descendant.Text = text or ""
		end
	end
end

local function getStandSkins(standName)
	local config = StandData.Get(standName)
	local skins = {}

	for index, skin in ipairs(config and config.Skins or {}) do
		if type(skin) == "table" then
			local skinName = skin.Name or skin.Id or ("Skin" .. index)
			table.insert(skins, {
				Id = tostring(skin.Id or skinName),
				Name = tostring(skinName),
				DisplayName = skin.DisplayName or prettifyStandName(tostring(skinName)),
			})
		elseif type(skin) == "string" then
			table.insert(skins, {
				Id = skin,
				Name = skin,
				DisplayName = prettifyStandName(skin),
			})
		end
	end

	return skins
end

local function getStandDisplayData(record)
	if not record or type(record.Name) ~= "string" or record.Name == "" then
		return nil
	end

	local config = StandData.Get(record.Name)
	local displayName = config and (config.DisplayName or config.Name) or record.Name
	displayName = prettifyStandName(displayName)

	return {
		Id = record.Id,
		Name = record.Name,
		Source = record.Source,
		Skin = record.Skin or "",
		DisplayName = displayName,
		Rarity = config and config.Rarity or "Common",
		Description = config and config.Description or "Stand stored in your collection.",
		Skins = getStandSkins(record.Name),
	}
end

function InventoryApp.new()
	local self = AppBase.new(InventoryApp.Declaration)
	setmetatable(self, InventoryApp)

	self.Controller = nil
	self.Storage = {
		EquippedStand = "",
		UnlockedSlots = StandStorageConfig.DefaultUnlockedSlots,
		MaxSlots = StandStorageConfig.MaxSlots,
		Stands = {},
	}
	self.SelectedStand = nil
	self.SelectedCategory = "Stands"
	self.Slots = {}
	self.SlotData = {}
	self.SkinSlots = {}
	self.SkinSlotData = {}
	self.CategoryButtons = {}
	self.PrimaryActionButton = nil
	self.SkinsButton = nil
	self.SkinsVisible = false

	return self
end

function InventoryApp:Init(context)
	AppBase.Init(self, context)

	self.InventoryFrame = UIValidator.RequireIsA(self.Name, self.Root, { "Inventory" }, "GuiObject")
	self.DetailRoot = UIValidator.RequireIsA(self.Name, self.InventoryFrame, { "Content", "MainHolder", "SideTab" }, "GuiObject")
	self.SkinsRoot = UIValidator.RequireIsA(self.Name, self.Root, { "SideTab" }, "GuiObject")
	self.Controller = PoolManager:GetClass("InventoryController")

	self:BindCloseButtons(context)
	self:BindCategoryButtons()
	self:BindStandSlots()
	self:BindSkinSlots()
	self:BindDetailButtons()
	self:HideSkins()
	self:SetCategory(self.SelectedCategory)
	self:RefreshFromController()
end

function InventoryApp:GetController()
	if not self.Controller then
		self.Controller = PoolManager:GetClass("InventoryController")
	end
	return self.Controller
end

function InventoryApp:GetHotbarController()
	return PoolManager:GetClass("HotbarController")
end

function InventoryApp:Open(params)
	self:RefreshFromController()
	AppBase.Open(self, params)

	local hotbar = self:GetHotbarController()
	if hotbar and hotbar.SetRearrange then
		hotbar:SetRearrange(true)
	end
end

function InventoryApp:Close(reason)
	self:HideSkins()
	AppBase.Close(self, reason)

	local hotbar = self:GetHotbarController()
	if hotbar and hotbar.SetRearrange then
		hotbar:SetRearrange(false)
	end
end

function InventoryApp:BindCloseButtons(context)
	local inventoryClose = self.InventoryFrame and self.InventoryFrame:FindFirstChild("CloseButton", true)
	if inventoryClose and inventoryClose:IsA("GuiButton") then
		self._trove:Add("InventoryCloseButton", inventoryClose.Activated:Connect(function()
			context.UIService:Close("Inventory", "CloseButton")
		end))
	end

	local skinsClose = self.SkinsRoot and self.SkinsRoot:FindFirstChild("CloseButton", true)
	if skinsClose and skinsClose:IsA("GuiButton") then
		self._trove:Add("SkinsCloseButton", skinsClose.Activated:Connect(function()
			self:HideSkins()
		end))
	end
end

function InventoryApp:BindCategoryButtons()
	local categoriesScroller = UIValidator.RequireIsA(self.Name, self.InventoryFrame, {
		"Content",
		"TopHolder",
		"Categories",
		"Scroller",
	}, "ScrollingFrame")

	for _, button in ipairs(sortedButtons(categoriesScroller)) do
		local category = CATEGORY_BY_BUTTON[button.Name]
		if category then
			self.CategoryButtons[category] = button
			self._trove:Add("Category" .. category, button.Activated:Connect(function()
				if category == "Skins" then
					self:TryOpenSkinsTab()
				else
					self:SetCategory(category)
				end
			end))
		end
	end
end

function InventoryApp:BindStandSlots()
	local slotsRoot = UIValidator.RequireIsA(self.Name, self.InventoryFrame, {
		"Content",
		"MainHolder",
		"SLots",
	}, "GuiObject")
	local miniSlots = slotsRoot and UIValidator.RequireIsA(self.Name, slotsRoot, { "MiniSlots" }, "ScrollingFrame")
	local bigSlots = slotsRoot and UIValidator.RequireIsA(self.Name, slotsRoot, { "BigSlots" }, "ScrollingFrame")

	if miniSlots and miniSlots:IsA("GuiObject") then
		miniSlots.Visible = false
	end
	if bigSlots and bigSlots:IsA("GuiObject") then
		bigSlots.Visible = true
	end

	for _, button in ipairs(sortedButtons(bigSlots)) do
		self:AddStandSlot(button)
	end
end

function InventoryApp:AddStandSlot(button)
	local index = #self.Slots + 1
	self.Slots[index] = button
	self._trove:Add("StandSlot" .. index, button.Activated:Connect(function()
		self:ToggleStandSelection(self.SlotData[index])
	end))
end

function InventoryApp:BindSkinSlots()
	local scroller = UIValidator.RequireIsA(self.Name, self.SkinsRoot, {
		"Content",
		"MainHolder",
		"Scroller",
	}, "ScrollingFrame")

	for _, button in ipairs(sortedButtons(scroller)) do
		local index = #self.SkinSlots + 1
		self.SkinSlots[index] = button
		self._trove:Add("SkinSlot" .. index, button.Activated:Connect(function()
			self:SelectSkin(self.SkinSlotData[index])
		end))
	end
end

function InventoryApp:BindDetailButtons()
	local equipButton = self.DetailRoot and self.DetailRoot:FindFirstChild("EquipButton", true)
	if equipButton and equipButton:IsA("GuiButton") then
		self.PrimaryActionButton = equipButton
		self._trove:Add("EquipStandButton", equipButton.Activated:Connect(function()
			self:HandlePrimaryAction()
		end))
	end

	local skinsButton = self.DetailRoot and self.DetailRoot:FindFirstChild("SkinsButton", true)
	if skinsButton and skinsButton:IsA("GuiButton") then
		self.SkinsButton = skinsButton
		self._trove:Add("OpenSkinsButton", skinsButton.Activated:Connect(function()
			self:TryOpenSkinsTab()
		end))
	end

	self:UpdateActionButtons()
end

function InventoryApp:SetCategory(category)
	self.SelectedCategory = category

	for categoryName, button in self.CategoryButtons do
		local selected = categoryName == category
		local selectedFrame = button:FindFirstChild("Selected")
		local notSelectedFrame = button:FindFirstChild("NotSelected")

		if selectedFrame then
			selectedFrame.Visible = selected
		end

		if notSelectedFrame then
			notSelectedFrame.Visible = not selected
		end
	end

	self:RenderStands()
end

function InventoryApp:RefreshFromController()
	local controller = self:GetController()
	if not controller or not controller.GetStandStorage then
		self:UpdateStandStorage({ EquippedStand = "", Stands = {} })
		return
	end

	self:UpdateStandStorage(controller:GetStandStorage())
end

function InventoryApp:Update(storage)
	self:UpdateStandStorage(storage)
end

function InventoryApp:UpdateStandStorage(storage)
	storage = storage or {}
	local maxSlots = tonumber(storage.MaxSlots) or StandStorageConfig.MaxSlots
	maxSlots = math.clamp(math.floor(maxSlots), 1, StandStorageConfig.MaxSlots)

	local unlockedSlots = StandStorageConfig.NormalizeUnlockedSlots(storage.UnlockedSlots)
	unlockedSlots = math.clamp(unlockedSlots, 1, maxSlots)

	self.Storage = {
		EquippedStand = storage.EquippedStand or "",
		UnlockedSlots = unlockedSlots,
		MaxSlots = maxSlots,
		Stands = storage.Stands or {},
	}
	self:RenderStands()
end

function InventoryApp:GetStandRows()
	local rows = {}

	if self.Storage.EquippedStand and self.Storage.EquippedStand ~= "" then
		table.insert(rows, getStandDisplayData({
			Id = "__equipped",
			Name = self.Storage.EquippedStand,
			Source = "Equipped",
			Skin = "",
		}))
	end

	for _, entry in ipairs(self.Storage.Stands or {}) do
		table.insert(rows, getStandDisplayData({
			Id = entry.Id,
			Name = entry.Name,
			Source = "Stored",
			Skin = entry.Skin or "",
		}))
	end

	local cleanRows = {}
	for _, row in ipairs(rows) do
		if row then
			table.insert(cleanRows, row)
		end
	end

	return cleanRows
end

function InventoryApp:GetSlotRows()
	local standRows = self:GetStandRows()
	local slotRows = {}
	local maxSlots = self.Storage.MaxSlots or StandStorageConfig.MaxSlots
	local unlockedSlots = self.Storage.UnlockedSlots or StandStorageConfig.DefaultUnlockedSlots

	maxSlots = math.min(maxSlots, #self.Slots)

	for slotIndex = 1, maxSlots do
		if slotIndex <= unlockedSlots then
			local stand = standRows[slotIndex]
			if stand then
				stand.SlotIndex = slotIndex
				table.insert(slotRows, stand)
			else
				table.insert(slotRows, {
					Id = "__empty_" .. slotIndex,
					Source = "Empty",
					DisplayName = "Empty Slot",
					Rarity = "Available Slot",
					Description = "Store a stand here.",
					Empty = true,
					Skins = {},
				})
			end
		else
			table.insert(slotRows, {
				Id = "__locked_" .. slotIndex,
				Source = "Locked",
				DisplayName = "Locked Slot",
				Rarity = "Locked",
				Description = "This stand storage slot is locked.",
				Locked = true,
				Skins = {},
			})
		end
	end

	return slotRows
end

function InventoryApp:RenderStands()
	local rows = if self.SelectedCategory == "Stands" then self:GetSlotRows() else {}
	local selectedId = self.SelectedStand and self.SelectedStand.Id
	local nextSelection = nil

	for index, button in ipairs(self.Slots) do
		local stand = rows[index]
		self.SlotData[index] = stand
		self:RenderStandSlot(button, stand)

		if stand and not stand.Empty and not stand.Locked and stand.Id == selectedId then
			nextSelection = stand
		end
	end

	self:SelectStand(nextSelection, false)
end

function InventoryApp:ToggleStandSelection(stand)
	if not stand or stand.Empty or stand.Locked then
		return
	end

	if self.SelectedStand and self.SelectedStand.Id == stand.Id then
		self:SelectStand(nil, false)
		return
	end

	self:SelectStand(stand, false)
end

function InventoryApp:RenderStandSlot(button, stand)
	button.Visible = stand ~= nil
	setSelectedLayer(button, self.SelectedStand and stand and not stand.Empty and not stand.Locked and self.SelectedStand.Id == stand.Id)

	local lockIcon = button:FindFirstChild("LockIcon", true)
	if lockIcon and lockIcon:IsA("GuiObject") then
		lockIcon.Visible = stand and stand.Locked == true
	end

	if not stand then
		setFirstText(button, "ItemName", "")
		setFirstText(button, "Price", "")
		return
	end

	if stand.Locked then
		setFirstText(button, "ItemName", "")
		setFirstText(button, "Price", StandStorageConfig.GetLockedSlotPriceText())
		return
	end

	if stand.Empty then
		setFirstText(button, "ItemName", "")
		setFirstText(button, "Price", "")
		return
	end

	setFirstText(button, "ItemName", stand.DisplayName)
	setFirstText(button, "Price", "")
end

function InventoryApp:SelectStand(stand, openSkins)
	self.SelectedStand = stand

	for index, button in ipairs(self.Slots) do
		setSelectedLayer(button, self.SlotData[index] and stand and self.SlotData[index].Id == stand.Id)
	end

	if not self.DetailRoot then
		return
	end

	if not stand then
		setFirstText(self.DetailRoot, "ItemName", "")
		setFirstText(self.DetailRoot, "Rarity", "")
		setFirstText(self.DetailRoot, "Description", "")
		self:HideSkins()
		self:UpdateActionButtons()
		return
	end

	setFirstText(self.DetailRoot, "ItemName", stand.DisplayName)
	setFirstText(self.DetailRoot, "Rarity", stand.Rarity)
	setFirstText(self.DetailRoot, "Description", stand.Description)
	self:UpdateActionButtons()

	if openSkins or self.SkinsVisible then
		self:TryOpenSkinsTab()
	end
end

function InventoryApp:UpdateActionButtons()
	if self.PrimaryActionButton then
		self.PrimaryActionButton.Visible = self.SelectedStand ~= nil
		if self.SelectedStand and self.SelectedStand.Source == "Equipped" then
			setButtonTitle(self.PrimaryActionButton, "Unequip")
		else
			setButtonTitle(self.PrimaryActionButton, "Equip")
		end
	end

	if self.SkinsButton then
		self.SkinsButton.Visible = true
	end
end

function InventoryApp:HandlePrimaryAction()
	local controller = self:GetController()
	if not controller or not self.SelectedStand then
		return
	end

	local actionSent = false
	if self.SelectedStand.Source == "Equipped" then
		controller:StoreEquippedStand()
		actionSent = true
	elseif self.SelectedStand.Source == "Stored" then
		controller:EquipStoredStand(self.SelectedStand.Id)
		actionSent = true
	end

	if actionSent then
		self:SelectStand(nil, false)
	end
end

function InventoryApp:TryOpenSkinsTab()
	self:OpenSkinsForStand(self.SelectedStand)
	return self.SkinsRoot ~= nil
end

function InventoryApp:OpenSkinsForStand(stand)
	if not self.SkinsRoot then
		return
	end

	self.SkinsVisible = true
	self.SkinsRoot.Visible = true
	self:RenderSkins(stand)
end

function InventoryApp:HideSkins()
	self.SkinsVisible = false
	if self.SkinsRoot then
		self.SkinsRoot.Visible = false
	end
end

function InventoryApp:RenderSkins(stand)
	local skins = stand and stand.Skins or {}

	for index, button in ipairs(self.SkinSlots) do
		local skin = skins[index]
		self.SkinSlotData[index] = skin
		button.Visible = skin ~= nil
		setSelectedLayer(button, skin and stand and stand.Skin ~= "" and skin.Id == stand.Skin)

		if skin then
			setFirstText(button, "ItemName", skin.DisplayName)
		else
			setFirstText(button, "ItemName", "")
		end
	end
end

function InventoryApp:SelectSkin(_skin)
end

return InventoryApp
