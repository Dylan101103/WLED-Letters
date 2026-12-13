--[[
  WLED Letters - grandMA3 plugin
  ------------------------------------------------------------
  Builds one Group per character (A-Z, 0-9, a few symbols) that
  selects the pixels of a WLED matrix forming that character.

  Assumes the WLED matrix is patched in MA as one single-pixel
  fixture per LED, with consecutive Fixture IDs in the same order
  as the LED data (WLED driven via Art-Net / sACN).

  Edit the CONFIG block, import the plugin, run it.
  Everything it stores is one Undo step ("Oops" to revert).
]]

local pluginName    = select(1, ...)
local componentName = select(2, ...)
local signalTable   = select(3, ...)
local myHandle      = select(4, ...)

---------------------------------------------------------------
-- CONFIG
---------------------------------------------------------------
local CONFIG = {
  WIDTH        = 32,      -- matrix width in pixels
  HEIGHT       = 8,       -- matrix height in pixels
  START_FID    = 1001,    -- Fixture ID of LED #0 (first pixel in the data chain)
  FID_STEP     = 1,       -- FID increment per LED (1 = consecutive)
  SELECT_WORD  = "Fixture", -- or "Channel" if you patched with CIDs

  -- How the LED chain runs through the matrix (match WLED 2D setup)
  -- If WLED has the panel set up as a 2D Matrix, WLED remaps incoming
  -- Art-Net/sACN itself and expects plain rows from the top-left
  -- (TL / rows / no zig-zag) whatever the physical wiring is.
  -- Only match the physical wiring if WLED is set to "1D Strip".
  START_CORNER = "TL",    -- where LED #0 is: "TL", "TR", "BL", "BR"
  ORDER        = "rows",  -- "rows" (horizontal) or "cols" (vertical)
  SERPENTINE   = false,   -- true if every other row/column runs backwards

  -- Letter placement / size
  -- Each character is 5 wide x 8 tall. A "slot" is one character
  -- position across the display; SLOTS lists each slot's left column
  -- (0-based). 0,6,12,18,24 = 5 characters with a 1-px gap.
  SLOTS        = {0, 6, 12, 18, 24},
  SCALE        = 1,       -- leave at 1 for an 8-tall display
  OFFSET_Y     = 0,       -- top row of the characters

  -- Groups: slot 1 uses GROUP_START.., slot 2 GROUP_START+SLOT_STEP.., etc.
  -- e.g. 501 = slot1 A, 502 = slot1 B ... 601 = slot2 A ...
  GROUP_START  = 501,
  SLOT_STEP    = 100,     -- must be >= number of CHARS
  NAME_PREFIX  = "S%d ",  -- %d = slot number -> "S1 A", "S2 A" ...
  CHARS        = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?-.+:",
  STORE_ALL    = true,    -- also store a whole-matrix group at GROUP_START - 1
  PRINT_PREVIEW = true,   -- print ASCII preview of each letter to System Monitor
}

