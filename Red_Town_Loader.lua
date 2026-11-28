-- Red Town Loader
-- วิธีใช้: อัปโหลดไฟล์ "Red_Town.lua" ไว้ที่ลิงก์ raw (เช่น GitHub raw / Pastebin raw)
-- แล้วเปลี่ยน SCRIPT_URL ด้านล่างเป็นลิงก์นั้น จากนั้นรันไฟล์ Loader นี้

local SCRIPT_URL = "https://raw.githubusercontent.com/monterjume3-commits/Red_town/main/Red_Town.lua"

local StarterGui = game:GetService("StarterGui")

local function notify(text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Red Town",
            Text = text,
            Duration = 5,
        })
    end)
end

-- ถ้ารันซ้ำ ให้ปิดตัวเก่าก่อน
if getgenv and getgenv().TwoK then
    pcall(function() getgenv().TwoK.Stop() end)
end

if SCRIPT_URL:find("USERNAME/REPO", 1, true) then
    notify("ยังไม่ได้ใส่ลิงก์ SCRIPT_URL ใน Loader")
    return
end

notify("กำลังโหลด...")

local okGet, src = pcall(function()
    return game:HttpGet(SCRIPT_URL)
end)
if not okGet or type(src) ~= "string" or #src < 50 then
    notify("โหลดไม่สำเร็จ: เช็กลิงก์หรืออินเทอร์เน็ต")
    return
end

local fn, err = loadstring(src)
if not fn then
    notify("สคริปต์มีข้อผิดพลาด: " .. tostring(err))
    warn("[Red Town] compile error:", err)
    return
end

local okRun, runErr = pcall(fn)
if okRun then
    notify("โหลดสำเร็จ")
else
    notify("รันไม่สำเร็จ: " .. tostring(runErr))
    warn("[Red Town] runtime error:", runErr)
end
