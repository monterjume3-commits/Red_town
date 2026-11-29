-- 2K | ROLEPLAY1 : ขายของบนรถ + ดึงของจากคราฟ + สแกนแมพ/วาป (RESPONSIVE / กันเธรดพัง / LOG ละเอียด)
if getgenv().TwoK then pcall(function() getgenv().TwoK.Stop() end) end
local Hub = {
    Running = true,
    Flags = {
        Sell = false, Craft = false, Pull = false, AntiAfk = true, AutoTp = true, Verbose = true, AutoScan = false,
        Chunk = 10, Delay = 0.3, CraftDelay = 0.8, Recipe = "Applestickyrice",
        Filter = "เฉพาะสูตร", Alpha = 0.25, ScanMode = "จุดใช้งาน", Keyword = "", YOff = 3, UIScale = 100,
    },
    Conns = {}, Busy = false, SellPoint = nil, CraftPoint = nil, SellPrompt = nil,
    AlphaTargets = {}, Stats = { pulled = 0, sold = 0, gained = 0, fail = 0 }, Waypoints = {},
}
getgenv().TwoK = Hub

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CS = game:GetService("CollectionService")
local plr = Players.LocalPlayer

--==== THEME (ต้องประกาศก่อนฟังก์ชันที่อ้าง C) ====
local C = {
    bg = Color3.fromRGB(14, 14, 19), panel = Color3.fromRGB(24, 24, 32), panel2 = Color3.fromRGB(36, 36, 47),
    accent = Color3.fromRGB(92, 132, 255), text = Color3.fromRGB(236, 236, 244),
    sub = Color3.fromRGB(146, 146, 164), stroke = Color3.fromRGB(52, 52, 68),
    ok = Color3.fromRGB(96, 214, 140), warn = Color3.fromRGB(240, 190, 90), err = Color3.fromRGB(240, 110, 110),
}
local FB, FM, F = Enum.Font.GothamBold, Enum.Font.GothamMedium, Enum.Font.Gotham

--==== SAFE THREAD QUEUE (กัน "cannot access Instance (lacking capability Plugin)") ====
local queue, longQueue = {}, {}
local function safe(fn) table.insert(queue, fn) end         -- งานสั้น: LOG / สวิตช์ / สไลเดอร์ / ปุ่มทั่วไป
local function safeLong(fn) table.insert(longQueue, fn) end -- งานยาว (มี task.wait): ขาย / ดึง / คราฟ
local function runWorker(q)
    task.spawn(function()
        while Hub.Running do
            local f = table.remove(q, 1)
            if f then pcall(f) else task.wait(0.03) end
        end
    end)
end
runWorker(queue)
runWorker(longQueue)

local Eco, Proc, CSZ, TrunkR = nil, nil, nil, nil
local function loadRemotes()
    local pk = RS:WaitForChild("Packages", 10)
    local mmInst = pk and pk:WaitForChild("MainModule", 10)
    if not mmInst then Hub.Log("โหลดโมดูลไม่ได้: ไม่พบ Packages/MainModule (รอครบ 10 วิ)", C.err); return end
    local okMM, MM = pcall(require, mmInst)
    if not okMM then Hub.Log("require MainModule พัง: " .. tostring(MM), C.err); return end
    local function get(name)
        local ok, r = pcall(MM, name)
        if ok then return r end
        Hub.Log("โหลด remote '" .. tostring(name) .. "' ไม่ได้: " .. tostring(r), C.err)
        return nil
    end
    Eco, Proc, CSZ = get("Eeconomy"), get("Process"), get("CarStoreZ")
    local okTR, TR = pcall(function() return require(RS.Modules.Configs.TrunkRoute) end)
    if okTR and type(TR) == "table" and TR.RemoteName then
        TrunkR = get(TR.RemoteName)
    else
        Hub.Log("โหลด TrunkRoute ไม่ได้ (ระบบคราฟอาจทำงานไม่ครบ)", C.warn)
    end
    Hub.Log("remote พร้อม: Eco=" .. tostring(Eco ~= nil) .. " CSZ=" .. tostring(CSZ ~= nil) .. " Proc=" .. tostring(Proc ~= nil) .. " Trunk=" .. tostring(TrunkR ~= nil), C.sub)
end

local SKIP = { "idcard", "phone", "key", "card", "license", "passport", "weapon", "gun", "ammo", "blueprint", "machete", "dagger", "armor", "repairbox" }
local WATCH = { "Rice", "Apple", "Applestickyrice", "Mango", "Strawberry" }

local function conn(c) table.insert(Hub.Conns, c); return c end
local function pd() return plr:FindFirstChild("PlayerData") end
local function money() local p = pd(); return p and (p:GetAttribute("Money") or 0) or 0 end
local function countOf(item)
    local p = pd(); if not p then return 0 end
    for k, v in pairs(p:GetAttributes()) do
        if type(k) == "string" and k:lower() == item:lower() and type(v) == "number" then return v end
    end
    return 0
end
local function realName(item)
    local p = pd(); if not p then return item end
    for k in pairs(p:GetAttributes()) do
        if type(k) == "string" and k:lower() == item:lower() then return k end
    end
    return item
end
local function waitUntil(fn, timeout)
    local t = os.clock() + (timeout or 2)
    while os.clock() < t do
        local ok, v = pcall(fn)
        if ok and v then return true end
        task.wait(0.05)
    end
    return false
end
local function isSkip(name)
    local n = name:lower()
    for _, k in ipairs(SKIP) do if string.find(n, k, 1, true) then return true end end
    return false
end
local function hrp()
    local ch = plr.Character
    return ch and ch:FindFirstChild("HumanoidRootPart") or nil
end
local function distTo(pos)
    local h = hrp()
    if not h or not pos then return -1 end
    return math.floor((h.Position - pos).Magnitude)
end
local function distStr(pos)
    local d = distTo(pos)
    return d < 0 and "?" or tostring(d)
end
local function posOf(inst)
    local p = inst
    while p and p ~= workspace and p ~= game do
        if p:IsA("BasePart") then return p.Position end
        if p:IsA("Attachment") then return p.WorldPosition end
        if p:IsA("Model") then
            local ok, cf = pcall(function() return p:GetPivot() end)
            if ok and cf then return cf.Position end
        end
        p = p.Parent
    end
    local c = inst:FindFirstChildWhichIsA("BasePart", true)
    return c and c.Position
end
local function tp(pos, label)
    local h = hrp()
    if not h then Hub.Log("ไม่มีตัวละคร (กำลังเกิด?)", C.err); return false end
    if not pos then Hub.Log("ไม่มีพิกัด", C.err); return false end
    h.CFrame = CFrame.new(pos + Vector3.new(0, Hub.Flags.YOff, 0))
    Hub.Log("วาป → " .. (label or string.format("%.0f, %.0f, %.0f", pos.X, pos.Y, pos.Z)), C.ok)
    return true
end

--==== CARS ====
local function getCars()
    local out = {}
    local oc = plr:FindFirstChild("OwnCars")
    if not oc then return out end
    for _, c in ipairs(oc:GetChildren()) do
        local inv = c:FindFirstChild("Inventory")
        if inv then table.insert(out, { Name = c.Name, Inv = inv }) end
    end
    return out
end
local function trunkItems(car)
    local out = {}
    local inv = car and car.Inv
    if not inv then return out end
    local ok, attrs = pcall(function() return inv:GetAttributes() end)
    if not ok or type(attrs) ~= "table" then return out end
    for k, v in pairs(attrs) do
        if type(k) == "string" and type(v) == "number" and v > 0 then
            table.insert(out, { name = k, qty = v })
        end
    end
    return out
end
local function trunkCount(car, item)
    local inv = car and car.Inv
    if not inv then return 0 end
    local ok, v = pcall(function() return inv:GetAttribute(item) end)
    return (ok and type(v) == "number") and v or 0
end

