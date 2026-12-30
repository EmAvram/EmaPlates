-- EmaPlates 2.4.2 (formerly GuildLine)
--  * <guild> under friendly players' names on nameplates (same font and color as the name)
--  * role icon (tank / heal / dps) for party/raid members
--  * ally bars depending on group (switches Blizzard's "only show names" setting for allies)
--  * colored outline around the bar: allies / party / raid / enemies / friendly NPCs
--  * guild in player tooltips
--  * Blizzard's nameplate settings, close at hand in the options window
--  * profiles: every character has its own; you can create / delete profiles with custom names
--  * English and Romanian interface, switchable in the options (texts live in Locales.lua)
--
-- In dungeons/raids (Midnight / Forever) many values are "secret" (issecretvalue):
-- they cannot be compared or used in calculations without a Lua error. That was the cause of the old error:
-- `guild == ""` and `t == guild` on secret values. Now we check first and skip them.

local ADDON, ns = ...
local lastError -- last caught error, shown by /emaplates errors

----------------------------------------------------------------------------
-- 0) Language: texts come from Locales.lua by key. English by default; the choice is saved in
--    EmaPlatesDB.language (account-wide, not per profile) and applies right away, without /reload.
----------------------------------------------------------------------------
local language = ns.DEFAULT_LANGUAGE
local localized = {} -- { { widget with SetText, key }, ... }: fixed texts, rewritten when the language changes

local function Language() return language end

-- text for a key in the current language (falls back to English, then to the key itself)
local function T(key, ...)
    local text = ns.Locales[language][key] or ns.Locales[ns.DEFAULT_LANGUAGE][key] or key
    if select("#", ...) > 0 then return text:format(...) end
    return text
end

-- sets a fixed text and keeps it up to date when the language changes
local function Localize(widget, key)
    widget:SetText(T(key))
    table.insert(localized, { widget, key })
end

-- options (saved in the EmaPlatesDB SavedVariables, per profile); changed from Options > AddOns > EmaPlates
local DEFAULTS = {
    tooltip = true,          -- guild in tooltip
    nameplate = true,        -- guild on ally nameplates
    roleParty = true,        -- role icon while in a party
    roleRaid = true,         -- role icon while in a raid
    friendBars = 2,          -- ally bars: 0 = leave alone, 1 = never, 2 = in party and raid, 4 = party only, 5 = raid only, 3 = always
    outline = true,               -- colored outline (rounded, like Blizzard's border) around ally bars
    outlineColorAlly = "ff40c060",  -- allies who are not in your group (AARRGGBB)
    outlineColorParty = "ff3399ff", -- party members
    outlineColorRaid = "ffff9933",  -- raid members
    outlineEnemy = false,           -- outline on enemies too (players and NPCs)
    outlineColorEnemy = "ffe03030", -- enemy outline color
    outlineNpc = false,             -- outline on friendly NPCs
    outlineColorNpc = "ffffd100",   -- yellow
    myGuildColor = true,            -- <guild> of your guildmates in a separate color
    myGuildColorValue = "ff40ff40", -- guild chat green
    classIcon = false,              -- class icon on allies outside your group
    comboPoints = true,             -- combo points under the target's bar (rogue / druid)
}

-- Profiles: EmaPlatesDB = { version = 2, profiles = { [name] = { options } }, chars = { ["Character - Realm"] = name },
--                         language = "enUS" / "roRO" (account-wide; nil = English) }
local DB_VERSION = 2
local charKey      -- "Character - Realm"
local profile      -- table of the active profile

local function Opt(key)
    local v = profile and profile[key]
    if v == nil or type(v) ~= type(DEFAULTS[key]) then return DEFAULTS[key] end
    return v
end

-- true if v is a secret value (or if we cannot check it safely)
local function IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) == true
end

-- "AARRGGBB" -> r, g, b, a (falls back to white)
local function HexToRGBA(hex)
    local r, g, b, a = 1, 1, 1, 1
    pcall(function()
        local c = CreateColorFromHexString(hex)
        if c then r, g, b, a = c:GetRGBA() end
    end)
    return r, g, b, (a and a > 0) and a or 1
end

-- runs f safely: an error no longer shows on screen, it is only remembered for /emaplates errors
local function Safe(f, ...)
    local ok, err = pcall(f, ...)
    if not ok then lastError = err end
end

----------------------------------------------------------------------------
-- 1) Tooltip
----------------------------------------------------------------------------
local function AddGuildToTooltip(tooltip)
    if not Opt("tooltip") then return end
    if tooltip ~= GameTooltip or tooltip:IsForbidden() then return end
    local _, unit = tooltip:GetUnit()
    if unit == nil or IsSecret(unit) then return end

    local isPlayer = UnitIsPlayer(unit)
    if IsSecret(isPlayer) or not isPlayer then return end

    local guild = GetGuildInfo(unit)
    if guild == nil or IsSecret(guild) or guild == "" then return end

    local name = tooltip:GetName()
    local function Left(i) return _G[name .. "TextLeft" .. i] end
    local function Right(i) return _G[name .. "TextRight" .. i] end

    -- if the tooltip already shows the guild (or we already added it), don't duplicate it.
    -- if any line is secret, leave the tooltip alone entirely.
    for i = 1, tooltip:NumLines() do
        local t = Left(i) and Left(i):GetText()
        if IsSecret(t) then return end
        if i >= 2 and (t == guild or t == "<" .. guild .. ">") then return end
        local rt = Right(i) and Right(i):GetText()
        if IsSecret(rt) then return end
    end

    -- add an empty line at the end and shift everything from line 2 down by one
    tooltip:AddLine(" ")
    local n = tooltip:NumLines()
    for i = n, 3, -1 do
        for _, side in ipairs({ Left, Right }) do
            local dst, src = side(i), side(i - 1)
            if dst and src then
                dst:SetText(src:GetText())
                dst:SetTextColor(src:GetTextColor())
                if src:IsShown() then dst:Show() else dst:Hide() end
            end
        end
    end

    Left(2):SetText(guild)
    Left(2):SetTextColor(1, 1, 1)
    Left(2):Show()
    if Right(2) then Right(2):SetText(nil); Right(2):Hide() end
    tooltip:Show() -- recalculates the size
end

local function OnTooltipUnit(tooltip) Safe(AddGuildToTooltip, tooltip) end

if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnTooltipUnit)
else
    GameTooltip:HookScript("OnTooltipSetUnit", OnTooltipUnit)
end

----------------------------------------------------------------------------
-- 2) Nameplate: guild under the name
----------------------------------------------------------------------------
-- Note: in dungeons/raids Blizzard makes friendly nameplates "forbidden",
-- so no addon can change them there. The guild shows in the open world, cities, battlegrounds etc.

local SHOW_BRACKETS = true   -- true: <Guild>, false: Guild
local GAP_Y = -1             -- distance (px) between name and guild

local texts = setmetatable({}, { __mode = "k" }) -- UnitFrame -> our FontString

local function GetGuildText(frame)
    local fs = texts[frame]
    if not fs then
        fs = frame:CreateFontString(nil, "OVERLAY")
        -- a FontString without a font errors on SetText ("Font not set"), so give it one from the start
        fs:SetFontObject(SystemFont_NamePlate or GameFontNormalSmall)
        fs:SetWordWrap(false)
        fs:SetJustifyH("CENTER")
        texts[frame] = fs
    end
    return fs
end

local icons = setmetatable({}, { __mode = "k" }) -- UnitFrame -> role/class icon texture

local shifted = setmetatable({}, { __mode = "k" }) -- UnitFrame -> how many px we raised Blizzard's name

-- sets how high the name sits relative to Blizzard's position (0 = exactly the default position);
-- returns true if the name is where we asked.
-- Never read the name's position (GetPoint): on nameplates the game refuses it for addons
-- ("Can't measure restricted regions"). AdjustPointsOffset moves it without reading anything.
local function SetNameShift(frame, amount)
    local cur = shifted[frame] or 0
    if amount == cur then return true end
    local nameFS = frame.name
    if not nameFS or not pcall(nameFS.AdjustPointsOffset, nameFS, 0, amount - cur) then return false end
    shifted[frame] = amount
    return true
end

local function HideGuild(frame)
    local fs = texts[frame]
    if fs then fs:Hide() end
    if shifted[frame] and shifted[frame] ~= 0 then pcall(SetNameShift, frame, 0) end
end

local function HideRole(frame)
    local tex = icons[frame]
    if tex then tex:Hide() end
end

local function HideFor(frame)
    HideGuild(frame)
    HideRole(frame)
end

-- friendly player on a nameplate we can modify? returns unit, nameFS
local function FriendlyPlayerPlate(frame)
    if not frame or frame:IsForbidden() then return end
    local unit, nameFS = frame.unit, frame.name
    if type(unit) ~= "string" or IsSecret(unit) or not nameFS then return end
    if not unit:find("^nameplate") then return end
    local isPlayer = frame.IsPlayer and frame:IsPlayer()
    local isFriend = frame.IsFriend and frame:IsFriend()
    if IsSecret(isPlayer) or IsSecret(isFriend) or not isPlayer or not isFriend then return end
    if not nameFS:IsShown() then return end
    return unit, nameFS
end

