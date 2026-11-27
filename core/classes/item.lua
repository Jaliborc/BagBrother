--[[
	An item slot button.
	All Rights Reserved
--]]

local ADDON, Addon = ...
local Item = Addon.Tipped:NewClass('Item', 'ItemButton', 'ContainerFrameItemButtonTemplate', true)
local Search = LibStub('ItemSearch-1.3')
local C = LibStub('C_Everywhere')

Item.UpdateSecondary = nop -- backwards support
Item.Backgrounds = {
	Addon.IsMainline and 'item/weapon/1_null',
	'interface/paperdoll/ui-backpack-emptyslot'
}


--[[ Construct ]]--

function Item:New(parent, bag, slot)
	local b = self:Super(Item):New(parent)
	b.bag, b.searched = bag, true
	b:SetID(slot)
	return b
end

function Item:Construct()
	local b = self:Super(Item):Construct()
	b:SetScript('OnEvent', nil)
	b:SetScript('OnShow', nil)

	if b.Cooldown then
		b.QuestBang = b.IconQuestTexture
	else
		local name = b:GetName()
		b.Cooldown, b.QuestBang = _G[name .. 'Cooldown'], _G[name .. 'IconQuestTexture']
	end

	b.UpdateTooltip = b.OnEnter
	b.FlashFind = b:CreateAnimationGroup()
	b.QuestBang:SetTexture(TEXTURE_ITEM_QUEST_BANG)
	b.BattlepayItemTexture:Hide()
	b.NewItemTexture:Hide()

	b.IconGlow = b:CreateTexture(nil, 'OVERLAY', nil, -1)
	b.IconGlow:SetTexture('Interface/Buttons/UI-ActionButton-Border')
	b.IconGlow:SetBlendMode('ADD')
	b.IconGlow:SetPoint('CENTER')
	b.IconGlow:SetSize(67, 67)

	b.LockedMarker = b:CreateTexture(nil, 'OVERLAY', nil, 1)
	b.LockedMarker:SetTexture(255353)
	b.LockedMarker:SetAllPoints(b)
	b.LockedMarker:Hide()

	b.BreakMarker = b:CreateTexture(nil, 'OVERLAY', nil, 2)
	b.BreakMarker:SetAtlas('perks-icon-rotate-left')
	b.BreakMarker:SetPoint('BOTTOMRIGHT', -2, 2)
	b.BreakMarker:SetSize(14, 14)
	b.BreakMarker:Hide()

	for i = 1, 3 do
		local fade = b.FlashFind:CreateAnimation('Alpha')
		fade:SetChildKey('flash')
		fade:SetOrder(i * 2)
		fade:SetDuration(.4)
		fade:SetFromAlpha(.1)
		fade:SetToAlpha(1)

		local fade = b.FlashFind:CreateAnimation('Alpha')
		fade:SetChildKey('flash')
		fade:SetOrder(i * 2 + 1)
		fade:SetDuration(.4)
		fade:SetFromAlpha(1)
		fade:SetToAlpha(.1)
	end

	return b
end

function Item:Bind(button) -- required for secure frames
	local list = rawget(self, '__bindList')
	if not list then
		list = {}
		self.__bindList = list

		local class = self
		while class do
			for k,v in pairs(class) do
				list[k] = list[k] or v
			end

			class = class:GetSuper()
		end
	end

	return Mixin(button, list)
end


--[[ Interaction ]]--

function Item:PostClick(button)
	if self.frame.editMode then
		PlaySound(823)

		if button == 'LeftButton' then
			local locked = GetOrCreateTableEntry(self:GetBagInfo(self:GetBag()), 'locked')
			locked[self:GetID()] = not locked[self:GetID()] or nil
			self:SendFrameSignal('EDIT_TOGGLED')
		else
			local breaks = self:GetProfile().breaks
			local hasBreak = GenerateClosure(tContains, breaks, self.index);
			(hasBreak() and tDeleteItem or tinsert)(breaks, self.index); sort(breaks)
			
			self:SendFrameSignal('FILTERS_CHANGED')
		end
	elseif Addon.sets.flashFind and self.hasItem and IsAltKeyDown() and button == 'LeftButton' then
		self:SendSignal('FLASH_ITEM', self.info.itemID)
		PlaySound(39517)
	end
end

function Item:OnEnter()
	if self:IsCached() or self.frame.editMode then
		self:AttachDummy()
	elseif self.hasItem then
		self:ShowTooltip()
	end
end

function Item:OnLeave()
	self:Super(Item):OnLeave()
	ResetCursor()
end


--[[ Update ]]--

function Item:Update(info)
	self.info = info or self:GetInfo()
	self.hasItem = self.info.itemID and true -- for blizzard template
	self.readable = self.info.isReadable -- for blizzard template
	self.searched = self:IsSearched()
	
	self:UpdateFocus()
	self:UpdateBorder()
	self:UpdateUpgradeIcon()
	self:UpdateEdit()
	self:UpdateSecondary()

	if self.hasItem and GameTooltip:IsOwned(self) then
		self:ShowTooltip()
	end

	SetItemButtonTexture(self, self.info.iconFileID or self.Backgrounds[Addon.sets.slotBackground])
	SetItemButtonCount(self, self.info.stackCount)
end