--==== จุดสำคัญ ====
local function findSell()
    -- 1) จุดที่รู้ชื่อแน่ ๆ ก่อน (เหมือน findCraft)
    local sys = workspace:FindFirstChild("_System")
    local shop = sys and sys:FindFirstChild("Shop")
    local part = shop and shop:FindFirstChild("Part")
    local pp = part and posOf(part)
    if pp then return pp, part:FindFirstChildWhichIsA("ProximityPrompt", true), part:GetFullName() end
    -- 2) ไม่เจอ → สแกน prompt คำว่า ขาย/sell แล้วเลือกตัวที่ "ใกล้สุด"
    local h = hrp()
    local bestPos, bestPrompt, bestD
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local t = (d.ActionText .. " " .. d.ObjectText):lower()
            if t:find("ขาย", 1, true) or t:find("sell", 1, true) then
                local p = posOf(d)
                if p then
                    local dist = h and (h.Position - p).Magnitude or 0
                    if not bestD or dist < bestD then bestPos, bestPrompt, bestD = p, d, dist end
                end
            end
        end
    end
    if bestPos then return bestPos, bestPrompt, bestPrompt:GetFullName() end
    return nil
end
local function findCraft()
    local sys = workspace:FindFirstChild("_System")
    local cr = sys and sys:FindFirstChild("Crafting")
    local part = cr and cr:FindFirstChild("PlaceholderRice")
    local pp = part and posOf(part)
    if pp then return pp, part:FindFirstChildWhichIsA("ProximityPrompt", true), part:GetFullName() end
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local t = (d.ActionText .. " " .. d.ObjectText):lower()
            if t:find("คราฟ", 1, true) or t:find("craft", 1, true) then
                local p = posOf(d)
                if p then return p, d, d:GetFullName() end
            end
        end
    end
    return nil
end
local function firePrompt(prompt)
    if not prompt then return false end
    if fireproximityprompt then
        local ok = pcall(fireproximityprompt, prompt)
        if ok then return true end
    end
    pcall(function()
        prompt:InputHoldBegin(); task.wait(0.15); prompt:InputHoldEnd()
    end)
    return true
end

--==== REMOTES ====
local function sellItem(item, qty)
    if not Eco then return false, "no remote" end
    local before = money()
    local ok, err = pcall(function() Eco:Fire("SellItem", item, tostring(qty)) end)
    if Hub.Flags.Verbose then Hub.Log("→ SellItem(" .. item .. ", " .. tostring(qty) .. ")", C.sub) end
    if not ok then return false, tostring(err) end
    local done = waitUntil(function() return money() > before end, 1.2)
    local gain = money() - before
    if done then Hub.Stats.sold = Hub.Stats.sold + qty; Hub.Stats.gained = Hub.Stats.gained + gain end
    return done, done and ("+" .. gain .. "$") or "ไม่ตอบสนอง"
end
local function takeItem(car, item, qty)
    if not CSZ then return false, "no remote", 0 end
    local before = countOf(item)
    local tBefore = trunkCount(car, item)
    local ok, err = pcall(function() CSZ:Fire("CarStore", car.Name, item, qty) end)
    if Hub.Flags.Verbose then Hub.Log("→ CarStore(" .. car.Name .. ", " .. item .. ", " .. tostring(qty) .. ")", C.sub) end
    if not ok then return false, tostring(err), 0 end
    local done = waitUntil(function() return countOf(item) > before end, 1.0)
    local got = countOf(item) - before
    if got > 0 then Hub.Stats.pulled = Hub.Stats.pulled + got end
    return done, done and ("ได้ " .. got .. " (ในรถเหลือ " .. trunkCount(car, item) .. "/" .. tBefore .. ")") or "ไม่ตอบสนอง", got
end
local function setTrunk(on)
    if not TrunkR then return end
    pcall(function() TrunkR:Fire("Process", on) end)
    if Hub.Flags.Verbose then Hub.Log("→ TrunkToggle(Process, " .. tostring(on) .. ")", C.sub) end
end
local function craftOnce()
    if not Proc then return false, "no remote" end
    local before = countOf(Hub.Flags.Recipe)
    local riceBefore = countOf("Rice")
    local ok, err = pcall(function() Proc:Fire("Choose", "Stickyrice", Hub.Flags.Recipe) end)
    if Hub.Flags.Verbose then Hub.Log("→ Process(Choose, Stickyrice, " .. Hub.Flags.Recipe .. ")", C.sub) end
    if not ok then return false, tostring(err) end
    local done = waitUntil(function()
        return countOf(Hub.Flags.Recipe) > before or countOf("Rice") < riceBefore
    end, 1.6)
    return done, done and "ok" or "ไม่ตอบสนอง"
end

--==== GUI (RESPONSIVE / ไม่ล้นจอ) ====
local function corner(o, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r); c.Parent = o; return c
end
local function stroke(o, col)
    local s = Instance.new("UIStroke"); s.Color = col or C.stroke; s.Thickness = 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = o; return s
