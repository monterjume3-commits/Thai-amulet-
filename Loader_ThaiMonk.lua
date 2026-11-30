-- Loader_ThaiMonk.lua | โหลดสคริปต์หลัก (Thai_monk_moter / ถนนพระเครื่อง.lua) จาก GitHub
local URL = "https://raw.githubusercontent.com/monterjume3-commits/Thai-amulet-/main/%E0%B8%96%E0%B8%99%E0%B8%99%E0%B8%9E%E0%B8%A3%E0%B8%B0%E0%B9%80%E0%B8%84%E0%B8%A3%E0%B8%B7%E0%B9%88%E0%B8%AD%E0%B8%87.lua"

local okGet, body = pcall(function() return game:HttpGet(URL, true) end)
if not okGet or type(body) ~= "string" or #body == 0 then
    warn("[ThaiMonk] ดึงไฟล์ไม่ได้: " .. tostring(body))
    return
end

local fn, err = loadstring(body)
if not fn then
    warn("[ThaiMonk] คอมไพล์ไม่ผ่าน: " .. tostring(err))
    return
end

local ok, runErr = pcall(fn)
if not ok then
    warn("[ThaiMonk] รันแล้วเกิดข้อผิดพลาด: " .. tostring(runErr))
else
    print("[ThaiMonk] โหลดสำเร็จ")
end
