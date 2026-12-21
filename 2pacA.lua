local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local OWNER_USERNAME = "malk_55117"
local KING_USERNAME = "hussen_1435hh"
local QUEEN_USERNAME = "Haya123ooh"

local DEVS = { ["malk_55117"] = true, ["IV_SEE"] = true, ["Fatima_093377"] = true }
local ADMINS = { ["Iraqi_2101"] = true, ["omar728555"] = true }
local tempAdmins, tempDevs, customChatTags = {}, {}, {}

local camView = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1024, 768)
local IS_MOBILE = (camView.X < 760) or ((camView.X / math.max(1, camView.Y)) > 1.85)

local STATE = {
	idToken = nil, dmTargetUser = nil,
	sessionStartTime = os.time() - 300, seenMsgIds = {},
	globalUsersCache = {}, allUsersProfiles = {},
	bubbleTimers = {}, selectedStyleIndex = 1, selectedThemeIndex = 1,
	chatLocked = false, replyingToData = nil,
	customAvatarId = "", userBioText = "2pac chat V4.5 Voice 🎙️",
	activeChatMode = "SERVER_PUBLIC", xp = 0, level = 1, coins = 50,
	likesCount = 0, clanTag = "", clanName = "", isClanOwner = false,
	partnerName = "", unlockedItems = {},
	dailyMsgsSent = 0, dailyAuraUsed = false, dailyGamePlayed = false, dailyBoxClaimed = false,
	currentMyAura = "NONE", moodIcon = "👑", streakDays = 1, lastLoginDay = "",
	ghostMode = false, miniMode = false, activeRainId = "", activeRainReward = 0, activeDuel = nil,
	lastTouchTick = tick(), lastTypingSent = 0,
	unreadTotal2P = 0, unreadPrivateDM = 0, onlineCount = 1,
	dockPosX = IS_MOBILE and 112 or 165, dockPosY = IS_MOBILE and 6 or 8,
	chatPosX = IS_MOBILE and 8 or 12, chatPosY = IS_MOBILE and 64 or 74,
	pendingClanRequests = {}
}

local UI, FN = {}, {}

local function isOwner(u)
	return tostring(u or "") == OWNER_USERNAME
end

local function getRole(u)
	u = tostring(u or "")
	local ul = string.lower(u)
	if DEVS[u] or tempDevs[ul] then return "DEV" end
	if u == KING_USERNAME then return "KING" end
	if u == QUEEN_USERNAME then return "QUEEN" end
	if ADMINS[u] or tempAdmins[ul] then return "ADMIN" end
	return "USER"
end

local function isStaffRole(r)
	return r == "DEV" or r == "ADMIN" or r == "KING" or r == "QUEEN"
end

local function formatRoleName(dName, r, rawUser, lvlNum, cTag, pPartner, mIcon)
	local b = dName
	if r == "DEV" then b = dName .. " (المطور)"
	elseif r == "KING" then b = dName .. " (King)"
	elseif r == "QUEEN" then b = dName .. " (Queen)"
	elseif r == "ADMIN" then b = dName .. " (أدمن)" end
	local prefix = ""
	if mIcon and tostring(mIcon) ~= "" then prefix = prefix .. tostring(mIcon) .. " " end
	local tag = rawUser and customChatTags[string.lower(tostring(rawUser))]
	if tag and tag ~= "" then prefix = prefix .. "[" .. tag .. "] " end
	if cTag and tostring(cTag) ~= "" then prefix = prefix .. "🛡️[" .. tostring(cTag) .. "] " end
	if lvlNum and tonumber(lvlNum) and tonumber(lvlNum) > 1 then prefix = prefix .. "[Lv." .. tostring(lvlNum) .. "] " end
	if pPartner and tostring(pPartner) ~= "" then prefix = prefix .. "💞" end
	return prefix .. b
end

local API_KEY = "AIzaSyB0Wk7_VlCprRYRdjq37mS6v8v6R-SkDfM"
local DB_URL = "https://" .. "pac-chat-6822a-default-rtdb" .. ".firebaseio.com"
local AUTH_HOST = "identitytoolkit" .. "." .. "googleapis" .. "." .. "com"

local NAME_STYLES = {
	{ name = "ذهبي ملكي", hex = "#ffd166", color = Color3.fromRGB(255, 209, 102) },
	{ name = "سماوي نيون", hex = "#64d2ff", color = Color3.fromRGB(100, 210, 255) },
	{ name = "أحمر ياقوتي", hex = "#ff4d6d", color = Color3.fromRGB(255, 77, 109) },
	{ name = "أخضر زمردي", hex = "#06d6a0", color = Color3.fromRGB(6, 214, 160) },
	{ name = "بنفسجي نيون", hex = "#c77dff", color = Color3.fromRGB(199, 125, 255) },
	{ name = "وردي ملكي", hex = "#ff6eb4", color = Color3.fromRGB(255, 110, 180) }
}

local THEMES = {
	{ name = "زجاجي داكن V4.5", bg = Color3.fromRGB(13, 15, 22), head = Color3.fromRGB(20, 23, 34), stroke = Color3.fromRGB(100, 210, 255), trans = 0.14 },
	{ name = "ذهبي ملكي", bg = Color3.fromRGB(22, 18, 13), head = Color3.fromRGB(34, 28, 19), stroke = Color3.fromRGB(255, 215, 0), trans = 0.14 },
	{ name = "نيون سايبربانك", bg = Color3.fromRGB(20, 12, 34), head = Color3.fromRGB(34, 18, 56), stroke = Color3.fromRGB(255, 70, 210), trans = 0.12 },
	{ name = "زجاجي شفاف", bg = Color3.fromRGB(18, 22, 30), head = Color3.fromRGB(26, 32, 44), stroke = Color3.fromRGB(180, 230, 255), trans = 0.34 }
}

local SETTINGS_FILE = "2pac_chat_v45_data.json"
FN.saveLocalSettings = function()
	if writefile then
		pcall(function()
			writefile(SETTINGS_FILE, HttpService:JSONEncode({
				style = STATE.selectedStyleIndex, theme = STATE.selectedThemeIndex,
				bio = STATE.userBioText, avatar = STATE.customAvatarId,
				xp = STATE.xp, level = STATE.level, coins = STATE.coins, likes = STATE.likesCount,
				clanTag = STATE.clanTag, clanName = STATE.clanName, isClanOwner = STATE.isClanOwner,
				partnerName = STATE.partnerName, unlockedItems = STATE.unlockedItems,
				moodIcon = STATE.moodIcon, streakDays = STATE.streakDays, lastLoginDay = STATE.lastLoginDay,
				dockPosX = STATE.dockPosX, dockPosY = STATE.dockPosY,
				chatPosX = STATE.chatPosX, chatPosY = STATE.chatPosY
			}))
		end)
	end
end

if isfile and readfile and isfile(SETTINGS_FILE) then
	pcall(function()
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if type(d) == "table" then
			STATE.selectedStyleIndex = NAME_STYLES[tonumber(d.style) or 1] and (tonumber(d.style) or 1) or 1
			STATE.selectedThemeIndex = THEMES[tonumber(d.theme) or 1] and (tonumber(d.theme) or 1) or 1
			STATE.userBioText = tostring(d.bio or STATE.userBioText)
			STATE.customAvatarId = tostring(d.avatar or "")
			STATE.xp = tonumber(d.xp) or 0
			STATE.level = math.max(1, tonumber(d.level) or 1)
			STATE.coins = tonumber(d.coins) or 50
			STATE.likesCount = tonumber(d.likes) or 0
			STATE.clanTag = tostring(d.clanTag or "")
			STATE.clanName = tostring(d.clanName or "")
			STATE.isClanOwner = (d.isClanOwner == true)
			STATE.partnerName = tostring(d.partnerName or "")
			STATE.unlockedItems = type(d.unlockedItems) == "table" and d.unlockedItems or {}
			STATE.moodIcon = tostring(d.moodIcon or "👑")
			STATE.streakDays = math.max(1, tonumber(d.streakDays) or 1)
			STATE.lastLoginDay = tostring(d.lastLoginDay or "")
			STATE.dockPosX = tonumber(d.dockPosX) or STATE.dockPosX
			STATE.dockPosY = tonumber(d.dockPosY) or STATE.dockPosY
			STATE.chatPosX = tonumber(d.chatPosX) or STATE.chatPosX
			STATE.chatPosY = tonumber(d.chatPosY) or STATE.chatPosY
		end
	end)
end

do
	local todayStr = os.date("%Y-%m-%d")
	local yesterdayStr = os.date("%Y-%m-%d", os.time() - 86400)
	if STATE.lastLoginDay == yesterdayStr then
		STATE.streakDays = STATE.streakDays + 1
		STATE.coins = STATE.coins + (STATE.streakDays * 10)
	elseif STATE.lastLoginDay ~= todayStr then
		STATE.streakDays = 1
	end
	STATE.lastLoginDay = todayStr
	FN.saveLocalSettings()
end

local requestFunc = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
FN.sendRequest = function(url, method, bodyTable)
	if not requestFunc then return nil end
	local ok, res = pcall(function()
		return requestFunc({
			Url = url, Method = method or "GET",
			Headers = { ["Content-Type"] = "application/json" },
			Body = (method == "GET") and nil or (bodyTable and HttpService:JSONEncode(bodyTable) or "{}")
		})
	end)
	if ok and res and res.Body then
		local decOk, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if decOk then return data end
	end
	return nil
end

FN.authFirebase = function()
	local res = FN.sendRequest("https://" .. AUTH_HOST .. "/v1/accounts:signUp?key=" .. API_KEY, "POST", { returnSecureToken = true })
	if res and res.idToken then
		STATE.idToken = res.idToken
		return true
	end
	return false
end
for _, old in ipairs(playerGui:GetChildren()) do
	if old.Name == "2PAC_CHAT_UI" or string.sub(old.Name, 1, 11) == "2PAC_BUBBLE" then
		old:Destroy()
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "2PAC_CHAT_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui
UI.gui = gui

FN.playClickSound = function()
	pcall(function()
		local s = Instance.new("Sound", gui)
		s.SoundId = "rbxassetid://6895079853"
		s.Volume = 0.35
		s.PlaybackSpeed = 1.25
		s:Play()
		game:GetService("Debris"):AddItem(s, 1.5)
	end)
end

FN.playNotifSound = function(pitch, customId)
	pcall(function()
		local snd = Instance.new("Sound", gui)
		snd.SoundId = customId or "rbxassetid://6026984224"
		snd.Volume = customId and 1 or 0.5
		snd.PlaybackSpeed = pitch or 1.1
		snd:Play()
		game:GetService("Debris"):AddItem(snd, 3)
	end)
end

do
	local dynamicIsland = Instance.new("Frame", gui)
	dynamicIsland.Size = UDim2.new(0, IS_MOBILE and 170 or 215, 0, IS_MOBILE and 22 or 26)
	dynamicIsland.AnchorPoint = Vector2.new(0.5, 0)
	dynamicIsland.Position = UDim2.new(0.5, 0, 0, IS_MOBILE and 38 or 44)
	dynamicIsland.BackgroundColor3 = Color3.fromRGB(10, 11, 16)
	dynamicIsland.BackgroundTransparency = 0.06
	dynamicIsland.ZIndex = 40
	Instance.new("UICorner", dynamicIsland).CornerRadius = UDim.new(1, 0)
	local diStroke = Instance.new("UIStroke", dynamicIsland)
	diStroke.Color = Color3.fromRGB(100, 210, 255)
	diStroke.Thickness = 1.4
	UI.dynamicIsland = dynamicIsland

	local diBtn = Instance.new("TextButton", dynamicIsland)
	diBtn.Size = UDim2.new(1, -16, 1, 0)
	diBtn.Position = UDim2.new(0, 8, 0, 0)
	diBtn.BackgroundTransparency = 1
	diBtn.Text = "👑 2pac V4.5 🎙️ • 🔥" .. tostring(STATE.streakDays) .. " يوم"
	diBtn.TextColor3 = Color3.fromRGB(240, 244, 255)
	diBtn.Font = Enum.Font.GothamBold
	diBtn.TextSize = IS_MOBILE and 9.5 or 10.5
	diBtn.TextTruncate = Enum.TextTruncate.AtEnd
	diBtn.ZIndex = 41

	diBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.activeRainId ~= "" and FN.claimCoinRain then
			FN.claimCoinRain()
		elseif STATE.activeDuel and STATE.activeDuel.pending and FN.acceptIncomingDuel then
			FN.acceptIncomingDuel()
		end
	end)

	local diPulseId = 0
	FN.triggerDynamicIsland = function(textStr, accentCol, durationSec)
		diPulseId = diPulseId + 1
		local curId = diPulseId
		diBtn.Text = textStr
		diStroke.Color = accentCol or Color3.fromRGB(100, 210, 255)
		TweenService:Create(dynamicIsland, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.new(0, IS_MOBILE and 265 or 310, 0, IS_MOBILE and 26 or 32)
		}):Play()
		task.delay(durationSec or 4.5, function()
			if diPulseId == curId and dynamicIsland and dynamicIsland.Parent then
				diBtn.Text = "👑 2pac V4.5 • Lv." .. tostring(STATE.level) .. " • 🔥" .. tostring(STATE.streakDays)
				diStroke.Color = Color3.fromRGB(100, 210, 255)
				TweenService:Create(dynamicIsland, TweenInfo.new(0.22), {
					Size = UDim2.new(0, IS_MOBILE and 170 or 215, 0, IS_MOBILE and 22 or 26)
				}):Play()
			end
		end)
	end
end

FN.showNiceToast = function(msgText, col)
	FN.playNotifSound(0.95)
	FN.triggerDynamicIsland(msgText, col or Color3.fromRGB(255, 209, 102), 3.5)
end

FN.showCenterAnnouncement = function(senderLabel, roleType, msgText)
	FN.playNotifSound(1.35)
	local col = (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 215, 0)
	FN.triggerDynamicIsland("📢 " .. senderLabel .. ": " .. msgText, col, 7)
end

FN.makeDraggable = function(dragHandle, targetFrame, saveKeyPrefix)
	local dragging, dragStart, startPos = false, nil, nil
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			STATE.lastTouchTick = tick()
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if saveKeyPrefix == "DOCK" then
						STATE.dockPosX = targetFrame.Position.X.Offset
						STATE.dockPosY = targetFrame.Position.Y.Offset
						FN.saveLocalSettings()
					elseif saveKeyPrefix == "CHAT" then
						STATE.chatPosX = targetFrame.Position.X.Offset
						STATE.chatPosY = targetFrame.Position.Y.Offset
						FN.saveLocalSettings()
					end
				end
			end)
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

do
	local dockW = IS_MOBILE and 126 or 148
	local dockH = IS_MOBILE and 30 or 36
	local btnS = IS_MOBILE and 24 or 30
	local smartDock = Instance.new("Frame", gui)
	smartDock.Size = UDim2.new(0, dockW, 0, dockH)
	smartDock.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY)
	smartDock.BackgroundColor3 = Color3.fromRGB(15, 17, 25)
	smartDock.BackgroundTransparency = 0.08
	smartDock.ZIndex = 16
	Instance.new("UICorner", smartDock).CornerRadius = UDim.new(1, 0)
	Instance.new("UIStroke", smartDock).Color = Color3.fromRGB(100, 210, 255)
	FN.makeDraggable(smartDock, smartDock, "DOCK")
	UI.smartDock = smartDock

	local function makeDockBtn(xPos, sz, bg, txt, col, tSz)
		local b = Instance.new("TextButton", smartDock)
		b.Size = UDim2.new(0, sz, 0, sz)
		b.Position = UDim2.new(0, xPos, 0.5, -sz / 2)
		b.BackgroundColor3 = bg
		b.Text = txt
		b.TextColor3 = col or Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = tSz
		b.ZIndex = 17
		Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
		return b
	end

	UI.hideAllBtn = makeDockBtn(5, btnS - 2, Color3.fromRGB(24, 27, 38), "👁️", nil, IS_MOBILE and 10.5 or 12)
	UI.toggle = makeDockBtn(IS_MOBILE and 32 or 36, btnS, Color3.fromRGB(22, 26, 38), "2P", Color3.fromRGB(100, 210, 255), IS_MOBILE and 11 or 12.5)
	Instance.new("UIStroke", UI.toggle).Color = Color3.fromRGB(100, 210, 255)

	local badge2P = Instance.new("Frame", UI.toggle)
	badge2P.Size = UDim2.new(0, 14, 0, 14)
	badge2P.Position = UDim2.new(1, -9, 0, -3)
	badge2P.BackgroundColor3 = Color3.fromRGB(255, 50, 75)
	badge2P.Visible = false
	badge2P.ZIndex = 20
	Instance.new("UICorner", badge2P).CornerRadius = UDim.new(1, 0)
	local badge2PLbl = Instance.new("TextLabel", badge2P)
	badge2PLbl.Size = UDim2.new(1, 0, 1, 0)
	badge2PLbl.BackgroundTransparency = 1
	badge2PLbl.Text = "0"
	badge2PLbl.TextColor3 = Color3.new(1, 1, 1)
	badge2PLbl.Font = Enum.Font.GothamBold
	badge2PLbl.TextSize = 8.5
	badge2PLbl.ZIndex = 21

	UI.aiDockBtn = makeDockBtn(IS_MOBILE and 62 or 72, btnS, Color3.fromRGB(22, 32, 46), "🤖", nil, IS_MOBILE and 12 or 14)
	Instance.new("UIStroke", UI.aiDockBtn).Color = Color3.fromRGB(0, 230, 200)

	UI.menuCircleBtn = makeDockBtn(IS_MOBILE and 92 or 108, btnS + 2, Color3.fromRGB(32, 28, 18), "⚡", Color3.fromRGB(255, 209, 102), IS_MOBILE and 13 or 15)
	Instance.new("UIStroke", UI.menuCircleBtn).Color = Color3.fromRGB(255, 209, 102)

	local quickGridFrame = Instance.new("Frame", gui)
	quickGridFrame.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY + dockH + 6)
	quickGridFrame.Size = UDim2.new(0, 214, 0, 164)
	quickGridFrame.Visible = false
	quickGridFrame.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	quickGridFrame.ZIndex = 35
	Instance.new("UICorner", quickGridFrame).CornerRadius = UDim.new(0, 14)
	Instance.new("UIStroke", quickGridFrame).Color = Color3.fromRGB(255, 209, 102)
	UI.quickGridFrame = quickGridFrame

	local qgPad = Instance.new("UIPadding", quickGridFrame)
	qgPad.PaddingTop = UDim.new(0, 8)
	qgPad.PaddingBottom = UDim.new(0, 8)
	qgPad.PaddingLeft = UDim.new(0, 8)
	qgPad.PaddingRight = UDim.new(0, 8)

	local qgLayout = Instance.new("UIGridLayout", quickGridFrame)
	qgLayout.CellSize = UDim2.new(0, 44, 0, 44)
	qgLayout.CellPadding = UDim2.new(0, 6, 0, 6)
	qgLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

	local function makeGridCircle(iconTxt, subTxt, col)
		local b = Instance.new("TextButton", quickGridFrame)
		b.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		b.Text = ""
		b.ZIndex = 36
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 11)
		local s = Instance.new("UIStroke", b)
		s.Color = col
		local ic = Instance.new("TextLabel", b)
		ic.Size = UDim2.new(1, 0, 0, 22)
		ic.Position = UDim2.new(0, 0, 0, 3)
		ic.BackgroundTransparency = 1
		ic.Text = iconTxt
		ic.TextSize = 15
		ic.ZIndex = 37
		local lb = Instance.new("TextLabel", b)
		lb.Size = UDim2.new(1, 0, 0, 13)
		lb.Position = UDim2.new(0, 0, 0, 26)
		lb.BackgroundTransparency = 1
		lb.Text = subTxt
		lb.TextColor3 = col
		lb.Font = Enum.Font.GothamBold
		lb.TextSize = 9
		lb.ZIndex = 37
		return b, s
	end

	UI.extMsgsBtn = makeGridCircle("📩", "رسائل", Color3.fromRGB(255, 209, 102))
	UI.extGlobalBtn = makeGridCircle("🌍", "عالمي", Color3.fromRGB(6, 214, 160))
	UI.extAurasBtn = makeGridCircle("🌌", "هالات", Color3.fromRGB(255, 195, 90))
	UI.extDuelBtn = makeGridCircle("⚔️", "تحدي", Color3.fromRGB(255, 95, 95))
	UI.extDanceBtn = makeGridCircle("💃", "رقص", Color3.fromRGB(255, 165, 60))
	UI.extSoundsBtn = makeGridCircle("🔊", "أصوات", Color3.fromRGB(100, 210, 255))
	UI.extAvatarBtn = makeGridCircle("👤", "حسابي", Color3.fromRGB(180, 220, 255))
	UI.extStyleBtn, UI.extStyleStroke = makeGridCircle("🎨", "لون", Color3.fromRGB(199, 125, 255))
	UI.extCamBtn = makeGridCircle("📸", "تصوير", Color3.fromRGB(255, 105, 140))
	UI.extRadarBtn = makeGridCircle("🧭", "رادار", Color3.fromRGB(80, 240, 160))
	UI.extCmdsBtn = makeGridCircle("📓", "أوامر", Color3.fromRGB(255, 110, 180))
	UI.extAboutBtn = makeGridCircle("👑", "عنا", Color3.fromRGB(255, 215, 0))

	local badgeDM = Instance.new("Frame", UI.extMsgsBtn)
	badgeDM.Size = UDim2.new(0, 16, 0, 16)
	badgeDM.Position = UDim2.new(1, -11, 0, -4)
	badgeDM.BackgroundColor3 = Color3.fromRGB(255, 45, 75)
	badgeDM.Visible = false
	badgeDM.ZIndex = 39
	Instance.new("UICorner", badgeDM).CornerRadius = UDim.new(1, 0)
	local badgeDMLbl = Instance.new("TextLabel", badgeDM)
	badgeDMLbl.Size = UDim2.new(1, 0, 1, 0)
	badgeDMLbl.BackgroundTransparency = 1
	badgeDMLbl.Text = "0"
	badgeDMLbl.TextColor3 = Color3.new(1, 1, 1)
	badgeDMLbl.Font = Enum.Font.GothamBold
	badgeDMLbl.TextSize = 9
	badgeDMLbl.ZIndex = 40

	local dotLightning = Instance.new("Frame", UI.menuCircleBtn)
	dotLightning.Size = UDim2.new(0, 9, 0, 9)
	dotLightning.Position = UDim2.new(1, -6, 0, -1)
	dotLightning.BackgroundColor3 = Color3.fromRGB(255, 45, 75)
	dotLightning.Visible = false
	dotLightning.ZIndex = 20
	Instance.new("UICorner", dotLightning).CornerRadius = UDim.new(1, 0)

	FN.addUnread2P = function()
		STATE.unreadTotal2P = STATE.unreadTotal2P + 1
		badge2PLbl.Text = tostring(STATE.unreadTotal2P)
		badge2P.Visible = true
	end
	FN.clearUnread2P = function()
		STATE.unreadTotal2P = 0
		badge2P.Visible = false
	end
	FN.addUnreadDM = function()
		STATE.unreadPrivateDM = STATE.unreadPrivateDM + 1
		badgeDMLbl.Text = tostring(STATE.unreadPrivateDM)
		badgeDM.Visible = true
		dotLightning.Visible = true
	end
	FN.clearUnreadDM = function()
		STATE.unreadPrivateDM = 0
		badgeDM.Visible = false
		dotLightning.Visible = false
	end

	local circlesOpen = false
	UI.menuCircleBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		circlesOpen = not circlesOpen
		UI.menuCircleBtn.Text = circlesOpen and "✕" or "⚡"
		quickGridFrame.Position = UDim2.new(0, math.clamp(smartDock.Position.X.Offset, 6, camView.X - 224), 0, smartDock.Position.Y.Offset + dockH + 6)
		quickGridFrame.Visible = circlesOpen
	end)