---------------------------------------------------------------
-- 5x8 FONT  ('#' = on)
---------------------------------------------------------------
local FONT = {
  A={".###.","#...#","#...#","#...#","#####","#...#","#...#","#...#"},
  B={"####.","#...#","#...#","####.","#...#","#...#","#...#","####."},
  C={".###.","#...#","#....","#....","#....","#....","#...#",".###."},
  D={"###..","#..#.","#...#","#...#","#...#","#...#","#..#.","###.."},
  E={"#####","#....","#....","#....","####.","#....","#....","#####"},
  F={"#####","#....","#....","#....","####.","#....","#....","#...."},
  G={".###.","#...#","#....","#.###","#...#","#...#","#...#",".####"},
  H={"#...#","#...#","#...#","#...#","#####","#...#","#...#","#...#"},
  I={".###.","..#..","..#..","..#..","..#..","..#..","..#..",".###."},
  J={"..###","...#.","...#.","...#.","...#.","...#.","#..#.",".##.."},
  K={"#...#","#..#.","#.#..","##...","##...","#.#..","#..#.","#...#"},
  L={"#....","#....","#....","#....","#....","#....","#....","#####"},
  M={"#...#","##.##","#.#.#","#.#.#","#.#.#","#...#","#...#","#...#"},
  N={"#...#","#...#","#...#","##..#","#.#.#","#..##","#...#","#...#"},
  O={".###.","#...#","#...#","#...#","#...#","#...#","#...#",".###."},
  P={"####.","#...#","#...#","#...#","####.","#....","#....","#...."},
  Q={".###.","#...#","#...#","#...#","#...#","#.#.#","#..#.",".##.#"},
  R={"####.","#...#","#...#","#...#","####.","#.#..","#..#.","#...#"},
  S={".####","#....","#....","#....",".###.","....#","....#","####."},
  T={"#####","..#..","..#..","..#..","..#..","..#..","..#..","..#.."},
  U={"#...#","#...#","#...#","#...#","#...#","#...#","#...#",".###."},
  V={"#...#","#...#","#...#","#...#","#...#","#...#",".#.#.","..#.."},
  W={"#...#","#...#","#...#","#.#.#","#.#.#","#.#.#","#.#.#",".#.#."},
  X={"#...#","#...#",".#.#.","..#..","..#..",".#.#.","#...#","#...#"},
  Y={"#...#","#...#",".#.#.","..#..","..#..","..#..","..#..","..#.."},
  Z={"#####","....#","....#","...#.","..#..",".#...","#....","#####"},
  ["0"]={".###.","#...#","#..##","#.#.#","#.#.#","##..#","#...#",".###."},
  ["1"]={"..#..",".##..","..#..","..#..","..#..","..#..","..#..",".###."},
  ["2"]={".###.","#...#","....#","....#","...#.","..#..",".#...","#####"},
  ["3"]={".###.","#...#","....#","..##.","....#","....#","#...#",".###."},
  ["4"]={"...#.","..##.",".#.#.","#..#.","#####","...#.","...#.","...#."},
  ["5"]={"#####","#....","####.","....#","....#","....#","#...#",".###."},
  ["6"]={"..##.",".#...","#....","####.","#...#","#...#","#...#",".###."},
  ["7"]={"#####","....#","...#.","..#..",".#...",".#...",".#...",".#..."},
  ["8"]={".###.","#...#","#...#",".###.","#...#","#...#","#...#",".###."},
  ["9"]={".###.","#...#","#...#","#...#",".####","....#","...#.",".##.."},
  ["!"]={"..#..","..#..","..#..","..#..","..#..","..#..",".....","..#.."},
  ["?"]={".###.","#...#","....#","...#.","..#..","..#..",".....","..#.."},
  ["-"]={".....",".....",".....",".....","#####",".....",".....","....."},
  ["."]={".....",".....",".....",".....",".....",".....",".....","..#.."},
  ["+"]={".....","..#..","..#..","..#..","#####","..#..","..#..","....."},
  [":"]={".....","..#..",".....",".....",".....",".....","..#..","....."},
}
local GLYPH_W, GLYPH_H = 5, 8

---------------------------------------------------------------
-- Helpers
---------------------------------------------------------------
local out = Printf or print

-- (x, y) on the matrix, 0-based from top-left -> LED index in the chain
local function ledIndex(x, y)
  local c, W, H = CONFIG, CONFIG.WIDTH, CONFIG.HEIGHT
  -- re-orient so LED #0 sits at our local (0,0)
  if c.START_CORNER == "TR" or c.START_CORNER == "BR" then x = W - 1 - x end
  if c.START_CORNER == "BL" or c.START_CORNER == "BR" then y = H - 1 - y end

  if c.ORDER == "cols" then
    if c.SERPENTINE and (x % 2 == 1) then y = H - 1 - y end
    return x * H + y
  else
    if c.SERPENTINE and (y % 2 == 1) then x = W - 1 - x end
    return y * W + x
  end
end

local function fidAt(x, y)
  return CONFIG.START_FID + ledIndex(x, y) * CONFIG.FID_STEP
end

