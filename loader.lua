-- ถนนพระเครื่อง | Loader
-- วางบรรทัดนี้ใน executor เพื่อโหลดสคริปต์จาก GitHub

local URL = "https://raw.githubusercontent.com/monterjume3-commits/Thai-amulet-/main/Thai_monk_moter.lua"

local function fail(msg)
    warn("[ถนนพระเครื่อง] " .. tostring(msg))
end

if type(loadstring) ~= "function" or type(game.HttpGet) ~= "function" then
    return fail("executor นี้ไม่รองรับ loadstring / HttpGet")
end

local okGet, source = pcall(function()
    return game:HttpGet(URL, true)
end)
if not okGet or type(source) ~= "string" or #source < 100 then
    return fail("โหลดไฟล์ไม่สำเร็จ: " .. tostring(source))
end

local chunk, err = loadstring(source)
if not chunk then
    return fail("โค้ดมี error: " .. tostring(err))
end

local okRun, runErr = pcall(chunk)
if not okRun then
    fail("รันไม่สำเร็จ: " .. tostring(runErr))
end