end

do
	local curTheme = THEMES[STATE.selectedThemeIndex] or THEMES[1]
	local fullW = IS_MOBILE and 300 or 355
	local fullH = IS_MOBILE and 225 or 275

	local frame = Instance.new("Frame", gui)
	frame.Size = UDim2.new(0, fullW, 0, fullH)
	frame.Position = UDim2.new(0, STATE.chatPosX, 0, STATE.chatPosY)
	frame.BackgroundColor3 = curTheme.bg
	frame.BackgroundTransparency = curTheme.trans or 0.14
	frame.BorderSizePixel = 0
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
	UI.frame = frame

	local frameStroke = Instance.new("UIStroke", frame)
	frameStroke.Color = Color3.new(1, 1, 1)
	frameStroke.Transparency = 0.2
	frameStroke.Thickness = 1.8
	UI.frameStroke = frameStroke

	local strokeGrad = Instance.new("UIGradient", frameStroke)
	strokeGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 209, 102)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(100, 210, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 110, 180))
	})
	task.spawn(function()
		while frame and frame.Parent do
			task.wait(0.04)
			strokeGrad.Rotation = (strokeGrad.Rotation + 2) % 360
		end
	end)

	frame.InputBegan:Connect(function() STATE.lastTouchTick = tick() end)

	local header = Instance.new("Frame", frame)
	header.Size = UDim2.new(1, 0, 0, 32)
	header.BackgroundColor3 = curTheme.head
	header.BackgroundTransparency = 0.15
	header.BorderSizePixel = 0
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)
	UI.header = header
	FN.makeDraggable(header, frame, "CHAT")

	local title = Instance.new("TextLabel", header)
	title.Size = UDim2.new(0, 175, 0, 16)
	title.Position = UDim2.new(0, 10, 0, 2)
	title.BackgroundTransparency = 1
	title.Text = "● 2pac (1) • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins)
	title.TextColor3 = Color3.fromRGB(255, 209, 102)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 10.5
	title.TextXAlignment = Enum.TextXAlignment.Left
	UI.title = title

	FN.updateTopStatsLabel = function()
		title.Text = "● 2pac (" .. tostring(math.max(1, STATE.onlineCount or 1)) .. ") • Lv." .. tostring(STATE.level) .. " • 🪙" .. tostring(STATE.coins)
	end

	local typingLbl = Instance.new("TextLabel", header)
	typingLbl.Size = UDim2.new(0, 175, 0, 11)
	typingLbl.Position = UDim2.new(0, 12, 0, 18)
	typingLbl.BackgroundTransparency = 1
	typingLbl.Text = "2pac chat V4.5 Voice 🎙️ • 🔥" .. tostring(STATE.streakDays) .. " يوم"
	typingLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
	typingLbl.Font = Enum.Font.GothamBold
	typingLbl.TextSize = 9
	typingLbl.TextXAlignment = Enum.TextXAlignment.Left
	UI.typingLbl = typingLbl

	local typingPulseId = 0
	FN.showTypingIndicator = function(whoName)
		typingPulseId = typingPulseId + 1
		local tid = typingPulseId
		typingLbl.Text = "✍️ " .. tostring(whoName) .. " يكتب الآن..."
		typingLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
		task.delay(3, function()
			if typingPulseId == tid and typingLbl and typingLbl.Parent then
				typingLbl.Text = "2pac chat V4.5 Voice 🎙️ • 🔥" .. tostring(STATE.streakDays) .. " يوم"
				typingLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
			end
		end)
	end

	local miniBtn = Instance.new("TextButton", header)
	miniBtn.Size = UDim2.new(0, 22, 0, 20)
	miniBtn.Position = UDim2.new(1, -114, 0.5, -10)
	miniBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
	miniBtn.Text = "📌"
	miniBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
	miniBtn.Font = Enum.Font.GothamBold
	miniBtn.TextSize = 10
	Instance.new("UICorner", miniBtn).CornerRadius = UDim.new(0, 6)

	local roomBtn = Instance.new("TextButton", header)
	roomBtn.Size = UDim2.new(0, 80, 0, 20)
	roomBtn.Position = UDim2.new(1, -88, 0.5, -10)
	roomBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
	roomBtn.Text = "🌐 عام"
	roomBtn.TextColor3 = Color3.fromRGB(100, 210, 255)
	roomBtn.Font = Enum.Font.GothamBold
	roomBtn.TextSize = 10
	Instance.new("UICorner", roomBtn).CornerRadius = UDim.new(0, 6)
	local roomStroke = Instance.new("UIStroke", roomBtn)
	roomStroke.Color = Color3.fromRGB(100, 210, 255)
	UI.roomBtn = roomBtn

	FN.setRoomBadge = function(mode, labelText, col)
		STATE.activeChatMode = mode
		roomBtn.Text = labelText
		roomBtn.TextColor3 = col
		roomStroke.Color = col
	end

	local function makeSubPage(vis)
		local p = Instance.new("Frame", frame)
		p.Size = UDim2.new(1, 0, 1, -60)
		p.Position = UDim2.new(0, 0, 0, 32)
		p.BackgroundTransparency = 1
		p.Visible = vis
		return p
	end
	local pageChat = makeSubPage(true)
	local pageClans = makeSubPage(false)
	local pageShop = makeSubPage(false)
	local pageQuests = makeSubPage(false)
	UI.pageChat = pageChat
	UI.pageClans = pageClans
	UI.pageShop = pageShop
	UI.pageQuests = pageQuests

	local bottomNav = Instance.new("Frame", frame)
	bottomNav.Size = UDim2.new(1, -18, 0, 22)
	bottomNav.Position = UDim2.new(0, 9, 1, -26)
	bottomNav.BackgroundColor3 = Color3.fromRGB(20, 23, 34)
	bottomNav.ZIndex = 12
	Instance.new("UICorner", bottomNav).CornerRadius = UDim.new(0, 7)

	miniBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.miniMode = not STATE.miniMode
		bottomNav.Visible = not STATE.miniMode
		if STATE.miniMode then
			pageChat.Visible = true
			pageClans.Visible = false
			pageShop.Visible = false
			pageQuests.Visible = false
			pageChat.Size = UDim2.new(1, 0, 1, -34)
			TweenService:Create(frame, TweenInfo.new(0.2), { Size = UDim2.new(0, fullW, 0, 92) }):Play()
		else
			pageChat.Size = UDim2.new(1, 0, 1, -60)
			TweenService:Create(frame, TweenInfo.new(0.2), { Size = UDim2.new(0, fullW, 0, fullH) }):Play()
		end
	end)

	local navLayout = Instance.new("UIListLayout", bottomNav)
	navLayout.FillDirection = Enum.FillDirection.Horizontal
	navLayout.Padding = UDim.new(0, 4)
	navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	navLayout.VerticalAlignment = Enum.VerticalAlignment.Center

	local function makeNavTab(txt, isAct)
		local b = Instance.new("TextButton", bottomNav)
		b.Size = UDim2.new(0.238, 0, 0, 18)
		b.BackgroundColor3 = isAct and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(30, 34, 48)
		b.Text = txt
		b.TextColor3 = isAct and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(210, 215, 230)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 9.5
		b.ZIndex = 13
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
		return b
	end
	local navChatBtn = makeNavTab("💬 الشات", true)
	local navClanBtn = makeNavTab("🛡️ الكلان", false)
	local navShopBtn = makeNavTab("🛒 المتجر", false)
	local navQuestBtn = makeNavTab("🎁 المهام", false)
	UI.navChatBtn = navChatBtn

	FN.switchMainPage = function(targetPage, activeBtn)
		FN.playClickSound()
		STATE.lastTouchTick = tick()
		pageChat.Visible = (targetPage == pageChat)
		pageClans.Visible = (targetPage == pageClans)
		pageShop.Visible = (targetPage == pageShop)
		pageQuests.Visible = (targetPage == pageQuests)
		for _, btn in ipairs({ navChatBtn, navClanBtn, navShopBtn, navQuestBtn }) do
			local act = (btn == activeBtn)
			btn.BackgroundColor3 = act and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(30, 34, 48)
			btn.TextColor3 = act and Color3.fromRGB(18, 20, 28) or Color3.fromRGB(210, 215, 230)
		end
	end
	navChatBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageChat, navChatBtn) end)
	navClanBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageClans, navClanBtn) if FN.renderClanPage then FN.renderClanPage() end end)
	navShopBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageShop, navShopBtn) end)
	navQuestBtn.MouseButton1Click:Connect(function() FN.switchMainPage(pageQuests, navQuestBtn) end)

	local myClanLbl = Instance.new("TextLabel", pageClans)
	myClanLbl.Size = UDim2.new(1, -18, 0, 20)
	myClanLbl.Position = UDim2.new(0, 9, 0, 3)
	myClanLbl.BackgroundColor3 = Color3.fromRGB(24, 28, 40)
	myClanLbl.TextColor3 = Color3.fromRGB(100, 210, 255)
	myClanLbl.Font = Enum.Font.GothamBold
	myClanLbl.TextSize = 10
	Instance.new("UICorner", myClanLbl).CornerRadius = UDim.new(0, 6)

	local tagBox = Instance.new("TextBox", pageClans)
	tagBox.Size = UDim2.new(0.26, 0, 0, 22)
	tagBox.Position = UDim2.new(0, 9, 0, 27)
	tagBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	tagBox.TextColor3 = Color3.new(1, 1, 1)
	tagBox.PlaceholderText = "شعار (4)"
	tagBox.Text = ""
	tagBox.Font = Enum.Font.GothamBold
	tagBox.TextSize = 10
	Instance.new("UICorner", tagBox).CornerRadius = UDim.new(0, 6)

	local nameBox = Instance.new("TextBox", pageClans)
	nameBox.Size = UDim2.new(0.44, 0, 0, 22)
	nameBox.Position = UDim2.new(0.28, 6, 0, 27)
	nameBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	nameBox.TextColor3 = Color3.new(1, 1, 1)
	nameBox.PlaceholderText = "اسم الكلان..."
	nameBox.Text = ""
	nameBox.Font = Enum.Font.Gotham
	nameBox.TextSize = 10
	Instance.new("UICorner", nameBox).CornerRadius = UDim.new(0, 6)

	local createClanBtn = Instance.new("TextButton", pageClans)
	createClanBtn.Size = UDim2.new(0.24, -8, 0, 22)
	createClanBtn.Position = UDim2.new(0.75, 2, 0, 27)
	createClanBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	createClanBtn.Text = "صنع (100🪙)"
	createClanBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
	createClanBtn.Font = Enum.Font.GothamBold
	createClanBtn.TextSize = 9.5
	Instance.new("UICorner", createClanBtn).CornerRadius = UDim.new(0, 6)

	local clansScroll = Instance.new("ScrollingFrame", pageClans)
	clansScroll.Position = UDim2.new(0, 9, 0, 53)
	clansScroll.Size = UDim2.new(1, -18, 1, -56)
	clansScroll.BackgroundTransparency = 1
	clansScroll.BorderSizePixel = 0
	clansScroll.ScrollBarThickness = 3
	clansScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	local clLayout = Instance.new("UIListLayout", clansScroll)
	clLayout.Padding = UDim.new(0, 4)
	clLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		clansScroll.CanvasSize = UDim2.new(0, 0, 0, clLayout.AbsoluteContentSize.Y + 6)
	end)

	local function addClanRowUI(tagStr, nameStr, ownerStr, ownerUid, ptsNum, rankIdx)
		local row = Instance.new("Frame", clansScroll)
		row.Size = UDim2.new(1, -4, 0, 25)
		row.BackgroundColor3 = (rankIdx == 1) and Color3.fromRGB(36, 30, 18) or Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
		if rankIdx == 1 then Instance.new("UIStroke", row).Color = Color3.fromRGB(255, 215, 0) end

		local medal = (rankIdx == 1 and "🥇 ") or (rankIdx == 2 and "🥈 ") or (rankIdx == 3 and "🥉 ") or "🛡️ "
		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -76, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = medal .. "[" .. tagStr .. "] " .. nameStr .. " • ⚡" .. tostring(ptsNum or 0)
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd

		local jBtn = Instance.new("TextButton", row)
		jBtn.Size = UDim2.new(0, 62, 0, 19)
		jBtn.Position = UDim2.new(1, -66, 0.5, -9.5)
		local isMember = (STATE.clanTag == tagStr)
		jBtn.BackgroundColor3 = isMember and Color3.fromRGB(60, 65, 80) or Color3.fromRGB(0, 180, 216)
		jBtn.Text = isMember and "عضو ✅" or "طلب دخول"
		jBtn.TextColor3 = Color3.new(1, 1, 1)
		jBtn.Font = Enum.Font.GothamBold
		jBtn.TextSize = 9
		Instance.new("UICorner", jBtn).CornerRadius = UDim.new(0, 5)

		jBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if STATE.clanTag == tagStr then return end
			if not ownerUid or ownerUid == "" or ownerUid == tostring(player.UserId) then
				STATE.clanTag = tagStr
				STATE.clanName = nameStr
				STATE.isClanOwner = false
				FN.saveLocalSettings()
				FN.renderClanPage()
				FN.showNiceToast("🛡️ انضممت إلى كلان [" .. tagStr .. "]!", Color3.fromRGB(6, 214, 160))
			else
				jBtn.Text = "قيد الطلب.."
				jBtn.BackgroundColor3 = Color3.fromRGB(210, 150, 40)
				FN.showNiceToast("📩 تم إرسال طلب انضمام لقائد كلان [" .. tagStr .. "]", Color3.fromRGB(255, 209, 102))
				if FN.pushToFirebase then
					FN.pushToFirebase(player.DisplayName, ownerUid, "#ffd166", "CLAN_REQ", tagStr .. "|" .. nameStr, "", true)
				end
			end
		end)
	end

	FN.renderClanPage = function()
		myClanLbl.Text = (STATE.clanTag ~= "") and ("كلانك: [" .. STATE.clanTag .. "] " .. STATE.clanName .. (STATE.isClanOwner and " (القائد 👑)" or "")) or "أنت غير منضم لأي كلان حالياً"
		for _, c in ipairs(clansScroll:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		for reqUid, reqInfo in pairs(STATE.pendingClanRequests) do
			local rRow = Instance.new("Frame", clansScroll)
			rRow.Size = UDim2.new(1, -4, 0, 28)
			rRow.BackgroundColor3 = Color3.fromRGB(45, 34, 18)
			Instance.new("UICorner", rRow).CornerRadius = UDim.new(0, 6)
			Instance.new("UIStroke", rRow).Color = Color3.fromRGB(255, 209, 102)

			local rLbl = Instance.new("TextLabel", rRow)
			rLbl.Size = UDim2.new(1, -92, 1, 0)
			rLbl.Position = UDim2.new(0, 6, 0, 0)
			rLbl.BackgroundTransparency = 1
			rLbl.Text = "📩 طلب من: " .. tostring(reqInfo.name)
			rLbl.TextColor3 = Color3.fromRGB(255, 230, 140)
			rLbl.Font = Enum.Font.GothamBold
			rLbl.TextSize = 9.5
			rLbl.TextXAlignment = Enum.TextXAlignment.Left

			local accBtn = Instance.new("TextButton", rRow)
			accBtn.Size = UDim2.new(0, 40, 0, 20)
			accBtn.Position = UDim2.new(1, -86, 0.5, -10)
			accBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			accBtn.Text = "قبول"
			accBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
			accBtn.Font = Enum.Font.GothamBold
			accBtn.TextSize = 9.5
			Instance.new("UICorner", accBtn).CornerRadius = UDim.new(0, 5)
			accBtn.MouseButton1Click:Connect(function()
				FN.playClickSound()
				STATE.pendingClanRequests[reqUid] = nil
				if FN.pushToFirebase then FN.pushToFirebase(STATE.clanName, reqUid, "#06d6a0", "CLAN_ACC", STATE.clanTag, "", true) end
				FN.showNiceToast("✅ قبلت " .. tostring(reqInfo.name) .. " في كلانك!", Color3.fromRGB(6, 214, 160))
				FN.renderClanPage()
			end)

			local rejBtn = Instance.new("TextButton", rRow)
			rejBtn.Size = UDim2.new(0, 40, 0, 20)
			rejBtn.Position = UDim2.new(1, -42, 0.5, -10)
			rejBtn.BackgroundColor3 = Color3.fromRGB(255, 90, 100)
			rejBtn.Text = "رفض"
			rejBtn.TextColor3 = Color3.new(1, 1, 1)
			rejBtn.Font = Enum.Font.GothamBold
			rejBtn.TextSize = 9.5
			Instance.new("UICorner", rejBtn).CornerRadius = UDim.new(0, 5)
			rejBtn.MouseButton1Click:Connect(function()
				FN.playClickSound()
				STATE.pendingClanRequests[reqUid] = nil
				if FN.pushToFirebase then FN.pushToFirebase(STATE.clanName, reqUid, "#ff6b6b", "CLAN_REJ", STATE.clanTag, "", true) end
				FN.showNiceToast("❌ رفضت طلب " .. tostring(reqInfo.name), Color3.fromRGB(255, 107, 107))
				FN.renderClanPage()
			end)
		end

		local listAll = {
			{ tag = "IRAQ", name = "أسود الرافدين 🇮🇶", owner = "malk_55117", ownerId = "", pts = 520 },
			{ tag = "KING", name = "ملوك 2pac 👑", owner = "hussen_1435hh", ownerId = "", pts = 340 },
			{ tag = "KURD", name = "كوردستان ❤️☀️💚", owner = "IV_SEE", ownerId = "", pts = 290 }
		}
		local seen = { IRAQ = true, KING = true, KURD = true }
		if STATE.clanTag ~= "" and not seen[STATE.clanTag] then
			seen[STATE.clanTag] = true
			table.insert(listAll, { tag = STATE.clanTag, name = STATE.clanName, owner = player.DisplayName, ownerId = tostring(player.UserId), pts = 100 })
		end
		table.sort(listAll, function(a, b) return (a.pts or 0) > (b.pts or 0) end)
		for idx, cl in ipairs(listAll) do addClanRowUI(cl.tag, cl.name, cl.owner, cl.ownerId, cl.pts, idx) end
	end

	createClanBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		local t = string.upper(tostring(tagBox.Text or ""):gsub("%s", ""))
		local n = tostring(nameBox.Text or "")
		if #t < 2 or #t > 4 or n:gsub("%s", "") == "" then
			FN.showNiceToast("⚠️ اكتب شعار 2-4 أحرف واسم الكلان", Color3.fromRGB(255, 107, 107))
			return
		end
		if STATE.coins < 100 and not isStaffRole(getRole(player.Name)) then
			FN.showNiceToast("⚠️ تحتاج 100 عملة 🪙 لصنع كلان!", Color3.fromRGB(255, 209, 102))
			return
		end
		if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - 100 end
		STATE.clanTag = t
		STATE.clanName = n
		STATE.isClanOwner = true
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		FN.renderClanPage()
		FN.showNiceToast("🎉 تم صنع كلان [" .. t .. "]!", Color3.fromRGB(6, 214, 160))
	end)
	FN.renderClanPage()