-- list of FIDs lit for one character
local function fidsForChar(ch, ox)
  local g = FONT[ch]
  if not g then return nil end
  local s = CONFIG.SCALE
  local oy = CONFIG.OFFSET_Y or math.floor((CONFIG.HEIGHT - GLYPH_H * s) / 2)
  local fids, clipped = {}, false
  for gy = 1, GLYPH_H do
    local row = g[gy]
    for gx = 1, GLYPH_W do
      if row:sub(gx, gx) == "#" then
        for sy = 0, s - 1 do
          for sx = 0, s - 1 do
            local x = ox + (gx - 1) * s + sx
            local y = oy + (gy - 1) * s + sy
            if x >= 0 and x < CONFIG.WIDTH and y >= 0 and y < CONFIG.HEIGHT then
              fids[#fids + 1] = fidAt(x, y)
            else
              clipped = true
            end
          end
        end
      end
    end
  end
  table.sort(fids)
  return fids, clipped
end

-- {1,2,3,7,9,10} -> "1 Thru 3 + 7 + 9 Thru 10"
local function compress(fids)
  local parts, i = {}, 1
  local step = CONFIG.FID_STEP
  while i <= #fids do
    local j = i
    while j < #fids and fids[j + 1] == fids[j] + step do j = j + 1 end
    if j > i then
      parts[#parts + 1] = fids[i] .. " Thru " .. fids[j]
    else
      parts[#parts + 1] = tostring(fids[i])
    end
    i = j + 1
  end
  return table.concat(parts, " + ")
end

local function preview(ch)
  local g = FONT[ch]
  out("[" .. ch .. "]")
  for _, row in ipairs(g) do out("  " .. row:gsub("%.", " ")) end
end

---------------------------------------------------------------
-- Settings popup
---------------------------------------------------------------
local VAR_PREFIX = "WLEDLtr_"   -- last-used settings live in UserVars

-- keys edited in the popup: {config key, label, kind}
local NUM_FIELDS = {
  {"WIDTH",       "Width (px)"},
  {"HEIGHT",      "Height (px)"},
  {"START_FID",   "First Pixel ID"},
  {"FID_STEP",    "ID Step"},
  {"OFFSET_Y",    "Top Row (0-based)"},
  {"SCALE",       "Scale"},
  {"GROUP_START", "First Group"},
  {"SLOT_STEP",   "Group Step per Slot"},
}
local TEXT_FIELDS = {
  {"SLOTS",       "Slot Columns (e.g. 0,6,12)"},
  {"CHARS",       "Characters"},
  {"NAME_PREFIX", "Name Prefix (%d = slot)"},
}
local CHOICES = {
  {"START_CORNER", "First LED Corner", {"TL", "TR", "BL", "BR"}},
  {"ORDER",        "Wiring Direction", {"rows", "cols"}},
  {"SELECT_WORD",  "Select By",        {"Fixture", "Channel"}},
}
local TOGGLES = {
  {"SERPENTINE",    "Zig-zag (serpentine)"},
  {"STORE_ALL",     "Store whole-matrix group"},
  {"PRINT_PREVIEW", "Print preview to System Monitor"},
}

local function slotsToString(t)
  local s = {}
  for i, v in ipairs(t) do s[i] = tostring(v) end
  return table.concat(s, ",")
end

local function parseSlots(str)
  local t = {}
  for n in tostring(str):gmatch("%-?%d+") do t[#t + 1] = tonumber(n) end
  return (#t > 0) and t or nil
end

-- load / save last-used values (strings in UserVars)
local function loadSaved()
  if not (GetVar and UserVars) then return end
  local uv = UserVars()
  -- GetVar returns *nothing* (not nil) for an unset var; force a single value
  local function get(k)
    local ok, v = pcall(GetVar, uv, VAR_PREFIX .. k)
    if not ok or v == nil or v == "" then return nil end
    return v
  end
  for _, f in ipairs(NUM_FIELDS) do
    local raw = get(f[1])
    local v = raw ~= nil and tonumber(raw) or nil
    if v then CONFIG[f[1]] = v end
  end
  local v = get("SLOTS");       if v then CONFIG.SLOTS = parseSlots(v) or CONFIG.SLOTS end
  v = get("CHARS");             if v then CONFIG.CHARS = tostring(v) end
  v = get("NAME_PREFIX");       if v then CONFIG.NAME_PREFIX = tostring(v) end
  for _, f in ipairs(CHOICES) do
    v = get(f[1])
    if v then
      for _, opt in ipairs(f[3]) do if opt == tostring(v) then CONFIG[f[1]] = opt end end
    end
  end
  for _, f in ipairs(TOGGLES) do
    v = get(f[1]); if v ~= nil then CONFIG[f[1]] = (tostring(v) == "1" or v == true) end
  end
end

local function saveCurrent()
  if not (SetVar and UserVars) then return end
  local uv = UserVars()
  local function set(k, v) SetVar(uv, VAR_PREFIX .. k, v) end
  for _, f in ipairs(NUM_FIELDS) do set(f[1], tostring(CONFIG[f[1]])) end
  set("SLOTS", slotsToString(CONFIG.SLOTS))
  set("CHARS", CONFIG.CHARS)
  set("NAME_PREFIX", CONFIG.NAME_PREFIX)
  for _, f in ipairs(CHOICES) do set(f[1], CONFIG[f[1]]) end
  for _, f in ipairs(TOGGLES) do set(f[1], CONFIG[f[1]] and "1" or "0") end
end

-- returns true = go, false = cancelled
local function settingsPopup()
  if not MessageBox then return true end   -- running outside MA: use CONFIG as-is
  local err = nil

  while true do
    local inputs, selectors, states = {}, {}, {}

    for _, f in ipairs(NUM_FIELDS) do
      inputs[#inputs + 1] = {
        name = f[2], value = tostring(CONFIG[f[1]] or ""),
        whiteFilter = "0123456789", vkPlugin = "NumericInput",
      }
    end
    for _, f in ipairs(TEXT_FIELDS) do
      local val = (f[1] == "SLOTS") and slotsToString(CONFIG.SLOTS) or tostring(CONFIG[f[1]])
      inputs[#inputs + 1] = { name = f[2], value = val, vkPlugin = "TextInput" }
    end
    for _, f in ipairs(CHOICES) do
      local values, sel = {}, 1
      for i, opt in ipairs(f[3]) do
        values[opt] = i
        if opt == CONFIG[f[1]] then sel = i end
      end
      selectors[#selectors + 1] = { name = f[2], values = values, selectedValue = sel, type = 1 }
    end
    for _, f in ipairs(TOGGLES) do
      states[#states + 1] = { name = f[2], state = CONFIG[f[1]] and true or false }
    end

    local r = MessageBox({
      title = "WLED Letters - Settings",
      message = (err and ("ERROR: " .. err .. "\n\n") or "") ..
        "Characters are 5 wide x 8 tall. Groups in the range will be overwritten.",
      commands = { {value = 1, name = "Create Groups"}, {value = 0, name = "Cancel"} },
      inputs = inputs, selectors = selectors, states = states,
      backColor = "Global.Default",
    })

    if not r or r.result ~= 1 then return false end

    -- read back
    err = nil
    for _, f in ipairs(NUM_FIELDS) do
      local v = tonumber(r.inputs[f[2]])
      if not v then err = f[2] .. " must be a number" break end
      CONFIG[f[1]] = math.floor(v)
    end
    if not err then
      local slots = parseSlots(r.inputs[TEXT_FIELDS[1][2]])
      if not slots then err = "Slot Columns needs at least one number" else CONFIG.SLOTS = slots end
    end
    if not err then
      local chars = r.inputs[TEXT_FIELDS[2][2]] or ""
      chars = chars:upper():gsub("%s", "")
      if chars == "" then err = "Characters can't be empty" else CONFIG.CHARS = chars end
      CONFIG.NAME_PREFIX = r.inputs[TEXT_FIELDS[3][2]] or CONFIG.NAME_PREFIX
    end
    for _, f in ipairs(CHOICES) do
      local idx = r.selectors[f[2]]
      if idx and f[3][idx] then CONFIG[f[1]] = f[3][idx] end
    end
    for _, f in ipairs(TOGGLES) do
      if r.states[f[2]] ~= nil then CONFIG[f[1]] = r.states[f[2]] and true or false end
    end

    if not err then
      local c = CONFIG
      if c.WIDTH < 1 or c.HEIGHT < 1 then err = "Width/Height must be at least 1"
      elseif c.SCALE < 1 then err = "Scale must be at least 1"
      elseif c.FID_STEP < 1 then err = "ID Step must be at least 1"
      elseif c.SLOT_STEP < #c.CHARS then err = "Group Step per Slot must be >= number of characters (" .. #c.CHARS .. ")"
      elseif c.STORE_ALL and c.GROUP_START < 2 then err = "First Group must be 2+ when storing the whole-matrix group"
      elseif not pcall(string.format, c.NAME_PREFIX, 1) then err = "Name Prefix has a bad % code (use %d for the slot, %% for a literal %)"
      end
    end

    if not err then saveCurrent() return true end
  end
end

---------------------------------------------------------------
-- Main
---------------------------------------------------------------
local VERSION = "1.3.0"

local function run()
  loadSaved()
  if not settingsPopup() then
    out("WLED Letters: cancelled")
    return
  end

  local c = CONFIG
  local lastFid = c.START_FID + (c.WIDTH * c.HEIGHT - 1) * c.FID_STEP
  local nChars = #c.CHARS

  local nSlots = #c.SLOTS
  if c.SLOT_STEP < nChars then out("WLED Letters: SLOT_STEP must be >= " .. nChars) return end
  local lastGroup = c.GROUP_START + (nSlots - 1) * c.SLOT_STEP + nChars - 1

  local msg = string.format(
    "Matrix %dx%d, %s %d..%d\nStart %s, %s, serpentine %s\n" ..
    "%d slots x %d chars = %d groups (%d..%d)%s\n\nExisting groups in that range will be overwritten.",
    c.WIDTH, c.HEIGHT, c.SELECT_WORD, c.START_FID, lastFid,
    c.START_CORNER, c.ORDER, tostring(c.SERPENTINE),
    nSlots, nChars, nSlots * nChars, c.GROUP_START, lastGroup,
    c.STORE_ALL and ("\n+ whole matrix in Group " .. (c.GROUP_START - 1)) or "")

  if Confirm and not Confirm("WLED Letters", msg) then
    out("WLED Letters: cancelled")
    return
  end

  local undo = CreateUndo and CreateUndo("WLED Letters") or nil
  local function cmd(s) if Cmd then Cmd(s, undo) else print("CMD> " .. s) end end

  cmd("ClearSelection")

  if c.STORE_ALL then
    local g = c.GROUP_START - 1
    cmd(string.format("%s %d Thru %d", c.SELECT_WORD, c.START_FID, lastFid))
    cmd(string.format("Store Group %d /Overwrite", g))
    cmd(string.format('Label Group %d "Matrix ALL"', g))
    cmd("ClearSelection")
  end

  local made, skipped = 0, {}
  for si, ox in ipairs(c.SLOTS) do
    local prefix = string.format(c.NAME_PREFIX, si)
    for i = 1, nChars do
      local ch = c.CHARS:sub(i, i)
      local fids, clipped = fidsForChar(ch, ox)
      local grp = c.GROUP_START + (si - 1) * c.SLOT_STEP + i - 1
      if not fids or #fids == 0 then
        if si == 1 then skipped[#skipped + 1] = ch end
      else
        cmd(c.SELECT_WORD .. " " .. compress(fids))
        cmd(string.format("Store Group %d /Overwrite", grp))
        cmd(string.format('Label Group %d "%s%s"', grp, prefix, ch))
        cmd("ClearSelection")
        made = made + 1
        if c.PRINT_PREVIEW and si == 1 then preview(ch) end
        if clipped then out("  ! slot " .. si .. " '" .. ch .. "' is clipped - runs off the matrix") end
      end
    end
  end

  if undo and CloseUndo then CloseUndo(undo) end

  out(string.format("WLED Letters: stored %d groups (%d..%d)", made, c.GROUP_START, lastGroup))
  if #skipped > 0 then out("  no glyph for: " .. table.concat(skipped, " ")) end
end

-- wrapper: always announce the version, and surface any Lua error
local function main(displayHandle)
  out("WLED Letters v" .. VERSION .. " starting")
  local ok, e = pcall(run)
  if not ok then
    local msg = "WLED Letters v" .. VERSION .. " error:\n" .. tostring(e)
    out(msg)
    if MessageBox then
      pcall(MessageBox, { title = "WLED Letters - Error", message = msg,
        commands = { {value = 1, name = "OK"} } })
    elseif Confirm then
      pcall(Confirm, "WLED Letters - Error", msg)
    end
  end
end

return main
