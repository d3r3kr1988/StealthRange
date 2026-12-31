local _, class = UnitClass("player")
if class ~= "ROGUE" and class ~= "DRUID" then return end

-- {yards, items...}: Classic-era items; the first one that answers is used
local CHECKS = {
  {5, 8149, 15826, 22432}, {10, 17689, 9606, 10699}, {15, 4559},
  {20, 10645, 1191, 4388}, {25, 13289}, {30, 835, 1404, 17202},
  {35, 18904}, {40, 4945},
}
local db = { pad = 0, base = 12 }
local plates = {}   -- unit -> indicator
local pool = {}     -- nameplate -> indicator (reused)

local function inRange(check, unit)
  for i = 2, #check do
    local ok, result = pcall(C_Item.IsItemInRange, check[i], unit)
    if ok and result ~= nil then return result, check[i] end
  end
end

-- Returns lower, upper yard bounds; nil if no check answered
local function bracket(unit)
  local lower, answered = 0, false
  for _, c in ipairs(CHECKS) do
    local r = inRange(c, unit)
    if r == true then return lower, c[1] end
    if r == false then lower, answered = c[1], true end
  end
  if answered then return lower, nil end
end

local function radiusAt(diff) -- diff = mob level minus yours
  return math.max(5, math.min(45, db.base + diff))
end

local function radiusFor(unit)
  local mob, me = UnitLevel(unit), UnitLevel("player")
  if mob < 0 then return 45 end -- skull level
  return radiusAt(mob - me)
end

local function relevant(unit)
  if not UnitCanAttack("player", unit) or UnitIsDead(unit) then return false end
  if UnitIsPlayer(unit) or UnitAffectingCombat(unit) then return false end
  local reaction = UnitReaction(unit, "player")
  return not reaction or reaction < 4 -- neutral mobs don't pull on proximity
end

local function indicator(plate)
  local f = pool[plate]
  if f then return f end
  f = CreateFrame("Frame", nil, plate)
  f:SetSize(18, 18)
  f:SetPoint("BOTTOM", plate, "TOP", 0, 2)
  f.dot = f:CreateTexture(nil, "OVERLAY")
  f.dot:SetAllPoints()
  f.dot:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
  f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  f.text:SetPoint("LEFT", f, "RIGHT", 4, 0)
  pool[plate] = f
  return f
end

local calTime      -- set when you enter combat during calibration

-- Estimated distance: anchor when a range step is crossed, then count down by speed.
-- Assumes you walk straight at a mob that is standing still.
local function track(f, lower, upper, dt)
  upper = upper or math.huge
  f.speed = GetUnitSpeed("player")
  if f.upper and upper < f.upper then f.est = upper
  elseif f.upper and upper > f.upper then f.est = lower
  elseif f.est then f.est = math.max(lower, math.min(upper, f.est - f.speed * dt)) end
  f.upper, f.seen = upper, GetTime()
end

local function logPull()
  local found, count = nil, 0
  for unit, f in pairs(plates) do
    if f.seen and calTime - f.seen < 1 and UnitAffectingCombat(unit) then
      found, count = f, count + 1
    end
  end
  if count == 0 then return false end
  if count > 1 then
    print("StealthRange: more than one mob in combat, pull not logged")
  elseif not found.est then
    print("StealthRange: couldn't measure; start more than 40 yd away")
  else
    local pulled = math.max(0, found.est - found.speed * math.max(0, calTime - found.seen))
    table.insert(db.pulls, { diff = found.diff, radius = found.radius, pulled = pulled })
    print(("StealthRange: level %+d, warned at %s, pulled at %.0f yd (estimate %d)"):format(
      found.diff, found.warned and ("%.0f"):format(found.warned) or "?", pulled, found.radius))
  end
  return true
end

local function results()
  local far, n = {}, {}
  for _, p in ipairs(db.pulls) do
    far[p.diff] = math.max(far[p.diff] or 0, p.pulled)
    n[p.diff] = (n[p.diff] or 0) + 1
  end
  local best
  for diff, pulled in pairs(far) do
    local radius = radiusAt(diff)
    print(("Level %+d: %d pull(s), farthest %.0f yd, estimate %d yd"):format(diff, n[diff], pulled, radius))
    -- padding that makes STEALTH appear at least 1 yd before the farthest pull
    local below = 0
    for _, c in ipairs(CHECKS) do
      if c[1] >= pulled + 1 then break end
      below = c[1]
    end
    best = math.max(best or -99, below - radius)
  end
  if best then
    print("Suggested setting: /sr pad " .. best .. " (you have " .. db.pad .. ")")
  else
    print("StealthRange: no pulls logged yet")
  end