end
do
	local pageShop = UI.pageShop
	local pageQuests = UI.pageQuests

	local shopScroll = Instance.new("ScrollingFrame", pageShop)
	shopScroll.Position = UDim2.new(0, 9, 0, 4)
	shopScroll.Size = UDim2.new(1, -18, 1, -8)
	shopScroll.BackgroundTransparency = 1
	shopScroll.BorderSizePixel = 0
	shopScroll.ScrollBarThickness = 3
	Instance.new("UIListLayout", shopScroll).Padding = UDim.new(0, 4)

	for _, it in ipairs({
		{ id = "TITLE_LEGEND", name = "👑 لقب: أسطورة الشات", price = 80, kind = "TITLE", val = "أسطورة الشات" },
		{ id = "TITLE_BOSS", name = "🔥 لقب: زعيم السيرفر", price = 120, kind = "TITLE", val = "زعيم السيرفر" },
		{ id = "XP_BOOST", name = "⚡ حزمة +150 نقطة خبرة XP", price = 60, kind = "XP", val = 150 }
	}) do
		local row = Instance.new("Frame", shopScroll)
		row.Size = UDim2.new(1, -4, 0, 28)
		row.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

		local lbl = Instance.new("TextLabel", row)
		lbl.Size = UDim2.new(1, -76, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = it.name
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left

		local buyBtn = Instance.new("TextButton", row)
		buyBtn.Size = UDim2.new(0, 64, 0, 20)
		buyBtn.Position = UDim2.new(1, -70, 0.5, -10)
		buyBtn.BackgroundColor3 = STATE.unlockedItems[it.id] and Color3.fromRGB(6, 214, 160) or Color3.fromRGB(255, 209, 102)
		buyBtn.Text = STATE.unlockedItems[it.id] and "مُفعّل ✅" or (tostring(it.price) .. " 🪙")
		buyBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
		buyBtn.Font = Enum.Font.GothamBold
		buyBtn.TextSize = 10
		Instance.new("UICorner", buyBtn).CornerRadius = UDim.new(0, 6)

		buyBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if not STATE.unlockedItems[it.id] then
				if STATE.coins < it.price and not isStaffRole(getRole(player.Name)) then
					FN.showNiceToast("⚠️ رصيدك غير كافٍ!", Color3.fromRGB(255, 107, 107))
					return
				end
				if not isStaffRole(getRole(player.Name)) then STATE.coins = STATE.coins - it.price end
				if it.kind ~= "XP" then STATE.unlockedItems[it.id] = true end
			end
			if it.kind == "TITLE" then
				customChatTags[string.lower(player.Name)] = it.val
				FN.showNiceToast("👑 تم تفعيل: " .. it.val, Color3.fromRGB(6, 214, 160))
			elseif it.kind == "XP" then
				STATE.xp = STATE.xp + it.val
				FN.showNiceToast("⚡ حصلت على +150 XP!", Color3.fromRGB(6, 214, 160))
			end
			if it.kind ~= "XP" then
				buyBtn.Text = "مُفعّل ✅"
				buyBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			end
			FN.saveLocalSettings()
			FN.updateTopStatsLabel()
		end)
	end

	local function makeQuestLbl(y)
		local l = Instance.new("TextLabel", pageQuests)
		l.Size = UDim2.new(1, -18, 0, 22)
		l.Position = UDim2.new(0, 9, 0, y)
		l.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Font = Enum.Font.GothamBold
		l.TextSize = 10
		Instance.new("UICorner", l).CornerRadius = UDim.new(0, 6)
		return l
	end
	local q1Lbl = makeQuestLbl(6)
	local q2Lbl = makeQuestLbl(32)
	local q3Lbl = makeQuestLbl(58)

	local boxBtn = Instance.new("TextButton", pageQuests)
	boxBtn.Size = UDim2.new(1, -18, 0, 28)
	boxBtn.Position = UDim2.new(0, 9, 0, 86)
	boxBtn.BackgroundColor3 = Color3.fromRGB(255, 209, 102)
	boxBtn.Text = "🎁 صندوق الحظ اليومي"
	boxBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	boxBtn.Font = Enum.Font.GothamBold
	boxBtn.TextSize = 10.5
	Instance.new("UICorner", boxBtn).CornerRadius = UDim.new(0, 7)

	FN.refreshQuestsUI = function()
		local m = math.min(5, STATE.dailyMsgsSent)
		q1Lbl.Text = (m >= 5 and "✅ " or "⏳ ") .. "1. أرسل 5 رسائل (" .. tostring(m) .. "/5)"
		q2Lbl.Text = (STATE.dailyAuraUsed and "✅ " or "⏳ ") .. "2. جرب أي هالة (" .. (STATE.dailyAuraUsed and "1/1" or "0/1") .. ")"
		q3Lbl.Text = (STATE.dailyGamePlayed and "✅ " or "⏳ ") .. "3. العب /dice أو /rps (" .. (STATE.dailyGamePlayed and "1/1" or "0/1") .. ")"
		if STATE.dailyBoxClaimed then
			boxBtn.Text = "🎉 تم استلام الجائزة!"
			boxBtn.BackgroundColor3 = Color3.fromRGB(60, 65, 80)
			boxBtn.TextColor3 = Color3.new(1, 1, 1)
		elseif m >= 5 and STATE.dailyAuraUsed and STATE.dailyGamePlayed then
			boxBtn.Text = "🎁 افتح صندوق الحظ (+120 🪙)"
			boxBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
		end
	end

	boxBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.dailyBoxClaimed or STATE.dailyMsgsSent < 5 or not STATE.dailyAuraUsed or not STATE.dailyGamePlayed then
			FN.showNiceToast("⚠️ أكمل المهام الثلاث أولاً!", Color3.fromRGB(255, 209, 102))
			return
		end
		STATE.dailyBoxClaimed = true
		STATE.coins = STATE.coins + 120
		STATE.xp = STATE.xp + 100
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		FN.refreshQuestsUI()
		FN.showNiceToast("🎊 مبروك! ربحت 120 🪙 و +100 XP!", Color3.fromRGB(6, 214, 160))
	end)
	FN.refreshQuestsUI()

	local aiWin = Instance.new("Frame", gui)
	aiWin.Size = UDim2.new(0, 315, 0, 260)
	aiWin.AnchorPoint = Vector2.new(0.5, 0.5)
	aiWin.Position = UDim2.new(0.5, 0, 0.5, 0)
	aiWin.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	aiWin.Visible = false
	aiWin.ZIndex = 26
	Instance.new("UICorner", aiWin).CornerRadius = UDim.new(0, 14)
	Instance.new("UIStroke", aiWin).Color = Color3.fromRGB(0, 230, 200)
	FN.makeDraggable(aiWin, aiWin)
	UI.aiWin = aiWin

	local aiTitle = Instance.new("TextLabel", aiWin)
	aiTitle.Size = UDim2.new(1, -40, 0, 28)
	aiTitle.Position = UDim2.new(0, 14, 0, 4)
	aiTitle.BackgroundTransparency = 1
	aiTitle.Text = "🤖 مساعد 2pac AI الذكي"
	aiTitle.TextColor3 = Color3.fromRGB(0, 230, 200)
	aiTitle.Font = Enum.Font.GothamBold
	aiTitle.TextSize = 12.5
	aiTitle.TextXAlignment = Enum.TextXAlignment.Left
	aiTitle.ZIndex = 27

	local aiClose = Instance.new("TextButton", aiWin)
	aiClose.Size = UDim2.new(0, 24, 0, 24)
	aiClose.Position = UDim2.new(1, -30, 0, 6)
	aiClose.BackgroundTransparency = 1
	aiClose.Text = "✕"
	aiClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	aiClose.Font = Enum.Font.GothamBold
	aiClose.TextSize = 14
	aiClose.ZIndex = 27
	aiClose.MouseButton1Click:Connect(function() FN.playClickSound() aiWin.Visible = false end)

	local aiScroll = Instance.new("ScrollingFrame", aiWin)
	aiScroll.Position = UDim2.new(0, 10, 0, 36)
	aiScroll.Size = UDim2.new(1, -20, 1, -76)
	aiScroll.BackgroundTransparency = 1
	aiScroll.BorderSizePixel = 0
	aiScroll.ScrollBarThickness = 3
	aiScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	aiScroll.ZIndex = 27

	local aiLayout = Instance.new("UIListLayout", aiScroll)
	aiLayout.Padding = UDim.new(0, 4)
	aiLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		aiScroll.CanvasSize = UDim2.new(0, 0, 0, aiLayout.AbsoluteContentSize.Y + 8)
		aiScroll.CanvasPosition = Vector2.new(0, aiScroll.CanvasSize.Y.Offset)
	end)

	local function appendAiBubble(who, txt, isBot)
		local b = Instance.new("TextLabel", aiScroll)
		b.BackgroundColor3 = isBot and Color3.fromRGB(22, 36, 46) or Color3.fromRGB(30, 34, 48)
		b.Text = " " .. tostring(who) .. ": " .. tostring(txt)
		b.TextColor3 = isBot and Color3.fromRGB(160, 250, 235) or Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.TextWrapped = true
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		local charLen = utf8.len(tostring(who) .. tostring(txt)) or (#tostring(who) + #tostring(txt))
		b.Size = UDim2.new(1, -6, 0, math.max(26, math.ceil((charLen + 4) / 34) * 16 + 8))
	end
	appendAiBubble("🤖 2pac AI", "هلا بيك! اسألني أي شي أو اكتب مسألة حسابية أو اطلب نكتة أو لغز ✨", true)

	local aiInput = Instance.new("TextBox", aiWin)
	aiInput.Position = UDim2.new(0, 10, 1, -34)
	aiInput.Size = UDim2.new(1, -72, 0, 26)
	aiInput.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
	aiInput.TextColor3 = Color3.new(1, 1, 1)
	aiInput.PlaceholderText = "اكتب سؤالك هنا..."
	aiInput.Text = ""
	aiInput.Font = Enum.Font.Gotham
	aiInput.TextSize = 11
	aiInput.ZIndex = 28
	Instance.new("UICorner", aiInput).CornerRadius = UDim.new(0, 7)

	local aiSendBtn = Instance.new("TextButton", aiWin)
	aiSendBtn.Position = UDim2.new(1, -58, 1, -34)
	aiSendBtn.Size = UDim2.new(0, 48, 0, 26)
	aiSendBtn.BackgroundColor3 = Color3.fromRGB(0, 210, 180)
	aiSendBtn.Text = "اسأل"
	aiSendBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
	aiSendBtn.Font = Enum.Font.GothamBold
	aiSendBtn.TextSize = 11
	aiSendBtn.ZIndex = 28
	Instance.new("UICorner", aiSendBtn).CornerRadius = UDim.new(0, 7)

	FN.ask2pacAI = function(promptText, onResultCallback)
		local cleanQ = tostring(promptText or ""):gsub("^%s+", ""):gsub("%s+$", "")
		local ql = string.lower(cleanQ)
		local a, op, b = string.match(cleanQ, "(%d+)%s*([%+%-%*%/])%s*(%d+)")
		if a and op and b then
			local n1, n2 = tonumber(a), tonumber(b)
			local res = (op == "+" and n1 + n2) or (op == "-" and n1 - n2) or (op == "*" and n1 * n2) or (n2 ~= 0 and math.floor((n1 / n2) * 100) / 100 or 0)
			if onResultCallback then onResultCallback("الناتج هو: " .. tostring(res) .. " 🧮") end
			return
		end
		if string.find(ql, "مطور") or string.find(ql, "مالك") then
			onResultCallback("المالك هو الأسطورة malk_55117 والمطورين IV_SEE و Fatima_093377 👑")
		elseif string.find(ql, "هلو") or string.find(ql, "سلام") or string.find(ql, "مرحبا") or string.find(ql, "شلونك") or string.find(ql, "هلا") then
			onResultCallback("هلا بيك يا غالي " .. player.DisplayName .. "! منور 2pac chat V4.5 Voice 🎙️")
		elseif string.find(ql, "نكت") then
			local jk = { "مرة واحد دخل بروكهافن اشترى قصر ونسى يقفل الباب، رجع لقى السيرفر كله نايم بصالته 😂", "محشش سألوه شنو أسرع شي بالدنيا؟ كال: الإشعار لما يجي من المطور malk_55117 ⚡😂" }
			onResultCallback(jk[math.random(1, #jk)])
		elseif string.find(ql, "لغز") or string.find(ql, "حزورة") then
			onResultCallback("لغز: شي كل ما أخذت منه يكبر، وكل ما حطيت بيه يصغر؟ (الجواب: الحفرة 🕳️)")
		else
			onResultCallback("سؤال حلو يا " .. player.DisplayName .. "! جرب تكتب رسالة وتضغط زر المايك 🎙️ يم الإرسال!")
		end
	end

	local function submitAiWindow()
		local q = tostring(aiInput.Text or "")
		if q:gsub("%s", "") == "" then return end
		aiInput.Text = ""
		appendAiBubble("أنت", q, false)
		FN.ask2pacAI(q, function(ans) appendAiBubble("🤖 2pac AI", ans, true) end)
	end
	aiSendBtn.MouseButton1Click:Connect(function() FN.playClickSound() submitAiWindow() end)
	aiInput.FocusLost:Connect(function(e) if e then submitAiWindow() end end)
end
do
	FN.updateOverheadBubble = function(plr, text, accentHex)
		if not plr or not plr.Character then return end
		local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
		if not head then return end

		local bbName = "2PAC_BUBBLE_" .. tostring(plr.UserId)
		local bb = playerGui:FindFirstChild(bbName)
		if not bb then
			bb = Instance.new("BillboardGui", playerGui)
			bb.Name = bbName
			bb.Size = UDim2.new(0, 210, 0, 42)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 2.35, 0)
			bb.AlwaysOnTop = true
			bb.MaxDistance = 120

			local bg = Instance.new("Frame", bb)
			bg.Name = "Bg"
			bg.Size = UDim2.new(1, 0, 1, 0)
			bg.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
			bg.BackgroundTransparency = 0.1
			Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 12)

			local st = Instance.new("UIStroke", bg)
			st.Name = "St"
			st.Color = Color3.fromRGB(100, 210, 255)
			st.Thickness = 1.5

			local lbl = Instance.new("TextLabel", bg)
			lbl.Name = "Lbl"
			lbl.Size = UDim2.new(1, -14, 1, -6)
			lbl.Position = UDim2.new(0, 7, 0, 3)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 13
			lbl.TextWrapped = true
			lbl.TextColor3 = Color3.new(1, 1, 1)
		end

		bb.Adornee = head
		local bg = bb:FindFirstChild("Bg")
		local lbl = bg and bg:FindFirstChild("Lbl")
		local st = bg and bg:FindFirstChild("St")
		if lbl then
			bb.Enabled = (text ~= "")
			lbl.Text = text
			local c = Color3.fromRGB(100, 210, 255)
			pcall(function() if accentHex then c = Color3.fromHex(accentHex) end end)
			if st then st.Color = c end
			local tid = (STATE.bubbleTimers[plr.UserId] or 0) + 1
			STATE.bubbleTimers[plr.UserId] = tid
			task.delay(5.5, function()
				if STATE.bubbleTimers[plr.UserId] == tid and bb then bb.Enabled = false end
			end)
		end
	end

	local profileWin = Instance.new("Frame", gui)
	profileWin.Size = UDim2.new(0, 285, 0, 325)
	profileWin.AnchorPoint = Vector2.new(0.5, 0.5)
	profileWin.Position = UDim2.new(0.5, 0, 0.5, 0)
	profileWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
	profileWin.Visible = false
	profileWin.ZIndex = 20
	Instance.new("UICorner", profileWin).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", profileWin).Color = Color3.fromRGB(100, 210, 255)
	FN.makeDraggable(profileWin, profileWin)
	UI.profileWin = profileWin

	local pwTitle = Instance.new("TextLabel", profileWin)
	pwTitle.Size = UDim2.new(1, -36, 0, 28)
	pwTitle.Position = UDim2.new(0, 12, 0, 4)
	pwTitle.BackgroundTransparency = 1
	pwTitle.Text = "👤 بروفايلي والمزاج الحي"
	pwTitle.TextColor3 = Color3.new(1, 1, 1)
	pwTitle.Font = Enum.Font.GothamBold
	pwTitle.TextSize = 13
	pwTitle.TextXAlignment = Enum.TextXAlignment.Left
	pwTitle.ZIndex = 21

	local pwClose = Instance.new("TextButton", profileWin)
	pwClose.Size = UDim2.new(0, 24, 0, 24)
	pwClose.Position = UDim2.new(1, -28, 0, 6)
	pwClose.BackgroundTransparency = 1
	pwClose.Text = "✕"
	pwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	pwClose.Font = Enum.Font.GothamBold
	pwClose.TextSize = 13
	pwClose.ZIndex = 21
	pwClose.MouseButton1Click:Connect(function() FN.playClickSound() profileWin.Visible = false end)

	local moodBar = Instance.new("Frame", profileWin)
	moodBar.Size = UDim2.new(1, -24, 0, 26)
	moodBar.Position = UDim2.new(0, 12, 0, 32)
	moodBar.BackgroundTransparency = 1
	moodBar.ZIndex = 21
	local mLay = Instance.new("UIListLayout", moodBar)
	mLay.FillDirection = Enum.FillDirection.Horizontal
	mLay.Padding = UDim.new(0, 6)
	mLay.HorizontalAlignment = Enum.HorizontalAlignment.Center

	for _, md in ipairs({ "👑", "🔥", "😴", "⚔️", "💔" }) do
		local mb = Instance.new("TextButton", moodBar)
		mb.Size = UDim2.new(0, 44, 0, 24)
		mb.BackgroundColor3 = (STATE.moodIcon == md) and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 36, 50)
		mb.Text = md
		mb.TextSize = 14
		mb.ZIndex = 22
		Instance.new("UICorner", mb).CornerRadius = UDim.new(0, 7)
		mb.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.moodIcon = md
			FN.saveLocalSettings()
			for _, child in ipairs(moodBar:GetChildren()) do
				if child:IsA("TextButton") then
					child.BackgroundColor3 = (child.Text == md) and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 36, 50)
				end
			end
			FN.showNiceToast("🎭 تم تغيير مزاجك إلى: " .. md, Color3.fromRGB(255, 209, 102))
		end)
	end

	local bioBox = Instance.new("TextBox", profileWin)
	bioBox.Size = UDim2.new(1, -24, 0, 38)
	bioBox.Position = UDim2.new(0, 12, 0, 64)
	bioBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	bioBox.TextColor3 = Color3.new(1, 1, 1)
	bioBox.Text = STATE.userBioText
	bioBox.PlaceholderText = "اكتب نبذة عنك..."
	bioBox.TextWrapped = true
	bioBox.Font = Enum.Font.Gotham
	bioBox.TextSize = 11.5
	bioBox.ZIndex = 21
	Instance.new("UICorner", bioBox).CornerRadius = UDim.new(0, 8)

	local avatarBox = Instance.new("TextBox", profileWin)
	avatarBox.Size = UDim2.new(1, -24, 0, 26)
	avatarBox.Position = UDim2.new(0, 12, 0, 108)
	avatarBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	avatarBox.TextColor3 = Color3.new(1, 1, 1)
	avatarBox.Text = STATE.customAvatarId
	avatarBox.PlaceholderText = "ID صورة رمزية (اختياري)"
	avatarBox.Font = Enum.Font.Gotham
	avatarBox.TextSize = 11
	avatarBox.ZIndex = 21
	Instance.new("UICorner", avatarBox).CornerRadius = UDim.new(0, 8)

	local themeBtn = Instance.new("TextButton", profileWin)
	themeBtn.Size = UDim2.new(1, -24, 0, 26)
	themeBtn.Position = UDim2.new(0, 12, 0, 140)
	themeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 56)
	themeBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
	themeBtn.Font = Enum.Font.GothamBold
	themeBtn.TextSize = 11
	themeBtn.ZIndex = 21
	themeBtn.Text = "🎨 الثيم: " .. ((THEMES[STATE.selectedThemeIndex] or THEMES[1]).name)
	Instance.new("UICorner", themeBtn).CornerRadius = UDim.new(0, 8)
	themeBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.selectedThemeIndex = (STATE.selectedThemeIndex % #THEMES) + 1
		local th = THEMES[STATE.selectedThemeIndex] or THEMES[1]
		UI.frame.BackgroundColor3 = th.bg
		UI.frame.BackgroundTransparency = th.trans or 0.14
		UI.header.BackgroundColor3 = th.head
		themeBtn.Text = "🎨 الثيم: " .. th.name
		FN.saveLocalSettings()
	end)

	local resetPosBtn = Instance.new("TextButton", profileWin)
	resetPosBtn.Size = UDim2.new(1, -24, 0, 26)
	resetPosBtn.Position = UDim2.new(0, 12, 0, 172)
	resetPosBtn.BackgroundColor3 = Color3.fromRGB(55, 62, 82)
	resetPosBtn.Text = "🔄 إعادة ضبط أماكن الواجهة"
	resetPosBtn.TextColor3 = Color3.new(1, 1, 1)
	resetPosBtn.Font = Enum.Font.GothamBold
	resetPosBtn.TextSize = 11
	resetPosBtn.ZIndex = 21
	Instance.new("UICorner", resetPosBtn).CornerRadius = UDim.new(0, 8)
	resetPosBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.dockPosX = IS_MOBILE and 112 or 165
		STATE.dockPosY = IS_MOBILE and 6 or 8
		STATE.chatPosX = IS_MOBILE and 8 or 12
		STATE.chatPosY = IS_MOBILE and 64 or 74
		UI.smartDock.Position = UDim2.new(0, STATE.dockPosX, 0, STATE.dockPosY)
		UI.frame.Position = UDim2.new(0, STATE.chatPosX, 0, STATE.chatPosY)
		FN.saveLocalSettings()
		FN.showNiceToast("✅ تمت إعادة الواجهة لمكانها المثالي!", Color3.fromRGB(6, 214, 160))
	end)

	local saveProfileBtn = Instance.new("TextButton", profileWin)
	saveProfileBtn.Size = UDim2.new(1, -24, 0, 28)
	saveProfileBtn.Position = UDim2.new(0, 12, 0, 204)
	saveProfileBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	saveProfileBtn.Text = "حفظ التعديلات"
	saveProfileBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
	saveProfileBtn.Font = Enum.Font.GothamBold
	saveProfileBtn.TextSize = 12
	saveProfileBtn.ZIndex = 21
	Instance.new("UICorner", saveProfileBtn).CornerRadius = UDim.new(0, 8)
	saveProfileBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.userBioText = bioBox.Text ~= "" and bioBox.Text or STATE.userBioText
		STATE.customAvatarId = avatarBox.Text:gsub("%D", "")
		FN.saveLocalSettings()
		profileWin.Visible = false
		FN.showNiceToast("✅ تم تحديث البروفايل!", Color3.fromRGB(6, 214, 160))
	end)

	local roleInfoLbl = Instance.new("TextLabel", profileWin)
	roleInfoLbl.Size = UDim2.new(1, -24, 0, 42)
	roleInfoLbl.Position = UDim2.new(0, 12, 0, 238)
	roleInfoLbl.BackgroundTransparency = 1
	roleInfoLbl.TextWrapped = true
	roleInfoLbl.TextColor3 = Color3.fromRGB(255, 209, 102)
	roleInfoLbl.Font = Enum.Font.GothamBold
	roleInfoLbl.TextSize = 10.5
	roleInfoLbl.ZIndex = 21
	roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name) .. " | Lv." .. tostring(STATE.level) .. " | 🔥" .. tostring(STATE.streakDays) .. " يوم\n❤️ الإعجابات: " .. tostring(STATE.likesCount) .. " | 🛡️ الكلان: " .. (STATE.clanTag ~= "" and STATE.clanTag or "بدون")
	UI.roleInfoLbl = roleInfoLbl

	local userCardWin = Instance.new("Frame", gui)
	userCardWin.Size = UDim2.new(0, 275, 0, 255)
	userCardWin.AnchorPoint = Vector2.new(0.5, 0.5)
	userCardWin.Position = UDim2.new(0.5, 0, 0.5, 0)
	userCardWin.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	userCardWin.Visible = false
	userCardWin.ZIndex = 24
	Instance.new("UICorner", userCardWin).CornerRadius = UDim.new(0, 14)
	Instance.new("UIStroke", userCardWin).Color = Color3.fromRGB(255, 209, 102)
	FN.makeDraggable(userCardWin, userCardWin)

	local ucClose = Instance.new("TextButton", userCardWin)
	ucClose.Size = UDim2.new(0, 24, 0, 24)
	ucClose.Position = UDim2.new(1, -28, 0, 6)
	ucClose.BackgroundTransparency = 1
	ucClose.Text = "✕"
	ucClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	ucClose.Font = Enum.Font.GothamBold
	ucClose.TextSize = 13
	ucClose.ZIndex = 25
	ucClose.MouseButton1Click:Connect(function() FN.playClickSound() userCardWin.Visible = false end)

	local ucAvatar = Instance.new("ImageLabel", userCardWin)
	ucAvatar.Size = UDim2.new(0, 50, 0, 50)
	ucAvatar.Position = UDim2.new(0.5, -25, 0, 10)
	ucAvatar.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	ucAvatar.ZIndex = 25
	Instance.new("UICorner", ucAvatar).CornerRadius = UDim.new(1, 0)

	local ucName = Instance.new("TextLabel", userCardWin)
	ucName.Size = UDim2.new(1, -20, 0, 18)
	ucName.Position = UDim2.new(0, 10, 0, 64)
	ucName.BackgroundTransparency = 1
	ucName.TextColor3 = Color3.new(1, 1, 1)
	ucName.Font = Enum.Font.GothamBold
	ucName.TextSize = 13
	ucName.ZIndex = 25

	local ucStatsLbl = Instance.new("TextLabel", userCardWin)
	ucStatsLbl.Size = UDim2.new(1, -20, 0, 18)
	ucStatsLbl.Position = UDim2.new(0, 10, 0, 84)
	ucStatsLbl.BackgroundTransparency = 1
	ucStatsLbl.TextColor3 = Color3.fromRGB(100, 210, 255)
	ucStatsLbl.Font = Enum.Font.GothamBold
	ucStatsLbl.TextSize = 10.5
	ucStatsLbl.ZIndex = 25

	local ucBio = Instance.new("TextLabel", userCardWin)
	ucBio.Size = UDim2.new(1, -24, 0, 40)
	ucBio.Position = UDim2.new(0, 12, 0, 106)
	ucBio.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	ucBio.TextColor3 = Color3.fromRGB(210, 215, 230)
	ucBio.Font = Enum.Font.Gotham
	ucBio.TextSize = 11
	ucBio.TextWrapped = true
	ucBio.ZIndex = 25
	Instance.new("UICorner", ucBio).CornerRadius = UDim.new(0, 8)

	local ucLikeBtn = Instance.new("TextButton", userCardWin)
	ucLikeBtn.Size = UDim2.new(1, -24, 0, 26)
	ucLikeBtn.Position = UDim2.new(0, 12, 0, 152)
	ucLikeBtn.BackgroundColor3 = Color3.fromRGB(255, 75, 120)
	ucLikeBtn.Text = "❤️ إعجاب بالبروفايل"
	ucLikeBtn.TextColor3 = Color3.new(1, 1, 1)
	ucLikeBtn.Font = Enum.Font.GothamBold
	ucLikeBtn.TextSize = 11.5
	ucLikeBtn.ZIndex = 25
	Instance.new("UICorner", ucLikeBtn).CornerRadius = UDim.new(0, 8)

	local ucDmBtn = Instance.new("TextButton", userCardWin)
	ucDmBtn.Size = UDim2.new(1, -24, 0, 28)
	ucDmBtn.Position = UDim2.new(0, 12, 0, 184)
	ucDmBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
	ucDmBtn.Text = "📩 مراسلة خاصة (همس)"
	ucDmBtn.TextColor3 = Color3.new(1, 1, 1)
	ucDmBtn.Font = Enum.Font.GothamBold
	ucDmBtn.TextSize = 12
	ucDmBtn.ZIndex = 25
	Instance.new("UICorner", ucDmBtn).CornerRadius = UDim.new(0, 8)

	local selectedCardUser = nil
	FN.openUserProfileCard = function(uid, uName, dName, avId)
		local uidStr = tostring(uid)
		selectedCardUser = { userId = uidStr, name = tostring(uName), displayName = tostring(dName) }
		ucName.Text = tostring(dName)
		local prof = STATE.allUsersProfiles[uidStr] or {}
		local cInfo = (prof.clanTag and prof.clanTag ~= "") and ("🛡️ [" .. tostring(prof.clanTag) .. "]") or "🛡️ بدون كلان"
		ucStatsLbl.Text = cInfo .. " • Lv." .. tostring(prof.level or 1) .. " • ❤️ " .. tostring(prof.likes or 0)
		ucBio.Text = (prof.bio and prof.bio ~= "") and prof.bio or "لا توجد نبذة"
		local finalAv = (avId and tostring(avId) ~= "") and avId or prof.avatarId
		ucAvatar.Image = (finalAv and tostring(finalAv) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(finalAv) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. uidStr .. "&w=150&h=150")
		userCardWin.Visible = true
	end

	ucLikeBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if selectedCardUser then
			if FN.pushToFirebase then
				FN.pushToFirebase(player.DisplayName, selectedCardUser.userId, "#ff4d6d", "PROFILE_LIKE", selectedCardUser.userId, "", true)
			end
			FN.showNiceToast("❤️ أرسلت إعجاباً إلى " .. selectedCardUser.displayName, Color3.fromRGB(255, 100, 150))
			userCardWin.Visible = false
		end
	end)

	ucDmBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if selectedCardUser then
			STATE.dmTargetUser = selectedCardUser
			FN.setRoomBadge("PRIVATE_DM", "🔒 " .. selectedCardUser.displayName, Color3.fromRGB(255, 209, 102))
			userCardWin.Visible = false
		end
	end)
