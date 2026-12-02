--[[
	A grid specialized for container items.
	All Rights Reserved
--]]

local ADDON, Addon = ...
local Items = Addon.ItemGroup:NewClass('ContainerGroup')
Items.Button = Addon.ContainerItem

function Items:RegisterEvents()
	self:Super(Items):RegisterEvents()

	if not self:IsCached() then
		self:RegisterEvent('ITEM_LOCK_CHANGED')
		self:RegisterEvent('UNIT_QUEST_LOG_CHANGED')
		self:RegisterSignal('BAGS_UPDATED')

		self:RegisterEvent('BAG_UPDATE_COOLDOWN', 'ForAll', 'UpdateCooldown')
		self:RegisterEvent('BAG_NEW_ITEMS_UPDATED', 'ForAll', 'UpdateBorder')
		self:RegisterEvent('QUEST_ACCEPTED', 'ForAll', 'UpdateBorder')
	end
end

function Items:ShouldBagBreak(a, b)
	local mode = self:GetProfile().bagBreak
	if mode == 1 then
		return a~=b and a*b <= 0
	elseif mode == 1.5 then
		if a ~= b then
			if a <= 0 or b <= 0 or a == 9 or b == 9 then
				return true
			end
			return (a <= 2) ~= (b <= 2) or (a <= 4) ~= (b <= 4)
		end
	end
	return mode == 2
end

function Items:BAGS_UPDATED(queue)
	local dynamic = self:IsDynamic()
	for i, bag in ipairs(self.bags) do
		local updated = queue[bag.id]
		if updated or dynamic and updated ~= nil then
			return self:Layout()
		end
	end

	for bag in pairs(queue) do
		self:ForBag(bag, 'Update')
	end
end

function Items:ITEM_LOCK_CHANGED(bag, slot)
	local bag = self.byBag[bag]
	local slot = bag and bag[slot]
	if slot then
		slot:UpdateLocked()
	end
end

function Items:UNIT_QUEST_LOG_CHANGED(unit)
	if unit == 'player' then
		self:ForAll('UpdateBorder')
	end
end
