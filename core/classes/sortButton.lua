--[[
	A style agnostic item sorting button.
	All Rights Reserved
--]]

local ADDON, Addon = ...
local SortButton = Addon.Tipped:NewClass('SortButton', 'CheckButton', true)

local L = LibStub('AceLocale-3.0'):GetLocale(ADDON)
local Sushi = LibStub('Sushi-3.2')
local C = LibStub('C_Everywhere')

local function DelayedToggle(menu, get, set)
	local start = C.Container[get]()

	C.Container[set](not start)
	C.Timer.NewTicker(0.1, function(timer)
		if C.Container[get]() ~= start then
			pcall(menu.ReinitializeAll, menu)
			timer:Cancel()
		end
	end, 20)
end


--[[ Construct ]]--

function SortButton:New(parent)
	local b = self:Super(SortButton):New(parent)
	b:RegisterSignal('SORTING_STATUS')
	return b
end

function SortButton:SORTING_STATUS(id)
	self:SetChecked(id == self:GetFrameID())
end


--[[ Interaction ]]--

function SortButton:OnEnter()
	self:ShowTooltip(BAG_FILTER_CLEANUP, '|R ' .. OPTIONS)
end

function SortButton:OnClick(button)
	if button == 'RightButton' then
		local hasServer = self.frame.ServerSort
		local onlyLocal = function() return not (hasServer and self.frame.profile.serverSort) end
		
		MenuUtil.CreateContextMenu(self, function(_, menu)
			menu:SetTag(ADDON .. 'CleanupOptions')
			menu:CreateTitle(L.CleanupOptions)

			menu:CreateCheckbox(L.ReverseSorting,
				function()
					if hasServer and self.frame.profile.serverSort then
						return not C.Container.GetSortBagsRightToLeft()
					else
						return self.frame.profile.reverseSort
					end
				end,
				function(_,_, menu)
					if hasServer and self.frame.profile.serverSort then
						DelayedToggle(menu, 'GetSortBagsRightToLeft', 'SetSortBagsRightToLeft')
					else
						self.frame.profile.reverseSort = not self.frame.profile.reverseSort
					end
				end)

			menu:CreateCheckbox('Reverse Looting',
				function() return C.Container.GetInsertItemsLeftToRight() end,
				function(_,_, menu) DelayedToggle(menu, 'GetInsertItemsLeftToRight', 'SetInsertItemsLeftToRight') end)

			if hasServer then
				menu:CreateDivider()
				menu:CreateCheckbox(L.ServerSorting,
					function() return self.frame.profile.serverSort end,
					function()
						self.frame.profile.serverSort = not self.frame.profile.serverSort
					end)
			end

			menu:CreateCheckbox(L.PartialFirst,
					function() return self.frame.profile.partialFirst end,
					function() self.frame.profile.partialFirst = not self.frame.profile.partialFirst end)
				:SetEnabled(onlyLocal)
			menu:CreateButton('|A:legionmission-lock:14:14|a ' .. L.LockItems,
					function() self:OnLocking() end):SetEnabled(onlyLocal)
		end)
	elseif not self:GetChecked() then
		return Addon.Sorting:Stop()
	elseif not self.frame:IsCached() then
		return self.frame:SortItems()
	end

	self:SetChecked(nil)
end

function SortButton:OnLocking()
	if not self.frame.editMode then
		self.frame.editMode = Sushi.HelpTip(self.frame, L.ConfigurationMode, self:IsFarRight() and 'RIGHT' or 'LEFT', self:IsFarRight() and -23 or 23,0)
		                           :SetCall('OnClose', function() self:OnLocking() end)

		PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
		PlaySound(54131)
	else
		self.frame.editMode:Release()
		self.frame.editMode = nil

		PlaySound(SOUNDKIT.IG_MAINMENU_CLOSE)
	end

	self:SendFrameSignal('EDIT_TOGGLED')
end