end
do
	-- أصوات المايك (ولد كبير، بنت، بنت أنمي، سوكونا، غوجو) مع نبرة Pitch مخصصة لكل شخصية
	local VOICE_PROFILES = {
		{ id = "MAN", label = "👨 ولد كبير", pitch = 0.84, col = Color3.fromRGB(100, 210, 255) },
		{ id = "GIRL", label = "👩 بنت", pitch = 1.18, col = Color3.fromRGB(255, 130, 185) },
		{ id = "ANIME_GIRL", label = "🌸 بنت أنمي", pitch = 1.34, col = Color3.fromRGB(255, 165, 225) },
		{ id = "SUKUNA", label = "👹 سوكونا", pitch = 0.72, col = Color3.fromRGB(255, 70, 85) },
		{ id = "GOJO", label = "🤞 غوجو", pitch = 0.90, col = Color3.fromRGB(130, 195, 255) }
	}
	STATE.selectedVoiceIdx = 1

	FN.getVoicePitch = function(vId)
		for _, v in ipairs(VOICE_PROFILES) do
			if v.id == vId then return v.pitch, v.label end
		end
		return 1.0, "🎙️ صوت"
	end

	-- تحديث دالة النطق بالعربي لدعم نبرة الصوت المختارة (ولد كبير / بنت / بنت أنمي / سوكونا / غوجو)
	FN.speakArabicVoice = function(spokenText, voiceId)
		local clean = tostring(spokenText or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return end
		local pitchVal = FN.getVoicePitch(voiceId or (VOICE_PROFILES[STATE.selectedVoiceIdx] and VOICE_PROFILES[STATE.selectedVoiceIdx].id))

		task.spawn(function()
			local playedOk = false
			local getAsset = getcustomasset or getsynasset
			if getAsset and writefile and requestFunc then
				pcall(function()
					local enc = HttpService:UrlEncode(clean)
					local ttsUrl = "https://translate." .. "googleapis.com" .. "/translate_tts?ie=UTF-8&tl=ar&client=gtx&q=" .. enc
					local res = requestFunc({
						Url = ttsUrl,
						Method = "GET",
						Headers = { ["User-Agent"] = "Mozilla/5.0" }
					})
					if res and res.Body and #res.Body > 200 then
						local fName = "2pac_voice_msg.mp3"
						writefile(fName, res.Body)
						local assetId = getAsset(fName)
						if assetId then
							local snd = Instance.new("Sound", gui)
							snd.SoundId = assetId
							snd.Volume = 1.6
							snd.PlaybackSpeed = pitchVal
							if pitchVal < 0.85 then
								local eq = Instance.new("EqualizerSoundEffect", snd)
								eq.LowGain = 6
								eq.HighGain = -3
							end
							snd:Play()
							playedOk = true
							game:GetService("Debris"):AddItem(snd, 14)
						end
					end
				end)
			end

			if not playedOk then
				pcall(function()
					local tts = Instance.new("AudioTextToSpeech", gui)
					tts.Text = clean
					tts.VoiceId = (pitchVal > 1.05) and "2" or "1"
					tts.Volume = 1.6
					local out = Instance.new("AudioDeviceOutput", gui)
					local wire = Instance.new("Wire", gui)
					wire.SourceInstance = tts
					wire.TargetInstance = out
					tts:Play()
					game:GetService("Debris"):AddItem(tts, 12)
					game:GetService("Debris"):AddItem(out, 12)
					game:GetService("Debris"):AddItem(wire, 12)
				end)
			end
		end)
	end

	-- شريط اختيار الصوت (ولد كبير / بنت / بنت أنمي / سوكونا / غوجو)
	local voiceSelectBar = Instance.new("ScrollingFrame", UI.pageChat)
	voiceSelectBar.Position = UDim2.new(0, 8, 1, -56)
	voiceSelectBar.Size = UDim2.new(1, -16, 0, 24)
	voiceSelectBar.BackgroundColor3 = Color3.fromRGB(20, 24, 36)
	voiceSelectBar.BorderSizePixel = 0
	voiceSelectBar.ScrollBarThickness = 2
	voiceSelectBar.Visible = false
	voiceSelectBar.ZIndex = 16
	Instance.new("UICorner", voiceSelectBar).CornerRadius = UDim.new(0, 6)
	Instance.new("UIStroke", voiceSelectBar).Color = Color3.fromRGB(6, 214, 160)
	local vsLay = Instance.new("UIListLayout", voiceSelectBar)
	vsLay.FillDirection = Enum.FillDirection.Horizontal
	vsLay.Padding = UDim.new(0, 4)
	vsLay.VerticalAlignment = Enum.VerticalAlignment.Center

	local voiceChips = {}
	local function refreshVoiceChips()
		for i, btn in ipairs(voiceChips) do
			local vp = VOICE_PROFILES[i]
			local act = (STATE.selectedVoiceIdx == i)
			btn.BackgroundColor3 = act and vp.col or Color3.fromRGB(32, 36, 50)
			btn.TextColor3 = act and Color3.fromRGB(15, 17, 24) or Color3.new(1, 1, 1)
		end
	end

	for idx, vp in ipairs(VOICE_PROFILES) do
		local chip = Instance.new("TextButton", voiceSelectBar)
		chip.Size = UDim2.new(0, 74, 0, 19)
		chip.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
		chip.Text = vp.label
		chip.TextColor3 = Color3.new(1, 1, 1)
		chip.Font = Enum.Font.GothamBold
		chip.TextSize = 9
		chip.ZIndex = 17
		Instance.new("UICorner", chip).CornerRadius = UDim.new(0, 5)
		table.insert(voiceChips, chip)
		chip.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.selectedVoiceIdx = idx
			refreshVoiceChips()
			FN.showNiceToast("🎙️ اخترت صوت: " .. vp.label, vp.col)
		end)
	end
	refreshVoiceChips()

	local replyBar = Instance.new("Frame", UI.pageChat)
	replyBar.Position = UDim2.new(0, 8, 1, -48)
	replyBar.Size = UDim2.new(1, -16, 0, 15)
	replyBar.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
	replyBar.Visible = false
	replyBar.ZIndex = 9
	Instance.new("UICorner", replyBar).CornerRadius = UDim.new(0, 5)
	UI.replyBar = replyBar

	local replyLbl = Instance.new("TextLabel", replyBar)
	replyLbl.Size = UDim2.new(1, -18, 1, 0)
	replyLbl.Position = UDim2.new(0, 6, 0, 0)
	replyLbl.BackgroundTransparency = 1
	replyLbl.TextColor3 = Color3.fromRGB(255, 209, 102)
	replyLbl.Font = Enum.Font.GothamBold
	replyLbl.TextSize = 9
	replyLbl.TextXAlignment = Enum.TextXAlignment.Left
	replyLbl.TextTruncate = Enum.TextTruncate.AtEnd
	replyLbl.ZIndex = 10

	local cancelRepBtn = Instance.new("TextButton", replyBar)
	cancelRepBtn.Size = UDim2.new(0, 16, 1, 0)
	cancelRepBtn.Position = UDim2.new(1, -16, 0, 0)
	cancelRepBtn.BackgroundTransparency = 1
	cancelRepBtn.Text = "✕"
	cancelRepBtn.TextColor3 = Color3.fromRGB(255, 107, 107)
	cancelRepBtn.Font = Enum.Font.GothamBold
	cancelRepBtn.TextSize = 10
	cancelRepBtn.ZIndex = 10
	cancelRepBtn.MouseButton1Click:Connect(function()
		STATE.replyingToData = nil
		replyBar.Visible = false
	end)

	local mentionBar = Instance.new("ScrollingFrame", UI.pageChat)
	mentionBar.Position = UDim2.new(0, 8, 1, -56)
	mentionBar.Size = UDim2.new(1, -16, 0, 24)
	mentionBar.BackgroundColor3 = Color3.fromRGB(22, 26, 38)
	mentionBar.BorderSizePixel = 0
	mentionBar.ScrollBarThickness = 2
	mentionBar.Visible = false
	mentionBar.ZIndex = 15
	Instance.new("UICorner", mentionBar).CornerRadius = UDim.new(0, 6)
	local mbLay = Instance.new("UIListLayout", mentionBar)
	mbLay.FillDirection = Enum.FillDirection.Horizontal
	mbLay.Padding = UDim.new(0, 4)

	local messages = Instance.new("ScrollingFrame", UI.pageChat)
	messages.Position = UDim2.new(0, 8, 0, 2)
	messages.Size = UDim2.new(1, -16, 1, -50)
	messages.BackgroundTransparency = 1
	messages.BorderSizePixel = 0
	messages.ScrollBarThickness = 3
	messages.ScrollBarImageColor3 = Color3.fromRGB(100, 210, 255)
	messages.CanvasSize = UDim2.new(0, 0, 0, 0)

	local layout = Instance.new("UIListLayout", messages)
	layout.Padding = UDim.new(0, 2)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		messages.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6)
		messages.CanvasPosition = Vector2.new(0, messages.CanvasSize.Y.Offset)
	end)

	UI.reactionCounters = {}
	FN.addMessageToUI = function(senderName, text, colorHex, roleType, senderUserId, avatarImgId, replyQuote, rawUsername, msgUniqueId, isVoiceNote, voiceTypeId)
		local cleanName = tostring(senderName or ""):gsub("<", ""):gsub(">", "")
		local cleanText = tostring(text or ""):gsub("<", ""):gsub(">", "")
		local isRoyal = (roleType == "KING" or roleType == "QUEEN")
		local mKey = tostring(msgUniqueId or (tostring(os.time()) .. "_" .. tostring(math.random(100, 999))))

		local holder = Instance.new("Frame", messages)
		holder.BackgroundColor3 = isVoiceNote and Color3.fromRGB(18, 36, 34) or ((roleType == "DEV") and Color3.fromRGB(16, 17, 24) or (isRoyal and Color3.fromRGB(30, 22, 35) or Color3.fromRGB(22, 25, 34)))
		holder.BackgroundTransparency = (isVoiceNote or roleType == "DEV" or isRoyal) and 0.2 or 0.96
		Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 7)
		if isVoiceNote then
			Instance.new("UIStroke", holder).Color = Color3.fromRGB(6, 214, 160)
		elseif roleType == "DEV" or isRoyal then
			Instance.new("UIStroke", holder).Color = (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 215, 0)
		end

		local avatarImg = Instance.new("ImageButton", holder)
		avatarImg.Size = UDim2.new(0, 19, 0, 19)
		avatarImg.Position = UDim2.new(0, 3, 0, 2)
		avatarImg.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
		avatarImg.ZIndex = 5
		Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
		avatarImg.Image = (avatarImgId and tostring(avatarImgId) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(avatarImgId) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(tonumber(senderUserId) or player.UserId) .. "&w=150&h=150")
		avatarImg.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if senderUserId and tostring(senderUserId) ~= tostring(player.UserId) and FN.openUserProfileCard then
				FN.openUserProfileCard(senderUserId, rawUsername or cleanName, cleanName, avatarImgId)
			elseif UI.profileWin then
				UI.profileWin.Visible = true
			end
		end)

		if isVoiceNote then
			local _, vLabel = FN.getVoicePitch(voiceTypeId)
			local vnBtn = Instance.new("TextButton", holder)
			vnBtn.Size = UDim2.new(1, -28, 0, 26)
			vnBtn.Position = UDim2.new(0, 25, 0, 2)
			vnBtn.BackgroundColor3 = Color3.fromRGB(22, 48, 44)
			vnBtn.Text = "▶️  ılılılılılı  [" .. vLabel .. "] • " .. cleanName
			vnBtn.TextColor3 = Color3.fromRGB(110, 255, 210)
			vnBtn.Font = Enum.Font.GothamBold
			vnBtn.TextSize = 10.5
			vnBtn.TextXAlignment = Enum.TextXAlignment.Left
			vnBtn.TextTruncate = Enum.TextTruncate.AtEnd
			vnBtn.ZIndex = 6
			Instance.new("UICorner", vnBtn).CornerRadius = UDim.new(0, 6)
			vnBtn.MouseButton1Click:Connect(function()
				FN.playClickSound()
				vnBtn.Text = "🔊  ılılılılılı  جاري التشغيل..."
				FN.speakArabicVoice(cleanText, voiceTypeId)
				task.delay(3, function()
					if vnBtn and vnBtn.Parent then
						vnBtn.Text = "▶️  ılılılılılı  [" .. vLabel .. "] • " .. cleanName
					end
				end)
			end)
			holder.Size = UDim2.new(1, -4, 0, 30)
			return
		end

		local yOff = 2
		if replyQuote and tostring(replyQuote) ~= "" then
			local qL = Instance.new("TextLabel", holder)
			qL.Size = UDim2.new(1, -28, 0, 11)
			qL.Position = UDim2.new(0, 25, 0, 1)
			qL.BackgroundTransparency = 1
			qL.Text = "╭ ↩️ " .. tostring(replyQuote):gsub("<", ""):gsub(">", "")
			qL.TextColor3 = Color3.fromRGB(175, 185, 205)
			qL.Font = Enum.Font.Gotham
			qL.TextSize = 8.5
			qL.TextXAlignment = Enum.TextXAlignment.Left
			qL.TextTruncate = Enum.TextTruncate.AtEnd
			yOff = 12
		end

		local namePrefix = (roleType == "DEV" and '<font color="#ffd166"><b>⚡ ' .. cleanName .. ':</b></font> ') or (roleType == "KING" and '<font color="#ffd700"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "QUEEN" and '<font color="#ff6eb4"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "ADMIN" and '<font color="#ffd166"><b>🛡️ ' .. cleanName .. ':</b></font> ') or ('<font color="' .. (colorHex or "#ffd166") .. '"><b>' .. cleanName .. ':</b></font> ')
		local label = Instance.new("TextLabel", holder)
		label.Position = UDim2.new(0, 25, 0, yOff)
		label.BackgroundTransparency = 1
		label.RichText = true
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12.5
		label.Text = namePrefix .. '<font color="#ffffff">' .. cleanText .. '</font>'

		local charLen = utf8.len(cleanName .. cleanText) or (#cleanName + #cleanText)
		local lines = math.max(1, math.ceil((charLen + 3) / (IS_MOBILE and 32 or 40)))
		local baseH = math.max(22, yOff + lines * 16 + 2)
		label.Size = UDim2.new(1, -28, 0, lines * 16)

		local reactBar = Instance.new("Frame", holder)
		reactBar.Size = UDim2.new(1, -28, 0, 16)
		reactBar.Position = UDim2.new(0, 25, 0, baseH)
		reactBar.BackgroundTransparency = 1
		reactBar.Visible = false
		reactBar.ZIndex = 6

		local rbLayout = Instance.new("UIListLayout", reactBar)
		rbLayout.FillDirection = Enum.FillDirection.Horizontal
		rbLayout.Padding = UDim.new(0, 3)

		local expanded = false
		local function refreshH()
			local hasCnt = false
			if UI.reactionCounters[mKey] then
				for _, e in pairs(UI.reactionCounters[mKey]) do
					if type(e) == "table" and e.count > 0 then hasCnt = true break end
				end
			end
			reactBar.Visible = (expanded or hasCnt)
			holder.Size = UDim2.new(1, -4, 0, reactBar.Visible and (baseH + 18) or baseH)
		end

		UI.reactionCounters[mKey] = { refresh = refreshH }
		for _, emo in ipairs({ "❤️", "😂", "🔥", "👑" }) do
			local rb = Instance.new("TextButton", reactBar)
			rb.Size = UDim2.new(0, 28, 0, 15)
			rb.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
			rb.Text = emo .. " 0"
			rb.TextColor3 = Color3.fromRGB(220, 225, 240)
			rb.Font = Enum.Font.GothamBold
			rb.TextSize = 8.5
			rb.ZIndex = 7
			Instance.new("UICorner", rb).CornerRadius = UDim.new(0, 4)
			UI.reactionCounters[mKey][emo] = { count = 0, btn = rb }
			rb.MouseButton1Click:Connect(function()
				FN.playClickSound()
				local ent = UI.reactionCounters[mKey] and UI.reactionCounters[mKey][emo]
				if ent then
					ent.count = ent.count + 1
					ent.btn.Text = emo .. " " .. tostring(ent.count)
					ent.btn.TextColor3 = Color3.fromRGB(255, 209, 102)
				end
				refreshH()
				if FN.pushToFirebase then
					FN.pushToFirebase(emo, nil, "#ffd166", "REACT", mKey, "", false)
				end
			end)
		end

		local repB = Instance.new("TextButton", reactBar)
		repB.Size = UDim2.new(0, 24, 0, 15)
		repB.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
		repB.Text = "↩️"
		repB.TextSize = 9
		repB.ZIndex = 7
		Instance.new("UICorner", repB).CornerRadius = UDim.new(0, 4)
		repB.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.replyingToData = { sender = cleanName, text = cleanText }
			replyLbl.Text = "↩️ رد على " .. cleanName .. ": " .. cleanText
			replyBar.Visible = true
		end)

		local cpyB = Instance.new("TextButton", reactBar)
		cpyB.Size = UDim2.new(0, 24, 0, 15)
		cpyB.BackgroundColor3 = Color3.fromRGB(32, 36, 50)
		cpyB.Text = "📋"
		cpyB.TextSize = 9
		cpyB.ZIndex = 7
		Instance.new("UICorner", cpyB).CornerRadius = UDim.new(0, 4)
		cpyB.MouseButton1Click:Connect(function()
			FN.playClickSound()
			if setclipboard then
				pcall(function() setclipboard(cleanText) end)
				FN.showNiceToast("📋 تم نسخ الرسالة!", Color3.fromRGB(100, 210, 255))
			end
		end)

		local tapBtn = Instance.new("TextButton", holder)
		tapBtn.Size = UDim2.new(1, -26, 0, baseH)
		tapBtn.Position = UDim2.new(0, 24, 0, 0)
		tapBtn.BackgroundTransparency = 1
		tapBtn.Text = ""
		tapBtn.ZIndex = 4
		tapBtn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.lastTouchTick = tick()
			expanded = not expanded
			refreshH()
		end)

		holder.Size = UDim2.new(1, -4, 0, baseH)
	end

	FN.clearAllChatMessages = function()
		for _, c in ipairs(messages:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
	end

	-- شريط الكتابة + زر إرسال + زر المايك الصوتي 🎙️ + زر اختيار نوع الصوت 🎭
	local input = Instance.new("TextBox", UI.pageChat)
	input.Position = UDim2.new(0, 8, 1, -30)
	input.Size = UDim2.new(1, -116, 0, 25)
	input.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
	input.TextColor3 = Color3.new(1, 1, 1)
	input.PlaceholderText = "اكتب نصاً أو صوتية..."
	input.ClearTextOnFocus = false
	input.Text = ""
	input.Font = Enum.Font.GothamBold
	input.TextSize = 11
	input.ZIndex = 8
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)
	UI.input = input

	input:GetPropertyChangedSignal("Text"):Connect(function()
		local txt = tostring(input.Text or "")
		if #txt >= 1 and tick() - STATE.lastTypingSent > 4 and STATE.idToken and not STATE.ghostMode then
			STATE.lastTypingSent = tick()
			if FN.pushToFirebase then
				FN.pushToFirebase(player.DisplayName, nil, "#06d6a0", "TYPING", "", "", false)
			end
		end
		if string.sub(txt, -1) == "@" then
			for _, c in ipairs(mentionBar:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					local mb = Instance.new("TextButton", mentionBar)
					mb.Size = UDim2.new(0, 85, 0, 20)
					mb.BackgroundColor3 = Color3.fromRGB(36, 42, 60)
					mb.Text = "@" .. p.Name
					mb.TextColor3 = Color3.fromRGB(100, 210, 255)
					mb.Font = Enum.Font.GothamBold
					mb.TextSize = 9.5
					mb.ZIndex = 16
					Instance.new("UICorner", mb).CornerRadius = UDim.new(0, 5)
					mb.MouseButton1Click:Connect(function()
						input.Text = string.sub(input.Text, 1, -2) .. "@" .. p.Name .. " "
						mentionBar.Visible = false
						input:CaptureFocus()
					end)
				end
			end
			mentionBar.Visible = true
		else
			mentionBar.Visible = false
		end
	end)

	local voiceTypeBtn = Instance.new("TextButton", UI.pageChat)
	voiceTypeBtn.Position = UDim2.new(1, -104, 1, -30)
	voiceTypeBtn.Size = UDim2.new(0, 24, 0, 25)
	voiceTypeBtn.BackgroundColor3 = Color3.fromRGB(34, 40, 56)
	voiceTypeBtn.Text = "🎭"
	voiceTypeBtn.TextSize = 12
	voiceTypeBtn.ZIndex = 12
	Instance.new("UICorner", voiceTypeBtn).CornerRadius = UDim.new(0, 8)
	voiceTypeBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		voiceSelectBar.Visible = not voiceSelectBar.Visible
	end)

	local micSendBtn = Instance.new("TextButton", UI.pageChat)
	micSendBtn.Position = UDim2.new(1, -76, 1, -30)
	micSendBtn.Size = UDim2.new(0, 26, 0, 25)
	micSendBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	micSendBtn.Text = "🎙️"
	micSendBtn.TextSize = 13
	micSendBtn.ZIndex = 12
	Instance.new("UICorner", micSendBtn).CornerRadius = UDim.new(0, 8)
	UI.micSendBtn = micSendBtn

	local send = Instance.new("TextButton", UI.pageChat)
	send.Position = UDim2.new(1, -46, 1, -30)
	send.Size = UDim2.new(0, 38, 0, 25)
	send.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
	send.TextColor3 = Color3.new(1, 1, 1)
	send.Font = Enum.Font.GothamBold
	send.TextSize = 10.5
	send.Text = "إرسال"
	send.ZIndex = 12
	Instance.new("UICorner", send).CornerRadius = UDim.new(0, 8)
	UI.send = send

	UI.getSelectedVoiceObj = function()
		return VOICE_PROFILES[STATE.selectedVoiceIdx] or VOICE_PROFILES[1]
	end
