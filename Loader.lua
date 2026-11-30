-- Loader.lua | โหลด Thai_monk_moter ก่อน ถ้าไม่สำเร็จค่อยโหลด MoyBag
-- ใส่ URL (raw) ของแต่ละไฟล์ หรือวางไฟล์ไว้ในโฟลเดอร์ workspace ของ executor แล้วใช้ชื่อไฟล์แทนได้

local SOURCES = {
    {
        name = "Thai_monk_moter",
        url  = "", -- เช่น "https://raw.githubusercontent.com/<user>/<repo>/main/Thai_monk_moter.lua"
        file = "Thai_monk_moter.lua",
    },
    {
        name = "MoyBag",
        url  = "", -- เช่น "https://raw.githubusercontent.com/<user>/<repo>/main/MoyBag.lua"
        file = "MoyBag.lua",
    },
}

local function fetch(src)
    -- 1) ลองโหลดจาก URL ก่อน
    if src.url ~= "" then
        local ok, body = pcall(function() return game:HttpGet(src.url, true) end)
        if ok and type(body) == "string" and #body > 0 then
            return body
        end
    end
    -- 2) ถ้าไม่ได้ ลองอ่านจากไฟล์ในเครื่อง
    if src.file and typeof(readfile) == "function" and typeof(isfile) == "function" then
        local ok, body = pcall(function()
            if isfile(src.file) then return readfile(src.file) end
        end)
        if ok and type(body) == "string" and #body > 0 then
            return body
        end
    end
    return nil
end

local function tryLoad(src)
    local body = fetch(src)
    if not body then
        warn("[Loader] " .. src.name .. ": โหลดไฟล์ไม่ได้")
        return false
    end

    local fn, compileErr = loadstring(body)
    if not fn then
        warn("[Loader] " .. src.name .. ": คอมไพล์ไม่ผ่าน - " .. tostring(compileErr))
        return false
    end

    local ok, runErr = pcall(fn)
    if not ok then
        warn("[Loader] " .. src.name .. ": รันแล้วเกิดข้อผิดพลาด - " .. tostring(runErr))
        return false
    end

    print("[Loader] " .. src.name .. ": โหลดสำเร็จ")
    return true
end

for _, src in ipairs(SOURCES) do
    if tryLoad(src) then
        return
    end
    warn("[Loader] " .. src.name .. " ล้มเหลว → ลองตัวถัดไป")
end

warn("[Loader] โหลดไม่สำเร็จทั้งหมด")
