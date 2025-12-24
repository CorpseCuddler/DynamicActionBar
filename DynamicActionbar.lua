-- Main addon file
local ADDON_NAME = "DynamicActionbar"
local WHITELIST = {
   
    -- Lockboxes 
    "Lockbox",
    "Strongbox",
    "Footlocker",
    "Heavy Junkbox",
    "Junkbox",
     
    -- Containers and boxes
    "Sealed Crate",
    "Wooden Chest",
    "Iron Chest",
    "Steel Chest",
    "Mithril Chest",
    "Thorium Chest",
    "Bundle",
    "Package",
    "Parcel",
    "Sack of",
    "Bag of",
    "Pouch of",
	"Adventurer's",
    
    -- Holiday items
    "Gift",
    "Present",
    "Treat Bag",
    "Goodie Bag",
    "Loot-Filled Pumpkin",
    "Gaily Wrapped Present",
    "Ticking Present",
    "Festive Gift",
    
    -- Clams and shellfish (specific openable ones)
    "Big-mouth Clam",
    "Thick-shelled Clam",
    "Soft-shelled Clam",
    "Jaggal Clam",
    "Bloodbelly Fish",
    "Curious Crate",
	"small barnacled clam",
    
    -- Eggs
    "Mysterious Egg",
    "Cracked Egg",
    
    -- Quest items
    "Sealed Envelope",
    "Sealed Scroll",
    "Sealed Letter",
    "Unopened Crate",
    "Wrapped Box",
    
    -- Profession related
    "Salvage Crate",
    "Scrap Metal",
    
    -- Miscellaneous openable items
    "Cache",
    "Coffer",
    "Reliquary",
    "Satchel of",
    "Barrel of",
    "Keg of",
    "Cask of",
	"Embossed Mystic Scroll",
    
    -- Specific notable items
    "Battered Junkbox",
    "Worn Junkbox",
    "Sturdy Junkbox",
    "Ahn'Qiraj War Effort Supplies",
    "Disgusting Jar",
    "Sack of Spoils",
}

local BUTTON_SIZE = 36
local BUTTON_SPACING = 2
local PADDING = 5

-- Create main frame
local MainFrame = CreateFrame("Frame", "DynamicActionbarFrame", UIParent)
MainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
MainFrame:SetSize(100, 50)
MainFrame:SetMovable(true)
MainFrame:EnableMouse(true)
MainFrame:RegisterForDrag("LeftButton")
MainFrame:SetScript("OnDragStart", function(self)
    self:StartMoving()
end)
MainFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
end)

-- Create background
local Background = MainFrame:CreateTexture(nil, "BACKGROUND")
Background:SetAllPoints(MainFrame)
Background:SetColorTexture(0, 0, 0, 0.5)

-- Store buttons
local Buttons = {}
local ItemCache = {}

-- Function to create a button
local function CreateButton(index)
    local button = CreateFrame("Button", "DynamicActionbarButton" .. index, MainFrame, "SecureActionButtonTemplate")
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    
    -- Position button
    if index == 1 then
        button:SetPoint("LEFT", MainFrame, "LEFT", PADDING, 0)
    else
        button:SetPoint("LEFT", Buttons[index - 1], "RIGHT", BUTTON_SPACING, 0)
    end
    
    -- Create icon texture
    local Icon = button:CreateTexture(nil, "ARTWORK")
    Icon:SetAllPoints(button)
    button.Icon = Icon
    
    -- Create border
    button:SetNormalTexture("Interface\\Buttons\\UI-Quickslot2")
    button:SetPushedTexture("Interface\\Buttons\\UI-Quickslot-Depress")
    button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    
    -- Tooltip
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.itemLink then
            GameTooltip:SetHyperlink(self.itemLink)
        end
        GameTooltip:Show()
    end)
    
    button:SetScript("OnLeave", function(self)
        GameTooltip:Hide()
    end)
    
    Buttons[index] = button
    return button
end

-- Function to scan inventory for whitelisted items
local function ScanInventory()
    local itemsFound = {}
    
    for bag = 0, 4 do
        for slot = 1, GetContainerNumSlots(bag) do
            local itemLink = GetContainerItemLink(bag, slot)
            if itemLink then
                local itemName = GetItemInfo(itemLink)
                if itemName then
                    -- Check if any whitelist entry is a substring of the item name
                    for _, whitelistName in pairs(WHITELIST) do
                        if string.find(string.lower(itemName), string.lower(whitelistName), 1, true) then
                            table.insert(itemsFound, {
                                itemLink = itemLink,
                                bag = bag,
                                slot = slot,
                            })
                            break
                        end
                    end
                end
            end
        end
    end
    
    return itemsFound
end

-- Function to update the actionbar
local function UpdateActionbar()
    -- Don't update during combat
    if InCombatLockdown() then
        return
    end
    
    local items = ScanInventory()
    
    -- Create or destroy buttons as needed
    for i = 1, math.max(#items, #Buttons) do
        if i <= #items then
            if not Buttons[i] then
                CreateButton(i)
            end
            
            local button = Buttons[i]
            local item = items[i]
            
            button.itemLink = item.itemLink
            button.bag = item.bag
            button.slot = item.slot
            
            -- Set icon using GetItemInfo from the item link
            local texture = select(10, GetItemInfo(item.itemLink))
            if texture then
                button.Icon:SetTexture(texture)
            end
            
            -- Set the secure action button to use the item (must be done outside of click handler)
            button:SetAttribute("type", "item")
            button:SetAttribute("item", item.itemLink)
            
            button:Show()
        else
            if Buttons[i] then
                -- Clear the button instead of hiding it
                Buttons[i]:SetAttribute("type", nil)
                Buttons[i]:SetAttribute("item", nil)
                Buttons[i].itemLink = nil
                Buttons[i].Icon:SetTexture(nil)
                Buttons[i]:Hide()
            end
        end
    end
    
    -- Resize frame based on number of buttons
    local width = #items * (BUTTON_SIZE + BUTTON_SPACING) - BUTTON_SPACING + 2 * PADDING
    if width < BUTTON_SIZE + 2 * PADDING then
        width = BUTTON_SIZE + 2 * PADDING
    end
    MainFrame:SetSize(width, 50)
    Background:SetSize(width, 50)
end

-- Register for inventory events
local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(self, event, ...)
    if event == "BAG_UPDATE" or event == "PLAYER_LOGIN" then
        UpdateActionbar()
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Update after leaving combat
        UpdateActionbar()
    end
end)

frame:RegisterEvent("BAG_UPDATE")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")

-- Initial update
UpdateActionbar()