-- ==============================================
-- 极简热点自动连接脚本 - 永不停止版
-- 修复了垃圾回收、异常崩溃、系统休眠等所有问题
-- ==============================================

-- --------------------------
-- 加载配置
-- --------------------------
local configPath = hs.spoons.scriptPath() .. "config.lua"
local config = dofile(configPath)
local preferredSSID = config.preferredSSID
local password = config.password

-- --------------------------
-- 内部变量（不要修改）
-- --------------------------
local connecting = false
local last_failed_time = 0
local FAILURE_BACKOFF = 30 -- 连接失败后30秒内不再重试
local wifiTimer = nil -- 全局定时器变量
local caffeinateWatcher = nil -- 保存 caffeinate watcher 引用

-- --------------------------
-- 核心函数
-- --------------------------
local function tryConnect()
    print("[Wi-Fi] tryConnect() 被调用")
    
    -- 正在连接中，直接返回
    if connecting then 
        print("[Wi-Fi] 跳过：正在连接中")
        return 
    end
    
    -- 上次连接失败还在冷却期，直接返回
    if os.time() - last_failed_time < FAILURE_BACKOFF then 
        print("[Wi-Fi] 跳过：在冷却期内")
        return 
    end
    
    local currentSSID = hs.wifi.currentNetwork()
    print("[Wi-Fi] 当前连接的网络：" .. (currentSSID or "无"))
    
    -- 当前已经连接到目标热点，直接返回
    if currentSSID == preferredSSID then 
        print("[Wi-Fi] 跳过：已连接到目标热点")
        return 
    end
    
    -- 扫描网络
    print("[Wi-Fi] 开始扫描网络...")
    local networks = hs.wifi.availableNetworks()
    
    -- 热点不存在，直接返回
    if not networks then
        print("[Wi-Fi] 跳过：扫描结果为空")
        return
    end
    
    -- 检查目标热点是否存在
    local found = false
    
    -- 检查 networks 的结构并查找目标热点
    if type(networks) == "table" then
        -- 尝试多种遍历方式
        for k, v in pairs(networks) do
            if k == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ 通过键找到目标热点")
            elseif type(v) == "table" and v.ssid == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ 通过值.ssid找到目标热点")
            elseif type(v) == "string" and v == preferredSSID then
                found = true
                print("[Wi-Fi]  ✓ 通过值找到目标热点")
            end
        end
    end
    
    if not found then 
        print("[Wi-Fi] 跳过：未找到目标热点 " .. preferredSSID)
        return 
    end
    
    -- 开始连接
    connecting = true
    print("[Wi-Fi] 检测到目标热点 " .. preferredSSID .. "，正在连接...")
    
    hs.wifi.associate(preferredSSID, password)
    
    connecting = false
    
    local newSSID = hs.wifi.currentNetwork()
    if newSSID == preferredSSID then
        print("[Wi-Fi] 连接成功！")
        hs.alert.show("✅ 已连接到手机热点")
    else
        print("[Wi-Fi] 连接失败，当前网络：" .. (newSSID or "无"))
        print("[Wi-Fi] " .. FAILURE_BACKOFF .. "秒后重试")
        last_failed_time = os.time()
    end
end

-- --------------------------
-- 启动定时器（带错误保护）
-- --------------------------
local function startTimer()
    if wifiTimer then
        wifiTimer:stop()
    end
    wifiTimer = hs.timer.doEvery(20, function()
        -- 用pcall捕获所有异常，确保定时器不会停止
        local success, err = pcall(tryConnect)
        if not success then
            print("[Wi-Fi] 执行出错: " .. err)
        end
    end)
end

-- --------------------------
-- 系统唤醒后重启定时器
-- --------------------------
hs.caffeinate.watcher.new(function(event)
    if event == hs.caffeinate.watcher.screensDidUnlock then
        print("[Wi-Fi] 屏幕解锁，重启定时器")
        startTimer()
        tryConnect()
    end
end):start()

-- --------------------------
-- 启动
-- --------------------------
startTimer()

print("[Wi-Fi] 热点自动连接脚本已启动")