end
do
	local function makePopupWin(w, h, strokeCol, zIdx)
		local f = Instance.new("Frame", gui)
		f.Size = UDim2.new(0, w, 0, h)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.new(0.5, 0, 0.5, 0)
		f.BackgroundColor3 = Color3.fromRGB(15, 17, 24)
		f.Visible = false
		f.ZIndex = zIdx or 26
		Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
		Instance.new("UIStroke", f).Color = strokeCol
		FN.makeDraggable(f, f)
		return f
	end
	UI.makePopupWin = makePopupWin

	local function addPopupHeader(win, titleTxt, titleCol, zIdx)
		local lbl = Instance.new("TextLabel", win)
		lbl.Size = UDim2.new(1, -40, 0, 28)
		lbl.Position = UDim2.new(0, 12, 0, 4)
		lbl.BackgroundTransparency = 1
		lbl.Text = titleTxt
		lbl.TextColor3 = titleCol
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12.5
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = (zIdx or 26) + 1

		local cls = Instance.new("TextButton", win)
		cls.Size = UDim2.new(0, 24, 0, 24)
		cls.Position = UDim2.new(1, -28, 0, 6)
		cls.BackgroundTransparency = 1
		cls.Text = "✕"
		cls.TextColor3 = Color3.fromRGB(255, 107, 107)
		cls.Font = Enum.Font.GothamBold
		cls.TextSize = 14
		cls.ZIndex = (zIdx or 26) + 1
		cls.MouseButton1Click:Connect(function()
			FN.playClickSound()
			win.Visible = false
		end)
	end
	UI.addPopupHeader = addPopupHeader

	FN.syncMyExtrasToFirebase = function()
		if not STATE.idToken then return end
		local sChan = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))
		task.spawn(function()
			FN.sendRequest(DB_URL .. "/servers/" .. sChan .. "/extras/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", {
				aura = STATE.currentMyAura,
				mood = STATE.moodIcon,
				time = os.time()
			})
		end)
	end

	-- 18 هالة ناعمة 100% (بدون أي مجسمات صلبة أو مربعات)
	local SOFT_18_AURAS = {
		{ id = "TON_618", ic = "🕳️", n = "BLACKHOLE: TON 618", title = "BLACKHOLE: TON 618", sub = "1 in 335,000", mode = "BLACKHOLE", c1 = Color3.fromRGB(255, 120, 20), c2 = Color3.fromRGB(255, 220, 90) },
		{ id = "LUCKY_STAR", ic = "🍀", n = "Lucky Star", title = "★ LUCKY STAR ★", sub = "1 in 777,777", mode = "WINGS", c1 = Color3.fromRGB(45, 235, 130), c2 = Color3.fromRGB(255, 225, 80) },
		{ id = "DUSKREAVER", ic = "🌸", n = "Duskreaver", title = "DUSKREAVER", sub = "1 in 2,500,000", mode = "WINGS", c1 = Color3.fromRGB(255, 115, 200), c2 = Color3.fromRGB(165, 95, 255) },
		{ id = "WINDY_GALE", ic = "🍃", n = "Windy: Gale", title = "WINDY: GALE", sub = "1 in 7,500,000", mode = "VORTEX", c1 = Color3.fromRGB(130, 230, 255), c2 = Color3.fromRGB(240, 252, 255) },
		{ id = "SPACE_BREAKER", ic = "🌌", n = "SPACE / BREAKER", title = "SPACE / BREAKER", sub = "1 in 120,000,000", mode = "WINGS", c1 = Color3.fromRGB(145, 85, 255), c2 = Color3.fromRGB(70, 205, 255) },
		{ id = "SERAPHIM", ic = "🪽", n = "Seraphim Angel", title = "✦ SERAPHIM ✦", sub = "1 in 50,000,000", mode = "ANGEL", c1 = Color3.fromRGB(245, 250, 255), c2 = Color3.fromRGB(255, 215, 85) },
		{ id = "SOLAR_FLARE", ic = "☀️", n = "Solar: Overdrive", title = "SOLAR: OVERDRIVE", sub = "1 in 15,000,000", mode = "VORTEX", c1 = Color3.fromRGB(255, 195, 35), c2 = Color3.fromRGB(255, 95, 30) },
		{ id = "ABYSSAL_HUNTER", ic = "🌊", n = "Abyssal Hunter", title = "ABYSSAL HUNTER", sub = "1 in 100,000,000", mode = "WINGS", c1 = Color3.fromRGB(25, 120, 255), c2 = Color3.fromRGB(90, 230, 255) },
		{ id = "BLOOD_LUST", ic = "🩸", n = "Bloodlust", title = "BLOODLUST", sub = "1 in 300,000,000", mode = "WINGS", c1 = Color3.fromRGB(220, 15, 45), c2 = Color3.fromRGB(255, 85, 95) },
		{ id = "ARCHANGEL", ic = "👑", n = "Archangel", title = "ARCHANGEL", sub = "1 in 250,000,000", mode = "ANGEL", c1 = Color3.fromRGB(255, 215, 0), c2 = Color3.fromRGB(255, 245, 175) },
		{ id = "HYPER_VOLT", ic = "⚡", n = "Hyper-Volt", title = "HYPER-VOLT", sub = "1 in 7,500,000", mode = "VORTEX", c1 = Color3.fromRGB(165, 80, 255), c2 = Color3.fromRGB(90, 225, 255) },
		{ id = "GLITCH_REALITY", ic = "👾", n = "Glitch: Reality", title = "G L I T C H", sub = "1 in 12,210,110", mode = "VORTEX", c1 = Color3.fromRGB(0, 255, 180), c2 = Color3.fromRGB(255, 45, 145) },
		{ id = "IMPEACHED", ic = "⚔️", n = "Impeached", title = "IMPEACHED", sub = "1 in 200,000,000", mode = "WINGS", c1 = Color3.fromRGB(190, 60, 255), c2 = Color3.fromRGB(255, 210, 90) },
		{ id = "GENESIS", ic = "💠", n = "Chromatic: Genesis", title = "GENESIS", sub = "1 in 99,999,999", mode = "WINGS", c1 = Color3.fromRGB(235, 245, 255), c2 = Color3.fromRGB(120, 210, 255) },
		{ id = "MATRIX_CORE", ic = "🔋", n = "Matrix: Overdrive", title = "MATRIX", sub = "1 in 50,000,000", mode = "VORTEX", c1 = Color3.fromRGB(20, 255, 120), c2 = Color3.fromRGB(170, 255, 200) },
		{ id = "STARSCAPER", ic = "🌠", n = "Starscaper", title = "STARSCAPER", sub = "1 in 35,000,000", mode = "ANGEL", c1 = Color3.fromRGB(110, 175, 255), c2 = Color3.fromRGB(255, 190, 235) },
		{ id = "FROST_BYTE", ic = "❄️", n = "Permafrost", title = "PERMAFROST", sub = "1 in 2,450,000", mode = "VORTEX", c1 = Color3.fromRGB(140, 235, 255), c2 = Color3.fromRGB(240, 252, 255) },
		{ id = "SUKUNA_DOMAIN", ic = "👹", n = "Malevolent Shrine", title = "SUKUNA: SHRINE", sub = "SPECIAL GRADE", mode = "BLACKHOLE", c1 = Color3.fromRGB(220, 25, 45), c2 = Color3.fromRGB(255, 110, 95) }
	}
	UI.SOFT_18_AURAS = SOFT_18_AURAS

	local activeAuraConns = {}
	FN.clearPlayerAuraVisual = function(uidStr)
		if activeAuraConns[uidStr] then
			activeAuraConns[uidStr]:Disconnect()
			activeAuraConns[uidStr] = nil
		end
		local plr = Players:GetPlayerByUserId(tonumber(uidStr))
		if plr and plr.Character then
			for _, obj in ipairs(plr.Character:GetDescendants()) do
				if obj.Name == "2PAC_SOFT_AURA" then
					obj:Destroy()
				end
			end
		end
	end

	local function makeSoftTrail(hrp, c1, c2, yOff, radius)
		local p = Instance.new("Part")
		p.Name = "2PAC_SOFT_AURA"
		p.Size = Vector3.new(0.1, 0.1, 0.1)
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.Parent = hrp.Parent

		local a0 = Instance.new("Attachment", p)
		a0.Position = Vector3.new(0, 0.12, 0)
		local a1 = Instance.new("Attachment", p)
		a1.Position = Vector3.new(0, -0.12, 0)

		local tr = Instance.new("Trail", p)
		tr.Attachment0 = a0
		tr.Attachment1 = a1
		tr.Lifetime = 0.65
		tr.MinLength = 0.05
		tr.LightEmission = 1
		tr.Color = ColorSequence.new(c1, c2)
		tr.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15),
			NumberSequenceKeypoint.new(0.7, 0.55),
			NumberSequenceKeypoint.new(1, 1)
		})
		tr.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
		return { part = p, y = yOff, r = radius }
	end

	FN.applyPlayerAuraVisual = function(plr, auraId)
		if not plr or not plr.Character then return end
		local uidStr = tostring(plr.UserId)
		FN.clearPlayerAuraVisual(uidStr)
		if not auraId or auraId == "NONE" or auraId == "" then return end

		local cfg = nil
		for _, a in ipairs(SOFT_18_AURAS) do
			if a.id == auraId then cfg = a break end
		end
		if not cfg then return end

		local char = plr.Character
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local head = char:FindFirstChild("Head") or hrp
		if not hrp then return end

		local folder = Instance.new("Folder", char)
		folder.Name = "2PAC_SOFT_AURA"

		local light = Instance.new("PointLight", hrp)
		light.Name = "2PAC_SOFT_AURA"
		light.Color = cfg.c1
		light.Range = 14
		light.Brightness = 1.8

		local bb = Instance.new("BillboardGui", folder)
		bb.Size = UDim2.new(0, 230, 0, 42)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.1, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = head

		local t1 = Instance.new("TextLabel", bb)
		t1.Size = UDim2.new(1, 0, 0, 22)
		t1.BackgroundTransparency = 1
		t1.Text = cfg.title
		t1.TextColor3 = cfg.c1
		t1.TextStrokeTransparency = 0.2
		t1.Font = Enum.Font.Fantasy
		t1.TextSize = 18

		local t2 = Instance.new("TextLabel", bb)
		t2.Size = UDim2.new(1, 0, 0, 15)
		t2.Position = UDim2.new(0, 0, 0, 22)
		t2.BackgroundTransparency = 1
		t2.Text = cfg.sub
		t2.TextColor3 = cfg.c2
		t2.TextStrokeTransparency = 0.3
		t2.Font = Enum.Font.GothamBold
		t2.TextSize = 11

		local pe = Instance.new("ParticleEmitter", hrp)
		pe.Name = "2PAC_SOFT_AURA"
		pe.Texture = ""
		pe.Color = ColorSequence.new(cfg.c1, cfg.c2)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		pe.Rate = 24
		pe.Lifetime = NumberRange.new(0.8, 1.4)
		pe.Speed = NumberRange.new(1.2, 2.4)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.LightEmission = 1

		local trails = {}
		local wings = {}

		if cfg.mode == "BLACKHOLE" then
			local bhBb = Instance.new("BillboardGui", folder)
			bhBb.Size = UDim2.new(7.5, 0, 7.5, 0)
			bhBb.StudsOffsetWorldSpace = Vector3.new(0, 0.8, 2.2)
			bhBb.Adornee = hrp

			local outerGlow = Instance.new("Frame", bhBb)
			outerGlow.Size = UDim2.new(1, 0, 1, 0)
			outerGlow.BackgroundColor3 = cfg.c1
			outerGlow.BackgroundTransparency = 0.25
			Instance.new("UICorner", outerGlow).CornerRadius = UDim.new(1, 0)
			local g1 = Instance.new("UIGradient", outerGlow)
			g1.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.55, 0.45), NumberSequenceKeypoint.new(1, 1) })

			local innerCore = Instance.new("Frame", outerGlow)
			innerCore.Size = UDim2.new(0.45, 0, 0.45, 0)
			innerCore.AnchorPoint = Vector2.new(0.5, 0.5)
			innerCore.Position = UDim2.new(0.5, 0, 0.5, 0)
			innerCore.BackgroundColor3 = Color3.new(0, 0, 0)
			Instance.new("UICorner", innerCore).CornerRadius = UDim.new(1, 0)
			local st = Instance.new("UIStroke", innerCore)
			st.Color = cfg.c2
			st.Thickness = 2.5

			table.insert(trails, makeSoftTrail(hrp, cfg.c1, cfg.c2, 0.8, 3.2))
			table.insert(trails, makeSoftTrail(hrp, cfg.c2, cfg.c1, 0.8, 2.4))
		elseif cfg.mode == "WINGS" or cfg.mode == "ANGEL" then
			for side = -1, 1, 2 do
				for tier = 1, 3 do
					local a0 = Instance.new("Attachment", hrp)
					a0.Name = "2PAC_SOFT_AURA"
					a0.Position = Vector3.new(side * 0.35, 0.9 - (tier * 0.22), 0.65)

					local a1 = Instance.new("Attachment", hrp)
					a1.Name = "2PAC_SOFT_AURA"
					a1.Position = Vector3.new(side * (3.2 - tier * 0.45), 1.9 - (tier * 0.65), 1.4 + (tier * 0.15))

					local bm = Instance.new("Beam", folder)
					bm.Attachment0 = a0
					bm.Attachment1 = a1
					bm.CurveSize0 = 1.0
					bm.CurveSize1 = -0.7
					bm.Width0 = 1.35 - (tier * 0.2)
					bm.Width1 = 0.08
					bm.Color = ColorSequence.new(cfg.c1, cfg.c2)
					bm.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.25),
						NumberSequenceKeypoint.new(0.65, 0.55),
						NumberSequenceKeypoint.new(1, 1)
					})
					bm.LightEmission = 1
					table.insert(wings, { att = a1, side = side, tier = tier })
				end
			end
			table.insert(trails, makeSoftTrail(hrp, cfg.c1, cfg.c2, -2.5, 2.6))
			if cfg.mode == "ANGEL" then
				table.insert(trails, makeSoftTrail(head, cfg.c2, cfg.c1, 1.15, 0.85))
			end
		else
			table.insert(trails, makeSoftTrail(hrp, cfg.c1, cfg.c2, -2.4, 2.8))
			table.insert(trails, makeSoftTrail(hrp, cfg.c2, cfg.c1, 0.2, 2.2))
			table.insert(trails, makeSoftTrail(hrp, cfg.c1, cfg.c2, 1.5, 1.6))
		end

		UI.bindSoftAuraAnim(uidStr, hrp, folder, bb, wings, trails)
	end
