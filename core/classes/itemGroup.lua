--[[
	A frame that organizes item buttons in a grid and manages updating them.
	All Rights Reserved
--]]

local ADDON, Addon = ...
local Items = Addon.Parented:NewClass('ItemGroup', 'Frame')


--[[ Construct ]]--

function Items:New(parent, bags)
	local f = self:Super(Items):New(parent)
	f.buttons, f.byBag = {}, {}
	f.bags = {}

	for i, bag in ipairs(bags) do
		f.bags[i] = CreateFrame('Frame', nil, f)
		f.bags[i]:SetID(tonumber(bag) or 1)
		f.bags[i].id = bag
		f.bags[i].frame = f.frame
		f.byBag[bag] = {}
	end

	f:SetScript('OnHide', f.UnregisterAll)
	f:SetSize(1,1)
	f:Show()
	return f
end

function Items:OnShow()
	self:RegisterEvents()
	self:Layout()
end


--[[ Events ]]--

function Items:RegisterEvents()
	self:UnregisterAll()
	self:RegisterSignal('UPDATE_ALL', 'Layout')
	self:RegisterSignal('RULES_CHANGED', 'Layout')
	self:RegisterFrameSignal('OWNER_CHANGED', 'OnShow')
	self:RegisterFrameSignal('FILTERS_CHANGED', 'Layout')
	self:RegisterFrameSignal('FOCUS_BAG', 'ForAll', 'UpdateFocus')
	self:RegisterFrameSignal('EDIT_TOGGLED', 'ForAll', 'UpdateEdit')
	self:RegisterSignal('SEARCH_TOGGLED', 'ForAll', 'UpdateSearch')
	self:RegisterSignal('SEARCH_CHANGED', 'ForAll', 'UpdateSearch')
	self:RegisterEvent('GET_ITEM_INFO_RECEIVED')
	self:RegisterSignal('FLASH_ITEM')

	if not self:IsCached() then
		self:RegisterEvent('UNIT_INVENTORY_CHANGED', 'ForAll', 'UpdateUpgradeIcon')

		if C_SpecializationInfo then
			self:RegisterEvent('PLAYER_SPECIALIZATION_CHANGED', 'ForAll', 'UpdateUpgradeIcon')
		end
		if C_EquipmentSet then
			self:RegisterEvent('EQUIPMENT_SETS_CHANGED', 'ForAll', 'UpdateBorder')
		end
	end
end

function Items:GET_ITEM_INFO_RECEIVED(itemID)
	for i, button in ipairs(self.buttons) do
		if button.info.itemID == itemID then
			button:Update()
		end
	end
end

function Items:FLASH_ITEM(itemID)
	for i, button in ipairs(self.buttons) do
		button.FlashFind:Stop()
		if button.info.itemID == itemID then
			button.FlashFind:Play()
		end
	end
end


--[[ Management ]]--

function Items:Update()
	if self:IsDynamic() then
		self:Layout()
	else
		self:ForAll('Update')
	end
end

function Items:Layout()
	self:ForAll('Hide')
	wipe(self.buttons)

	-- Group slots
	local profile = self:GetProfile()
	local breaks, bagBreak, reverseBags, reverseSlots = profile.breaks, profile.bagBreak, profile.reverseBags, profile.reverseSlots
	local group = 0

	for k = reverseBags and #self.bags or 1, reverseBags and 1 or #self.bags, reverseBags and -1 or 1 do
		local proxy = self.bags[k]
		local bag = proxy.id
		local numSlots = self:NumSlots(bag)

		if numSlots > 0 and self:IsShowingBag(bag) then
			local family = self:GetBagFamily(bag)
			local slots = self.byBag[bag]

			local split = bagBreak == 2 or family ~= group and (bagBreak == 1.5 or bagBreak == 1 and family * group <= 0)
			if split and #self.buttons > breaks[#breaks] then
				tinsert(breaks, #self.buttons)
			end

			for slot = reverseSlots and numSlots or 1, reverseSlots and 1 or numSlots, reverseSlots and -1 or 1 do
				local info = self:GetItemInfo(bag, slot)

				if self:IsShowingItem(bag, slot, info, family) then
					local button = slots[slot] or self.Button(proxy, bag, slot)
					button:Update(info)
					button:Show()

					slots[slot] = button
					tinsert(self.buttons, button)
				end
			end

			group = family
		end
	end

	-- Layout items
	local columns, scale, size, transposed = self:LayoutTraits(breaks)
	local breakpoint = breaks[2] or #self.buttons
	local stage, x,y = 2, 0,0

	for i, button in ipairs(self.buttons) do
		if i > breakpoint then
			stage = stage + 1
			breakpoint = breaks[stage] or #self.buttons
			x, y = 0, y + profile.breakSpace
		elseif x == columns then
			x, y = 0, y + 1
		end

		button:SetPoint('TOPLEFT', self, 'TOPLEFT', size * (transposed and y or x), -size * (transposed and x or y))
		button:SetScale(scale)
		button.index = i

		x = x + 1
	end

	-- Resize grid
	local width, height = max(columns * size * scale, 1), max((y+1) * size * scale, 1)
	self:SetSize(self.Transposed and height or width, self.Transposed and width or height)
end

function Items:ForAll(method)
	for i, button in ipairs(self.buttons) do
		button[method](button)
	end
end

function Items:ForBag(bag, method)
	for slot, button in pairs(self.byBag[bag] or Addon.None) do
		if button:IsShown() then
			button[method](button)
		end
	end
end

function Items:IsDynamic()
	for set, rule in pairs(self.frame.rules) do
		if self.frame.profile[set] and not rule.data.static then
			return true
		end
	end
end