end
local function reg(obj, base)
    local list = Hub.AlphaTargets
    list[#list + 1] = { obj = obj, base = base }
    pcall(function()
        obj.BackgroundTransparency = math.clamp(base + Hub.Flags.Alpha * (1 - base), 0, 1)
    end)
    if #list > 400 then -- ตัดตัวที่ถูกลบไปแล้ว (แถวสแกนที่สร้างใหม่ทุกรอบ)
        local keep = {}
        for _, t in ipairs(list) do
            if t.obj and t.obj.Parent then keep[#keep + 1] = t end
        end
        Hub.AlphaTargets = keep
    end
end
local function mkLabel(parent, text, size, color, font)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1; l.Text = text; l.TextSize = size or 13
    l.TextColor3 = color or C.text; l.Font = font or F
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Size = UDim2.new(1, -20, 0, 18); l.Position = UDim2.new(0, 10, 0, 0)
    l.Parent = parent
    return l
end

local gui
function Hub.Stop()
    Hub.Running = false
    for _, c in ipairs(Hub.Conns) do pcall(function() c:Disconnect() end) end
    pcall(function() if gui then gui:Destroy() end end)
    if getgenv().TwoK == Hub then getgenv().TwoK = nil end
end
local guiHost = (gethui and gethui()) or game:GetService("CoreGui")
pcall(function()
    local old = guiHost:FindFirstChild("2KHub")
    if old then old:Destroy() end
end)
gui = Instance.new("ScreenGui")
gui.Name = "2KHub"; gui.ResetOnSpawn = false; gui.IgnoreGuiInset = true; gui.DisplayOrder = 999
gui.Parent = guiHost
local GuiService = game:GetService("GuiService")

local main = Instance.new("Frame")
main.Size = UDim2.fromScale(0.9, 0.9)
main.Position = UDim2.fromScale(0.5, 0.5)
main.BackgroundColor3 = C.bg; main.BackgroundTransparency = 0.15
main.BorderSizePixel = 0; main.Parent = gui
corner(main, 12); stroke(main); reg(main, 0.15)

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(280, 170); sizeLimit.MaxSize = Vector2.new(1000, 620)
sizeLimit.Parent = main

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1; uiScale.Parent = main

local function clampPos()
    task.wait() -- รอ layout อัปเดต 1 เฟรมก่อนวัดขนาด
    local vp = workspace.CurrentCamera.ViewportSize
    local sz = main.AbsoluteSize
    local maxX = math.max(0, vp.X - sz.X)
    local okI, inset = pcall(function() return GuiService:GetGuiInset().Y end)
    local minY = okI and inset or 0
    local maxY = math.max(minY, vp.Y - sz.Y)
    local x = math.clamp(main.AbsolutePosition.X, 0, maxX)
    local y = math.clamp(main.AbsolutePosition.Y, minY, maxY)
    main.Position = UDim2.fromOffset(x, y)
end

local uiScaleSlider
local function applyScale(pct)
    Hub.Flags.UIScale = pct
    if uiScaleSlider then uiScaleSlider.SetVisual(pct) end
    uiScale.Scale = math.clamp(pct / 100, 0.55, 1.1)
    task.defer(clampPos)
end

local bar = Instance.new("Frame")
bar.Size = UDim2.new(1, 0, 0, 34); bar.BackgroundColor3 = C.panel; bar.BackgroundTransparency = 0.2
bar.BorderSizePixel = 0; bar.Parent = main
corner(bar, 12); reg(bar, 0.2)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1; title.Text = "2K | ROLEPLAY1 · ขายบนรถ / ดึงของ / แผนที่-วาป"
title.Font = FB; title.TextSize = 12; title.TextColor3 = C.text
title.TextXAlignment = Enum.TextXAlignment.Left; title.TextTruncate = Enum.TextTruncate.AtEnd
title.Size = UDim2.new(1, -128, 1, 0); title.Position = UDim2.new(0, 10, 0, 0); title.Parent = bar

local function barBtn(txt, xoff, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, 24, 0, 24); b.Position = UDim2.new(1, xoff, 0.5, -12)
    b.BackgroundColor3 = C.panel2; b.BackgroundTransparency = 0.2; b.Text = txt; b.Font = FB; b.TextSize = 12
    b.TextColor3 = C.text; b.AutoButtonColor = false; b.BorderSizePixel = 0; b.Parent = bar
    corner(b, 7); reg(b, 0.2)
    b.MouseButton1Click:Connect(function() safe(cb) end)
    return b
end

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(0.46, -10, 1, -74); content.Position = UDim2.new(0, 6, 0, 40)
content.BackgroundTransparency = 1; content.BorderSizePixel = 0
content.ScrollBarThickness = 3; content.ScrollBarImageColor3 = C.accent
content.CanvasSize = UDim2.new(0, 0, 0, 0); content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.Parent = main
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 5); list.SortOrder = Enum.SortOrder.LayoutOrder; list.Parent = content
local pad = Instance.new("UIPadding")
pad.PaddingBottom = UDim.new(0, 10); pad.Parent = content

local logFrame = Instance.new("Frame")
logFrame.Size = UDim2.new(0.54, -10, 1, -74); logFrame.Position = UDim2.new(0.46, 4, 0, 40)
logFrame.BackgroundColor3 = C.panel; logFrame.BackgroundTransparency = 0.25
logFrame.BorderSizePixel = 0; logFrame.Parent = main
corner(logFrame, 10); stroke(logFrame); reg(logFrame, 0.25)

local logHead = Instance.new("TextLabel")
logHead.Size = UDim2.new(1, -140, 0, 20); logHead.Position = UDim2.new(0, 8, 0, 3)
logHead.BackgroundTransparency = 1; logHead.Text = "LOG ละเอียด (ทุกไอเทม / ทุกผลลัพธ์)"; logHead.Font = FB
logHead.TextSize = 11; logHead.TextColor3 = C.sub; logHead.TextXAlignment = Enum.TextXAlignment.Left
logHead.TextTruncate = Enum.TextTruncate.AtEnd; logHead.Parent = logFrame

local function logBtn(txt, xoff, w, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, 18); b.Position = UDim2.new(1, xoff, 0, 4)
    b.BackgroundColor3 = C.panel2; b.BackgroundTransparency = 0.2; b.Text = txt; b.Font = FM
    b.TextSize = 10; b.TextColor3 = C.text; b.AutoButtonColor = false
    b.BorderSizePixel = 0; b.Parent = logFrame
    corner(b, 6); reg(b, 0.2)
    b.MouseButton1Click:Connect(function() safe(cb) end)
    return b
end

local logScroll = Instance.new("ScrollingFrame")
logScroll.Size = UDim2.new(1, -12, 1, -28); logScroll.Position = UDim2.new(0, 6, 0, 26)
logScroll.BackgroundTransparency = 1; logScroll.BorderSizePixel = 0
logScroll.ScrollBarThickness = 3; logScroll.ScrollBarImageColor3 = C.accent
logScroll.CanvasSize = UDim2.new(0, 0, 0, 0); logScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
logScroll.Parent = logFrame
local logList = Instance.new("UIListLayout")
logList.Padding = UDim.new(0, 1); logList.SortOrder = Enum.SortOrder.LayoutOrder; logList.Parent = logScroll

local logCount = 0
local logLines = {}
function Hub.Log(msg, col)
    msg = tostring(msg)
    logCount = logCount + 1
    local line = "[" .. os.date("%H:%M:%S") .. "] " .. msg
    table.insert(logLines, line)
    if #logLines > 400 then table.remove(logLines, 1) end
    local order = logCount
    local color = col or C.sub
    safe(function()
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -6, 0, 14); l.BackgroundTransparency = 1
        l.Font = F; l.TextSize = 10; l.TextColor3 = color
        l.TextXAlignment = Enum.TextXAlignment.Left; l.TextTruncate = Enum.TextTruncate.AtEnd
        l.Text = line
        l.LayoutOrder = order; l.Parent = logScroll
        if order > 260 then
            local first = logScroll:FindFirstChildOfClass("TextLabel")
            if first then first:Destroy() end
        end
        logScroll.CanvasPosition = Vector2.new(0, 1e6)
    end)
end

logBtn("คัดลอก", -112, 50, function()
    if setclipboard then
        pcall(setclipboard, table.concat(logLines, "\n"))
        Hub.Log("คัดลอก LOG ลงคลิปบอร์ดแล้ว", C.ok)
    else
        Hub.Log("executor นี้ไม่มี setclipboard", C.err)
    end
end)
logBtn("ล้าง", -58, 50, function()
    for _, ch in ipairs(logScroll:GetChildren()) do
        if ch:IsA("TextLabel") then ch:Destroy() end
    end
    logCount = 0; table.clear(logLines)
    Hub.Log("ล้าง LOG แล้ว", C.sub)
end)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 24); status.Position = UDim2.new(0, 6, 1, -28)
status.BackgroundColor3 = C.panel; status.BackgroundTransparency = 0.2; status.BorderSizePixel = 0
status.Font = FM; status.TextSize = 11
status.TextColor3 = C.sub; status.TextXAlignment = Enum.TextXAlignment.Left
status.TextTruncate = Enum.TextTruncate.AtEnd
status.Text = " พร้อมทำงาน"; status.Parent = main
corner(status, 8); reg(status, 0.2)
function Hub.Status(t) status.Text = " " .. tostring(t) end
function Hub.RefreshStats()
    Hub.Status(string.format("ดึง %d | ขาย %d (+%d$) | พลาด %d", Hub.Stats.pulled, Hub.Stats.sold, Hub.Stats.gained, Hub.Stats.fail))
end

-- drag (ลากแล้วบังคับให้อยู่ในจอ)
local dragStart, startAbs, dragInput
bar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragStart = input.Position; startAbs = main.AbsolutePosition
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragStart = nil; task.defer(clampPos)
            end
        end)
    end
end)
bar.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
conn(UIS.InputChanged:Connect(function(input)
    if input == dragInput and dragStart then
        local d = input.Position - dragStart
        main.Position = UDim2.fromOffset(startAbs.X + d.X, startAbs.Y + d.Y)
    end
end))

-- ที่จับมุม = ซูม UI
local grip = Instance.new("TextButton")
grip.Size = UDim2.new(0, 20, 0, 20); grip.Position = UDim2.new(1, -22, 1, -22)
grip.BackgroundTransparency = 1; grip.Text = "◢"; grip.TextColor3 = C.sub; grip.TextSize = 11
grip.Font = FB; grip.Parent = main
local rStart, rScale, rInput
grip.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        rStart = input.Position.X; rScale = uiScale.Scale
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then rStart = nil end
        end)
    end
end)
grip.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        rInput = input
    end