end
do
	local activeConns = {}
	UI.bindSoftAuraAnim = function(uidStr, hrp, folder, bb, wings, trails)
		if activeConns[uidStr] then
			activeConns[uidStr]:Disconnect()
			activeConns[uidStr] = nil
		end
		local ang = 0
		activeConns[uidStr] = RunService.Heartbeat:Connect(function(dt)
			if not hrp or not hrp.Parent or not folder.Parent then
				if activeConns[uidStr] then
					activeConns[uidStr]:Disconnect()
					activeConns[uidStr] = nil
				end
				return
			end
			ang = ang + (dt * 3.2)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 3.1 + math.sin(ang * 1.5) * 0.15, 0)

			local flap = math.sin(ang * 2.1) * 0.45
			for _, w in ipairs(wings) do
				w.att.Position = Vector3.new(w.side * ((3.2 - w.tier * 0.45) + flap), (1.9 - w.tier * 0.65) + flap * 0.45, (1.4 + w.tier * 0.15) - flap * 0.35)
			end

			for idx, tr in ipairs(trails) do
				local dir = (idx % 2 == 0) and -1 or 1
				local a = ang * dir * (1.2 + idx * 0.3)
				local tilt = (idx == 2) and math.sin(a) * 1.1 or 0
				tr.part.Position = hrp.Position + Vector3.new(math.cos(a) * tr.r, tr.y + tilt, math.sin(a) * tr.r)
			end
		end)
	end

	player.CharacterAdded:Connect(function()
		task.wait(1)
		if STATE.currentMyAura ~= "NONE" then
			FN.applyPlayerAuraVisual(player, STATE.currentMyAura)
		end
	end)

	local aurasWin = UI.makePopupWin(335, 300, Color3.fromRGB(255, 195, 90), 26)
	UI.aurasWin = aurasWin
	UI.addPopupHeader(aurasWin, "🌌 معرض الهالات الناعمة (18 هالة)", Color3.fromRGB(255, 215, 110), 26)

	local offAuraBtn = Instance.new("TextButton", aurasWin)
	offAuraBtn.Position = UDim2.new(0, 12, 0, 34)
	offAuraBtn.Size = UDim2.new(1, -24, 0, 24)
	offAuraBtn.BackgroundColor3 = Color3.fromRGB(45, 24, 30)
	offAuraBtn.Text = "🛑 إطفاء الهالة الحالية"
	offAuraBtn.TextColor3 = Color3.fromRGB(255, 120, 135)
	offAuraBtn.Font = Enum.Font.GothamBold
	offAuraBtn.TextSize = 10.5
	offAuraBtn.ZIndex = 27
	Instance.new("UICorner", offAuraBtn).CornerRadius = UDim.new(0, 7)

	local awGrid = Instance.new("ScrollingFrame", aurasWin)
	awGrid.Position = UDim2.new(0, 12, 0, 64)
	awGrid.Size = UDim2.new(1, -24, 1, -72)
	awGrid.BackgroundTransparency = 1
	awGrid.BorderSizePixel = 0
	awGrid.ScrollBarThickness = 3
	awGrid.ZIndex = 27

	local gLay = Instance.new("UIGridLayout", awGrid)
	gLay.CellSize = UDim2.new(0.482, 0, 0, 46)
	gLay.CellPadding = UDim2.new(0.032, 0, 0, 6)
	gLay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		awGrid.CanvasSize = UDim2.new(0, 0, 0, gLay.AbsoluteContentSize.Y + 8)
	end)

	local auraCards = {}
	local function refreshAuraCardsUI()
		for id, info in pairs(auraCards) do
			local active = (STATE.currentMyAura == id)
			info.btn.BackgroundColor3 = active and Color3.fromRGB(34, 38, 54) or Color3.fromRGB(22, 25, 36)
			info.stroke.Transparency = active and 0 or 0.65
			info.stroke.Thickness = active and 1.6 or 1
		end
	end

	offAuraBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.currentMyAura = "NONE"
		FN.clearPlayerAuraVisual(tostring(player.UserId))
		FN.syncMyExtrasToFirebase()
		refreshAuraCardsUI()
		FN.showNiceToast("🛑 تم إطفاء الهالة", Color3.fromRGB(255, 120, 135))
	end)

	for _, au in ipairs(UI.SOFT_18_AURAS) do
		local card = Instance.new("TextButton", awGrid)
		card.BackgroundColor3 = Color3.fromRGB(22, 25, 36)
		card.Text = ""
		card.ZIndex = 28
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 9)
		local st = Instance.new("UIStroke", card)
		st.Color = au.c1
		st.Transparency = 0.65

		local icLbl = Instance.new("TextLabel", card)
		icLbl.Size = UDim2.new(0, 30, 1, 0)
		icLbl.Position = UDim2.new(0, 4, 0, 0)
		icLbl.BackgroundTransparency = 1
		icLbl.Text = au.ic
		icLbl.TextSize = 18
		icLbl.ZIndex = 29

		local nmLbl = Instance.new("TextLabel", card)
		nmLbl.Size = UDim2.new(1, -38, 0, 24)
		nmLbl.Position = UDim2.new(0, 34, 0, 3)
		nmLbl.BackgroundTransparency = 1
		nmLbl.Text = au.n
		nmLbl.TextColor3 = au.c1
		nmLbl.Font = Enum.Font.GothamBold
		nmLbl.TextSize = 10
		nmLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nmLbl.TextXAlignment = Enum.TextXAlignment.Left
		nmLbl.ZIndex = 29

		local subLbl = Instance.new("TextLabel", card)
		subLbl.Size = UDim2.new(1, -38, 0, 14)
		subLbl.Position = UDim2.new(0, 34, 0, 26)
		subLbl.BackgroundTransparency = 1
		subLbl.Text = au.sub
		subLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
		subLbl.Font = Enum.Font.Gotham
		subLbl.TextSize = 8.5
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.ZIndex = 29

		auraCards[au.id] = { btn = card, stroke = st }
		card.MouseButton1Click:Connect(function()
			FN.playClickSound()
			STATE.currentMyAura = (STATE.currentMyAura == au.id) and "NONE" or au.id
			if STATE.currentMyAura ~= "NONE" then
				STATE.dailyAuraUsed = true
				if FN.refreshQuestsUI then FN.refreshQuestsUI() end
			end
			FN.applyPlayerAuraVisual(player, STATE.currentMyAura)
			FN.syncMyExtrasToFirebase()
			refreshAuraCardsUI()
			FN.showNiceToast(STATE.currentMyAura == "NONE" and "🛑 تم إطفاء الهالة" or (au.ic .. " شغّلت: " .. au.n), au.c1)
		end)
	end
