require("TIHYD/CharacterData")
require("OptionScreens/CharacterCreationMain")
require("ISUI/ISComboBox")
require("ISUI/ISLabel")

-- Keep the age selector and the pending age for this character in sync.
local function selectAge(screen, age)
    screen.TIHYDAgeCombo.selected = age - TIHYD.MIN_STARTING_AGE + 1
    TIHYD.pendingStartingAges[MainScreen.instance.desc] = age
    TIHYD.log("Age selected: descriptor=" .. tostring(MainScreen.instance.desc) .. ", age=" .. tostring(age))
end

-- Give each new character descriptor its own random starting age.
local function syncDescriptor(screen)
    local descriptor = MainScreen.instance.desc
    if screen.TIHYDDescriptor ~= descriptor then
        screen.TIHYDDescriptor = descriptor
        selectAge(screen, TIHYD.randomStartingAge())
    end
end

local createNameAndGender = CharacterCreationMain.createNameAndGender
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMain:createNameAndGender(...)
    -- Let the existing screen create its controls before adding the age row.
    local result = createNameAndGender(self, ...)
    if self.TIHYDAgeCombo then
        return result
    end

    -- Add the label to the existing column layout.
    local panel = self.characterPanel
    local font = UIFont.Small
    ---@cast font UIFont
    local height = getTextManager():getFontHeight(font) + 6
    local label = ISLabel:new(0, self.yOffset, height, getText("UI_TIHYD_StartingAge", nil), 1, 1, 1, 1, font, false)
    label:initialise()
    panel:addChild(label)
    table.insert(panel.repos2Table, label)
    panel.columnWidth = math.max(panel.columnWidth, label:getWidth())
    self.columnWidth = math.max(self.columnWidth, panel.columnWidth)

    -- Populate the age selector and save changes for the current character.
    local combo = ISComboBox:new(0, self.yOffset, 100, height, self, function(screen, control)
        syncDescriptor(screen)
        selectAge(screen, control.selected + TIHYD.MIN_STARTING_AGE - 1)
    end)
    combo:initialise()
    local tooltip = getText("UI_TIHYD_StartingAgeTooltip", nil)
    for age = TIHYD.MIN_STARTING_AGE, TIHYD.MAX_STARTING_AGE do
        combo:addOptionWithData(tostring(age), nil, tooltip)
    end
    -- Register the selector for layout and initialize its character's age.
    panel:addChild(combo)
    table.insert(panel.repos3Table, combo)
    table.insert(panel.comboResizeTable, combo)
    self.TIHYDAgeCombo = combo
    syncDescriptor(self)
    self.yOffset = combo:getBottom() + 10
    return result
end

local saveBuildStep2 = CharacterCreationMain.saveBuildStep2
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMain:saveBuildStep2(button, ...)
    -- The preset name button belongs to the name input modal.
    local modal = button.parent
    ---@cast modal ISTextBox
    local name = button.internal ~= "CANCEL" and modal.entry:getText()
    local result = saveBuildStep2(self, button, ...)
    if name and name ~= "" and self.TIHYDAgeCombo then
        local builds = CharacterCreationMain.readSavedOutfitFile()
        if builds[name] then
            local age = self.TIHYDAgeCombo.selected + TIHYD.MIN_STARTING_AGE - 1
            builds[name] = builds[name] .. "TIHYDStartingAge=" .. age .. ";"
            CharacterCreationMain.writeSaveFile(builds)
        end
    end
    return result
end

local loadOutfit = CharacterCreationMain.loadOutfit
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMain:loadOutfit(box, ...)
    local result = loadOutfit(self, box, ...)
    local name = box.options[box.selected]
    if name and self.TIHYDAgeCombo then
        local build = CharacterCreationMain.readSavedOutfitFile()[name]
        local age = build and tonumber(build:match(";TIHYDStartingAge=(%d+);"))
        if age and age >= TIHYD.MIN_STARTING_AGE and age <= TIHYD.MAX_STARTING_AGE then
            self.TIHYDDescriptor = MainScreen.instance.desc
            selectAge(self, age)
        end
    end
    return result
end

local setVisible = CharacterCreationMain.setVisible
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMain:setVisible(visible, ...)
    -- Refresh the age when the screen is reopened for a different character.
    local result = setVisible(self, visible, ...)
    if visible and self.TIHYDAgeCombo and MainScreen.instance.desc then
        syncDescriptor(self)
    end
    return result
end

local onRandomCharacter = CharacterCreationMain.onRandomCharacter
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMain:onRandomCharacter(...)
    -- Randomizing the character also picks a new starting age.
    local result = onRandomCharacter(self, ...)
    if self.TIHYDAgeCombo then
        self.TIHYDDescriptor = MainScreen.instance.desc
        selectAge(self, TIHYD.randomStartingAge())
    end
    return result
end

local loadJoypadButtons = CharacterCreationMainCharacterPanel.loadJoypadButtons
---@diagnostic disable-next-line: duplicate-set-field
function CharacterCreationMainCharacterPanel:loadJoypadButtons(...)
    -- Add the age selector to the existing joypad navigation.
    local result = loadJoypadButtons(self, ...)
    local screen = self.parent
    ---@cast screen CharacterCreationMain
    local combo = screen.TIHYDAgeCombo
    if combo then
        -- Append instead of rebuilding vanilla or other mods' navigation rows.
        -- Joypad rows also support combo boxes, unlike the button-only typings.
        ---@diagnostic disable-next-line: param-type-mismatch
        self:insertNewLineOfButtons(combo)
    end
    return result
end