----------------------------------------------------------------------------
-- Role icon (tank / heal / dps) left of the name, only for party/raid members
----------------------------------------------------------------------------
local ROLE_ATLAS = {
    TANK    = { "roleicon-tiny-tank",   "UI-LFG-RoleIcon-Tank-Micro" },
    HEALER  = { "roleicon-tiny-healer", "UI-LFG-RoleIcon-Healer-Micro" },
    DAMAGER = { "roleicon-tiny-dps",    "UI-LFG-RoleIcon-DPS-Micro" },
}
-- if the atlases above don't exist: the classic texture with the 3 roles
local ROLE_COORDS = {
    TANK    = { 0,     19/64, 22/64, 41/64 },
    HEALER  = { 20/64, 39/64, 1/64,  20/64 },
    DAMAGER = { 20/64, 39/64, 22/64, 41/64 },
}

local function ApplyRoleTexture(tex, role)
    if C_Texture and C_Texture.GetAtlasInfo then
        for _, atlas in ipairs(ROLE_ATLAS[role]) do
            if C_Texture.GetAtlasInfo(atlas) then
                tex:SetAtlas(atlas)
                return
            end
        end
    end
    tex:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
    tex:SetTexCoord(unpack(ROLE_COORDS[role]))
end

local function InMyGroup(unit)
    local me = UnitIsUnit(unit, "player")
    if IsSecret(me) or me then return false end
    local p, r = UnitInParty(unit), UnitInRaid(unit)
    if IsSecret(p) or IsSecret(r) then return false end
    return (p == true) or (r ~= nil and r ~= false)
end

-- class icon: modern atlas "classicon-<class>", otherwise the classic texture with circles
local function ApplyClassTexture(tex, class)
    local atlas = "classicon-" .. class:lower()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        tex:SetAtlas(atlas)
        return true
    end
    local c = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    if not c then return false end
    tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
    tex:SetTexCoord(c[1], c[2], c[3], c[4])
    return true
end

-- which icon goes next to the name: role (group members with a chosen role) or class (the rest, if enabled)
local function PickIcon(unit)
    if InMyGroup(unit) then
        if Opt(IsInRaid() and "roleRaid" or "roleParty") then
            local role = UnitGroupRolesAssigned(unit)
            if not IsSecret(role) and ROLE_ATLAS[role] then return "role", role end
        end
        return nil -- in a group we only show the role (or nothing)
    end
    if Opt("classIcon") then
        local _, class = UnitClass(unit)
        if class and not IsSecret(class) then return "class", class end
    end
    return nil
end

local function UpdateRole(frame)
    local unit, nameFS = FriendlyPlayerPlate(frame)
    if not unit then HideRole(frame); return end
    local kind, value = PickIcon(unit)
    if not kind then HideRole(frame); return end

    local tex = icons[frame]
    if not tex then
        tex = frame:CreateTexture(nil, "OVERLAY")
        icons[frame] = tex
    end
    local id = kind .. ":" .. value
    if tex.epIcon ~= id then
        tex.epIcon = nil -- if the change fails halfway, start over next time
        tex:SetTexCoord(0, 1, 0, 1)
        if kind == "role" then
            ApplyRoleTexture(tex, value)
        elseif not ApplyClassTexture(tex, value) then
            HideRole(frame); return
        end
        tex.epIcon = id
    end

    -- size = height of the name text
    local size = 12
    pcall(function()
        local _, h = nameFS:GetFont()
        if h and h > 0 then size = h end
    end)
    tex:SetSize(size, size)

    -- attached to the start of the text (the name is centered, so use the text width)
    tex:ClearAllPoints()
    local ok = pcall(function()
        local w = nameFS:GetStringWidth()
        local j = nameFS:GetJustifyH()
        if j == "LEFT" then
            tex:SetPoint("RIGHT", nameFS, "LEFT", -2, 0)
        elseif j == "RIGHT" then
            tex:SetPoint("RIGHT", nameFS, "RIGHT", -w - 2, 0)
        else
            tex:SetPoint("RIGHT", nameFS, "CENTER", -(w / 2) - 2, 0)
        end
    end)
    if not ok then
        tex:ClearAllPoints()
        tex:SetPoint("RIGHT", nameFS, "LEFT", -2, 0)
    end
    tex:Show()
end

----------------------------------------------------------------------------
-- Guild under the name ("only names" mode) or under the bars (when bars are shown)
----------------------------------------------------------------------------
local castHooked = setmetatable({}, { __mode = "k" })
local UpdateGuild, UpdateOutline, UpdateCombo -- defined below

-- when the cast bar appears/disappears, move the guild so they don't overlap
local function HookCastBar(frame)
    local cb = frame.CastBarsContainer and frame.CastBarsContainer.castBar
    if not cb or castHooked[cb] or cb:IsForbidden() then return end
    castHooked[cb] = true
    local function again() Safe(UpdateGuild, frame); if UpdateCombo then Safe(UpdateCombo) end end
    cb:HookScript("OnShow", again)
    cb:HookScript("OnHide", again)
end

-- returns the frame the guild goes under when bars are visible, or nil in "only names" mode
local function BarsAnchor(frame)
    if frame.IsShowOnlyName and frame:IsShowOnlyName() then return nil end
    local hb = frame.HealthBarsContainer
    if not hb or not hb:IsShown() then return nil end
    HookCastBar(frame)
    local cb = frame.CastBarsContainer and frame.CastBarsContainer.castBar
    local casting = cb and cb:IsShown()
    if not IsSecret(casting) and casting then return cb end
    return hb
end

-- is the name above the bar? Blizzard's nameplate style decides (Modern and Block: name inside the bar).
-- The name's anchors would tell too, but the game doesn't let addons read them on nameplates.
-- If the style is unknown: false, so the guild goes under the bars, where it is always visible.
local function NameAboveBars()
    local styles = NamePlateConstants and NamePlateConstants.NAME_ANCHOR_STYLES
    local style = NamePlateSetupOptions and NamePlateSetupOptions.unitNameAnchorStyle
    if not styles or not styles.InsideHealthBar or style == nil or IsSecret(style) then return false end
    return style ~= styles.InsideHealthBar
end

-- when Blizzard redoes its layout the name returns to its default position; we reapply ours
local anchorsHooked = setmetatable({}, { __mode = "k" })
local function HookAnchors(frame)
    if anchorsHooked[frame] or type(frame.UpdateAnchors) ~= "function" then return end
    anchorsHooked[frame] = true
    hooksecurefunc(frame, "UpdateAnchors", function(self)
        shifted[self] = 0 -- Blizzard has just put the name back
        Safe(UpdateGuild, self)
        Safe(UpdateOutline, self)
    end)