end
do
	local duelWin = UI.makePopupWin(300, 240, Color3.fromRGB(255, 95, 95), 26)
	UI.duelWin = duelWin
	UI.addPopupHeader(duelWin, "⚔️ تحدي الثنائيات (الرهان: 25 🪙)", Color3.fromRGB(255, 110, 110), 26)

	local dwList = Instance.new("ScrollingFrame", duelWin)
	dwList.Position = UDim2.new(0, 10, 0, 36)
	dwList.Size = UDim2.new(1, -20, 1, -42)
	dwList.BackgroundTransparency = 1
	dwList.BorderSizePixel = 0
	dwList.ScrollBarThickness = 3
	dwList.ZIndex = 27
	Instance.new("UIListLayout", dwList).Padding = UDim.new(0, 4)

	local DUEL_WORDS = { "اسطورة 2pac", "ملوك الرافدين", "سرعة البرق", "تحدي الابطال", "عاشق روبلوكس" }
	FN.startDuelWithTarget = function(targetPlr)
		if not targetPlr then return end
		if STATE.coins < 25 and not isStaffRole(getRole(player.Name)) then
			FN.showNiceToast("⚠️ تحتاج 25 عملة 🪙 لبدء تحدي!", Color3.fromRGB(255, 107, 107))
			return
		end
		local w = DUEL_WORDS[math.random(1, #DUEL_WORDS)]
		STATE.activeDuel = { pending = false, word = w, opponentId = tostring(targetPlr.UserId), opponentName = targetPlr.DisplayName }
		FN.showNiceToast("⚔️ أرسلت تحدياً إلى " .. targetPlr.DisplayName .. "! انتظر قبوله...", Color3.fromRGB(255, 209, 102))
		if FN.pushToFirebase then
			FN.pushToFirebase(player.DisplayName, tostring(targetPlr.UserId), "#ff5f5f", "DUEL_REQ", w, "", true)
		end
	end

	FN.acceptIncomingDuel = function()
		if not STATE.activeDuel or not STATE.activeDuel.pending then return end
		local d = STATE.activeDuel
		d.pending = false
		FN.triggerDynamicIsland("⚔️ اكتب بسرعة: [ " .. d.word .. " ] لربح 25 🪙!", Color3.fromRGB(255, 95, 95), 10)
		if FN.pushToFirebase then
			FN.pushToFirebase(player.DisplayName, d.opponentId, "#06d6a0", "DUEL_START", d.word, "", true)
		end
	end

	FN.renderDuelList = function()
		for _, c in ipairs(dwList:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local b = Instance.new("TextButton", dwList)
				b.Size = UDim2.new(1, -4, 0, 28)
				b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
				b.Text = "  ⚔️ تحدّي: " .. p.DisplayName .. " (25 🪙)"
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.ZIndex = 28
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
				b.MouseButton1Click:Connect(function()
					FN.playClickSound()
					duelWin.Visible = false
					FN.startDuelWithTarget(p)
				end)
			end
		end
	end

	local msgsWindow = UI.makePopupWin(300, 260, Color3.fromRGB(140, 90, 220), 20)
	UI.msgsWindow = msgsWindow
	UI.addPopupHeader(msgsWindow, "📩 الرسائل الخاصة", Color3.new(1, 1, 1), 20)
	local mwList = Instance.new("ScrollingFrame", msgsWindow)
	mwList.Position = UDim2.new(0, 10, 0, 36)
	mwList.Size = UDim2.new(1, -20, 1, -42)
	mwList.BackgroundTransparency = 1
	mwList.BorderSizePixel = 0
	mwList.ScrollBarThickness = 3
	mwList.ZIndex = 21
	Instance.new("UIListLayout", mwList).Padding = UDim.new(0, 4)

	FN.renderMessagesWindowList = function()
		for _, c in ipairs(mwList:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local b = Instance.new("TextButton", mwList)
				b.Size = UDim2.new(1, -4, 0, 30)
				b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
				b.Text = "  🔒 " .. p.DisplayName .. " (@" .. p.Name .. ")"
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.ZIndex = 22
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
				b.MouseButton1Click:Connect(function()
					FN.playClickSound()
					STATE.dmTargetUser = { userId = tostring(p.UserId), name = p.Name, displayName = p.DisplayName }
					FN.setRoomBadge("PRIVATE_DM", "🔒 " .. p.DisplayName, Color3.fromRGB(255, 209, 102))
					msgsWindow.Visible = false
				end)
			end
		end
	end

	local globalJoinWin = UI.makePopupWin(305, 240, Color3.fromRGB(6, 214, 160), 22)
	UI.globalJoinWin = globalJoinWin
	UI.addPopupHeader(globalJoinWin, "🌍 اللاعبين المتصلين عالمياً", Color3.fromRGB(6, 214, 160), 22)
	local gjList = Instance.new("ScrollingFrame", globalJoinWin)
	gjList.Position = UDim2.new(0, 10, 0, 36)
	gjList.Size = UDim2.new(1, -20, 1, -42)
	gjList.BackgroundTransparency = 1
	gjList.BorderSizePixel = 0
	gjList.ScrollBarThickness = 3
	gjList.ZIndex = 23
	Instance.new("UIListLayout", gjList).Padding = UDim.new(0, 5)

	FN.renderGlobalJoinList = function()
		for _, c in ipairs(gjList:GetChildren()) do
			if c:IsA("Frame") then c:Destroy() end
		end
		for uid, uInfo in pairs(STATE.globalUsersCache) do
			if uid ~= tostring(player.UserId) then
				local row = Instance.new("Frame", gjList)
				row.Size = UDim2.new(1, -4, 0, 30)
				row.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
				row.ZIndex = 24
				Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

				local lbl = Instance.new("TextLabel", row)
				lbl.Size = UDim2.new(1, -66, 1, 0)
				lbl.Position = UDim2.new(0, 8, 0, 0)
				lbl.BackgroundTransparency = 1
				lbl.Text = tostring(uInfo.displayName or uInfo.name)
				lbl.TextColor3 = Color3.new(1, 1, 1)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 11
				lbl.TextXAlignment = Enum.TextXAlignment.Left
				lbl.ZIndex = 25

				local jb = Instance.new("TextButton", row)
				jb.Size = UDim2.new(0, 50, 0, 22)
				jb.Position = UDim2.new(1, -56, 0.5, -11)
				jb.BackgroundColor3 = Color3.fromRGB(40, 165, 95)
				jb.Text = "دخول"
				jb.TextColor3 = Color3.new(1, 1, 1)
				jb.Font = Enum.Font.GothamBold
				jb.TextSize = 10.5
				jb.ZIndex = 25
				Instance.new("UICorner", jb).CornerRadius = UDim.new(0, 6)
				jb.MouseButton1Click:Connect(function()
					FN.playClickSound()
					if uInfo.jobId and uInfo.jobId ~= "" and uInfo.jobId ~= game.JobId then
						pcall(function() TeleportService:TeleportToPlaceInstance(tonumber(uInfo.placeId) or game.PlaceId, tostring(uInfo.jobId), player) end)
					else
						FN.showNiceToast("😊 هذا اللاعب معك بنفس السيرفر!", Color3.fromRGB(100, 210, 255))
					end
				end)
			end
		end
	end

	local radarWin = UI.makePopupWin(300, 240, Color3.fromRGB(80, 240, 160), 24)
	UI.radarWin = radarWin
	UI.addPopupHeader(radarWin, "🧭 رادار اللاعبين في الماب", Color3.fromRGB(80, 240, 160), 24)
	local rwList = Instance.new("ScrollingFrame", radarWin)
	rwList.Position = UDim2.new(0, 10, 0, 36)
	rwList.Size = UDim2.new(1, -20, 1, -42)
	rwList.BackgroundTransparency = 1
	rwList.BorderSizePixel = 0
	rwList.ScrollBarThickness = 3
	rwList.ZIndex = 25
	Instance.new("UIListLayout", rwList).Padding = UDim.new(0, 4)

	FN.renderRadarList = function()
		for _, c in ipairs(rwList:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local b = Instance.new("TextButton", rwList)
				b.Size = UDim2.new(1, -4, 0, 28)
				b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
				b.Text = "  🚀 انتقال إلى: " .. p.DisplayName
				b.TextColor3 = Color3.new(1, 1, 1)
				b.Font = Enum.Font.GothamBold
				b.TextSize = 11
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.ZIndex = 26
				Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
				b.MouseButton1Click:Connect(function()
					FN.playClickSound()
					local h1 = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
					local h2 = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if h1 and h2 then h1.CFrame = h2.CFrame * CFrame.new(0, 0, 3) end
				end)
			end
		end
	end

	local camWin = UI.makePopupWin(260, 145, Color3.fromRGB(255, 105, 140), 24)
	UI.camWin = camWin
	UI.addPopupHeader(camWin, "📸 فلاتر التصوير", Color3.fromRGB(255, 130, 160), 24)
	local cineColor = Instance.new("ColorCorrectionEffect", Lighting)
	cineColor.Enabled = false

	for idx, flt in ipairs({
		{ t = "🌅 فلتر غروب ذهبي", c = Color3.fromRGB(255, 220, 180), on = true },
		{ t = "🌌 فلتر نيون ليلي", c = Color3.fromRGB(210, 190, 255), on = true },
		{ t = "🔄 إضاءة طبيعية", c = Color3.new(1, 1, 1), on = false }
	}) do
		local b = Instance.new("TextButton", camWin)
		b.Size = UDim2.new(1, -24, 0, 28)
		b.Position = UDim2.new(0, 12, 0, 34 + (idx - 1) * 34)
		b.BackgroundColor3 = Color3.fromRGB(35, 40, 56)
		b.Text = flt.t
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11
		b.ZIndex = 25
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			cineColor.Enabled = flt.on
			cineColor.TintColor = flt.c
		end)
	end

	local aboutWin = UI.makePopupWin(300, 245, Color3.fromRGB(255, 215, 0), 26)
	UI.aboutWin = aboutWin
	UI.addPopupHeader(aboutWin, "👑 عنا • 2pac chat V4.5 Voice", Color3.fromRGB(255, 215, 0), 26)
	local abTxt = Instance.new("TextLabel", aboutWin)
	abTxt.Size = UDim2.new(1, -24, 1, -44)
	abTxt.Position = UDim2.new(0, 12, 0, 36)
	abTxt.BackgroundTransparency = 1
	abTxt.TextColor3 = Color3.new(1, 1, 1)
	abTxt.Font = Enum.Font.GothamBold
	abTxt.TextSize = 11.5
	abTxt.TextWrapped = true
	abTxt.ZIndex = 27
	abTxt.Text = "المالك: @malk_55117\nالمطورين: @IV_SEE • @Fatima_093377\nالملك: @hussen_1435hh • الملكة: @Haya123ooh\n\nتيك توك:\nsandiha.1021 | ll_kurdi_ll\n\nالحقوق © 2pac chat V4.5"

	local cmdsWin = UI.makePopupWin(320, 270, Color3.fromRGB(255, 110, 180), 26)
	UI.cmdsWin = cmdsWin
	UI.addPopupHeader(cmdsWin, "📓 دفتر الأوامر (يدعم all للجميع)", Color3.fromRGB(255, 209, 102), 26)
	local cwList = Instance.new("ScrollingFrame", cmdsWin)
	cwList.Position = UDim2.new(0, 10, 0, 36)
	cwList.Size = UDim2.new(1, -20, 1, -42)
	cwList.BackgroundTransparency = 1
	cwList.BorderSizePixel = 0
	cwList.ScrollBarThickness = 3
	cwList.ZIndex = 27
	local cwLayout = Instance.new("UIListLayout", cwList)
	cwLayout.Padding = UDim.new(0, 4)
	cwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		cwList.CanvasSize = UDim2.new(0, 0, 0, cwLayout.AbsoluteContentSize.Y + 8)
	end)

	for _, cm in ipairs({
		{ c = "/ai سؤالك", d = "🤖 سؤال الذكاء الاصطناعي" },
		{ c = "/duel اسم", d = "⚔️ تحدي سرعة لربح 25 عملة" },
		{ c = "/dice | /rps", d = "🎲 ألعاب سريعة" },
		{ c = "/rain 100", d = "🌧️ مطر عملات للجميع (مطور)" },
		{ c = "/ghost", d = "👻 وضع الشبح الخفي (مطور)" },
		{ c = "/2pac نص | /global نص", d = "📢 إعلان ملكي" },
		{ c = "/kill اسم أو all", d = "💀 قتل لاعب أو الجميع (إدارة)" },
		{ c = "/kick اسم أو all", d = "🚪 طرد لاعب أو الجميع (مطور)" },
		{ c = "/bring اسم أو all", d = "🧲 سحب لاعب أو الجميع (إدارة)" },
		{ c = "/freeze اسم أو all", d = "🧊 تجميد لاعب أو الجميع (إدارة)" },
		{ c = "/jail اسم أو all", d = "⛓️ سجن لاعب أو الجميع (مطور)" },
		{ c = "/nuke اسم أو all", d = "☢️ تفجير لاعب أو الجميع (مطور)" },
		{ c = "/fling اسم أو all", d = "🌪️ قذف لاعب أو الجميع (مطور)" },
		{ c = "/spin اسم أو all", d = "🌀 تدوير لاعب أو الجميع (مطور)" },
		{ c = "/blind اسم أو all", d = "🕶️ تعمية لاعب أو الجميع (مطور)" },
		{ c = "/mute اسم أو all", d = "🔇 كتم لاعب أو الجميع (إدارة)" },
		{ c = "/clear | /lock | /unlock", d = "🔒 مسح وقفل الشات (إدارة)" }
	}) do
		local b = Instance.new("TextButton", cwList)
		b.Size = UDim2.new(1, -4, 0, 28)
		b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		b.Text = "  " .. cm.c .. " — " .. cm.d
		b.TextColor3 = Color3.fromRGB(255, 209, 102)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 10.5
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 28
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			UI.input.Text = cm.c:match("^(%S+)") .. " "
			cmdsWin.Visible = false
			UI.input:CaptureFocus()
		end)
	end

	local danceWin = UI.makePopupWin(290, 220, Color3.fromRGB(255, 165, 60), 26)
	UI.danceWin = danceWin
	UI.addPopupHeader(danceWin, "💃 الرقصات والحركات", Color3.fromRGB(255, 185, 80), 26)
	for idx, dn in ipairs({
		{ n = "💃 رقصة الحماس", id = "507771019" },
		{ n = "🕺 رقصة الديسكو", id = "507776043" },
		{ n = "🔥 رقصة الاحتفال", id = "507777268" },
		{ n = "👋 تحية ملكية", id = "507770239" }
	}) do
		local b = Instance.new("TextButton", danceWin)
		b.Size = UDim2.new(1, -24, 0, 32)
		b.Position = UDim2.new(0, 12, 0, 36 + (idx - 1) * 38)
		b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		b.Text = "  " .. dn.n
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11.5
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 27
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				local a = Instance.new("Animation")
				a.AnimationId = "rbxassetid://" .. dn.id
				pcall(function() hum:LoadAnimation(a):Play() end)
			end
		end)
	end

	local soundboardWin = UI.makePopupWin(290, 210, Color3.fromRGB(100, 210, 255), 26)
	UI.soundboardWin = soundboardWin
	UI.addPopupHeader(soundboardWin, "🔊 لوحة الصوتيات القصيرة", Color3.fromRGB(100, 210, 255), 26)
	for idx, sn in ipairs({
		{ n = "👏 تصفيق حار", id = "1837849285" },
		{ n = "🚨 إنذار خطير", id = "9125402735" },
		{ n = "🎉 صوت فوز", id = "6026984224" },
		{ n = "🔔 تنبيه ملكي", id = "6895079853" }
	}) do
		local b = Instance.new("TextButton", soundboardWin)
		b.Size = UDim2.new(1, -24, 0, 32)
		b.Position = UDim2.new(0, 12, 0, 36 + (idx - 1) * 38)
		b.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		b.Text = "  " .. sn.n
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Font = Enum.Font.GothamBold
		b.TextSize = 11.5
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 27
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
		b.MouseButton1Click:Connect(function()
			FN.playClickSound()
			FN.playNotifSound(1, "rbxassetid://" .. sn.id)
			if FN.pushToFirebase then
				FN.pushToFirebase(sn.id, nil, "#64d2ff", "SFX", sn.n, "", false)
			end
		end)
	end

	local function closeAllPopups(ex)
		for _, w in ipairs({ UI.msgsWindow, UI.globalJoinWin, UI.profileWin, UI.cmdsWin, UI.aboutWin, UI.aurasWin, UI.duelWin, UI.danceWin, UI.soundboardWin, UI.aiWin, UI.radarWin, UI.camWin }) do
			if w and w ~= ex then w.Visible = false end
		end
	end

	local function bindCircle(btn, win, extraFn)
		if not btn or not win then return end
		btn.MouseButton1Click:Connect(function()
			FN.playClickSound()
			UI.quickGridFrame.Visible = false
			UI.menuCircleBtn.Text = "⚡"
			closeAllPopups(win)
			win.Visible = not win.Visible
			if win.Visible and extraFn then extraFn() end
		end)
	end

	UI.toggle.MouseButton1Click:Connect(function()
		FN.playClickSound()
		UI.frame.Visible = not UI.frame.Visible
		if UI.frame.Visible then FN.clearUnread2P() end
	end)

	UI.aiDockBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		closeAllPopups(UI.aiWin)
		UI.aiWin.Visible = not UI.aiWin.Visible
	end)

	UI.roomBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		if STATE.activeChatMode == "PRIVATE_DM" then
			STATE.dmTargetUser = nil
			FN.setRoomBadge("SERVER_PUBLIC", "🌐 عام", Color3.fromRGB(100, 210, 255))
		else
			closeAllPopups(UI.msgsWindow)
			UI.msgsWindow.Visible = true
			FN.clearUnreadDM()
			FN.renderMessagesWindowList()
		end
	end)

	bindCircle(UI.extMsgsBtn, UI.msgsWindow, function() FN.clearUnreadDM() FN.renderMessagesWindowList() end)
	bindCircle(UI.extGlobalBtn, UI.globalJoinWin, FN.renderGlobalJoinList)
	bindCircle(UI.extAvatarBtn, UI.profileWin)
	bindCircle(UI.extCmdsBtn, UI.cmdsWin)
	bindCircle(UI.extAurasBtn, UI.aurasWin)
	bindCircle(UI.extDuelBtn, UI.duelWin, FN.renderDuelList)
	bindCircle(UI.extDanceBtn, UI.danceWin)
	bindCircle(UI.extSoundsBtn, UI.soundboardWin)
	bindCircle(UI.extCamBtn, UI.camWin)
	bindCircle(UI.extRadarBtn, UI.radarWin, FN.renderRadarList)
	bindCircle(UI.extAboutBtn, UI.aboutWin)

	UI.extStyleBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		STATE.selectedStyleIndex = (STATE.selectedStyleIndex % #NAME_STYLES) + 1
		local st = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
		UI.extStyleStroke.Color = st.color
		FN.saveLocalSettings()
		FN.showNiceToast("🎨 لون اسمك: " .. st.name, st.color)
	end)

	local uiHidden = false
	UI.hideAllBtn.MouseButton1Click:Connect(function()
		FN.playClickSound()
		uiHidden = not uiHidden
		UI.toggle.Visible = not uiHidden
		UI.aiDockBtn.Visible = not uiHidden
		UI.menuCircleBtn.Visible = not uiHidden
		UI.dynamicIsland.Visible = not uiHidden
		UI.frame.Visible = not uiHidden
		UI.quickGridFrame.Visible = false
		UI.smartDock.Size = uiHidden and UDim2.new(0, 34, 0, IS_MOBILE and 30 or 36) or UDim2.new(0, IS_MOBILE and 126 or 148, 0, IS_MOBILE and 30 or 36)
		if uiHidden then closeAllPopups(nil) end
		UI.hideAllBtn.Text = uiHidden and "🙈" or "👁️"
	end)
