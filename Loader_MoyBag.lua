-- Loader_MoyBag.lua | โหลดปลั๊กอิน MoyBag (BAG ESP) จาก GitHub
-- ต้องอัปโหลด MoyBag.lua ไว้ใน repo ก่อน (ชื่อไฟล์ MoyBag.lua ที่ branch main)
-- ควรรันไฟล์นี้ "ก่อน" Loader_ThaiMonk.lua เพราะสคริปต์หลักจะเรียกปลั๊กอินตอนสร้าง UI
local URL = "https://raw.githubusercontent.com/monterjume3-commits/Thai-amulet-/main/MoyBag.lua"

local okGet, body = pcall(function() return game:HttpGet(URL, true) end)
if not okGet or type(body) ~= "string" or #body == 0 then
    warn("[MoyBag] ดึงไฟล์ไม่ได้ (อัปโหลด MoyBag.lua ขึ้น repo แล้วหรือยัง?): " .. tostring(body))
    return
end

local fn, err = loadstring(body)
if not fn then
    warn("[MoyBag] คอมไพล์ไม่ผ่าน: " .. tostring(err))
    return
end

local ok, runErr = pcall(fn)
if not ok then
    warn("[MoyBag] รันแล้วเกิดข้อผิดพลาด: " .. tostring(runErr))
else
    print("[MoyBag] โหลดสำเร็จ")
end