end)
conn(UIS.InputChanged:Connect(function(input)
    if input == rInput and rStart then
        applyScale(math.clamp((rScale + (input.Position.X - rStart) / 260) * 100, 55, 110))
    end
end))

-- minimize / hide / close
local minimized = false
barBtn("▁", -92, function()
    minimized = not minimized
    content.Visible = not minimized
    logFrame.Visible = not minimized
    status.Visible = not minimized
    grip.Visible = not minimized
    sizeLimit.MinSize = Vector2.new(280, minimized and 34 or 170)
    main.Size = minimized and UDim2.new(0.9, 0, 0, 34) or UDim2.fromScale(0.9, 0.9)
    task.defer(clampPos)
    Hub.Log(minimized and "ย่อหน้าต่าง" or "ขยายหน้าต่าง", C.sub)
end)

local orb = Instance.new("TextButton")
orb.Size = UDim2.new(0, 44, 0, 44); orb.Position = UDim2.new(1, -62, 0, 70)
orb.BackgroundColor3 = C.accent; orb.BackgroundTransparency = 0.1; orb.Text = "2K"; orb.Font = FB; orb.TextSize = 14
orb.TextColor3 = C.text; orb.AutoButtonColor = false; orb.BorderSizePixel = 0
orb.Visible = false; orb.Parent = gui
corner(orb, 22); stroke(orb, C.accent)
orb.MouseButton1Click:Connect(function() orb.Visible = false; main.Visible = true; Hub.Log("เปิดหน้าต่างจาก orb", C.sub) end)

barBtn("▾", -62, function() main.Visible = false; orb.Visible = true; Hub.Log("ซ่อนหน้าต่าง", C.sub) end)
barBtn("✕", -32, function() if getgenv().TwoK then pcall(getgenv().TwoK.Stop) end end)

conn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
    task.defer(clampPos)
end))
task.defer(clampPos)

--==== WIDGETS ====
local function section(text)
    local l = mkLabel(content, text, 11, C.sub, FB)
    l.Size = UDim2.new(1, -16, 0, 20); l.Position = UDim2.new(0, 8, 0, 3)
    return l
end

local function mkToggle(name, default, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundColor3 = C.panel; row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0; row.Parent = content
    corner(row, 8); reg(row, 0.2)
    local lbl = mkLabel(row, name, 12, C.text, FM)
    lbl.Size = UDim2.new(1, -62, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local state = default and true or false
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 40, 0, 20); btn.Position = UDim2.new(1, -48, 0.5, -10)
    btn.BackgroundColor3 = state and C.accent or C.panel2; btn.Text = ""
    btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Parent = row
    corner(btn, 10)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14); knob.BackgroundColor3 = C.text; knob.BorderSizePixel = 0; knob.Parent = btn
    corner(knob, 7)
    local function set(v)
        state = v
        btn.BackgroundColor3 = v and C.accent or C.panel2
        knob.Position = v and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
        Hub.Log("[สวิตช์] " .. name .. " = " .. tostring(v), v and C.ok or C.sub)
        if cb then safe(function() cb(v) end) end
    end
    knob.Position = state and UDim2.new(1, -18, 0.5, -7) or UDim2.new(0, 4, 0.5, -7)
    btn.MouseButton1Click:Connect(function() set(not state) end)
    return { Set = set }
end

local function mkSlider(name, min, max, default, cb, deferApply)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 44); row.BackgroundColor3 = C.panel; row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0; row.Parent = content
    corner(row, 8); reg(row, 0.2)
    local lbl = mkLabel(row, name, 12, C.text, FM)
    lbl.Size = UDim2.new(1, -70, 0, 16); lbl.Position = UDim2.new(0, 8, 0, 5)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 42, 0, 16); badge.Position = UDim2.new(1, -50, 0, 5)
    badge.BackgroundColor3 = C.panel2; badge.BackgroundTransparency = 0.2; badge.BorderSizePixel = 0
    badge.Font = FB; badge.TextSize = 11
    badge.TextColor3 = C.text; badge.Text = tostring(default); badge.Parent = row
    corner(badge, 6); reg(badge, 0.2)
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -16, 0, 6); track.Position = UDim2.new(0, 8, 0, 28)
    track.BackgroundColor3 = C.panel2; track.BorderSizePixel = 0; track.Parent = row
    corner(track, 3)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default - min) / (max - min), 0, 1, 0)
    fill.BackgroundColor3 = C.accent; fill.BorderSizePixel = 0; fill.Parent = track
    corner(fill, 3)
    local value = default
    local dragging, activeInput = false, nil
    local function visual(v)
        value = math.clamp(math.floor(v + 0.5), min, max)
        fill.Size = UDim2.new((value - min) / (max - min), 0, 1, 0)
        badge.Text = tostring(value)
    end
    local function apply(v, quiet)
        visual(v)
        if not quiet then Hub.Log("[สไลเดอร์] " .. name .. " = " .. value, C.sub) end
        -- deferApply: ระหว่างลากแค่ขยับตัวเลข ค่อยใช้จริงตอนปล่อยนิ้ว
        if cb and not (deferApply and dragging) then safe(function() cb(value) end) end
    end
    local function fromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        apply(min + rel * (max - min), true)
    end
    track.InputBegan:Connect(function(input)
        if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not dragging then
            dragging = true; activeInput = input; fromX(input.Position.X)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false; activeInput = nil
                    if deferApply and cb then safe(function() cb(value) end) end
                    Hub.Log("[สไลเดอร์] " .. name .. " = " .. value, C.sub)
                end
            end)
        end
    end)
    conn(UIS.InputChanged:Connect(function(input)
        if not dragging or not activeInput then return end
        -- เมาส์: ตามการเลื่อนเมาส์ / ทัช: ตามนิ้วที่กดเริ่มเท่านั้น
        local isMouseMove = activeInput.UserInputType == Enum.UserInputType.MouseButton1
            and input.UserInputType == Enum.UserInputType.MouseMovement
        if isMouseMove or input == activeInput then fromX(input.Position.X) end
    end))
    return { Get = function() return value end, Set = apply, SetVisual = visual }
end

local function mkDropdown(name, options, default, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundColor3 = C.panel; row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0; row.Parent = content
    corner(row, 8); reg(row, 0.2)
    local lbl = mkLabel(row, name, 12, C.text, FM)
    lbl.Size = UDim2.new(0.5, -12, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -12, 0, 22); btn.Position = UDim2.new(0.5, 4, 0.5, -11)
    btn.BackgroundColor3 = C.panel2; btn.BackgroundTransparency = 0.2; btn.Text = tostring(default)
    btn.Font = FM; btn.TextSize = 11; btn.TextTruncate = Enum.TextTruncate.AtEnd
    btn.TextColor3 = C.text; btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Parent = row
    corner(btn, 7); reg(btn, 0.2)
    local idx = 1
    for i, o in ipairs(options) do if o == default then idx = i end end
    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        btn.Text = tostring(options[idx])
        Hub.Log("[เลือก] " .. name .. " = " .. tostring(options[idx]), C.sub)
        if cb then safe(function() cb(options[idx]) end) end
    end)
    return { Get = function() return options[idx] end }
end

local function mkInput(name, placeholder, cb)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundColor3 = C.panel; row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0; row.Parent = content
    corner(row, 8); reg(row, 0.2)
    local lbl = mkLabel(row, name, 11, C.sub, FM)
    lbl.Size = UDim2.new(0.34, -10, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0.66, -12, 0, 22); box.Position = UDim2.new(0.34, 4, 0.5, -11)
    box.BackgroundColor3 = C.panel2; box.BackgroundTransparency = 0.2; box.BorderSizePixel = 0
    box.Font = FM; box.TextSize = 11; box.TextColor3 = C.text
    box.PlaceholderText = placeholder or ""; box.PlaceholderColor3 = C.sub
    box.Text = ""; box.ClearTextOnFocus = false; box.Parent = row
    corner(box, 7); reg(box, 0.2)
    box.FocusLost:Connect(function()
        Hub.Log("[ช่องพิมพ์] " .. name .. " = '" .. box.Text .. "'", C.sub)
        if cb then safe(function() cb(box.Text) end) end
    end)
    return { Get = function() return box.Text end, Set = function(v) box.Text = v end }
