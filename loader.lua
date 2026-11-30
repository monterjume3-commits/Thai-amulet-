-- Loader สำหรับ Thai_monk_moter.lua
-- ต้องอัปโหลดไฟล์ Thai_monk_moter.lua ขึ้น branch main ของรีโปก่อน

local URL = "https://raw.githubusercontent.com/monterjume3-commits/Thai-amulet-/main/Thai_monk_moter.lua"

-- 1) ดาวน์โหลดสคริปต์
local ok, source = pcall(function()
    return game:HttpGet(URL)
end)

if not ok or type(source) ~= "string" or #source == 0 then
    warn("[Loader] โหลดสคริปต์ไม่สำเร็จ: " .. tostring(source))
    return
end

-- 2) คอมไพล์
local fn, compileErr = loadstring(source)
if not fn then
    warn("[Loader] สคริปต์มีข้อผิดพลาด: " .. tostring(compileErr))
    return
end

-- 3) รัน
local runOk, runErr = pcall(fn)
if not runOk then
    warn("[Loader] สคริปต์ error ตอนรัน: " .. tostring(runErr))
end