end

local function update(unit, f, dt)
  if not relevant(unit) then f:Hide() return end
  local lower, upper = bracket(unit)
  if not lower then f:Hide() return end
  track(f, lower, upper, dt)
  f.radius = radiusFor(unit)
  local mob = UnitLevel(unit)
  f.diff = mob > 0 and mob - UnitLevel("player") or nil
  local margin = lower - f.radius -- conservative: nearest it could be
  if margin <= db.pad then f.warned = f.warned or f.est
  elseif margin > db.pad + 5 then f.warned = nil end
  if not f.diff then f.seen = nil end -- skull mobs aren't logged
  local t = math.max(0, math.min(1, margin / 15))
  f.r, f.g = math.min(1, 2 - 2 * t), math.min(1, 2 * t)
  f.text:SetText(margin <= db.pad and "STEALTH" or "")
  f:Show()
end

local elapsed = 0
local main = CreateFrame("Frame")
main:SetScript("OnUpdate", function(_, dt)
  -- fade toward the target color so range steps don't snap
  local k = math.min(1, dt * 6)
  for _, f in pairs(plates) do
    if f.r then
      f.cr = (f.cr or f.r) + (f.r - (f.cr or f.r)) * k
      f.cg = (f.cg or f.g) + (f.g - (f.cg or f.g)) * k
      f.dot:SetVertexColor(f.cr, f.cg, 0)
      f.text:SetTextColor(f.cr, f.cg, 0)
    end
  end
  if calTime and (logPull() or GetTime() - calTime > 0.5) then calTime = nil end
  elapsed = elapsed + dt
  if elapsed < 0.1 then return end
  local step = elapsed
  elapsed = 0
  -- range checks are blocked in combat; nothing to show while stealthed
  local off = InCombatLockdown() or IsStealthed() or UnitIsDeadOrGhost("player")
  for unit, f in pairs(plates) do
    if off then f:Hide() else update(unit, f, step) end
  end
end)

main:RegisterEvent("PLAYER_LOGIN")
main:RegisterEvent("PLAYER_REGEN_DISABLED")
main:RegisterEvent("NAME_PLATE_UNIT_ADDED")
main:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
main:SetScript("OnEvent", function(_, event, unit)
  if event == "PLAYER_LOGIN" then
    StealthRangeDB = StealthRangeDB or db
    db = StealthRangeDB
    db.pulls = db.pulls or {}
    db.base = db.base or 12
    for _, c in ipairs(CHECKS) do
      for i = 2, #c do C_Item.RequestLoadItemDataByID(c[i]) end
    end
  elseif event == "PLAYER_REGEN_DISABLED" then
    if db.calibrating then calTime = GetTime() end
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if plate then
      local f = indicator(plate)
      f.r, f.cr, f.cg = nil, nil, nil
      f.est, f.upper, f.seen, f.warned = nil, nil, nil, nil
      f:Hide()
      plates[unit] = f
    end
  elseif plates[unit] then
    plates[unit]:Hide()
    plates[unit] = nil
  end
end)

SLASH_STEALTHRANGE1 = "/sr"
SlashCmdList.STEALTHRANGE = function(msg)
  local pad = tonumber(msg:match("^pad%s+(-?%d+)"))
  if pad then
    db.pad = pad
    print("StealthRange: warning buffer set to " .. pad .. " yd")
  elseif msg:match("^base") then
    local base = tonumber(msg:match("^base%s+(%d+)$"))
    if base then db.base = base end
    print("StealthRange: base radius " .. db.base .. " yd, padding " .. db.pad)
  elseif msg == "calibrate" then
    db.calibrating = not db.calibrating
    print("StealthRange: calibration " .. (db.calibrating and "ON" or "OFF"))
  elseif msg == "results" then
    results()
  elseif msg == "clear" then
    db.pulls = {}
    print("StealthRange: logged pulls cleared")
  elseif msg == "test" and UnitExists("target") then
    for _, c in ipairs(CHECKS) do
      local r, item = inRange(c, "target")
      print(c[1] .. " yd: " .. tostring(r) .. (item and (" (item " .. item .. ")") or ""))
    end
  else
    print("/sr base 12, /sr pad 0, /sr test, /sr calibrate, /sr results, /sr clear")
  end
end