function Item:UpdateBorder()
	local id, link, quality = self.info.itemID, self.info.hyperlink, self.info.quality
	local quest, bang = self:GetQuestInfo()
	local searched = self.searched
	local r,g,b

	SetItemButtonQuality(self, quality, link, false, self.info.isBound)

	if id and searched then
		if Addon.sets.glowQuest and quest or bang then
			r,g,b = 1, .82, .2
		elseif Addon.sets.glowUnusable and Search:IsUnusable(id) then
			r,g,b = RED_FONT_COLOR.r, RED_FONT_COLOR.g, RED_FONT_COLOR.b
		elseif Addon.sets.glowSets and Search:BelongsToSet(id) then
	  		r,g,b = .2, 1, .8
		elseif Addon.sets.glowQuality and quality and quality > 1 then
			r,g,b = C.Item.GetItemQualityColor(quality)
		end

		if r then
			self.IconGlow:SetVertexColor(r,g,b, Addon.sets.glowAlpha)
			self.IconOverlay:SetVertexColor(r,g,b)
			self.IconBorder:SetVertexColor(r,g,b)
		end

		if link and Search:IsUncollected(id, link) then
			self.IconOverlay:SetAtlas('CosmeticIconFrame')
			self.IconOverlay:Show()
		end
	end

	if self.ProfessionQualityOverlay then
		self.ProfessionQualityOverlay:SetAlpha(searched and 1 or 0)
	end

	self:SetAlpha(searched and 1 or 0.3)
	self:SetDesaturated(not searched or self.info.isLocked)
	self.JunkIcon:SetShown(searched and Addon.sets.glowPoor and quality == 0 and not self.info.hasNoValue)
	self.QuestBang:SetShown(searched and bang)
	self.IconBorder:SetShown(r)
	self.IconGlow:SetShown(r)
end

function Item:SetDesaturated(gray)
	SetItemButtonDesaturated(self, gray)
end


--[[ Secondary Highlights ]]--

function Item:UpdateFocus()
	self:SetHighlightLocked(self:GetBag() == self.frame.focusedBag)
end

function Item:UpdateLocked()
	self.info = self:GetInfo()
	self:UpdateBorder()
end

function Item:UpdateSearch()
	local searched = self:IsSearched()
	if searched ~= self.searched then
		self.searched = searched
		self:UpdateBorder()
	end
end

function Item:UpdateUpgradeIcon()
	local isUpgrade = self:IsUpgrade()
	self.UpgradeIcon:SetShown(isUpgrade)

	if isUpgrade == nil then
		self:Delay(0.2, 'UpdateUpgradeIcon')
	end
end

function Item:UpdateEdit()
	local cache = self.frame.editMode and self:GetBagInfo(self:GetBag())
	self.BreakMarker:SetShown(self.frame.editMode and tContains(self:GetProfile().breaks, self.index))
	self.LockedMarker:SetShown(cache and cache.locked and cache.locked[self:GetID()])
end


--[[ Tooltip ]]--

function Item:ShowTooltip()
	if self:GetRight() then -- prevents bug in blizzard code
		(self:GetInventorySlot() and BankFrameItemButton_OnEnter or
			ContainerFrameItemButtonMixin and ContainerFrameItemButtonMixin.OnUpdate or ContainerFrameItemButton_OnEnter)(self)
	end
end

function Item:AttachDummy()
	self.Dummy:SetParent(self)
	self.Dummy:SetAllPoints()
	self.Dummy:Show()
end

do
	local function cachedTip(dummy)
		local parent = dummy:GetParent()
		local link = parent.info.hyperlink
		if link then
			GameTooltip:SetOwner(parent:GetTipAnchor())
			parent:LockHighlight()
			CursorUpdate(parent)

			if link:find('battlepet:') then
				local _, specie, level, quality, health, power, speed = strsplit(':', link)
				local name = link:match('%[(.-)%]')

				BattlePetToolTip_Show(tonumber(specie), level, tonumber(quality), health, power, speed, name)
			else
				GameTooltip:SetHyperlink(link)
				GameTooltip:Show()
			end
		end
	end

	Item.Dummy = CreateFrame('Button')
	Item.Dummy:SetScript('OnEnter', cachedTip)
	Item.Dummy:SetScript('OnShow', cachedTip)
	Item.Dummy:RegisterForClicks('anyUp')
	Item.Dummy:SetToplevel(true)

	Item.Dummy:SetScript('OnClick', function(dummy, button)
		local parent = dummy:GetParent()
		if not HandleModifiedItemClick(parent.info.hyperlink) then
			parent:PostClick(button)
		end
	end)
	
	Item.Dummy:SetScript('OnLeave', function(dummy)
		dummy:GetParent():UnlockHighlight()
		dummy:GetParent():OnLeave()
		dummy:Hide()
	end)
end


--[[ Properties ]]--

function Item:GetInfo()
	return self:GetItemInfo(self:GetSlot())
end

function Item:GetQuestInfo()
	return self.hasItem and Search:IsQuestItem(self.info.itemID)
end

function Item:IsSearched()
	return self.frame:SearchItem(Addon.canSearch and Addon.search, self:GetBag(), self:GetID(), self.info)
end

function Item:IsUpgrade()
	if self.info and self.info.hyperlink and C.AddOns.IsAddOnLoaded('Pawn') then
		return PawnShouldItemLinkHaveUpgradeArrow(self.info.hyperlink)
	end
	return false
end

function Item:GetInventorySlot()
	local api = self.bag == BANK_CONTAINER and BankButtonIDToInvSlotID or
				self.bag == REAGENTBANK_CONTAINER and ReagentBankButtonIDToInvSlotID or
				self.bag == -2 and KeyRingButtonIDToInvSlotID
	return api and api(self:GetID())
end

function Item:GetSlot()
	return self:GetBag(), self:GetID()
end

function Item:GetBag()
	return self.bag
end