end
function UpdateGuild(frame)
    if not frame or frame:IsForbidden() then return end
    if not Opt("nameplate") then HideGuild(frame); return end
    local unit, nameFS = frame.unit, frame.name
    -- any case where we can't/shouldn't show it: hide what we added, so the plate looks exactly like the default
    if type(unit) ~= "string" or IsSecret(unit) or not nameFS then HideGuild(frame); return end
    if not unit:find("^nameplate") then HideGuild(frame); return end

    -- friendly players only (use what Blizzard already computed for the plate)
    local isPlayer = frame.IsPlayer and frame:IsPlayer()
    local isFriend = frame.IsFriend and frame:IsFriend()
    if IsSecret(isPlayer) or IsSecret(isFriend) or not isPlayer or not isFriend then
        HideGuild(frame); return
    end
    if not nameFS:IsShown() then HideGuild(frame); return end

    local guild = GetGuildInfo(unit)
    if guild == nil then HideGuild(frame); return end

    local fs = GetGuildText(frame)

    -- font first (same as the name), then the text.
    -- Use the name's font OBJECT, not the file: Blizzard's object has fallback fonts
    -- for diacritics and other alphabets. With SetFont(file), letters missing from the file showed as boxes.
    pcall(function()
        local fontObj = nameFS:GetFontObject()
        if fontObj then
            fs:SetFontObject(fontObj)
            -- if Blizzard scaled the name, apply the same size through the text scale
            pcall(function()
                if not fs.SetTextScale then return end
                local scale = 1
                local _, objSize = fontObj:GetFont()
                local _, size = nameFS:GetFont()
                if objSize and size and objSize > 0 and size > 0 then scale = size / objSize end
                if nameFS.GetTextScale then scale = scale * (nameFS:GetTextScale() or 1) end
                if scale > 0 then fs:SetTextScale(scale) end
            end)
        else
            local path, size, flags = nameFS:GetFont()
            if path then fs:SetFont(path, size, flags) end
        end
    end)

    if IsSecret(guild) then
        fs:SetText(guild) -- secret text can be displayed, just not compared
    else
        if guild == "" then HideGuild(frame); return end
        fs:SetText(SHOW_BRACKETS and ("<" .. guild .. ">") or guild)
    end

    -- color: same as the name, or the "your guild" color for your guildmates
    local mine = false
    if Opt("myGuildColor") then
        pcall(function()
            local v
            if UnitIsInMyGuild then v = UnitIsInMyGuild(unit) end
            if v == nil and not IsSecret(guild) then
                local my = GetGuildInfo("player")
                v = my ~= nil and not IsSecret(my) and my == guild
            end
            mine = (not IsSecret(v)) and v == true
        end)
    end
    pcall(function()
        if mine then
            fs:SetTextColor(1, 1, 1)
            fs:SetVertexColor(HexToRGBA(Opt("myGuildColorValue")))
        else
            -- Blizzard sets the class color on the name with SetVertexColor
            fs:SetTextColor(nameFS:GetTextColor())
            if nameFS.GetVertexColor then fs:SetVertexColor(nameFS:GetVertexColor()) end
        end
    end)
    pcall(function()
        fs:SetShadowColor(nameFS:GetShadowColor())
        fs:SetShadowOffset(nameFS:GetShadowOffset())
    end)

    HookAnchors(frame)
    fs:ClearAllPoints()
    local below = BarsAnchor(frame)
    local above = below and NameAboveBars()
    if above then
        -- bars are visible and the name is above them: raise the name by one line height
        -- and put the guild between name and bars (name / <guild> / bars)
        local h = 12
        pcall(function()
            local _, size = fs:GetFont()
            if size and size > 0 then h = size end
            -- GetFont ignores the text scale; without it the bar covers part of a large guild text
            local scale = fs.GetTextScale and fs:GetTextScale()
            if scale and scale > 0 then h = h * scale end
        end)
        above = SetNameShift(frame, math.floor(h + 1 - GAP_Y + 0.5))
    end
    if above then
        local j = nameFS.GetJustifyH and nameFS:GetJustifyH() or "CENTER"
        if j == "LEFT" then
            fs:SetPoint("TOPLEFT", nameFS, "BOTTOMLEFT", 0, GAP_Y)
        elseif j == "RIGHT" then
            fs:SetPoint("TOPRIGHT", nameFS, "BOTTOMRIGHT", 0, GAP_Y)
        else
            fs:SetPoint("TOP", nameFS, "BOTTOM", 0, GAP_Y)
        end
    elseif below then
        -- the name is inside the bar (or can't be moved): guild under the bars (under the cast bar if the player is casting)
        SetNameShift(frame, 0)
        fs:SetPoint("TOP", below, "BOTTOM", 0, GAP_Y - 1)
    else
        -- name only: guild under the name
        SetNameShift(frame, 0)
        fs:SetPoint("TOP", nameFS, "BOTTOM", 0, GAP_Y)
    end
    fs:Show()
end

----------------------------------------------------------------------------
-- Colored outline around the health bar (to tell allies from enemies)
----------------------------------------------------------------------------
local outlines = setmetatable({}, { __mode = "k" }) -- UnitFrame -> outline texture
local OUTLINE_ATLAS = "UI-HUD-Nameplates-Selected"        -- same rounded border as on the target
local OUTLINE_OFFSETS = { -1, 1, -3, 3 }                    -- like NamePlateConstants.SELECTED_BORDER_OFFSETS
local OUTLINE_ALPHA = 0.8

local function HideOutline(frame)
    local t = outlines[frame]
    if t then t:Hide() end
end

local function HexRGBA(key) return HexToRGBA(Opt(key)) end

-- when Blizzard shows the white target/focus border, ours hides (and comes back afterwards)
local borderHooked = setmetatable({}, { __mode = "k" })
local function HookSelectedBorder(frame, sel)
    if borderHooked[sel] then return end
    borderHooked[sel] = true
    local function again() Safe(UpdateOutline, frame) end
    hooksecurefunc(sel, "Show", again)
    hooksecurefunc(sel, "Hide", again)
    hooksecurefunc(sel, "SetShown", again)
end

local function CreateOutline(frame, hb)
    local t = hb:CreateTexture(nil, "OVERLAY", nil, -1) -- below Blizzard's border
    local ok = pcall(function()
        if C_Texture and C_Texture.GetAtlasInfo and not C_Texture.GetAtlasInfo(OUTLINE_ATLAS) then error("no atlas") end
        t:SetAtlas(OUTLINE_ATLAS, false) -- size comes from the anchors, not from the atlas
    end)
    if not ok then t:SetColorTexture(1, 1, 1, 0.6) end
    local anchor = hb.bgTexture or hb
    local o = OUTLINE_OFFSETS
    t:SetPoint("TOPLEFT", anchor, "TOPLEFT", o[1], o[2])
    t:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", o[3], o[4])
    outlines[frame] = t
    return t
end

function UpdateOutline(frame)
    if not frame or frame:IsForbidden() then return end
    local unit = frame.unit
    if type(unit) ~= "string" or IsSecret(unit) or not unit:find("^nameplate") then HideOutline(frame); return end
    -- recycled plate not yet initialized by Blizzard: ally or enemy is unknown, so wait
    if frame.isFriend == nil or frame.isPlayer == nil then HideOutline(frame); return end
    local isPlayer = frame.IsPlayer and frame:IsPlayer()
    local isFriend = frame.IsFriend and frame:IsFriend()
    if IsSecret(isPlayer) or IsSecret(isFriend) then HideOutline(frame); return end

    -- which color to use (or none)
    local key
    if isFriend and not isPlayer then
        if not Opt("outlineNpc") then HideOutline(frame); return end
        key = "outlineColorNpc"
    elseif isFriend then
        if not Opt("outline") then HideOutline(frame); return end
        key = "outlineColorAlly"
        if InMyGroup(unit) then key = IsInRaid() and "outlineColorRaid" or "outlineColorParty" end
    else
        if not Opt("outlineEnemy") then HideOutline(frame); return end
        key = "outlineColorEnemy"
    end

    if frame.IsShowOnlyName and frame:IsShowOnlyName() then HideOutline(frame); return end
    local hb = frame.HealthBarsContainer and frame.HealthBarsContainer.healthBar
    if not hb or not frame.HealthBarsContainer:IsShown() then HideOutline(frame); return end

    HookAnchors(frame)
    local sel = hb.selectedBorder
    if sel then
        HookSelectedBorder(frame, sel)
        if sel:IsShown() then HideOutline(frame); return end -- target/focus: keep Blizzard's white border
    end

    local t = outlines[frame] or CreateOutline(frame, hb)
    local r, g, b, a = HexRGBA(key)
    t:SetVertexColor(r, g, b, a * OUTLINE_ALPHA)
    t:Show()
end

local function UpdatePlate(frame)
    Safe(UpdateGuild, frame)
    Safe(UpdateRole, frame)
    Safe(UpdateOutline, frame)
end

-- Blizzard rebuilds the name (text + color) here; we run right after it
if CompactUnitFrame_UpdateName then
    hooksecurefunc("CompactUnitFrame_UpdateName", function(frame) UpdatePlate(frame) end)
end

local function PlateFrameFor(unit)
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or plate:IsForbidden() then return nil end
    return plate.UnitFrame
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
ev:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
ev:RegisterEvent("UNIT_NAME_UPDATE")
ev:SetScript("OnEvent", function(_, event, unit)
    Safe(function()
        if type(unit) ~= "string" or IsSecret(unit) or not unit:find("^nameplate") then return end
        local frame = PlateFrameFor(unit)
        if not frame then return end
        if event == "NAME_PLATE_UNIT_REMOVED" then
            HideFor(frame)
            HideOutline(frame)
        else
            UpdatePlate(frame)
            if event == "NAME_PLATE_UNIT_ADDED" then
                -- sometimes the guild isn't loaded yet when the plate appears: try once more
                C_Timer.After(0.5, function()
                    Safe(function()
                        local f = PlateFrameFor(unit)
                        if f then UpdatePlate(f) end
                    end)
                end)
            end
        end
    end)
end)

local function RefreshAllPlates()
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        if not plate:IsForbidden() and plate.UnitFrame then UpdatePlate(plate.UnitFrame) end
    end
    if UpdateCombo then Safe(UpdateCombo) end
end

----------------------------------------------------------------------------
-- Combo points on the target's nameplate, under the health bar (and under the cast bar when visible).
-- Forever has no Blizzard combo point bar on nameplates, so we draw our own.
-- Only shown on a target you can attack, for classes with combo points (rogue, druid in cat form).
----------------------------------------------------------------------------
local COMBO_TYPE = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4
local COMBO_SIZE, COMBO_GAP = 10, 3
local comboFrame

local function AtlasOk(name)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

-- returns (current, max) or nil if they can't be read safely
local function ComboPoints()
    local cur, max
    if UnitPowerMax then
        max = UnitPowerMax("player", COMBO_TYPE)
        cur = UnitPower("player", COMBO_TYPE)
    end
    if IsSecret(cur) or IsSecret(max) then return nil end
    if (type(max) ~= "number" or max <= 0) and GetComboPoints then -- old client: combo points on the target
        cur, max = GetComboPoints("player", "target"), 5
        if IsSecret(cur) then return nil end
    end
    if type(cur) ~= "number" or type(max) ~= "number" or max <= 0 then return nil end
    return math.min(cur, max), math.min(max, 10)
end

local function GetComboFrame()
    if comboFrame then return comboFrame end
    comboFrame = CreateFrame("Frame")
    comboFrame:SetSize(1, COMBO_SIZE)
    comboFrame:Hide()
    comboFrame.pips = {}
    comboFrame.atlasOn = AtlasOk("ClassOverlay-ComboPoint") and "ClassOverlay-ComboPoint" or nil
    comboFrame.atlasOff = comboFrame.atlasOn and AtlasOk("ClassOverlay-ComboPoint-Off") and "ClassOverlay-ComboPoint-Off" or nil
    return comboFrame
end

local function HideCombo()
    if comboFrame then comboFrame:Hide() end
end

function UpdateCombo()
    if not Opt("comboPoints") then HideCombo(); return end
    if not (UnitExists("target") and UnitCanAttack("player", "target")) then HideCombo(); return end
    local frame = PlateFrameFor("target")
    if not frame then HideCombo(); return end
    local cur, max = ComboPoints()
    if not cur then HideCombo(); return end
    -- druid: only in cat form or when you actually have combo points
    local _, class = UnitClass("player")
    if class == "DRUID" and cur == 0 and not (GetShapeshiftFormID and GetShapeshiftFormID() == 1) then HideCombo(); return end
    if class ~= "ROGUE" and class ~= "DRUID" and cur == 0 then HideCombo(); return end

    local hb = frame.HealthBarsContainer
    if not hb or not hb:IsShown() then HideCombo(); return end
    HookCastBar(frame)
    local below = hb
    local cb = frame.CastBarsContainer and frame.CastBarsContainer.castBar
    if cb and cb:IsShown() then below = cb end

    local f = GetComboFrame()
    if f:GetParent() ~= frame then f:SetParent(frame) end
    f:SetFrameLevel((hb:GetFrameLevel() or 1) + 5)
    f:ClearAllPoints()
    f:SetPoint("TOP", below, "BOTTOM", 0, -3)
    f:SetWidth(max * COMBO_SIZE + (max - 1) * COMBO_GAP)

    for i = 1, math.max(max, #f.pips) do
        local pip = f.pips[i]
        if i <= max then
            if not pip then
                pip = f:CreateTexture(nil, "ARTWORK")
                pip:SetSize(COMBO_SIZE, COMBO_SIZE)
                f.pips[i] = pip
            end
            pip:ClearAllPoints()
            pip:SetPoint("LEFT", f, "LEFT", (i - 1) * (COMBO_SIZE + COMBO_GAP), 0)
            local on = i <= cur
            if f.atlasOn then
                pip:SetAtlas(on and f.atlasOn or (f.atlasOff or f.atlasOn))
                pip:SetVertexColor(1, 1, 1, (on or f.atlasOff) and 1 or 0.25)
            else
                pip:SetColorTexture(1, 1, 1, 1)
                if on then pip:SetVertexColor(1, 0.82, 0.1, 1) else pip:SetVertexColor(0.15, 0.15, 0.15, 0.8) end
            end
            pip:Show()
        elseif pip then
            pip:Hide()
        end
    end
    f:Show()
end

local comboEv = CreateFrame("Frame")
comboEv:RegisterEvent("PLAYER_TARGET_CHANGED")
comboEv:RegisterEvent("PLAYER_ENTERING_WORLD")
comboEv:RegisterEvent("NAME_PLATE_UNIT_ADDED")
comboEv:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
comboEv:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
if comboEv.RegisterUnitEvent then
    comboEv:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    comboEv:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    comboEv:RegisterUnitEvent("UNIT_MAXPOWER", "player")
else
    comboEv:RegisterEvent("UNIT_POWER_UPDATE")
    comboEv:RegisterEvent("UNIT_MAXPOWER")
end
comboEv:SetScript("OnEvent", function(_, event, unit, powerType)
    if event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" or event == "UNIT_MAXPOWER" then
        if unit ~= "player" then return end
        if powerType ~= nil and powerType ~= "COMBO_POINTS" then return end
    end
    if event == "NAME_PLATE_UNIT_REMOVED" then
        -- the target's plate is going away: hide right now (our frame was its child)
        Safe(function()
            if type(unit) == "string" and not IsSecret(unit) and UnitIsUnit(unit, "target") then HideCombo() end
        end)
        return
    end
    Safe(UpdateCombo)
end)

----------------------------------------------------------------------------
-- Ally bars: switch Blizzard's "only show names" setting for allies depending on group.
-- Being a Blizzard setting, it works in dungeons/raids too. CVars only change out of combat.
----------------------------------------------------------------------------
local ONLY_NAME_CVAR = "nameplateShowOnlyNameForFriendlyPlayerUnits"
local pendingCVars = {}

local function GetCVarString(name)
    if C_CVar and C_CVar.GetCVar then return C_CVar.GetCVar(name) end
    return GetCVar(name)
end

local function SetCVarSafe(name, value)
    if InCombatLockdown() then
        pendingCVars[name] = value -- applied when leaving combat
        return false
    end
    pendingCVars[name] = nil
    if GetCVarString(name) ~= value then
        if C_CVar and C_CVar.SetCVar then C_CVar.SetCVar(name, value) else SetCVar(name, value) end
    end
    return true
end

local function ApplyBarsMode()
    local mode = Opt("friendBars")
    local current = GetCVarString(ONLY_NAME_CVAR)
    if current == nil then return end
    if mode == 0 then
        -- "Leave alone": restore what you had before the addon took over the setting
        if EmaPlatesDB and EmaPlatesDB.origOnlyName ~= nil then
            if SetCVarSafe(ONLY_NAME_CVAR, EmaPlatesDB.origOnlyName) then EmaPlatesDB.origOnlyName = nil end
        end
        return
    end
    -- the first time the addon takes over the setting, remember your value (so it can be restored)
    if EmaPlatesDB and EmaPlatesDB.origOnlyName == nil then EmaPlatesDB.origOnlyName = current end
    local inRaid = IsInRaid()
    local inParty = IsInGroup() and not inRaid
    local showBars
    if mode == 3 then showBars = true
    elseif mode == 2 then showBars = inParty or inRaid
    elseif mode == 4 then showBars = inParty
    elseif mode == 5 then showBars = inRaid
    else showBars = false end
    local onlyName = not showBars
    SetCVarSafe(ONLY_NAME_CVAR, onlyName and "1" or "0")
end

local grp = CreateFrame("Frame")
grp:RegisterEvent("GROUP_ROSTER_UPDATE")
grp:RegisterEvent("PLAYER_ROLES_ASSIGNED")
grp:RegisterEvent("PLAYER_ENTERING_WORLD")
grp:RegisterEvent("PLAYER_REGEN_ENABLED")
grp:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        local barsPending = pendingCVars[ONLY_NAME_CVAR] ~= nil
        for name, value in pairs(pendingCVars) do Safe(SetCVarSafe, name, value) end
        if barsPending then Safe(ApplyBarsMode) end -- finish the switch ("Leave alone" also forgets the saved value)
        return
    end
    if event ~= "PLAYER_ROLES_ASSIGNED" then Safe(ApplyBarsMode) end
    Safe(RefreshAllPlates)
end)

----------------------------------------------------------------------------
-- 3) Profiles (like AceDB: every character has its own, and can use another character's)
----------------------------------------------------------------------------
local RefreshPanel        -- refreshes the options window (defined in section 4)
local PREFIX = "|cff33ff99EmaPlates|r "

local function CopyDefaults()
    local t = {}
    for k, v in pairs(DEFAULTS) do t[k] = v end
    return t
end

local function CleanProfile(t)
    for k, v in pairs(DEFAULTS) do
        if type(t[k]) ~= type(v) then t[k] = v end
    end
    for k in pairs(t) do
        if DEFAULTS[k] == nil then t[k] = nil end -- old / unknown options
    end
end

local function ActiveProfileName()
    return EmaPlatesDB and EmaPlatesDB.chars and EmaPlatesDB.chars[charKey] or charKey
end

local function ProfileNames()
    local names = {}
    for name in pairs(EmaPlatesDB.profiles) do table.insert(names, name) end
    table.sort(names, function(x, y) return x:lower() < y:lower() end)
    return names
end

local function SetupDB()
    if type(EmaPlatesDB) ~= "table" then EmaPlatesDB = {} end
    local db = EmaPlatesDB
    -- always the same realm source, so the character key is identical on every login
    local name = UnitName("player") or "?"
    local realm = (GetRealmName and GetRealmName()) or ""
    charKey = (realm ~= "" and (name .. " - " .. realm)) or name

    if db.version ~= DB_VERSION then
        -- migration from the version without profiles: the old options become this character's profile
        local old = {}
        for k in pairs(DEFAULTS) do old[k] = db[k]; db[k] = nil end
        db.outlineColor, db.role = nil, nil
        db.profiles = type(db.profiles) == "table" and db.profiles or {}
        db.chars = type(db.chars) == "table" and db.chars or {}
        if next(old) and not db.profiles[charKey] then db.profiles[charKey] = old end
        db.version = DB_VERSION
    end
    if type(db.profiles) ~= "table" then db.profiles = {} end
    if type(db.chars) ~= "table" then db.chars = {} end
    if not ns.Locales[db.language or ""] then db.language = nil end -- missing or unknown: English

    local active = db.chars[charKey]
    if type(active) ~= "string" or type(db.profiles[active]) ~= "table" then
        active = charKey
        db.chars[charKey] = active
    end
    if type(db.profiles[active]) ~= "table" then db.profiles[active] = CopyDefaults() end
    for _, t in pairs(db.profiles) do if type(t) == "table" then CleanProfile(t) end end
    profile = db.profiles[active]
end

-- after a profile change: the window shows the new values and nameplates are rebuilt
local function AfterProfileChange()
    if RefreshPanel then pcall(RefreshPanel) end
    Safe(ApplyBarsMode)
    Safe(RefreshAllPlates)
end

local function UseProfile(name)
    if type(name) ~= "string" or type(EmaPlatesDB.profiles[name]) ~= "table" then return end
    EmaPlatesDB.chars[charKey] = name
    profile = EmaPlatesDB.profiles[name]
    AfterProfileChange()
end

local function CreateProfile(rawName)
    local name = strtrim and strtrim(rawName or "") or (rawName or ""):match("^%s*(.-)%s*$")
    if name == "" then print(PREFIX .. T("MSG_NAME_EMPTY")); return end
    if #name > 40 then print(PREFIX .. T("MSG_NAME_LONG")); return end
    if EmaPlatesDB.profiles[name] then print(PREFIX .. T("MSG_NAME_EXISTS", name)); return end
    local t = {}
    for k in pairs(DEFAULTS) do t[k] = Opt(k) end -- starts as a copy of the active profile
    EmaPlatesDB.profiles[name] = t
    UseProfile(name)
    print(PREFIX .. T("MSG_PROFILE_NEW", name))
end

-- is this the own profile of another character? (chars has an entry for every character that logged in)
local function IsOtherCharacterProfile(name)
    return name ~= charKey and EmaPlatesDB.chars[name] ~= nil
end

local function DeleteProfile(name)
    if name == charKey then
        print(PREFIX .. T("MSG_PROFILE_LOCKED"))
        return
    end
    if type(EmaPlatesDB.profiles[name]) ~= "table" then return end
    EmaPlatesDB.profiles[name] = nil
    for char, p in pairs(EmaPlatesDB.chars) do
        if p == name then EmaPlatesDB.chars[char] = char end -- those characters go back to their own profile
    end
    if type(EmaPlatesDB.profiles[charKey]) ~= "table" then EmaPlatesDB.profiles[charKey] = CopyDefaults() end
    UseProfile(ActiveProfileName())
    print(PREFIX .. T("MSG_PROFILE_DELETED", name, ActiveProfileName()))
end

-- asks first; the popup remembers the name, so switching profiles while it is open cannot delete another one
local function AskDeleteActiveProfile()
    local name = ActiveProfileName()
    if name == charKey then
        print(PREFIX .. T("MSG_PROFILE_LOCKED"))
        return
    end
    local warning = IsOtherCharacterProfile(name) and ("\n\n" .. T("POPUP_DELETE_OTHER_CHAR")) or ""
    StaticPopup_Show("EMAPLATES_DELETE_PROFILE", name, warning, name)
end

local function PopupEditBox(dialog)
    return (dialog.GetEditBox and dialog:GetEditBox()) or dialog.editBox or dialog.EditBox
end

StaticPopupDialogs["EMAPLATES_NEW_PROFILE"] = {
    text = T("POPUP_NEW_PROFILE"),
    button1 = ACCEPT or "OK",
    button2 = CANCEL or "Cancel",
    hasEditBox = true,
    maxLetters = 40,
    OnShow = function(self)
        local eb = PopupEditBox(self)
        if eb then eb:SetText(""); eb:SetFocus() end
    end,
    OnAccept = function(self)
        local eb = PopupEditBox(self)
        Safe(CreateProfile, eb and eb:GetText() or "")
    end,
    EditBoxOnEnterPressed = function(self)
        local dialog = self:GetParent()
        Safe(CreateProfile, self:GetText())
        dialog:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

StaticPopupDialogs["EMAPLATES_DELETE_PROFILE"] = {
    text = T("POPUP_DELETE_PROFILE"),
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(_, name) Safe(DeleteProfile, name) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

----------------------------------------------------------------------------
-- 4) Options window: Options (Esc > Options) > AddOns > EmaPlates
--
-- IMPORTANT (taint): we do NOT register any setting in Blizzard's Settings system here
-- (RegisterProxySetting, CreateCheckbox etc.). On every action bar button click,
-- Blizzard reads Settings.GetValue("lockActionBars"), which walks through ALL registered settings.
-- A setting created by an addon taints that walk and the spell is blocked:
-- "EmaPlates has been blocked from an action only available to the Blizzard UI".
-- That is why the page is a "canvas": our own frame with our own controls, laid out like Blizzard's
-- (label on the left, control in the middle, "child" options indented and gray when the parent is off).
----------------------------------------------------------------------------
local category
local panel
local widgets = {}   -- rows with controls; each one has :Refresh()

local COLOR_NORMAL = { 1, 0.82, 0 }
local COLOR_DISABLED = { 0.5, 0.5, 0.5 }
local INDENT = 15

RefreshPanel = function()
    for _, w in ipairs(widgets) do
        local ok, err = pcall(w.Refresh, w)
        if not ok then lastError = err end
    end
end

-- applies the current language to everything already created; the rest reads T() when shown
local function ApplyLanguage()
    local saved = EmaPlatesDB and EmaPlatesDB.language
    language = ns.Locales[saved or ""] and saved or ns.DEFAULT_LANGUAGE
    StaticPopupDialogs["EMAPLATES_NEW_PROFILE"].text = T("POPUP_NEW_PROFILE")
    StaticPopupDialogs["EMAPLATES_DELETE_PROFILE"].text = T("POPUP_DELETE_PROFILE")
    for _, entry in ipairs(localized) do entry[1]:SetText(T(entry[2])) end
end

local function SetLanguage(value)
    if not (EmaPlatesDB and ns.Locales[value]) then return end
    EmaPlatesDB.language = value
    ApplyLanguage()
end

-- after a click in a menu: refresh on the next frame, once the menu has closed
local function RefreshPanelSoon()
    if C_Timer and C_Timer.After then C_Timer.After(0, RefreshPanel) else RefreshPanel() end
end

local function ShowTip(owner, title, text)
    if not (GameTooltip and title) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title, 1, 1, 1)
    if text and text ~= "" then GameTooltip:AddLine(text, COLOR_NORMAL[1], COLOR_NORMAL[2], COLOR_NORMAL[3], true) end
    GameTooltip:Show()
end

local function HideTip()
    if GameTooltip then GameTooltip:Hide() end
end

local function PlayClick(on)
    if not (PlaySound and SOUNDKIT) then return end
    local kit = on and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF
    if kit then pcall(PlaySound, kit) end
end

local function StateTexture(btn, atlas, file)
    local t = btn:CreateTexture()
    if atlas and AtlasOk(atlas) then t:SetAtlas(atlas) else t:SetTexture(file) end
    return t
end

local function BuildPanel()
    panel = CreateFrame("Frame")
    panel.name = "EmaPlates"
    panel:Hide()

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
    title:SetPoint("TOPLEFT", 7, -22)
    title:SetText("EmaPlates")
    local version = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    version:SetPoint("LEFT", title, "RIGHT", 8, -2)
    local v = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")
    version:SetText(v and ("v" .. v) or "")
    local legend = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    legend:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -30, -46)
    legend:SetJustifyH("RIGHT")
    Localize(legend, "LEGEND")

    local line = panel:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.15)
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", 7, -52)
    line:SetPoint("TOPRIGHT", -30, -52)

    -- scrollable area (the page is longer than the window)
    local scroll = CreateFrame("ScrollFrame", nil, panel)
    scroll:SetPoint("TOPLEFT", 0, -56)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(600, 10)
    scroll:SetScrollChild(content)
    scroll:SetScript("OnSizeChanged", function(_, w) if w and w > 0 then content:SetWidth(w) end end)
    scroll:EnableMouseWheel(true)

    local barOk = pcall(function()
        local bar = CreateFrame("EventFrame", nil, panel, "MinimalScrollBar")
        bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, -2)
        bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, 2)
        ScrollUtil.InitScrollFrameWithScrollBar(scroll, bar)
    end)
    if not barOk then
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local maxV = self:GetVerticalScrollRange() or 0
            local nv = math.max(0, math.min(maxV, (self:GetVerticalScroll() or 0) - delta * 30))
            self:SetVerticalScroll(nv)
        end)
    end

    -------------------------------------------------------------- rows
    local y = 0

    local function NewRow(height)
        local row = CreateFrame("Frame", nil, content)
        row:SetPoint("TOPLEFT", 0, y)
        row:SetPoint("TOPRIGHT", 0, y)
        row:SetHeight(height)
        y = y - height
        return row
    end

    local function Header(textKey)
        local row = NewRow(45)
        local fs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
        fs:SetPoint("TOPLEFT", 7, -16)
        fs:SetJustifyH("LEFT")
        Localize(fs, textKey)
    end

    -- row with a label on the left (like Blizzard's); parentRow = the option it depends on.
    -- textKey = key of the label in Locales.lua (its tooltip is textKey .. "_TIP"); noteKey = extra tooltip line
    local function ControlRow(textKey, parentRow, noteKey)
        local row = NewRow(26)
        row.parentRow = parentRow
        row.indent = parentRow and (parentRow.indent + INDENT) or 0
        function row:Label() return T(textKey) end
        function row:Tip()
            local tip = T(textKey .. "_TIP")
            return noteKey and (tip .. "\n\n" .. T(noteKey)) or tip
        end

        row.text = row:CreateFontString(nil, "OVERLAY", parentRow and "GameFontNormalSmall" or "GameFontNormal")
        row.text:SetJustifyH("LEFT")
        row.text:SetWordWrap(false)
        row.text:SetPoint("LEFT", row.indent + 37, 0)
        row.text:SetPoint("RIGHT", row, "CENTER", -85, 0)
        Localize(row.text, textKey)

        local hit = CreateFrame("Frame", nil, row)
        hit:SetPoint("TOPLEFT")
        hit:SetPoint("BOTTOMRIGHT", row, "BOTTOM", -80, 0)
        local hover = hit:CreateTexture(nil, "BACKGROUND")
        hover:SetAllPoints()
        hover:SetColorTexture(1, 1, 1, 0.06)
        hover:Hide()
        hit:EnableMouse(true)
        hit:SetScript("OnEnter", function() hover:Show(); ShowTip(hit, row:Label(), row:TipText()) end)
        hit:SetScript("OnLeave", function() hover:Hide(); HideTip() end)
        row.hit = hit

        -- active if all "parents" are active and on, and the conditions (Need) are met
        row.needs = {}
        function row:IsActive()
            for _, n in ipairs(self.needs) do
                local okN, res = pcall(n.fn)
                if okN and not res then return false end
            end
            local p = self.parentRow
            return p == nil or (p:IsActive() and p:GetValue() == true)
        end
        -- tooltip: the option's text + why it is gray (if it is)
        function row:TipText()
            local text, seen = self:Tip(), {}
            local function Add(reason)
                if seen[reason] then return end
                seen[reason] = true
                text = text .. "\n\n|cffff7070" .. T("INACTIVE", reason) .. "|r"
            end
            local r = self
            while r do
                for _, n in ipairs(r.needs) do
                    local okN, res = pcall(n.fn)
                    if okN and not res then Add(T(n.reasonKey)) end
                end
                if r.parentRow and r.parentRow:GetValue() ~= true then
                    Add(T("PARENT_OFF", r.parentRow:Label()))
                end
                r = r.parentRow
            end
            return text
        end
        function row:SetLabelActive(active)
            local c = active and COLOR_NORMAL or COLOR_DISABLED
            self.text:SetTextColor(c[1], c[2], c[3])
        end
        return row
    end

    -- small "Blizzard" tag to the right of the control
    local function BlizzTag(row, control)
        if not (row and control) then return end
        local tag = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        tag:SetPoint("LEFT", control, "RIGHT", 6, 0)
        tag:SetText("Blizzard")
    end

    local function MakeCheckbox(row)
        local cb = CreateFrame("CheckButton", nil, row)
        cb:SetSize(30, 29)
        cb:SetPoint("LEFT", row, "CENTER", -80, 0)
        cb:SetNormalTexture(StateTexture(cb, "checkbox-minimal", "Interface\\Buttons\\UI-CheckBox-Up"))
        cb:SetPushedTexture(StateTexture(cb, "checkbox-minimal", "Interface\\Buttons\\UI-CheckBox-Down"))
        cb:SetCheckedTexture(StateTexture(cb, "checkmark-minimal", "Interface\\Buttons\\UI-CheckBox-Check"))
        cb:SetDisabledCheckedTexture(StateTexture(cb, "checkmark-minimal-disabled", "Interface\\Buttons\\UI-CheckBox-Check-Disabled"))
        if cb.SetMotionScriptsWhileDisabled then cb:SetMotionScriptsWhileDisabled(true) end
        cb:SetScript("OnEnter", function() ShowTip(cb, row:Label(), row:TipText()) end)
        cb:SetScript("OnLeave", HideTip)
        row.hit:SetScript("OnMouseUp", function() if cb:IsEnabled() then cb:Click() end end)
        return cb
    end

    -- checkbox for a profile option
    local function Toggle(key, textKey, parentRow, onChange)
        local row = ControlRow(textKey, parentRow)
        local cb = MakeCheckbox(row)
        function row:GetValue() return Opt(key) == true end
        cb:SetScript("OnClick", function(self)
            local value = self:GetChecked() and true or false
            if profile then profile[key] = value end
            PlayClick(value)
            RefreshPanel()
            Safe(onChange or RefreshAllPlates)
        end)
        function row:Refresh()
            local active = self:IsActive()
            cb:SetChecked(self:GetValue())
            cb:SetEnabled(active)
            self:SetLabelActive(active)
        end
        table.insert(widgets, row)
        return row
    end

    -- checkbox for a Blizzard setting (CVar), shared by all profiles
    local function CVarToggle(cvar, textKey, parentRow)
        if GetCVarString(cvar) == nil then return nil end
        local row = ControlRow(textKey, parentRow, "BLIZZ_NOTE")
        local cb = MakeCheckbox(row)
        BlizzTag(row, cb)
        function row:GetValue()
            local pending = pendingCVars[cvar]
            if pending ~= nil then return pending == "1" end -- in combat: show what will be applied
            return GetCVarString(cvar) == "1"
        end
        cb:SetScript("OnClick", function(self)
            local value = self:GetChecked() and true or false
            PlayClick(value)
            if not SetCVarSafe(cvar, value and "1" or "0") then
                print(PREFIX .. T("MSG_COMBAT_DEFERRED"))
            end
            RefreshPanel()
        end)
        function row:Refresh()
            local active = self:IsActive()
            cb:SetChecked(self:GetValue())
            cb:SetEnabled(active)
            self:SetLabelActive(active)
        end
        table.insert(widgets, row)
        return row
    end

    -- color swatch (AARRGGBB in the profile); a click opens Blizzard's color picker
    local function Color(key, textKey, parentRow)
        local row = ControlRow(textKey, parentRow, "COLOR_NOTE")
        local sw = CreateFrame("Button", nil, row)
        sw:SetSize(22, 22)
        sw:SetPoint("LEFT", row, "CENTER", -76, 0)
        local border = sw:CreateTexture(nil, "BACKGROUND")
        border:SetAllPoints()
        border:SetColorTexture(0.75, 0.75, 0.75, 1)
        local inner = sw:CreateTexture(nil, "BORDER")
        inner:SetPoint("TOPLEFT", 1, -1)
        inner:SetPoint("BOTTOMRIGHT", -1, 1)
        inner:SetColorTexture(0, 0, 0, 1)
        local fill = sw:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", 3, -3)
        fill:SetPoint("BOTTOMRIGHT", -3, 3)
        if sw.SetMotionScriptsWhileDisabled then sw:SetMotionScriptsWhileDisabled(true) end
        sw:SetScript("OnEnter", function() ShowTip(sw, row:Label(), row:TipText()) end)
        sw:SetScript("OnLeave", HideTip)
        row.hit:SetScript("OnMouseUp", function() if sw:IsEnabled() then sw:Click() end end)

        function row:GetValue() return Opt(key) end

        local function Save(target, r, g, b, a)
            local function c(x) x = tonumber(x) or 1; return math.floor(math.max(0, math.min(1, x)) * 255 + 0.5) end
            if target then target[key] = string.format("%02x%02x%02x%02x", c(a), c(r), c(g), c(b)) end
            row:Refresh()
            Safe(RefreshAllPlates)
        end

        sw:SetScript("OnClick", function()
            if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then return end
            local target = profile -- stays the same even if the profile changes while the picker is open
            local r, g, b, a = HexToRGBA(Opt(key))
            ColorPickerFrame:SetupColorPickerAndShow({
                r = r, g = g, b = b,
                hasOpacity = false,
                swatchFunc = function()
                    local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                    Save(target, nr, ng, nb, a)
                end,
                cancelFunc = function(prev)
                    if type(prev) == "table" then Save(target, prev.r, prev.g, prev.b, a) else Save(target, r, g, b, a) end
                end,
            })
        end)

        function row:Refresh()
            local active = self:IsActive()
            local r, g, b = HexToRGBA(Opt(key))
            fill:SetColorTexture(r, g, b, 1)
            sw:SetEnabled(active)
            sw:SetAlpha(active and 1 or 0.35)
            self:SetLabelActive(active)
        end
        table.insert(widgets, row)
        return row
    end

    -- dropdown; options() returns { {value, text}, ... }
    local function Dropdown(textKey, getValue, setValue, options, noteKey)
        local row = ControlRow(textKey, nil, noteKey)
        function row:GetValue() return getValue() end

        local function Generator(_, root)
            for _, o in ipairs(options()) do
                root:CreateRadio(o[2],
                    function(value) return getValue() == value end,
                    function(value) Safe(setValue, value); RefreshPanelSoon() end,
                    o[1])
            end
        end

        local function CurrentText()
            local cur = getValue()
            for _, o in ipairs(options()) do
                if o[1] == cur then return o[2] end
            end
            return tostring(cur)
        end

        local dd
        local ok = pcall(function()
            dd = CreateFrame("DropdownButton", nil, row, "WowStyle1DropdownTemplate")
            dd:SetPoint("LEFT", row, "CENTER", -80, 0)
            dd:SetWidth(220)
            dd:SetupMenu(Generator)
            row.control = dd
        end)
        if ok and dd then
            function row:Refresh()
                local active = self:IsActive()
                self:SetLabelActive(active)
                dd:SetEnabled(active)
                if dd:IsVisible() then dd:GenerateMenu() end
            end
            dd:HookScript("OnShow", function() pcall(dd.GenerateMenu, dd) end)
        else
            -- fallback: plain button that opens the same menu (or moves to the next value)
            if dd then dd:Hide() end
            local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
            btn:SetSize(220, 22)
            btn:SetPoint("LEFT", row, "CENTER", -80, 0)
            row.control = btn
            btn:SetScript("OnClick", function(self)
                if MenuUtil and MenuUtil.CreateContextMenu then
                    MenuUtil.CreateContextMenu(self, Generator)
                else
                    local list, cur, nextIndex = options(), getValue(), 1
                    for i, o in ipairs(list) do if o[1] == cur then nextIndex = i % #list + 1 end end
                    if list[nextIndex] then Safe(setValue, list[nextIndex][1]); RefreshPanel() end
                end
            end)
            function row:Refresh()
                local active = self:IsActive()
                self:SetLabelActive(active)
                btn:SetEnabled(active)
                btn:SetText(CurrentText())
            end
        end
        table.insert(widgets, row)
        return row
    end

    local function Button(textKey, onClick)
        local row = ControlRow(textKey)
        local btn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        btn:SetSize(140, 22)
        btn:SetPoint("LEFT", row, "CENTER", -80, 0)
        Localize(btn, textKey .. "_BUTTON")
        btn:SetScript("OnClick", function() Safe(onClick) end)
        btn:SetScript("OnEnter", function() ShowTip(btn, row:Label(), row:TipText()) end)
        btn:SetScript("OnLeave", HideTip)
        function row:Refresh()
            local active = self:IsActive()
            self:SetLabelActive(active)
            btn:SetEnabled(active)
        end
        if btn.SetMotionScriptsWhileDisabled then btn:SetMotionScriptsWhileDisabled(true) end
        table.insert(widgets, row)
        return row
    end

    -- each control is protected separately: if one doesn't work on this client, the rest remain
    local function Try(fn, ...)
        local okTry, res = pcall(fn, ...)
        if not okTry then lastError = res; return nil end
        return res
    end

    -- conditions between options: what makes no sense together turns gray (with the reason in the tooltip)
    local function Need(row, fn, reasonKey)
        if row then table.insert(row.needs, { fn = fn, reasonKey = reasonKey }) end
        return row
    end
    local function CVarOn(cvar)
        local v = pendingCVars[cvar]
        if v == nil then v = GetCVarString(cvar) end
        if v == nil then return true end -- setting doesn't exist on this client: don't block anything
        return v == "1"
    end
    local function AllyPlates() return CVarOn("nameplateShowFriendlyPlayers") end
    -- do allies have bars in the given situation? ("solo" = outside a group, "party", "raid")
    local function AllyBarsIn(kind)
        local m = Opt("friendBars")
        if m == 0 then return not CVarOn(ONLY_NAME_CVAR) end
        if m == 3 then return true end
        if kind == "party" then return m == 2 or m == 4 end
        if kind == "raid" then return m == 2 or m == 5 end
        return false
    end
    local function AnyAllyBars() return AllyBarsIn("solo") or AllyBarsIn("party") or AllyBarsIn("raid") end

    ------------------------------------------------------------------ Language (account-wide, not in the profile)
    y = -10 -- a little air under the title line
    Try(Dropdown, "LANGUAGE", Language, SetLanguage, function() return ns.LANGUAGES end)

    ------------------------------------------------------------------ Profile
    Try(Header, "HEADER_PROFILE")
    Try(Dropdown, "PROFILE_ACTIVE",
        ActiveProfileName,
        function(value) UseProfile(value) end,
        function()
            local list = {}
            for _, name in ipairs(ProfileNames()) do
                table.insert(list, { name, name == charKey and T("YOUR_CHARACTER", name) or name })
            end
            return list
        end)
    Try(Button, "PROFILE_NEW", function() StaticPopup_Show("EMAPLATES_NEW_PROFILE") end)
    local delRow = Try(Button, "PROFILE_DELETE", AskDeleteActiveProfile)
    Need(delRow, function() return ActiveProfileName() ~= charKey end, "NEED_OTHER_PROFILE")

    ------------------------------------------------------------------ General
    Try(Header, "HEADER_GENERAL")
    Try(CVarToggle, "nameplateShowAll", "SHOW_ALL")
    Try(CVarToggle, "nameplateShowOffscreen", "OFFSCREEN")

    -- Size: same steps as Blizzard's "Nameplate Size" slider, as a list with clear names
    if GetCVarString("nameplateSize") ~= nil and Enum and type(Enum.NamePlateSize) == "table" then
        local SIZE_KEYS = { Small = "SIZE_SMALL", Medium = "SIZE_MEDIUM", Large = "SIZE_LARGE", ExtraLarge = "SIZE_EXTRALARGE", Huge = "SIZE_HUGE" }
        local sizes = {}
        for key, value in pairs(Enum.NamePlateSize) do
            if type(value) == "number" then table.insert(sizes, { value, key }) end
        end
        table.sort(sizes, function(x, y) return x[1] < y[1] end)
        if #sizes > 0 then
            local sizeRow = Try(Dropdown, "SIZE",
                function()
                    local v = pendingCVars.nameplateSize or GetCVarString("nameplateSize")
                    return tonumber(v)
                end,
                function(value)
                    if type(value) ~= "number" then return end
                    if not SetCVarSafe("nameplateSize", tostring(value)) then
                        print(PREFIX .. T("MSG_COMBAT_DEFERRED"))
                    end
                end,
                function()
                    local list = {}
                    for _, s in ipairs(sizes) do
                        local textKey = SIZE_KEYS[s[2]]
                        table.insert(list, { s[1], textKey and T(textKey) or tostring(s[2]) })
                    end
                    return list
                end,
                "BLIZZ_NOTE")
            if sizeRow then BlizzTag(sizeRow, sizeRow.control) end
        end
    end

    -- Stacking: nameplates line up one under another, or overlap
    local STACK = Enum and Enum.NamePlateStackType
    local getBit = (C_CVar and C_CVar.GetCVarBitfield) or GetCVarBitfield
    local setBit = (C_CVar and C_CVar.SetCVarBitfield) or SetCVarBitfield
    if GetCVarString("nameplateStackingTypes") ~= nil and type(STACK) == "table"
        and type(STACK.Enemy) == "number" and type(STACK.Friendly) == "number" and getBit and setBit then
        local function On(index) return getBit("nameplateStackingTypes", index) == true end
        local stackRow = Try(Dropdown, "STACKING",
            function()
                local e, f = On(STACK.Enemy), On(STACK.Friendly)
                if e and f then return 3 elseif e then return 1 elseif f then return 2 end
                return 0
            end,
            function(value)
                if type(value) ~= "number" then return end
                if InCombatLockdown() then
                    print(PREFIX .. T("MSG_COMBAT_STACKING"))
                    return
                end
                setBit("nameplateStackingTypes", STACK.Enemy, value == 1 or value == 3)
                setBit("nameplateStackingTypes", STACK.Friendly, value == 2 or value == 3)
            end,
            function()
                return {
                    { 1, T("STACKING_ENEMY") },
                    { 2, T("STACKING_ALLY") },
                    { 3, T("STACKING_ALL") },
                    { 0, T("STACKING_NONE") },
                }
            end,
            "BLIZZ_NOTE")
        if stackRow then BlizzTag(stackRow, stackRow.control) end
    end

    if Settings.NAMEPLATE_OPTIONS_CATEGORY_ID and Settings.OpenToCategory then
        Try(Button, "BLIZZ_PAGE", function() Settings.OpenToCategory(Settings.NAMEPLATE_OPTIONS_CATEGORY_ID) end)
    end

    ------------------------------------------------------------------ Allies
    Try(Header, "HEADER_ALLIES")
    Try(CVarToggle, "nameplateShowFriendlyPlayers", "ALLY_PLATES")
    local barsRow = Try(Dropdown, "ALLY_BARS",
        function() return Opt("friendBars") end,
        function(value)
            if profile and type(value) == "number" then profile.friendBars = value end
            Safe(ApplyBarsMode)
        end,
        function()
            return {
                { 1, T("ALLY_BARS_NEVER") },
                { 2, T("ALLY_BARS_GROUP") },
                { 4, T("ALLY_BARS_PARTY") },
                { 5, T("ALLY_BARS_RAID") },
                { 3, T("ALLY_BARS_ALWAYS") },
                { 0, T("ALLY_BARS_KEEP") },
            }
        end)
    Need(barsRow, AllyPlates, "NEED_ALLY_PLATES")
    Try(CVarToggle, "UnitNameFriendlyPlayerName", "ALLY_NAMES")
    Need(Try(CVarToggle, "nameplateUseClassColorForFriendlyPlayerUnitNames", "ALLY_NAME_CLASS"),
        AllyPlates, "NEED_ALLY_PLATES")
    local ccBarRow = Try(CVarToggle, "nameplateShowFriendlyClassColor", "ALLY_BAR_CLASS")
    Need(ccBarRow, AllyPlates, "NEED_ALLY_PLATES")
    Need(ccBarRow, AnyAllyBars, "NEED_ALLY_BARS")
    local guildRow = Try(Toggle, "nameplate", "GUILD")
    Need(guildRow, AllyPlates, "NEED_ALLY_PLATES")
    local myRow = guildRow and Try(Toggle, "myGuildColor", "MY_GUILD", guildRow)
    if myRow then
        Try(Color, "myGuildColorValue", "MY_GUILD_COLOR", myRow)
    end
    Need(Try(Toggle, "roleParty", "ROLE_PARTY"), AllyPlates, "NEED_ALLY_PLATES")
    Need(Try(Toggle, "roleRaid", "ROLE_RAID"), AllyPlates, "NEED_ALLY_PLATES")
    Need(Try(Toggle, "classIcon", "CLASS_ICON"), AllyPlates, "NEED_ALLY_PLATES")
    local allyRow = Try(Toggle, "outline", "ALLY_OUTLINE")
    Need(allyRow, AllyPlates, "NEED_ALLY_PLATES")
    Need(allyRow, AnyAllyBars, "NEED_ALLY_BARS")
    if allyRow then
        Need(Try(Color, "outlineColorAlly", "COLOR_SOLO", allyRow),
            function() return AllyBarsIn("solo") end, "NEED_ALLY_BARS_SOLO")
        Need(Try(Color, "outlineColorParty", "COLOR_PARTY", allyRow),
            function() return AllyBarsIn("party") end, "NEED_ALLY_BARS_PARTY")
        Need(Try(Color, "outlineColorRaid", "COLOR_RAID", allyRow),
            function() return AllyBarsIn("raid") end, "NEED_ALLY_BARS_RAID")
    end

    ------------------------------------------------------------------ Enemies
    local function EnemyPlates() return CVarOn("nameplateShowEnemies") end
    Try(Header, "HEADER_ENEMIES")
    local enemyMaster = Try(CVarToggle, "nameplateShowEnemies", "ENEMY_PLATES")
    if enemyMaster then
        Try(CVarToggle, "nameplateShowEnemyMinions", "ENEMY_MINIONS", enemyMaster)
        Try(CVarToggle, "nameplateShowEnemyMinus", "ENEMY_MINOR", enemyMaster)
    end
    Try(CVarToggle, "UnitNameEnemyPlayerName", "ENEMY_NAMES")
    Need(Try(CVarToggle, "nameplateShowClassColor", "ENEMY_BAR_CLASS"), EnemyPlates, "NEED_ENEMY_PLATES")
    Need(Try(Toggle, "comboPoints", "COMBO"), EnemyPlates, "NEED_ENEMY_PLATES")
    local enemyRow = Try(Toggle, "outlineEnemy", "ENEMY_OUTLINE")
    Need(enemyRow, EnemyPlates, "NEED_ENEMY_PLATES")
    if enemyRow then
        Try(Color, "outlineColorEnemy", "COLOR_ENEMY", enemyRow)
    end

    ------------------------------------------------------------------ NPCs
    Try(Header, "HEADER_NPC")
    if GetCVarString("UnitNameNPC") ~= nil then
        -- same as Blizzard's "NPC Names" list: 5 choices, each one = a combination of CVars
        local NPC_CVARS = { "UnitNameFriendlySpecialNPCName", "UnitNameHostleNPC", "UnitNameInteractiveNPC", "UnitNameNPC", "ShowQuestUnitCircles" }
        local NPC_MODES = {
            [1] = { "1", "0", "0", "0", "0" },
            [2] = { "1", "1", "0", "0", "1" },
            [3] = { "1", "1", "1", "0", "1" },
            [4] = { "0", "0", "0", "1", "1" },
            [5] = { "0", "0", "0", "0", "1" },
        }
        local npcNamesRow = Try(Dropdown, "NPC_NAMES",
            function()
                if CVarOn("UnitNameNPC") then return 4 end
                local special, hostile = CVarOn("UnitNameFriendlySpecialNPCName"), CVarOn("UnitNameHostleNPC")
                if special and hostile and CVarOn("UnitNameInteractiveNPC") then return 3 end
                if special and hostile then return 2 end
                if special then return 1 end
                return 5
            end,
            function(value)
                local mode = NPC_MODES[value]
                if not mode then return end
                local applied = true
                for i, cvar in ipairs(NPC_CVARS) do
                    if GetCVarString(cvar) ~= nil and not SetCVarSafe(cvar, mode[i]) then applied = false end
                end
                if not applied then print(PREFIX .. T("MSG_COMBAT_DEFERRED")) end
            end,
            function()
                return {
                    { 1, T("NPC_NAMES_QUEST") },
                    { 2, T("NPC_NAMES_HOSTILE") },
                    { 3, T("NPC_NAMES_INTERACTIVE") },
                    { 4, T("NPC_NAMES_ALL") },
                    { 5, T("NPC_NAMES_NONE") },
                }
            end,
            "BLIZZ_NOTE")
        if npcNamesRow then BlizzTag(npcNamesRow, npcNamesRow.control) end
    end
    Try(CVarToggle, "nameplateShowFriendlyNpcs", "NPC_PLATES")
    local npcRow = Try(Toggle, "outlineNpc", "NPC_OUTLINE")
    Need(npcRow, function() return CVarOn("nameplateShowFriendlyNpcs") end, "NEED_NPC_PLATES")
    if npcRow then
        Try(Color, "outlineColorNpc", "COLOR_NPC", npcRow)
    end

    ------------------------------------------------------------------ Tooltip
    Try(Header, "HEADER_TOOLTIP")
    Try(Toggle, "tooltip", "TOOLTIP_GUILD")

    content:SetHeight(-y + 16)

    -- called by Blizzard's window: when shown and on the "Defaults" button
    panel.OnRefresh = function() RefreshPanel() end
    panel.OnDefault = function()
        if not profile then return end
        for k, val in pairs(DEFAULTS) do profile[k] = val end
        Safe(ApplyBarsMode)
        Safe(RefreshAllPlates)
        RefreshPanel()
    end
    panel:SetScript("OnShow", RefreshPanel)
end

local function RegisterOptions()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    BuildPanel()
    category = Settings.RegisterCanvasLayoutCategory(panel, "EmaPlates")
    Settings.RegisterAddOnCategory(category)
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON then return end
    self:UnregisterEvent("ADDON_LOADED")
    Safe(SetupDB)
    Safe(ApplyLanguage)
    if not profile then profile = CopyDefaults() end -- safety net
    Safe(RegisterOptions)
end)