end

local function mkButton(name, cb, long)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30); b.BackgroundColor3 = C.panel2; b.BackgroundTransparency = 0.2
    b.Text = name; b.Font = FB; b.TextSize = 12; b.TextColor3 = C.text; b.AutoButtonColor = false
    b.TextTruncate = Enum.TextTruncate.AtEnd; b.BorderSizePixel = 0; b.Parent = content
    corner(b, 8); reg(b, 0.2)
    b.MouseButton1Click:Connect(function()
        Hub.Log("[กดปุ่ม] " .. name, C.accent)
        local enqueue = long and safeLong or safe
        enqueue(function()
            local ok, err = pcall(cb)
            if not ok then Hub.Log("ERROR: " .. tostring(err), C.err) end
        end)
    end)
    return b
end

--==== MAP SCAN ====
local scanBox = Instance.new("ScrollingFrame")
scanBox.Size = UDim2.new(1, 0, 0, 150); scanBox.BackgroundColor3 = C.panel
scanBox.BackgroundTransparency = 0.35; scanBox.BorderSizePixel = 0
scanBox.ScrollBarThickness = 3; scanBox.ScrollBarImageColor3 = C.accent
scanBox.CanvasSize = UDim2.new(0, 0, 0, 0); scanBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
scanBox.Parent = content
corner(scanBox, 8); stroke(scanBox)
local scanList = Instance.new("UIListLayout")
scanList.Padding = UDim.new(0, 3); scanList.SortOrder = Enum.SortOrder.LayoutOrder; scanList.Parent = scanBox
local scanPad = Instance.new("UIPadding")
scanPad.PaddingTop = UDim.new(0, 4); scanPad.PaddingLeft = UDim.new(0, 4)
scanPad.PaddingRight = UDim.new(0, 4); scanPad.Parent = scanBox

local function clearScan()
    for _, ch in ipairs(scanBox:GetChildren()) do
        if ch:IsA("Frame") then ch:Destroy() end
    end
end

