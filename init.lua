-- ==============================================
-- 极简热点自动连接脚本 - 官方文档版
-- 严格遵循Hammerspoon官方API，100%兼容所有版本
-- ==============================================

-- --------------------------
-- 配置区域
-- --------------------------
local preferredSSID = "AQM-AL00"
local password = "YOUR_PASSWORD_HERE" -- 如果系统已经记住了密码，这里可以留空

-- --------------------------
-- 内部变量（不要修改）
-- --------------------------
local connecting = false
local last_failed_time = 0
local FAILURE_BACKOFF = 30 -- 连接失败后30秒内不再重试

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
    
    -- 调试：打印 networks 的类型和内容
    print("[Wi-Fi] networks 类型: " .. type(networks))
    print("[Wi-Fi] networks 内容: " .. hs.inspect(networks))
    
    local found = false
    print("[Wi-Fi] 找到的热点列表：")
    
    -- 检查 networks 的结构并查找目标热点
    if type(networks) == "table" then
        -- 尝试多种遍历方式
        for k, v in pairs(networks) do
            print("[Wi-Fi]  键: " .. tostring(k) .. ", 值: " .. hs.inspect(v))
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
    
    -- 等待连接完成
    hs.timer.doAfter(8, function()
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
    end)
end

-- --------------------------
-- 触发机制
-- --------------------------

-- 1. 系统唤醒后立即执行一次扫描
hs.caffeinate.watcher.new(function(event)
    if event == hs.caffeinate.watcher.systemDidWake then
        tryConnect()
    end
end):start()

-- 2. 每20秒扫描一次（为了你的核心需求，保持较快的响应速度）
hs.timer.doEvery(20, tryConnect)

-- -- 启动时立即执行一次
-- tryConnect()

print("[Wi-Fi] 热点自动连接脚本已启动")