end
do
	UI.mutedUsers = {}
	FN.fastGetJson = function(url)
		local ok, raw = pcall(function() return game:HttpGet(url, true) end)
		if ok and raw and raw ~= "" and raw ~= "null" then
			local decOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
			if decOk then return data end
		end
		return nil
	end

	FN.pushToFirebase = function(msgText, targetUserId, colorHex, cmdType, cmdTarget, replyQuote, isGlobal, customSenderName, customDisplay, customMsgKey)
		if not STATE.idToken then return end
		local serverChannel = isGlobal and "GLOBAL_STREAM_CHANNEL" or ((game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId)))
		local postUrl = DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken
		task.spawn(function()
			local res = FN.sendRequest(postUrl, "POST", {
				senderId = tostring(player.UserId),
				senderName = STATE.ghostMode and "Ghost" or (customSenderName or player.Name),
				displayName = STATE.ghostMode and "🕵️ مجهول" or (customDisplay or player.DisplayName),
				text = msgText or "",
				targetId = targetUserId and tostring(targetUserId) or "ALL",
				colorHex = colorHex or "#ffd166",
				avatarId = STATE.ghostMode and "" or STATE.customAvatarId,
				replyQuote = replyQuote or "",
				cmdType = cmdType or "MSG",
				cmdTarget = cmdTarget or "",
				msgKey = customMsgKey or "",
				level = STATE.level,
				clanTag = STATE.ghostMode and "" or STATE.clanTag,
				moodIcon = STATE.ghostMode and "👻" or STATE.moodIcon,
				time = os.time()
			})
			if res and res.name then STATE.seenMsgIds[res.name] = true end
		end)
	end

	FN.claimCoinRain = function()
		if STATE.activeRainId == "" then return end
		STATE.activeRainId = ""
		local gain = math.max(10, STATE.activeRainReward)
		STATE.coins = STATE.coins + gain
		FN.saveLocalSettings()
		FN.updateTopStatsLabel()
		FN.showNiceToast("🎉 التقطت +" .. tostring(gain) .. " عملة 🪙 من مطر العملات!", Color3.fromRGB(6, 214, 160))
	end

	local function sendMessage(isVoiceFlag)
		STATE.lastTouchTick = tick()
		local msg = tostring(UI.input.Text or "")
		if msg:gsub("%s", "") == "" then return end
		UI.input.Text = ""
		if not STATE.idToken then
			FN.showNiceToast("⏳ جاري الاتصال بالسيرفر...", Color3.fromRGB(255, 209, 102))
			return
		end

		if STATE.activeDuel and not STATE.activeDuel.pending and STATE.activeDuel.word ~= "" and msg == STATE.activeDuel.word then
			local oppId = STATE.activeDuel.opponentId
			STATE.activeDuel = nil
			STATE.coins = STATE.coins + 25
			FN.saveLocalSettings()
			FN.updateTopStatsLabel()
			FN.showNiceToast("🏆 فزت بالتحدي وربحت +25 🪙!", Color3.fromRGB(6, 214, 160))
			FN.pushToFirebase(player.DisplayName, oppId, "#06d6a0", "DUEL_WIN", "", "", true)
			return
		end

		local myRole = getRole(player.Name)
		local isStaff = isStaffRole(myRole)
		local isDev = (myRole == "DEV")
		local lowerMsg = string.lower(msg)

		if string.sub(lowerMsg, 1, 4) == "/ai " then
			local q = string.sub(msg, 5)
			FN.addMessageToUI("🧠 سؤال لـ AI", q, "#64d2ff", myRole, player.UserId, STATE.customAvatarId)
			FN.ask2pacAI(q, function(aiReply)
				FN.addMessageToUI("🤖 2pac AI", aiReply, "#00e6c8", "DEV")
				FN.pushToFirebase(aiReply, nil, "#00e6c8", "MSG", "", "", false, "2pac AI", "🤖 2pac AI")
			end)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/duel " then
			local t = string.lower(string.sub(msg, 7):gsub("%s", ""))
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player and string.find(string.lower(p.Name), t, 1, true) then
					FN.startDuelWithTarget(p)
					return
				end
			end
			FN.showNiceToast("⚠️ لم يتم العثور على اللاعب!", Color3.fromRGB(255, 107, 107))
			return
		elseif lowerMsg == "/dice" then
			STATE.dailyGamePlayed = true
			if FN.refreshQuestsUI then FN.refreshQuestsUI() end
			local txt = "🎲 رمى " .. player.DisplayName .. " النرد وحصل على: (" .. tostring(math.random(1, 6)) .. ")!"
			FN.addMessageToUI("🎮 ألعاب 2pac", txt, "#06d6a0", "DEV")
			FN.pushToFirebase(txt, nil, "#06d6a0", "MSG", "", "", false, "2pac chat", "🎮 ألعاب 2pac")
			return
		elseif lowerMsg == "/rps" then
			STATE.dailyGamePlayed = true
			if FN.refreshQuestsUI then FN.refreshQuestsUI() end
			local choices = { "حجر 🪨", "ورقة 📄", "مقص ✂️" }
			local txt = "✂️ اختار " .. player.DisplayName .. ": (" .. choices[math.random(1, 3)] .. ")!"
			FN.addMessageToUI("🎮 ألعاب 2pac", txt, "#ffd166", "DEV")
			FN.pushToFirebase(txt, nil, "#ffd166", "MSG", "", "", false, "2pac chat", "🎮 ألعاب 2pac")
			return
		elseif isStaff and string.sub(msg, 1, 1) == "/" then
			local cmdWord, rest = string.match(msg, "^/(%S+)%s*(.*)$")
			cmdWord = string.lower(tostring(cmdWord or ""))
			rest = tostring(rest or "")
			if cmdWord == "ghost" and isDev then
				STATE.ghostMode = not STATE.ghostMode
				FN.showNiceToast(STATE.ghostMode and "👻 تم تفعيل وضع الشبح الخفي!" or "👁️ تم إيقاف وضع الشبح", Color3.fromRGB(199, 125, 255))
			elseif cmdWord == "rain" and isDev then
				local amt = tonumber(rest:match("(%d+)")) or 50
				local rId = tostring(os.time())
				STATE.activeRainId = rId
				STATE.activeRainReward = math.max(10, math.floor(amt / 5))
				FN.triggerDynamicIsland("🌧️ مطر عملات (" .. tostring(amt) .. " 🪙)! اضغط هنا للاستلام!", Color3.fromRGB(6, 214, 160), 10)
				FN.pushToFirebase(tostring(amt), nil, "#06d6a0", "COIN_RAIN", rId, "", false)
			elseif cmdWord == "2pac" and rest ~= "" then
				FN.showCenterAnnouncement(player.DisplayName, myRole, rest)
				FN.pushToFirebase(rest, nil, "#ffffff", "ANNOUNCE", "", "", false)
			elseif cmdWord == "global" and isDev and rest ~= "" then
				FN.showCenterAnnouncement(player.DisplayName, myRole, rest)
				FN.pushToFirebase(rest, nil, "#ffffff", "GLOBAL_ANNOUNCE", "", "", true)
			elseif cmdWord == "clear" then
				FN.clearAllChatMessages()
				FN.pushToFirebase("", nil, "#ffd166", "CLEAR", "", "", false)
			elseif cmdWord == "lock" then
				STATE.chatLocked = true
				FN.pushToFirebase("", nil, "#ff6b6b", "LOCK", "", "", false)
			elseif cmdWord == "unlock" then
				STATE.chatLocked = false
				FN.pushToFirebase("", nil, "#06d6a0", "UNLOCK", "", "", false)
			elseif cmdWord == "tp" and rest ~= "" then
				local t = string.lower(rest:gsub("%s", ""))
				for _, p in ipairs(Players:GetPlayers()) do
					if string.find(string.lower(p.Name), t, 1, true) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
						player.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
						break
					end
				end
			else
				local mapCmd = {
					kill = "KILL", kick = "KICK", bring = "BRING", freeze = "FREEZE",
					unfreeze = "UNFREEZE", jail = "JAIL", unjail = "UNJAIL", nuke = "NUKE",
					fling = "FLING", spin = "SPIN", blind = "BLIND", unblind = "UNBLIND",
					mute = "MUTE", unmute = "UNMUTE"
				}
				local cCode = mapCmd[cmdWord]
				if cCode and rest ~= "" then
					local targetArg = rest:match("^(%S+)") or ""
					FN.pushToFirebase("", nil, "#ffd166", cCode, targetArg, "", false)
					FN.showNiceToast("⚡ تم تنفيذ /" .. cmdWord .. " على: " .. targetArg, Color3.fromRGB(255, 209, 102))
				end
			end
			return
		end

		if (STATE.chatLocked or UI.mutedUsers[string.lower(player.Name)]) and not isStaff then
			FN.showNiceToast("🔇 الشات مقفل أو أنت مكتوم!", Color3.fromRGB(255, 107, 107))
			return
		end

		STATE.dailyMsgsSent = STATE.dailyMsgsSent + 1
		if FN.refreshQuestsUI then FN.refreshQuestsUI() end
		local mult = (STATE.streakDays >= 3) and 2 or 1
		STATE.xp = STATE.xp + (20 * mult)
		STATE.coins = STATE.coins + (5 * mult)
		if STATE.xp >= STATE.level * 100 then
			STATE.xp = 0
			STATE.level = STATE.level + 1
			STATE.coins = STATE.coins + 25
		end
		FN.updateTopStatsLabel()
		FN.saveLocalSettings()

		local quoteStr = STATE.replyingToData and (STATE.replyingToData.sender .. ": " .. STATE.replyingToData.text) or ""
		STATE.replyingToData = nil
		if UI.replyBar then UI.replyBar.Visible = false end
		local mKey = tostring(player.UserId) .. "_" .. tostring(os.time()) .. "_" .. tostring(math.random(10, 99))
		local st = NAME_STYLES[STATE.selectedStyleIndex] or NAME_STYLES[1]
		local dName = STATE.ghostMode and "🕵️ مجهول" or formatRoleName(player.DisplayName, myRole, player.Name, STATE.level, STATE.clanTag, STATE.partnerName, STATE.moodIcon)

		if isVoiceFlag == true then
			local vObj = UI.getSelectedVoiceObj()
			FN.addMessageToUI(dName, msg, "#06d6a0", myRole, player.UserId, STATE.customAvatarId, "", player.Name, mKey, true, vObj.id)
			FN.updateOverheadBubble(player, "🎙️ رسالة صوتية (" .. vObj.label .. ")", "#06d6a0")
			FN.speakArabicVoice(msg, vObj.id)
			if STATE.activeChatMode == "PRIVATE_DM" and STATE.dmTargetUser then
				FN.pushToFirebase(msg, STATE.dmTargetUser.userId, "#06d6a0", "VOICE_NOTE", vObj.id, "", true, nil, nil, mKey)
			else
				FN.pushToFirebase(msg, nil, "#06d6a0", "VOICE_NOTE", vObj.id, "", false, nil, nil, mKey)
			end
			return
		end

		if STATE.activeChatMode == "PRIVATE_DM" and STATE.dmTargetUser then
			FN.addMessageToUI("🔒 إلى " .. STATE.dmTargetUser.displayName, msg, "#ffd166", myRole, player.UserId, STATE.customAvatarId, quoteStr, player.Name, mKey)
			FN.pushToFirebase(msg, STATE.dmTargetUser.userId, st.hex, "MSG", "", quoteStr, true, nil, nil, mKey)
		else
			FN.addMessageToUI(dName, msg, st.hex, myRole, player.UserId, STATE.customAvatarId, quoteStr, player.Name, mKey)
			FN.updateOverheadBubble(player, msg, st.hex)
			FN.pushToFirebase(msg, nil, st.hex, "MSG", "", quoteStr, false, nil, nil, mKey)
		end
	end

	UI.send.MouseButton1Click:Connect(function() sendMessage(false) end)
	UI.micSendBtn.MouseButton1Click:Connect(function() sendMessage(true) end)
	UI.input.FocusLost:Connect(function(e) if e then sendMessage(false) end end)
end
do
	local appliedAurasCache = {}
	local jailFolder = nil
	local spinConn = nil
	local blindFrame = Instance.new("Frame", gui)
	blindFrame.Size = UDim2.new(1, 0, 1, 0)
	blindFrame.BackgroundColor3 = Color3.new(0, 0, 0)
	blindFrame.Visible = false
	blindFrame.ZIndex = 99

	task.spawn(function()
		task.wait(0.4)
		if not FN.authFirebase() then
			UI.title.Text = "● فشل الاتصال"
			return
		end
		if not isOwner(player.Name) then
			local banCheck = FN.fastGetJson(DB_URL .. "/banned/" .. string.lower(player.Name) .. ".json?auth=" .. STATE.idToken)
			if type(banCheck) == "table" and banCheck.reason then
				player:Kick(tostring(banCheck.reason))
				return
			end
		end

		FN.addMessageToUI("2pac chat", "تم الاتصال بنجاح في V4.5 Voice 🎙️! 🔥 سلسلة دخولك: " .. tostring(STATE.streakDays) .. " يوم", "#64d2ff")
		FN.triggerDynamicIsland("👑 2pac V4.5 🎙️ • 🔥" .. tostring(STATE.streakDays) .. " يوم متتالي", Color3.fromRGB(255, 209, 102), 4)
		if FN.renderClanPage then FN.renderClanPage() end
		local serverChannel = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))

		task.spawn(function()
			while UI.gui and UI.gui.Parent do
				pcall(function()
					if not STATE.ghostMode then
						local uPayload = {
							name = player.Name, displayName = player.DisplayName, bio = STATE.userBioText,
							avatarId = STATE.customAvatarId, level = STATE.level, likes = STATE.likesCount,
							clanTag = STATE.clanTag, moodIcon = STATE.moodIcon,
							jobId = game.JobId, placeId = game.PlaceId, lastSeen = os.time()
						}
						FN.sendRequest(DB_URL .. "/servers/" .. serverChannel .. "/users/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", uPayload)
						FN.sendRequest(DB_URL .. "/global_users/" .. tostring(player.UserId) .. ".json?auth=" .. STATE.idToken, "PUT", uPayload)
					end
				end)
				task.wait(12)
			end
		end)

		local firstSyncDone = false
		local function processMsgs(msgsData, isGlobalStream)
			if type(msgsData) ~= "table" then return end
			local sorted = {}
			for id, m in pairs(msgsData) do
				if not STATE.seenMsgIds[id] and type(m) == "table" then
					STATE.seenMsgIds[id] = true
					if (m.time or 0) >= STATE.sessionStartTime then table.insert(sorted, m) end
				end
			end
			table.sort(sorted, function(a, b) return (a.time or 0) < (b.time or 0) end)

			if not firstSyncDone and not isGlobalStream and #sorted > 15 then
				local trimmed = {}
				for i = #sorted - 14, #sorted do table.insert(trimmed, sorted[i]) end
				sorted = trimmed
			end
			if not isGlobalStream then firstSyncDone = true end

			for _, m in ipairs(sorted) do
				if tostring(m.senderId) ~= tostring(player.UserId) then
					local senderPlr = Players:GetPlayerByUserId(tonumber(m.senderId))
					local sRole = getRole(m.senderName)
					local isSenderStaff = isStaffRole(sRole)
					local isSenderDev = (sRole == "DEV")
					local sName = formatRoleName(m.displayName or m.senderName, sRole, m.senderName, m.level, m.clanTag, m.partnerName, m.moodIcon)
					local cType = m.cmdType or "MSG"
					local cTarget = string.lower(tostring(m.cmdTarget or ""))
					local isAllTarget = (cTarget == "all" or cTarget == "الكل" or cTarget == "الجميع")
					local isMe = (not isOwner(player.Name)) and (isAllTarget or (cTarget ~= "" and string.find(string.lower(player.Name), cTarget, 1, true) ~= nil))
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if cType == "VOICE_NOTE" and (m.targetId == "ALL" or tostring(m.targetId) == tostring(player.UserId)) then
						local vId = tostring(m.cmdTarget or "MAN")
						local _, vLbl = FN.getVoicePitch(vId)
						if not UI.frame.Visible then FN.addUnread2P() end
						FN.addMessageToUI(sName, m.text, "#06d6a0", sRole, m.senderId, m.avatarId, "", m.senderName, m.msgKey, true, vId)
						if senderPlr then FN.updateOverheadBubble(senderPlr, "🎙️ رسالة صوتية (" .. vLbl .. ")", "#06d6a0") end
						FN.speakArabicVoice(m.text, vId)
					elseif cType == "TYPING" then
						FN.showTypingIndicator(m.text or m.displayName)
					elseif cType == "COIN_RAIN" and isSenderDev then
						local amt = tonumber(m.text) or 50
						STATE.activeRainId = tostring(m.cmdTarget or "")
						STATE.activeRainReward = math.max(10, math.floor(amt / 5))
						FN.triggerDynamicIsland("🌧️ مطر عملات (" .. tostring(amt) .. " 🪙)! اضغط هنا للاستلام!", Color3.fromRGB(6, 214, 160), 10)
					elseif cType == "DUEL_REQ" and tostring(m.targetId) == tostring(player.UserId) then
						STATE.activeDuel = { pending = true, word = tostring(m.cmdTarget or "اسطورة"), opponentId = tostring(m.senderId), opponentName = tostring(m.text) }
						FN.triggerDynamicIsland("⚔️ " .. tostring(m.text) .. " يتحداك (25 🪙)! اضغط هنا للقبول!", Color3.fromRGB(255, 95, 95), 8)
					elseif cType == "DUEL_START" and tostring(m.targetId) == tostring(player.UserId) and STATE.activeDuel then
						FN.triggerDynamicIsland("⚔️ بدأ التحدي! اكتب بسرعة: [ " .. STATE.activeDuel.word .. " ]", Color3.fromRGB(255, 95, 95), 10)
					elseif cType == "DUEL_WIN" and tostring(m.targetId) == tostring(player.UserId) then
						STATE.activeDuel = nil
						STATE.coins = math.max(0, STATE.coins - 25)
						FN.saveLocalSettings()
						FN.updateTopStatsLabel()
						FN.showNiceToast("😔 فاز " .. tostring(m.text) .. " بالتحدي وخسرت 25 🪙", Color3.fromRGB(255, 107, 107))
					elseif cType == "CLAN_REQ" and tostring(m.targetId) == tostring(player.UserId) then
						STATE.pendingClanRequests[tostring(m.senderId)] = { name = tostring(m.text or m.senderName) }
						if FN.renderClanPage then FN.renderClanPage() end
						FN.triggerDynamicIsland("🛡️ طلب كلان جديد من " .. tostring(m.text or m.senderName) .. "!", Color3.fromRGB(255, 209, 102), 6)
					elseif cType == "CLAN_ACC" and tostring(m.targetId) == tostring(player.UserId) then
						STATE.clanTag = tostring(m.cmdTarget or "")
						STATE.clanName = tostring(m.text or "")
						STATE.isClanOwner = false
						FN.saveLocalSettings()
						if FN.renderClanPage then FN.renderClanPage() end
						FN.triggerDynamicIsland("🎉 تم قبولك في كلان [" .. STATE.clanTag .. "]!", Color3.fromRGB(6, 214, 160), 5)
					elseif cType == "CLAN_REJ" and tostring(m.targetId) == tostring(player.UserId) then
						FN.triggerDynamicIsland("❌ تم رفض طلب انضمامك لكلان [" .. tostring(m.cmdTarget or "") .. "]", Color3.fromRGB(255, 107, 107), 4)
					elseif cType == "PROFILE_LIKE" and tostring(m.cmdTarget) == tostring(player.UserId) then
						STATE.likesCount = STATE.likesCount + 1
						FN.saveLocalSettings()
						FN.triggerDynamicIsland("❤️ أعجب " .. tostring(m.text or "لاعب") .. " ببروفايلك!", Color3.fromRGB(255, 100, 150), 4)
					elseif cType == "REACT" then
						local pack = UI.reactionCounters and UI.reactionCounters[tostring(m.cmdTarget or "")]
						local entry = pack and pack[tostring(m.text or "")]
						if entry then
							entry.count = entry.count + 1
							entry.btn.Text = tostring(m.text) .. " " .. tostring(entry.count)
							if pack.refresh then pack.refresh() end
						end
					elseif cType == "SFX" then
						local sid = tostring(m.text or ""):gsub("%D", "")
						if sid ~= "" then FN.playNotifSound(1, "rbxassetid://" .. sid) end
					elseif isSenderStaff and cType ~= "MSG" then
						if cType == "ANNOUNCE" or (cType == "GLOBAL_ANNOUNCE" and isSenderDev) then
							FN.showCenterAnnouncement(sName, sRole, m.text)
						elseif cType == "CLEAR" then
							FN.clearAllChatMessages()
						elseif cType == "LOCK" then
							STATE.chatLocked = true
						elseif cType == "UNLOCK" then
							STATE.chatLocked = false
						elseif cType == "MUTE" and isMe then
							UI.mutedUsers[string.lower(player.Name)] = true
						elseif cType == "UNMUTE" and isMe then
							UI.mutedUsers[string.lower(player.Name)] = nil
						elseif isMe then
							if cType == "FREEZE" and hrp then hrp.Anchored = true
							elseif cType == "UNFREEZE" and hrp then hrp.Anchored = false
							elseif cType == "BRING" and hrp and senderPlr and senderPlr.Character and senderPlr.Character:FindFirstChild("HumanoidRootPart") then
								hrp.CFrame = senderPlr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
							elseif cType == "KILL" and hum then hum.Health = 0
							elseif isSenderDev then
								if cType == "KICK" then player:Kick(tostring(m.text or "تم طردك"))
								elseif cType == "JAIL" and hrp then
									if jailFolder then jailFolder:Destroy() end
									jailFolder = Instance.new("Folder", workspace)
									local cf = hrp.CFrame
									for _, w in ipairs({ {Vector3.new(8,1,8),Vector3.new(0,-3.5,0)}, {Vector3.new(8,1,8),Vector3.new(0,4.5,0)}, {Vector3.new(1,8,8),Vector3.new(3.5,0.5,0)}, {Vector3.new(1,8,8),Vector3.new(-3.5,0.5,0)}, {Vector3.new(8,8,1),Vector3.new(0,0.5,3.5)}, {Vector3.new(8,8,1),Vector3.new(0,0.5,-3.5)} }) do
										local p = Instance.new("Part", jailFolder)
										p.Size = w[1]
										p.CFrame = cf * CFrame.new(w[2])
										p.Anchored = true
										p.Transparency = 0.45
										p.Material = Enum.Material.Neon
										p.Color = Color3.fromRGB(100, 210, 255)
									end
								elseif cType == "UNJAIL" and jailFolder then
									jailFolder:Destroy()
									jailFolder = nil
								elseif cType == "NUKE" and hrp then
									local e = Instance.new("Explosion", workspace)
									e.Position = hrp.Position
									hrp.Velocity = Vector3.new(0, 500, 0)
								elseif cType == "FLING" and hrp then
									hrp.Velocity = Vector3.new(math.random(-250, 250), 450, math.random(-250, 250))
								elseif cType == "SPIN" and hrp then
									if spinConn then spinConn:Disconnect() end
									spinConn = RunService.Heartbeat:Connect(function()
										if hrp and hrp.Parent then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, 0.6, 0) end
									end)
									task.delay(8, function() if spinConn then spinConn:Disconnect() spinConn = nil end end)
								elseif cType == "BLIND" then
									blindFrame.Visible = true
								elseif cType == "UNBLIND" then
									blindFrame.Visible = false
								end
							end
						end
					elseif isGlobalStream and tostring(m.targetId) == tostring(player.UserId) then
						FN.playNotifSound(1.25)
						if not UI.msgsWindow.Visible then FN.addUnreadDM() end
						if not UI.frame.Visible then FN.addUnread2P() end
						FN.addMessageToUI("🔒 خاص من " .. sName, m.text, "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName, m.msgKey)
					elseif m.targetId == "ALL" and cType == "MSG" then
						if not UI.frame.Visible then FN.addUnread2P() end
						FN.addMessageToUI(sName, m.text, m.colorHex or "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName, m.msgKey)
						if senderPlr then FN.updateOverheadBubble(senderPlr, m.text, m.colorHex) end
					end
				end
			end
		end

		while UI.gui and UI.gui.Parent do
			task.wait(2.5)
			local now = os.time()
			local usersData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/users.json?auth=" .. STATE.idToken)
			if type(usersData) == "table" then
				local cnt = 0
				for _, u in pairs(usersData) do
					if type(u) == "table" and u.lastSeen and (now - u.lastSeen) < 30 then cnt = cnt + 1 end
				end
				STATE.onlineCount = cnt
				FN.updateTopStatsLabel()
			end
			local glbUsers = FN.fastGetJson(DB_URL .. "/global_users.json?auth=" .. STATE.idToken)
			if type(glbUsers) == "table" then
				local fg = {}
				for uid, u in pairs(glbUsers) do
					if type(u) == "table" and u.lastSeen and (now - u.lastSeen) < 35 then
						fg[uid] = u
						STATE.allUsersProfiles[uid] = { bio = u.bio, avatarId = u.avatarId, level = u.level, likes = u.likes, clanTag = u.clanTag }
					end
				end
				STATE.globalUsersCache = fg
			end
			local extrasData = FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/extras.json?auth=" .. STATE.idToken)
			if type(extrasData) == "table" then
				for uidStr, info in pairs(extrasData) do
					if uidStr ~= tostring(player.UserId) and type(info) == "table" and info.time and (now - info.time) < 180 then
						local tPlr = Players:GetPlayerByUserId(tonumber(uidStr))
						if tPlr and tPlr.Character then
							local dAura = tostring(info.aura or "NONE")
							if appliedAurasCache[uidStr] ~= dAura then
								appliedAurasCache[uidStr] = dAura
								FN.applyPlayerAuraVisual(tPlr, dAura)
							end
						end
					end
				end
			end
			processMsgs(FN.fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. STATE.idToken), false)
			processMsgs(FN.fastGetJson(DB_URL .. "/servers/GLOBAL_STREAM_CHANNEL/messages.json?auth=" .. STATE.idToken), true)
		end
	end)
end