local function scanMap()
    clearScan()
    local kw = (Hub.Flags.Keyword or ""):lower()
    local mode = Hub.Flags.ScanMode
    local h = hrp()
    local origin = h and h.Position or Vector3.new()
    local res, seen = {}, {}
    local function push(inst, label, kind)
        local p = posOf(inst)
        if not p then return end
        local key = string.format("%.0f_%.0f_%.0f", p.X, p.Y, p.Z)
        if seen[key] then return end
        seen[key] = true
        table.insert(res, { pos = p, label = label, kind = kind, d = math.floor((p - origin).Magnitude) })
    end
    for _, d in ipairs(workspace:GetDescendants()) do
        local kind, label
        if d:IsA("ProximityPrompt") then
            kind = "prompt"
            label = (d.ActionText ~= "" and d.ActionText or d.ObjectText)
            if label == "" then label = d.Parent and d.Parent.Name or "Prompt" end
        elseif d:IsA("ClickDetector") then
            kind = "click"; label = d.Parent and d.Parent.Name or "Click"
        elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
            kind = "gui"
            local t = {}
            for _, x in ipairs(d:GetDescendants()) do
                if (x:IsA("TextLabel") or x:IsA("TextButton")) and x.Text ~= "" then table.insert(t, x.Text) end
            end
            label = #t > 0 and table.concat(t, " | "):sub(1, 40) or nil
        end
        if kind and label then
            local pass = (mode == "ทั้งหมด") or (mode == "จุดใช้งาน" and kind ~= "gui") or (mode == "ป้ายข้อความ" and kind == "gui")
            if pass and (kw == "" or label:lower():find(kw, 1, true)) then push(d, label, kind) end
        end
    end
    if kw ~= "" then
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("BasePart") and d.Name:lower():find(kw, 1, true) then push(d, d.Name, "part") end
        end
    end
    table.sort(res, function(a, b) return a.d < b.d end)
    local shown = math.min(#res, 60)
    for i = 1, shown do
        local r = res[i]
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -8, 0, 24); row.BackgroundColor3 = C.panel2
        row.BackgroundTransparency = 0.25; row.BorderSizePixel = 0; row.Parent = scanBox
        corner(row, 6); reg(row, 0.25)
        local lbl = Instance.new("TextLabel")
        lbl.BackgroundTransparency = 1; lbl.Font = F; lbl.TextSize = 10
        lbl.TextColor3 = r.kind == "prompt" and C.ok or (r.kind == "gui" and C.warn or C.text)
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Text = string.format("%dm  %s", r.d, r.label)
        lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 6, 0, 0); lbl.Parent = row
        local go = Instance.new("TextButton")
        go.Size = UDim2.new(0, 32, 0, 18); go.Position = UDim2.new(1, -66, 0.5, -9)
        go.BackgroundColor3 = C.accent; go.BackgroundTransparency = 0.15; go.Text = "วาป"
        go.Font = FB; go.TextSize = 10; go.TextColor3 = C.text; go.AutoButtonColor = false
        go.BorderSizePixel = 0; go.Parent = row
        corner(go, 5); reg(go, 0.15)
        go.MouseButton1Click:Connect(function() safe(function() tp(r.pos, r.label) end) end)
        local save = Instance.new("TextButton")
        save.Size = UDim2.new(0, 24, 0, 18); save.Position = UDim2.new(1, -32, 0.5, -9)
        save.BackgroundColor3 = C.panel; save.BackgroundTransparency = 0.1; save.Text = "★"
        save.Font = FB; save.TextSize = 10; save.TextColor3 = C.warn; save.AutoButtonColor = false
        save.BorderSizePixel = 0; save.Parent = row
        corner(save, 5); reg(save, 0.1)
        save.MouseButton1Click:Connect(function()
            table.insert(Hub.Waypoints, { name = r.label:sub(1, 24), pos = r.pos })
            Hub.Log("บันทึกจุด: " .. r.label:sub(1, 24), C.ok)
            Hub.RenderWaypoints()
        end)
    end
    Hub.Log(string.format("สแกนแมพ: %d จุด (แสดง %d) โหมด=%s คำค้น='%s'", #res, shown, mode, kw), #res > 0 and C.ok or C.warn)
end

local wpBox = Instance.new("ScrollingFrame")
wpBox.Size = UDim2.new(1, 0, 0, 100); wpBox.BackgroundColor3 = C.panel
wpBox.BackgroundTransparency = 0.35; wpBox.BorderSizePixel = 0
wpBox.ScrollBarThickness = 3; wpBox.ScrollBarImageColor3 = C.accent
wpBox.CanvasSize = UDim2.new(0, 0, 0, 0); wpBox.AutomaticCanvasSize = Enum.AutomaticSize.Y
wpBox.Parent = content
corner(wpBox, 8); stroke(wpBox)
local wpList = Instance.new("UIListLayout")
wpList.Padding = UDim.new(0, 3); wpList.SortOrder = Enum.SortOrder.LayoutOrder; wpList.Parent = wpBox
local wpPad = Instance.new("UIPadding")
wpPad.PaddingTop = UDim.new(0, 4); wpPad.PaddingLeft = UDim.new(0, 4)
wpPad.PaddingRight = UDim.new(0, 4); wpPad.Parent = wpBox

function Hub.RenderWaypoints()
    safe(function()
        for _, ch in ipairs(wpBox:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextLabel") then ch:Destroy() end
        end
        if #Hub.Waypoints == 0 then
            local l = Instance.new("TextLabel")
            l.Size = UDim2.new(1, -8, 0, 20); l.BackgroundTransparency = 1
            l.Font = F; l.TextSize = 10; l.TextColor3 = C.sub; l.TextXAlignment = Enum.TextXAlignment.Left
            l.TextTruncate = Enum.TextTruncate.AtEnd
            l.Text = "  ยังไม่มีจุดที่บันทึก (กด ★ หรือ 'บันทึกจุดที่ยืน')"
            l.Parent = wpBox
            return
        end
        for i, w in ipairs(Hub.Waypoints) do
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, -8, 0, 24); row.BackgroundColor3 = C.panel2
            row.BackgroundTransparency = 0.25; row.BorderSizePixel = 0; row.Parent = wpBox
            corner(row, 6); reg(row, 0.25)
            local lbl = Instance.new("TextLabel")
            lbl.BackgroundTransparency = 1; lbl.Font = F; lbl.TextSize = 10; lbl.TextColor3 = C.text
            lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Text = string.format("%s  (%sm)", w.name, distStr(w.pos))
            lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 6, 0, 0); lbl.Parent = row
            local go = Instance.new("TextButton")
            go.Size = UDim2.new(0, 32, 0, 18); go.Position = UDim2.new(1, -66, 0.5, -9)
            go.BackgroundColor3 = C.accent; go.BackgroundTransparency = 0.15; go.Text = "วาป"
            go.Font = FB; go.TextSize = 10; go.TextColor3 = C.text; go.AutoButtonColor = false
            go.BorderSizePixel = 0; go.Parent = row
            corner(go, 5); reg(go, 0.15)
            go.MouseButton1Click:Connect(function() safe(function() tp(w.pos, w.name) end) end)
            local del = Instance.new("TextButton")
            del.Size = UDim2.new(0, 24, 0, 18); del.Position = UDim2.new(1, -32, 0.5, -9)
            del.BackgroundColor3 = C.panel; del.BackgroundTransparency = 0.1; del.Text = "✕"
            del.Font = FB; del.TextSize = 10; del.TextColor3 = C.err; del.AutoButtonColor = false
            del.BorderSizePixel = 0; del.Parent = row
            corner(del, 5); reg(del, 0.1)
            del.MouseButton1Click:Connect(function()
                Hub.Log("ลบจุด: " .. w.name, C.warn)
                table.remove(Hub.Waypoints, i)
                Hub.RenderWaypoints()
            end)
        end
    end)
end

local lastSellWarn = 0
local function ensureAtSell()
    local pos, prompt = Hub.SellPoint, Hub.SellPrompt
    if not pos or (prompt and not prompt.Parent) then -- ใช้จุดที่เก็บไว้ซ้ำ สแกนใหม่เมื่อไม่มี/ถูกลบ
        pos, prompt = findSell()
        Hub.SellPoint = pos; Hub.SellPrompt = prompt
    end
    if not pos then
        if os.clock() - lastSellWarn > 10 then
            lastSellWarn = os.clock()
            Hub.Log("หาจุดขายไม่เจอ (แมพยังไม่โหลด - ลองเดินใกล้ร้านค้าแล้วกดสแกน)", C.err)
        end
        return false
    end
    if Hub.Flags.AutoTp and distTo(pos) > 8 then
        tp(pos, "จุดขาย"); task.wait(0.5)
    end
    firePrompt(prompt)
    task.wait(0.25)
    local d = distTo(pos)
    Hub.Log("อยู่ที่จุดขาย ระยะ " .. distStr(pos) .. " studs (ต้อง ≤ 10)", (d >= 0 and d <= 10) and C.sub or C.warn)
    return true
end
local function hasSellable()
    for _, car in ipairs(getCars()) do
        for _, it in ipairs(trunkItems(car)) do
            if not isSkip(it.name) then return true end
        end
    end
    return false
end

--==== UI BUILD ====
section("แผนที่ / วาป")
mkDropdown("โหมดสแกน", { "จุดใช้งาน", "ป้ายข้อความ", "ทั้งหมด" }, "จุดใช้งาน", function(v) Hub.Flags.ScanMode = v end)
mkInput("คำค้นหา", "shop, craft, atm, chest", function(v) Hub.Flags.Keyword = v end)
mkButton("สแกนแมพเดี๋ยวนี้", function() scanMap() end)
mkToggle("สแกนอัตโนมัติ (ทุก 2.5 วิ)", false, function(v) Hub.Flags.AutoScan = v end)
mkButton("บันทึกจุดที่ยืน (ใช้คำค้นเป็นชื่อ)", function()
    local h = hrp()
    if not h then Hub.Log("ไม่มีตัวละคร", C.err); return end
    local nm = Hub.Flags.Keyword ~= "" and Hub.Flags.Keyword or string.format("จุด %.0f,%.0f", h.Position.X, h.Position.Z)
    table.insert(Hub.Waypoints, { name = nm, pos = h.Position })
    Hub.Log("บันทึกจุดที่ยืน: " .. nm, C.ok)
    Hub.RenderWaypoints()
end)
mkSlider("ระยะยกตัวตอนวาป (Y)", 0, 15, 3, function(v) Hub.Flags.YOff = v end)
mkButton("ล้างรายการสแกน", function() clearScan(); Hub.Log("ล้างรายการสแกน", C.sub) end)
mkButton("ล้างจุดที่บันทึกทั้งหมด", function() table.clear(Hub.Waypoints); Hub.RenderWaypoints(); Hub.Log("ล้างจุดที่บันทึกแล้ว", C.sub) end)
mkButton("วาปไปจุดขาย (หาเอง)", function()
    local pos, prompt = findSell()
    if pos then Hub.SellPoint = pos; Hub.SellPrompt = prompt; tp(pos, "จุดขาย") else Hub.Log("หาจุดขายไม่เจอ", C.err) end
end)
mkButton("วาปไปจุดคราฟ (หาเอง)", function()
    local pos = findCraft()
    if pos then Hub.CraftPoint = pos; tp(pos, "จุดคราฟ") else Hub.Log("หาจุดคราฟไม่เจอ", C.err) end
end)
mkButton("วาปไปจุดเกิด", function()
    local sp = workspace:FindFirstChild("SpawnLocation")
    if sp then tp(sp.Position, "จุดเกิด") else Hub.Log("ไม่พบ SpawnLocation", C.err) end
end)
mkButton("รายชื่อผู้เล่น (วาปไปหา)", function()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= plr and p.Character then
            local h = p.Character:FindFirstChild("HumanoidRootPart")
            if h then
                Hub.Log("ผู้เล่น " .. p.Name .. " ระยะ " .. distStr(h.Position), C.sub)
                table.insert(Hub.Waypoints, { name = "ผู้เล่น:" .. p.Name, pos = h.Position })
            end
        end
    end
    Hub.RenderWaypoints()
    Hub.Log("เพิ่มผู้เล่นเข้าจุดที่บันทึกแล้ว", C.ok)
end)

section("ขายของบนรถ")
mkToggle("Auto ขายของบนรถ", false, function(v)
    Hub.Flags.Sell = v
    Hub.Status(v and "เริ่มขายของบนรถ" or "หยุดขาย")
end)
mkSlider("จำนวนต่อครั้ง", 1, 50, 10, function(v) Hub.Flags.Chunk = v end)
mkSlider("หน่วง (x0.1s)", 1, 30, 3, function(v) Hub.Flags.Delay = v * 0.1 end)
mkButton("ขายครั้งเดียว (รายงานทุกชิ้น)", function()
    if not ensureAtSell() then return end
    local n, fail, gain = 0, 0, 0
    for _, car in ipairs(getCars()) do
        for _, it in ipairs(trunkItems(car)) do
            if not isSkip(it.name) then
                local qty = math.min(it.qty, Hub.Flags.Chunk)
                local before = money()
                local ok, res = sellItem(realName(it.name), qty)
                if ok then
                    n = n + qty; gain = gain + (money() - before)
                    Hub.Log("ขาย " .. it.name .. " x" .. qty .. " @ " .. car.Name .. " → " .. res, C.ok)
                else
                    fail = fail + 1; Hub.Stats.fail = Hub.Stats.fail + 1
                    Hub.Log("ขายไม่ติด: " .. it.name .. " x" .. qty .. " @ " .. car.Name .. " (" .. res .. ")", C.err)
                end
                task.wait(Hub.Flags.Delay)
            end
        end
    end
    Hub.Log("สรุปขาย: สำเร็จ " .. n .. " ชิ้น (+" .. gain .. "$) / พลาด " .. fail, fail > 0 and C.warn or C.ok)
    Hub.RefreshStats()
end, true)
mkButton("ขายทั้งหมด (SellAll)", function()
    if not Eco then Hub.Log("ยังโหลด remote ขายไม่ได้", C.err); return end
    local held = {}
    local p = pd()
    if p then
        for k, v in pairs(p:GetAttributes()) do
            if type(k) == "string" and type(v) == "number" and v > 0 and isSkip(k) then held[#held + 1] = k end
        end
    end
    if #held > 0 then
        Hub.Log("ยกเลิก SellAll: ในตัวมีไอเทมที่อยู่ในรายการ SKIP (" .. table.concat(held, ", ") .. ") ใช้ 'ขายครั้งเดียว' แทน", C.warn)
        return
    end
    if not ensureAtSell() then return end
    local before = money()
    pcall(function() Eco:Fire("SellAll") end)
    Hub.Log("→ SellAll()", C.sub)
    local ok = waitUntil(function() return money() > before end, 2)
    Hub.Log(ok and ("SellAll สำเร็จ +" .. (money() - before) .. "$") or "SellAll ไม่ตอบสนอง", ok and C.ok or C.err)
    Hub.RefreshStats()
end, true)
mkButton("หาจุดขายอัตโนมัติ", function()
    local pos, prompt, name = findSell()
    Hub.SellPoint = pos; Hub.SellPrompt = prompt
    Hub.Log(pos and ("พบจุดขาย: " .. name .. " (ระยะ " .. distStr(pos) .. ")") or "หาจุดขายไม่เจอ", pos and C.ok or C.err)
end)
mkButton("เช็คระยะถึงจุดขาย", function()
    local pos = Hub.SellPoint or findSell()
    Hub.SellPoint = pos
    if pos then Hub.Log("ระยะห่างจุดขาย = " .. distStr(pos) .. " studs (ต้อง ≤ 10)", C.sub)
    else Hub.Log("ยังไม่มีจุดขาย", C.err) end
end)

section("ดึงของจากคราฟ")
mkDropdown("สูตร", { "Applestickyrice", "Mangostickyrice", "Strawberrystickyrice" }, "Applestickyrice",
    function(v) Hub.Flags.Recipe = v end)
mkDropdown("ดึงเฉพาะ", { "เฉพาะสูตร", "ทุกอย่างในรถ" }, "เฉพาะสูตร", function(v) Hub.Flags.Filter = v end)
mkToggle("คราฟอัตโนมัติ (ลงท้ายรถ)", false, function(v)
    Hub.Flags.Craft = v
    setTrunk(v)
    Hub.Status(v and "เริ่มคราฟ" or "หยุดคราฟ")
end)
mkToggle("ดึงของจากท้ายรถเข้าตัว", false, function(v)
    Hub.Flags.Pull = v
    Hub.Status(v and "เริ่มดึงของ" or "หยุดดึงของ")
end)
mkSlider("หน่วงคราฟ (x0.1s)", 2, 30, 8, function(v) Hub.Flags.CraftDelay = v * 0.1 end)
mkButton("คราฟ 1 ครั้ง", function()
    setTrunk(true)
    local pos, prompt = findCraft()
    Hub.CraftPoint = pos
    Hub.Log("จุดคราฟ: " .. (pos and ("ระยะ " .. distStr(pos)) or "ไม่พบ"), pos and C.sub or C.err)
    if pos and Hub.Flags.AutoTp then tp(pos, "จุดคราฟ"); task.wait(0.5) end
    firePrompt(prompt)
    local ok, res = craftOnce()
    Hub.Log(ok and ("คราฟสำเร็จ: " .. Hub.Flags.Recipe) or ("คราฟไม่ติด (" .. res .. ")"), ok and C.ok or C.err)
end, true)
mkButton("ดึง 1 รอบ (รายงานทุกชิ้น)", function()
    local total, fail = 0, 0
    local perItem, perCar = {}, {}
    for _, car in ipairs(getCars()) do
        local items = trunkItems(car)
        if #items > 0 then Hub.Log("ตรวจรถ " .. car.Name .. " → พบ " .. #items .. " ชนิด", C.sub) end
        for _, it in ipairs(items) do
            local match = Hub.Flags.Filter == "ทุกอย่างในรถ" or it.name:lower() == Hub.Flags.Recipe:lower()
            if match and not isSkip(it.name) then
                local qty = math.min(it.qty, Hub.Flags.Chunk)
                local ok, res, got = takeItem(car, it.name, qty)
                if ok and got > 0 then
                    total = total + got
                    perItem[it.name] = (perItem[it.name] or 0) + got
                    perCar[car.Name] = (perCar[car.Name] or 0) + got
                    Hub.Log("ดึง " .. it.name .. " x" .. qty .. " จาก " .. car.Name .. " → " .. res, C.ok)
                else
                    fail = fail + 1; Hub.Stats.fail = Hub.Stats.fail + 1
                    Hub.Log("ดึงไม่ติด: " .. it.name .. " x" .. qty .. " @ " .. car.Name .. " (" .. res .. ")", C.err)
                end
                task.wait(Hub.Flags.Delay)
            end
        end
    end
    Hub.Log("── สรุปดึง: ได้ " .. total .. " ชิ้น / พลาด " .. fail, fail > 0 and C.warn or C.ok)
    for name, n in pairs(perItem) do Hub.Log("   • " .. name .. " = " .. n .. " ชิ้น", C.ok) end
    for name, n in pairs(perCar) do Hub.Log("   • จาก " .. name .. " = " .. n .. " ชิ้น", C.sub) end
    Hub.RefreshStats()
end, true)
mkButton("ตั้งจุดคราฟ = ที่ยืนอยู่", function()
    local h = hrp()
    if h then Hub.CraftPoint = h.Position; Hub.Log("บันทึกจุดคราฟแล้ว", C.ok) end
end)
mkButton("หาจุดคราฟอัตโนมัติ", function()
    local pos, prompt, name = findCraft()
    Hub.CraftPoint = pos
    Hub.Log(pos and ("พบจุดคราฟ: " .. name) or "หาจุดคราฟไม่เจอ", pos and C.ok or C.err)
end)

section("หน้าตา / ตั้งค่า")
uiScaleSlider = mkSlider("ขนาด UI %", 55, 110, 100, function(v) applyScale(v) end, true)
mkSlider("ความโปร่งแสง %", 0, 90, 25, function(v)
    Hub.Flags.Alpha = v / 100
    for _, t in ipairs(Hub.AlphaTargets) do
        pcall(function()
            t.obj.BackgroundTransparency = math.clamp(t.base + Hub.Flags.Alpha * (1 - t.base), 0, 1)
        end)
    end
end)
mkToggle("วาร์ปอัตโนมัติ", true, function(v) Hub.Flags.AutoTp = v end)
mkToggle("LOG ละเอียด (ทุก remote)", true, function(v) Hub.Flags.Verbose = v end)
mkToggle("Anti-AFK", true, function(v) Hub.Flags.AntiAfk = v end)
mkButton("จัดหน้าต่างให้พอดีจอ", function() if uiScaleSlider then uiScaleSlider.Set(100, true) else applyScale(100) end; task.defer(clampPos); Hub.Log("จัดตำแหน่งใหม่แล้ว", C.ok) end)
mkButton("เช็คสถานะระบบ", function()
    local cars = getCars()
    Hub.Log("รถในครอบครอง: " .. #cars, C.sub)
    for _, car in ipairs(cars) do
        local items = trunkItems(car)
        if #items > 0 then
            local parts = {}
            for _, it in ipairs(items) do table.insert(parts, it.name .. " x" .. it.qty) end
            Hub.Log(car.Name .. " -> " .. table.concat(parts, ", "), C.warn)
        end
    end
    Hub.Log("remote: Eco=" .. tostring(Eco ~= nil) .. " CSZ=" .. tostring(CSZ ~= nil) .. " Proc=" .. tostring(Proc ~= nil) .. " Trunk=" .. tostring(TrunkR ~= nil), C.sub)
    Hub.Log("ในตัว: Rice=" .. countOf("Rice") .. " Apple=" .. countOf("Apple") .. " " .. Hub.Flags.Recipe .. "=" .. countOf(Hub.Flags.Recipe), C.sub)
end)
mkButton("รีเซ็ตสถิติ", function()
    Hub.Stats = { pulled = 0, sold = 0, gained = 0, fail = 0 }
    Hub.RefreshStats(); Hub.Log("รีเซ็ตสถิติแล้ว", C.sub)
end)
mkButton("หยุดทั้งหมด", function()
    Hub.Flags.Sell = false; Hub.Flags.Craft = false; Hub.Flags.Pull = false
    Hub.Status("หยุดทั้งหมดแล้ว")
end)

--==== WATCHER ====
task.spawn(function()
    local last = {}
    while Hub.Running do
        pcall(function()
            local p = pd()
            if p then
                local m = p:GetAttribute("Money") or 0
                if last.money and m ~= last.money then
                    Hub.Log(string.format("เงิน %d → %d (%+d)", last.money, m, m - last.money), m > last.money and C.ok or C.warn)
                end
                last.money = m
                for _, it in ipairs(WATCH) do
                    local c = countOf(it)
                    if last[it] and c ~= last[it] then
                        Hub.Log(string.format("ไอเทม %s: %d → %d", it, last[it], c), c > last[it] and C.ok or C.warn)
                    end
                    last[it] = c
                end
            end
        end)
        task.wait(0.5)
    end
end)

--==== LOOPS ====
task.spawn(function()
    while Hub.Running do
        if Hub.Flags.AutoScan and main.Visible and not minimized then
            pcall(scanMap)
            task.wait(2.5)
        else
            task.wait(0.4)
        end
    end
end)

task.spawn(function()
    local lastCarWarn = 0
    while Hub.Running do
        if Hub.Flags.Sell and not Hub.Busy then
            Hub.Busy = true
            local soldAny = false
            pcall(function()
                if #getCars() == 0 then
                    if os.clock() - lastCarWarn > 15 then lastCarWarn = os.clock(); Hub.Log("ไม่พบรถในครอบครอง", C.warn) end
                    return
                end
                if not hasSellable() then return end -- ไม่มีของ = ไม่วาป ไม่ยิง prompt ไม่สแกนแมพ
                if not ensureAtSell() then task.wait(3); return end
                local fails = 0
                for _, car in ipairs(getCars()) do
                    if not Hub.Running or not Hub.Flags.Sell then break end
                    for _, it in ipairs(trunkItems(car)) do
                        if not Hub.Running or not Hub.Flags.Sell then break end
                        if not isSkip(it.name) then
                            local qty = math.min(it.qty, Hub.Flags.Chunk)
                            local ok, res = sellItem(realName(it.name), qty)
                            if ok then
                                fails = 0; soldAny = true
                                Hub.Log("ขาย " .. it.name .. " x" .. qty .. " @ " .. car.Name .. " → " .. res, C.ok)
                            else
                                fails = fails + 1; Hub.Stats.fail = Hub.Stats.fail + 1
                                Hub.Log("ขายไม่ติด: " .. it.name .. " (" .. res .. ")", C.err)
                                if fails >= 6 then Hub.Log("พลาดติดกัน 6 ครั้ง — พัก 2 วิ", C.warn); task.wait(2); fails = 0 end
                            end
                            Hub.RefreshStats()
                            task.wait(Hub.Flags.Delay)
                        end
                    end
                end
            end)
            Hub.Busy = false
            if not soldAny then task.wait(1.5) end
        end
        task.wait(0.3)
    end
end)

task.spawn(function()
    local craftPrompt
    local nextFind, lastWarn = 0, 0
    local function warnOnce(msg, col) -- จำกัด log ซ้ำ ๆ ไม่เกิน 1 ครั้ง / 8 วิ
        if os.clock() - lastWarn > 8 then lastWarn = os.clock(); Hub.Log(msg, col or C.err) end
    end
    local wasOn = false
    while Hub.Running do
        if Hub.Flags.Craft then
            wasOn = true
            pcall(function()
                if countOf("Rice") <= 0 then warnOnce("คราฟ: วัตถุดิบหมด (Rice = 0) — รอ", C.warn); return end
                setTrunk(true)
                local pos = Hub.CraftPoint
                if (not pos or (craftPrompt and not craftPrompt.Parent)) and os.clock() >= nextFind then
                    local p, pr = findCraft() -- สแกนเฉพาะตอนยังไม่มีจุด และไม่ถี่เกิน 5 วิ
                    Hub.CraftPoint = p; craftPrompt = pr; pos = p
                    if not p then nextFind = os.clock() + 5; warnOnce("หาจุดคราฟไม่เจอ", C.err) end
                end
                if pos then
                    if Hub.Flags.AutoTp and distTo(pos) > 10 then tp(pos, "จุดคราฟ"); task.wait(0.4) end
                    firePrompt(craftPrompt)
                end
                local ok, res = craftOnce()
                if not ok then warnOnce("คราฟไม่ติด (" .. res .. ")", C.err) end
            end)
            task.wait(Hub.Flags.CraftDelay)
        else
            if wasOn then wasOn = false; setTrunk(false) end
            task.wait(0.3)
        end
    end
end)

task.spawn(function()
    while Hub.Running do
        if Hub.Flags.Pull then
            pcall(function()
                local got = 0
                for _, car in ipairs(getCars()) do
                    for _, it in ipairs(trunkItems(car)) do
                        local match = Hub.Flags.Filter == "ทุกอย่างในรถ" or it.name:lower() == Hub.Flags.Recipe:lower()
                        if match and not isSkip(it.name) then
                            local qty = math.min(it.qty, Hub.Flags.Chunk)
                            local ok, res, n = takeItem(car, it.name, qty)
                            if ok and n > 0 then
                                got = got + n
                                Hub.Log("ดึง " .. it.name .. " x" .. n .. " จาก " .. car.Name, C.ok)
                            else
                                Hub.Stats.fail = Hub.Stats.fail + 1
                                Hub.Log("ดึงไม่ติด: " .. it.name .. " (" .. res .. ")", C.err)
                            end
                            Hub.RefreshStats()
                            task.wait(Hub.Flags.Delay)
                        end
                    end
                end
                if got == 0 then task.wait(0.5) end
            end)
        else
            task.wait(0.3)
        end
    end
end)

conn(plr.Idled:Connect(function()
    if Hub.Flags.AntiAfk then
        pcall(function()
            local VIM = game:GetService("VirtualUser")
            VIM:CaptureController(); VIM:ClickButton2(Vector2.new())
        end)
    end
end))

task.spawn(loadRemotes)

Hub.RenderWaypoints()
Hub.RefreshStats()
Hub.Log("โหลดเสร็จ — UI ปรับตามจออัตโนมัติ (จอ " .. tostring(workspace.CurrentCamera.ViewportSize) .. ")", C.ok)
Hub.Log("ถ้าตัวหนังสือเล็ก/ใหญ่ ใช้สไลเดอร์ 'ขนาด UI %' หรือลากมุมขวาล่าง", C.sub)