----------------------------------------------------------------------------
-- /emaplates         : opens the options
-- /emaplates errors  : shows the last caught error (if there was one); "erori" works too
----------------------------------------------------------------------------
-- click on EmaPlates in the addon menu next to the minimap (Addon Compartment)
function EmaPlates_OnAddonCompartmentClick()
    if category and Settings and Settings.OpenToCategory then Settings.OpenToCategory(category:GetID()) end
end

SLASH_EMAPLATES1 = "/emaplates"
SLASH_EMAPLATES2 = "/ep"
SlashCmdList.EMAPLATES = function(msg)
    msg = (msg or ""):lower()
    if msg == "debug" then
        local P = function(...) print("|cff33ff99EmaPlates|r", ...) end
        P("version:", tostring(C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")),
          " name style:", tostring(NamePlateSetupOptions and NamePlateSetupOptions.unitNameAnchorStyle),
          " name above bars:", tostring(NameAboveBars()))
        P("nameplate opt:", tostring(Opt("nameplate")), " tooltip opt:", tostring(Opt("tooltip")),
          " role party:", tostring(Opt("roleParty")), " role raid:", tostring(Opt("roleRaid")), " in raid:", tostring(IsInRaid()))
        local n = 0
        for _, plate in pairs(C_NamePlate.GetNamePlates() or {}) do
            n = n + 1
            local ok, err = pcall(function()
                local f = plate.UnitFrame
                if f then
                    local ok2, err2 = pcall(UpdateGuild, f)
                    if not ok2 then P("plate", n, "guild err:", tostring(err2)) end
                    local ok3, err3 = pcall(UpdateRole, f)
                    if not ok3 then P("plate", n, "role err:", tostring(err3)) end
                    if f.unit then P("plate", n, "role:", tostring(UnitGroupRolesAssigned(f.unit)), "in group:", tostring(InMyGroup(f.unit))) end
                end
                local u = f and f.unit
                local fs = f and texts[f]
                P(("plate %d: forbidden=%s unitFrame=%s unit=%s player=%s friend=%s nameShown=%s guild=%s ourText=%s"):format(n,
                    tostring(plate:IsForbidden()), tostring(f ~= nil), tostring(u),
                    tostring(f and f.IsPlayer and f:IsPlayer()), tostring(f and f.IsFriend and f:IsFriend()),
                    tostring(f and f.name and f.name:IsShown()),
                    tostring(u and GetGuildInfo(u)), tostring(fs and fs:IsShown())))
            end)
            if not ok then P("plate", n, "debug err:", tostring(err)) end
        end
        P(T("MSG_DEBUG_SUMMARY", tostring(n), tostring(lastError)))
        return
    end
    if msg ~= "erori" and msg ~= "errors" and category and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
        return
    end
    if lastError then
        print(PREFIX .. T("MSG_LAST_ERROR", tostring(lastError)))
    else
        print(PREFIX .. T("MSG_NO_ERROR"))
    end
end
