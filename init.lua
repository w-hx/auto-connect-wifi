-- ==============================================
-- Minimal hotspot auto-connect script - Unlock trigger, manual trigger
-- ==============================================

-- --------------------------
-- Load configuration
-- --------------------------
local configPath = hs.spoons.scriptPath() .. "config.lua"
local config = dofile(configPath)
local preferredSSID = config.preferredSSID
local password = config.password
local connecting = false
-- --------------------------
-- Core functions
-- --------------------------
local function tryConnect()
    print("[Wi-Fi] tryConnect() called")
    
    -- Show alert with a longer duration
    local workingAlert = hs.alert.show("⛏️ Working on it...", 10)
    
    -- Already connecting, return immediately
    if connecting then 
        print("[Wi-Fi] Skipping: connection already in progress")
        if workingAlert then hs.alert.closeSpecific(workingAlert) end
        hs.alert.show("⚠️ Chill, already connecting")
        return 
    end
    
    connecting = true
        
    local currentSSID = hs.wifi.currentNetwork()
    print("[Wi-Fi] Current network: " .. (currentSSID or "None"))
    
    -- Already connected to target hotspot, return immediately
    if currentSSID == preferredSSID then 
        print("[Wi-Fi] Skipping: already connected to target hotspot")
        if workingAlert then hs.alert.closeSpecific(workingAlert) end
        hs.alert.show("✅ Already connected to target hotspot")
        connecting = false
        return 
    end
    
    -- Scan networks
    print("[Wi-Fi] Starting network scan...")
    local networks = hs.wifi.availableNetworks()
    
    -- No networks found, return immediately
    if not networks then
        print("[Wi-Fi] Skipping: scan result is empty")
        if workingAlert then hs.alert.closeSpecific(workingAlert) end
        hs.alert.show("❓ No Wi-Fi signals found nearby")
        connecting = false
        return
    end
    
    -- Check if target hotspot exists
    local found = false
    
    -- Check networks structure and find target hotspot
    if type(networks) == "table" then
        -- Try multiple traversal methods
        for k, v in pairs(networks) do
            if k == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ Found target hotspot by key")
            elseif type(v) == "table" and v.ssid == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ Found target hotspot by value.ssid")
            elseif type(v) == "string" and v == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ Found target hotspot by value")
            end
        end
    end
    
    if not found then 
        print("[Wi-Fi] Skipping: target hotspot " .. preferredSSID .. " not found")
        if workingAlert then hs.alert.closeSpecific(workingAlert) end
        hs.alert.show("❓ Did you turn on your hotspot?")
        connecting = false
        return 
    end
    
    -- Start connecting
    print("[Wi-Fi] Target hotspot " .. preferredSSID .. " detected, connecting...")
    
    -- Wait a tiny bit for alert to show before blocking call
    hs.timer.doAfter(0.1, function()
        local success = hs.wifi.associate(preferredSSID, password)
        
        -- Check result immediately since associate is blocking
        hs.timer.doAfter(0.5, function()
            local newSSID = hs.wifi.currentNetwork()
            if workingAlert then hs.alert.closeSpecific(workingAlert) end
            if newSSID == preferredSSID then
                print("[Wi-Fi] Connection successful!")
                hs.alert.show("✅ Connected to target hotspot")
            else
                print("[Wi-Fi] Connection failed, current network: " .. (newSSID or "None"))
                hs.alert.show("❌ Failed to connect to target hotspot")
            end
            connecting = false
        end)
    end)
end
-- --------------------------
-- Try connecting to hotspot after screen unlock
-- --------------------------
caffeinateWatcher = hs.caffeinate.watcher.new(function(event)
    if event == hs.caffeinate.watcher.screensDidUnlock then
        print("[Wi-Fi] Screen unlocked, trying to connect to hotspot")
        tryConnect()
    end
end)
caffeinateWatcher:start()

hs.hotkey.bind({"cmd", "alt", "ctrl"}, "W", tryConnect)
-- --------------------------
-- Startup
-- --------------------------
print("[Wi-Fi] Hotspot auto-connect script started")
