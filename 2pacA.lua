local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local OWNER_USERNAME = "malk_55117"
local KING_USERNAME = "hussen_1435hh"
local QUEEN_USERNAME = "Haya123ooh"

local DEVS = { ["malk_55117"] = true, ["IV_SEE"] = true, ["Fatima_093377"] = true }
local ADMINS = { ["Iraqi_2101"] = true, ["omar728555"] = true }
local tempAdmins = {}
local tempDevs = {}
local customChatTags = {}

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

local function formatRoleName(dName, r, rawUser)
	local b = dName
	if r == "DEV" then
		b = dName .. " (المطور)"
	elseif r == "KING" then
		b = dName .. " (King)"
	elseif r == "QUEEN" then
		b = dName .. " (Queen)"
	elseif r == "ADMIN" then
		b = dName .. " (أدمن)"
	end
	local tag = rawUser and customChatTags[string.lower(tostring(rawUser))]
	if tag and tag ~= "" then
		return "[" .. tag .. "] " .. b
	end
	return b
end

local API_KEY = "AIzaSyB0Wk7_VlCprRYRdjq37mS6v8v6R-SkDfM"
local DB_URL = "https://" .. "pac-chat-6822a-default-rtdb" .. ".firebaseio.com"
local AUTH_HOST = "identitytoolkit" .. "." .. "googleapis" .. "." .. "com"

local idToken = nil
local dmTargetUser = nil
local rpRemote = nil
local colorRemote = nil
local sessionStartTime = os.time() - 5
local seenMsgIds = {}
local activeUsersCache = {}
local globalUsersCache = {}
local recentDMs = {}
local announcedJoins = {}
local allUsersProfiles = {}
local bubbleTimers = {}

local selectedStyleIndex = 1
local selectedThemeIndex = 1
local slowModeSeconds = 1.5
local lastPublicMsgTick = 0
local chatLocked = false
local myChatFrozen = false
local espEnabled = true
local replyingToData = nil
local customAvatarId = ""
local userBioText = "2pac chat user ✨"
local activeChatMode = "SERVER_PUBLIC"

local NAME_STYLES = {
	{ name = "ذهبي ملكي", hex = "#ffd166", color = Color3.fromRGB(255, 209, 102) },
	{ name = "سماوي نيون", hex = "#64d2ff", color = Color3.fromRGB(100, 210, 255) },
	{ name = "أحمر ياقوتي", hex = "#ff4d6d", color = Color3.fromRGB(255, 77, 109) },
	{ name = "أخضر زمردي", hex = "#06d6a0", color = Color3.fromRGB(6, 214, 160) },
	{ name = "بنفسجي نيون", hex = "#c77dff", color = Color3.fromRGB(199, 125, 255) }
}

local THEMES = {
	{ name = "داكن فخم", bg = Color3.fromRGB(14, 15, 22), head = Color3.fromRGB(22, 24, 34), stroke = Color3.fromRGB(100, 210, 255) },
	{ name = "ذهبي ملكي", bg = Color3.fromRGB(22, 18, 13), head = Color3.fromRGB(34, 28, 19), stroke = Color3.fromRGB(255, 215, 0) }
}

local SETTINGS_FILE = "2pac_chat_settings.json"
local function saveLocalSettings()
	if writefile then
		pcall(function()
			writefile(SETTINGS_FILE, HttpService:JSONEncode({
				style = selectedStyleIndex,
				theme = selectedThemeIndex,
				bio = userBioText,
				avatar = customAvatarId
			}))
		end)
	end
end

if isfile and readfile and isfile(SETTINGS_FILE) then
	pcall(function()
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if type(d) == "table" then
			local sIdx = tonumber(d.style) or 1
			local tIdx = tonumber(d.theme) or 1
			selectedStyleIndex = NAME_STYLES[sIdx] and sIdx or 1
			selectedThemeIndex = THEMES[tIdx] and tIdx or 1
			userBioText = tostring(d.bio or userBioText)
			customAvatarId = tostring(d.avatar or "")
		end
	end)
end

local requestFunc = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
local function sendRequest(url, method, bodyTable)
	if not requestFunc then return nil end
	local bodyStr = bodyTable and HttpService:JSONEncode(bodyTable) or "{}"
	local ok, res = pcall(function()
		return requestFunc({
			Url = url,
			Method = method or "GET",
			Headers = { ["Content-Type"] = "application/json" },
			Body = (method == "GET") and nil or bodyStr
		})
	end)
	if ok and res and res.Body then
		local decOk, data = pcall(function() return HttpService:JSONDecode(res.Body) end)
		if decOk then return data end
	end
	return nil
end

local function authFirebase()
	local res = sendRequest("https://" .. AUTH_HOST .. "/v1/accounts:signUp?key=" .. API_KEY, "POST", { returnSecureToken = true })
	if res and res.idToken then
		idToken = res.idToken
		return true
	end
	return false
end

for _, old in ipairs(playerGui:GetChildren()) do
	if old.Name == "2PAC_CHAT_UI" or string.sub(old.Name, 1, 11) == "2PAC_BUBBLE" or string.sub(old.Name, 1, 11) == "2PAC_LOGESP" then
		old:Destroy()
	end
end

for _, v in ipairs(RS:GetDescendants()) do
	if v:IsA("RemoteEvent") then
		if v.Name == "1RPNam1eTex1t" then
			rpRemote = v
		elseif v.Name == "1RPNam1eColo1r" then
			colorRemote = v
		end
	end
end
local gui = Instance.new("ScreenGui")
gui.Name = "2PAC_CHAT_UI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local function playNotifSound(pitch, customId)
	pcall(function()
		local snd = Instance.new("Sound", gui)
		snd.SoundId = customId or "rbxassetid://6026984224"
		snd.Volume = customId and 1 or 0.5
		snd.PlaybackSpeed = pitch or 1.1
		snd:Play()
		game:GetService("Debris"):AddItem(snd, 3)
	end)
end

local function updateOverheadBubble(plr, text, isPrivate)
	if not plr then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end

	local bbName = "2PAC_BUBBLE_" .. tostring(plr.UserId)
	local bb = playerGui:FindFirstChild(bbName)
	if not bb then
		bb = Instance.new("BillboardGui", playerGui)
		bb.Name = bbName
		bb.Size = UDim2.new(0, 210, 0, 46)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 2.35, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 120

		local bg = Instance.new("Frame", bb)
		bg.Name = "BubbleFrame"
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
		bg.BackgroundTransparency = 0.08
		bg.BorderSizePixel = 0
		Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 12)

		local stroke = Instance.new("UIStroke", bg)
		stroke.Name = "BubbleStroke"
		stroke.Color = Color3.fromRGB(100, 210, 255)
		stroke.Thickness = 1.5

		local lbl = Instance.new("TextLabel", bg)
		lbl.Name = "MsgLabel"
		lbl.Size = UDim2.new(1, -14, 1, -8)
		lbl.Position = UDim2.new(0, 7, 0, 4)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 14
		lbl.TextWrapped = true
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	end

	bb.Adornee = head
	local bg = bb:FindFirstChild("BubbleFrame")
	local lbl = bg and bg:FindFirstChild("MsgLabel")
	local stroke = bg and bg:FindFirstChild("BubbleStroke")
	if lbl then
		if text == "" then
			bb.Enabled = false
		else
			bb.Enabled = true
			lbl.Text = text
			lbl.TextColor3 = isPrivate and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(255, 255, 255)
			if stroke then stroke.Color = lbl.TextColor3 end
			local timerId = (bubbleTimers[plr.UserId] or 0) + 1
			bubbleTimers[plr.UserId] = timerId
			task.delay(5.5, function()
				if bubbleTimers[plr.UserId] == timerId and bb then bb.Enabled = false end
			end)
		end
	end
end

local function attachActionRadarESP(plr, cmdSummary)
	if getRole(player.Name) ~= "DEV" or not plr or plr == player then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end

	local espName = "2PAC_LOGESP_" .. tostring(plr.UserId)
	local bb = playerGui:FindFirstChild(espName)
	if not bb then
		bb = Instance.new("BillboardGui", playerGui)
		bb.Name = espName
		bb.Size = UDim2.new(0, 220, 0, 34)
		bb.StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0)
		bb.AlwaysOnTop = true

		local bg = Instance.new("Frame", bb)
		bg.Size = UDim2.new(1, 0, 1, 0)
		bg.BackgroundColor3 = Color3.fromRGB(45, 15, 25)
		bg.BackgroundTransparency = 0.15
		Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
		local st = Instance.new("UIStroke", bg)
		st.Color = Color3.fromRGB(255, 77, 109)
		st.Thickness = 1.5

		local lbl = Instance.new("TextLabel", bg)
		lbl.Name = "Info"
		lbl.Size = UDim2.new(1, -10, 1, 0)
		lbl.Position = UDim2.new(0, 5, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.fromRGB(255, 209, 102)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 11.5
	end
	bb.Adornee = head
	bb.Enabled = espEnabled
	local lbl = bb:FindFirstChild("Frame") and bb.Frame:FindFirstChild("Info")
	if lbl then lbl.Text = "⚠️ نفذ: " .. cmdSummary end
end

local function setStealthTag()
	if game.PlaceId ~= 4924922222 then return end
	task.spawn(function()
		if rpRemote then
			pcall(function() rpRemote:FireServer("RolePlayName", "2pac chat") end)
			task.wait(0.2)
			pcall(function() rpRemote:FireServer("RolePlayBio", "Welcome " .. player.Name) end)
		end
		if colorRemote then
			pcall(function() colorRemote:FireServer("RolePlayNameColor", Color3.fromRGB(255, 255, 255)) end)
			task.wait(0.1)
			pcall(function() colorRemote:FireServer("RolePlayBioColor", Color3.fromRGB(0, 0, 0)) end)
		end
	end)
end
setStealthTag()
player.CharacterAdded:Connect(function()
	task.wait(1.2)
	setStealthTag()
end)

local announceTimer = 0
local function showCenterAnnouncement(senderLabel, roleType, msgText)
	announceTimer = announceTimer + 1
	local currentId = announceTimer
	playNotifSound(1.35)
	local oldAnn = gui:FindFirstChild("CenterAnnounceFrame")
	if oldAnn then oldAnn:Destroy() end

	local annFrame = Instance.new("Frame", gui)
	annFrame.Name = "CenterAnnounceFrame"
	annFrame.Size = UDim2.new(0, 340, 0, 62)
	annFrame.AnchorPoint = Vector2.new(0.5, 0)
	annFrame.Position = UDim2.new(0.5, 0, 0, 8)
	annFrame.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
	annFrame.BackgroundTransparency = 0.05
	annFrame.ZIndex = 35
	Instance.new("UICorner", annFrame).CornerRadius = UDim.new(0, 12)

	local stroke = Instance.new("UIStroke", annFrame)
	stroke.Thickness = 2
	stroke.Color = (roleType == "DEV" and Color3.fromRGB(255, 255, 255)) or (roleType == "KING" and Color3.fromRGB(255, 215, 0)) or (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.fromRGB(255, 209, 102)

	local topTitle = Instance.new("TextLabel", annFrame)
	topTitle.Size = UDim2.new(1, -16, 0, 20)
	topTitle.Position = UDim2.new(0, 8, 0, 4)
	topTitle.BackgroundTransparency = 1
	topTitle.Font = Enum.Font.GothamBold
	topTitle.TextSize = 12
	topTitle.TextColor3 = stroke.Color
	topTitle.Text = ((roleType == "DEV" and "⚡ إعلان المطور: ") or ((roleType == "KING" or roleType == "QUEEN") and "👑 إعلان ملكي: " or "🛡️ إعلان الإدارة: ")) .. senderLabel
	topTitle.ZIndex = 36

	local bodyTxt = Instance.new("TextLabel", annFrame)
	bodyTxt.Size = UDim2.new(1, -16, 0, 34)
	bodyTxt.Position = UDim2.new(0, 8, 0, 24)
	bodyTxt.BackgroundTransparency = 1
	bodyTxt.Font = Enum.Font.GothamBold
	bodyTxt.TextSize = 14
	bodyTxt.TextWrapped = true
	bodyTxt.TextColor3 = Color3.fromRGB(245, 245, 245)
	bodyTxt.Text = msgText
	bodyTxt.ZIndex = 36

	task.delay(7, function()
		if announceTimer == currentId and annFrame and annFrame.Parent then annFrame:Destroy() end
	end)
end
local function makeDraggable(dragHandle, targetFrame)
	local dragging = false
	local dragStart = nil
	local startPos = nil
	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then dragging = false end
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

local hideAllBtn = Instance.new("TextButton", gui)
hideAllBtn.Size = UDim2.new(0, 28, 0, 28)
hideAllBtn.Position = UDim2.new(0, 192, 0, 13)
hideAllBtn.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
hideAllBtn.Text = "👁️"
hideAllBtn.TextSize = 13
hideAllBtn.ZIndex = 15
Instance.new("UICorner", hideAllBtn).CornerRadius = UDim.new(1, 0)
Instance.new("UIStroke", hideAllBtn).Color = Color3.fromRGB(255, 209, 102)

local toggle = Instance.new("TextButton", gui)
toggle.Size = UDim2.new(0, 32, 0, 32)
toggle.Position = UDim2.new(0, 224, 0, 11)
toggle.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
toggle.Text = "2P"
toggle.TextColor3 = Color3.fromRGB(100, 210, 255)
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 13
toggle.AutoButtonColor = false
toggle.ZIndex = 15
Instance.new("UICorner", toggle).CornerRadius = UDim.new(1, 0)
local toggleStroke = Instance.new("UIStroke", toggle)
toggleStroke.Color = Color3.fromRGB(100, 210, 255)
toggleStroke.Thickness = 2

local menuCircleBtn = Instance.new("TextButton", gui)
menuCircleBtn.Size = UDim2.new(0, 32, 0, 32)
menuCircleBtn.Position = UDim2.new(0, 260, 0, 11)
menuCircleBtn.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
menuCircleBtn.Text = "⚡"
menuCircleBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
menuCircleBtn.Font = Enum.Font.GothamBold
menuCircleBtn.TextSize = 15
menuCircleBtn.ZIndex = 16
Instance.new("UICorner", menuCircleBtn).CornerRadius = UDim.new(1, 0)
local mcStroke = Instance.new("UIStroke", menuCircleBtn)
mcStroke.Color = Color3.fromRGB(255, 209, 102)
mcStroke.Thickness = 2

local extBar = Instance.new("Frame", gui)
extBar.Position = UDim2.new(0, 298, 0, 8)
extBar.Size = UDim2.new(0, 0, 0, 38)
extBar.ClipsDescendants = true
extBar.BackgroundTransparency = 1
extBar.ZIndex = 15

local extLayout = Instance.new("UIListLayout", extBar)
extLayout.FillDirection = Enum.FillDirection.Horizontal
extLayout.Padding = UDim.new(0, 6)
extLayout.VerticalAlignment = Enum.VerticalAlignment.Center

local function makeCircleBtn(iconTxt, subTxt, col)
	local b = Instance.new("TextButton", extBar)
	b.Size = UDim2.new(0, 36, 0, 36)
	b.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
	b.Text = ""
	b.ZIndex = 16
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local s = Instance.new("UIStroke", b)
	s.Color = col
	s.Thickness = 1.6

	local ic = Instance.new("TextLabel", b)
	ic.Size = UDim2.new(1, 0, 0, 20)
	ic.Position = UDim2.new(0, 0, 0, 2)
	ic.BackgroundTransparency = 1
	ic.Text = iconTxt
	ic.TextSize = 13
	ic.ZIndex = 17

	local lb = Instance.new("TextLabel", b)
	lb.Size = UDim2.new(1, 0, 0, 12)
	lb.Position = UDim2.new(0, 0, 0, 21)
	lb.BackgroundTransparency = 1
	lb.Text = subTxt
	lb.TextColor3 = col
	lb.Font = Enum.Font.GothamBold
	lb.TextSize = 8.5
	lb.ZIndex = 17
	return b, s
end

local extMsgsBtn = makeCircleBtn("📩", "رسائل", Color3.fromRGB(255, 209, 102))
local extGlobalBtn = makeCircleBtn("🌍", "عالمي", Color3.fromRGB(6, 214, 160))
local extAvatarBtn = makeCircleBtn("👤", "حسابي", Color3.fromRGB(100, 210, 255))
local extStyleBtn, extStyleStroke = makeCircleBtn("🎨", "لون", Color3.fromRGB(199, 125, 255))
local extCmdsBtn = makeCircleBtn("📓", "أوامر", Color3.fromRGB(255, 110, 180))
local extAurasBtn = makeCircleBtn("✨", "هالات", Color3.fromRGB(255, 130, 200))
local extMusicBtn = makeCircleBtn("🎵", "أغاني", Color3.fromRGB(0, 210, 180))
local extAboutBtn = makeCircleBtn("👑", "عنا", Color3.fromRGB(255, 215, 0))

local circlesOpen = false
menuCircleBtn.MouseButton1Click:Connect(function()
	circlesOpen = not circlesOpen
	menuCircleBtn.Text = circlesOpen and "✕" or "⚡"
	TweenService:Create(extBar, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = circlesOpen and UDim2.new(0, 345, 0, 38) or UDim2.new(0, 0, 0, 38)
	}):Play()
end)

local curTheme = THEMES[selectedThemeIndex] or THEMES[1]
local frame = Instance.new("Frame", gui)
frame.Size = UDim2.new(0, 345, 0, 235)
frame.Position = UDim2.new(0, 10, 0, 68)
frame.BackgroundColor3 = curTheme.bg
frame.BackgroundTransparency = 0.14
frame.BorderSizePixel = 0
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)

local frameStroke = Instance.new("UIStroke", frame)
frameStroke.Color = curTheme.stroke
frameStroke.Transparency = 0.3
frameStroke.Thickness = 1.6

local header = Instance.new("Frame", frame)
header.Size = UDim2.new(1, 0, 0, 36)
header.BackgroundColor3 = curTheme.head
header.BackgroundTransparency = 0.15
header.BorderSizePixel = 0
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local title = Instance.new("TextLabel", header)
title.Size = UDim2.new(0, 160, 0, 18)
title.Position = UDim2.new(0, 12, 0, 2)
title.BackgroundTransparency = 1
title.Text = "● 2pac (1)"
title.TextColor3 = Color3.fromRGB(255, 209, 102)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left

local creditLbl = Instance.new("TextLabel", header)
creditLbl.Size = UDim2.new(0, 160, 0, 13)
creditLbl.Position = UDim2.new(0, 14, 0, 20)
creditLbl.BackgroundTransparency = 1
creditLbl.Text = "by malk_55117"
creditLbl.TextColor3 = Color3.fromRGB(165, 175, 195)
creditLbl.Font = Enum.Font.GothamBold
creditLbl.TextSize = 10
creditLbl.TextXAlignment = Enum.TextXAlignment.Left

local roomBtn = Instance.new("TextButton", header)
roomBtn.Size = UDim2.new(0, 92, 0, 22)
roomBtn.Position = UDim2.new(1, -100, 0.5, -11)
roomBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
roomBtn.Text = "🌐 عام"
roomBtn.TextColor3 = Color3.fromRGB(100, 210, 255)
roomBtn.Font = Enum.Font.GothamBold
roomBtn.TextSize = 11
Instance.new("UICorner", roomBtn).CornerRadius = UDim.new(0, 6)
local roomStroke = Instance.new("UIStroke", roomBtn)
roomStroke.Color = Color3.fromRGB(100, 210, 255)
roomStroke.Thickness = 1

makeDraggable(header, frame)

local resizeHandle = Instance.new("TextButton", frame)
resizeHandle.Size = UDim2.new(0, 18, 0, 18)
resizeHandle.Position = UDim2.new(1, -18, 1, -18)
resizeHandle.BackgroundColor3 = Color3.fromRGB(35, 42, 56)
resizeHandle.BackgroundTransparency = 0.3
resizeHandle.Text = "◢"
resizeHandle.TextColor3 = Color3.fromRGB(255, 209, 102)
resizeHandle.Font = Enum.Font.GothamBold
resizeHandle.TextSize = 11
resizeHandle.ZIndex = 10
Instance.new("UICorner", resizeHandle).CornerRadius = UDim.new(0, 5)

local resizing = false
local resStart = nil
local startSize = nil
resizeHandle.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		resizing = true
		resStart = input.Position
		startSize = frame.Size
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then resizing = false end
		end)
	end
end)
UIS.InputChanged:Connect(function(input)
	if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - resStart
		frame.Size = UDim2.new(0, math.clamp(startSize.X.Offset + delta.X, 250, 620), 0, math.clamp(startSize.Y.Offset + delta.Y, 175, 450))
	end
end)
local msgsWindow = Instance.new("Frame", gui)
msgsWindow.Size = UDim2.new(0, 310, 0, 285)
msgsWindow.Position = UDim2.new(0, 345, 0, 68)
msgsWindow.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
msgsWindow.Visible = false
msgsWindow.ZIndex = 15
Instance.new("UICorner", msgsWindow).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", msgsWindow).Color = Color3.fromRGB(140, 90, 220)

local mwHeader = Instance.new("Frame", msgsWindow)
mwHeader.Size = UDim2.new(1, 0, 0, 32)
mwHeader.BackgroundTransparency = 1
mwHeader.ZIndex = 16
makeDraggable(mwHeader, msgsWindow)

local mwTitle = Instance.new("TextLabel", mwHeader)
mwTitle.Size = UDim2.new(0, 110, 1, 0)
mwTitle.Position = UDim2.new(0, 12, 0, 0)
mwTitle.BackgroundTransparency = 1
mwTitle.Text = "الرسائل"
mwTitle.TextColor3 = Color3.new(1, 1, 1)
mwTitle.Font = Enum.Font.GothamBold
mwTitle.TextSize = 13
mwTitle.TextXAlignment = Enum.TextXAlignment.Left
mwTitle.ZIndex = 17

local mwCloseBtn = Instance.new("TextButton", mwHeader)
mwCloseBtn.Size = UDim2.new(0, 24, 0, 24)
mwCloseBtn.Position = UDim2.new(1, -30, 0.5, -12)
mwCloseBtn.BackgroundTransparency = 1
mwCloseBtn.Text = "✕"
mwCloseBtn.TextColor3 = Color3.fromRGB(255, 107, 107)
mwCloseBtn.Font = Enum.Font.GothamBold
mwCloseBtn.TextSize = 13
mwCloseBtn.ZIndex = 17
mwCloseBtn.MouseButton1Click:Connect(function()
	msgsWindow.Visible = false
end)

local tabsRow = Instance.new("Frame", msgsWindow)
tabsRow.Position = UDim2.new(0, 10, 0, 34)
tabsRow.Size = UDim2.new(1, -20, 0, 26)
tabsRow.BackgroundTransparency = 1
tabsRow.ZIndex = 16
local tabsLayout = Instance.new("UIListLayout", tabsRow)
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.Padding = UDim.new(0, 5)
tabsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local function makeTabBtn(txt, active)
	local b = Instance.new("TextButton", tabsRow)
	b.Size = UDim2.new(0.315, 0, 1, 0)
	b.BackgroundColor3 = active and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	b.Text = txt
	b.TextColor3 = active and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.ZIndex = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local tabChatsBtn = makeTabBtn("المحادثات", true)
local tabServerBtn = makeTabBtn("السيرفر", false)
local tabOnlineBtn = makeTabBtn("أونلاين", false)

local searchBox = Instance.new("TextBox", msgsWindow)
searchBox.Position = UDim2.new(0, 10, 0, 66)
searchBox.Size = UDim2.new(1, -20, 0, 26)
searchBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
searchBox.TextColor3 = Color3.new(1, 1, 1)
searchBox.PlaceholderText = "ابحث عن لاعب..."
searchBox.Text = ""
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 11
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ZIndex = 17
Instance.new("UICorner", searchBox).CornerRadius = UDim.new(0, 6)
Instance.new("UIPadding", searchBox).PaddingLeft = UDim.new(0, 8)

local mwList = Instance.new("ScrollingFrame", msgsWindow)
mwList.Position = UDim2.new(0, 10, 0, 98)
mwList.Size = UDim2.new(1, -20, 1, -104)
mwList.BackgroundTransparency = 1
mwList.BorderSizePixel = 0
mwList.ScrollBarThickness = 3
mwList.ScrollBarImageColor3 = Color3.fromRGB(255, 209, 102)
mwList.CanvasSize = UDim2.new(0, 0, 0, 0)
mwList.ZIndex = 16
local mwListLayout = Instance.new("UIListLayout", mwList)
mwListLayout.Padding = UDim.new(0, 5)
mwListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	mwList.CanvasSize = UDim2.new(0, 0, 0, mwListLayout.AbsoluteContentSize.Y + 8)
end)

local globalJoinWin = Instance.new("Frame", gui)
globalJoinWin.Size = UDim2.new(0, 315, 0, 240)
globalJoinWin.AnchorPoint = Vector2.new(0.5, 0.5)
globalJoinWin.Position = UDim2.new(0.5, 0, 0.55, 0)
globalJoinWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
globalJoinWin.Visible = false
globalJoinWin.ZIndex = 18
Instance.new("UICorner", globalJoinWin).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", globalJoinWin).Color = Color3.fromRGB(140, 90, 220)

local gjHeader = Instance.new("Frame", globalJoinWin)
gjHeader.Size = UDim2.new(1, 0, 0, 32)
gjHeader.BackgroundTransparency = 1
gjHeader.ZIndex = 19
makeDraggable(gjHeader, globalJoinWin)

local gjTitle = Instance.new("TextLabel", gjHeader)
gjTitle.Size = UDim2.new(0, 150, 1, 0)
gjTitle.Position = UDim2.new(0, 12, 0, 0)
gjTitle.BackgroundTransparency = 1
gjTitle.Text = "اللاعبين المتصلين"
gjTitle.TextColor3 = Color3.new(1, 1, 1)
gjTitle.Font = Enum.Font.GothamBold
gjTitle.TextSize = 13
gjTitle.TextXAlignment = Enum.TextXAlignment.Left
gjTitle.ZIndex = 20

local gjClose = Instance.new("TextButton", gjHeader)
gjClose.Size = UDim2.new(0, 24, 0, 24)
gjClose.Position = UDim2.new(1, -30, 0.5, -12)
gjClose.BackgroundTransparency = 1
gjClose.Text = "✕"
gjClose.TextColor3 = Color3.fromRGB(255, 107, 107)
gjClose.Font = Enum.Font.GothamBold
gjClose.TextSize = 13
gjClose.ZIndex = 20
gjClose.MouseButton1Click:Connect(function()
	globalJoinWin.Visible = false
end)

local gjList = Instance.new("ScrollingFrame", globalJoinWin)
gjList.Position = UDim2.new(0, 10, 0, 38)
gjList.Size = UDim2.new(1, -20, 1, -46)
gjList.BackgroundTransparency = 1
gjList.BorderSizePixel = 0
gjList.ScrollBarThickness = 3
gjList.ScrollBarImageColor3 = Color3.fromRGB(6, 214, 160)
gjList.CanvasSize = UDim2.new(0, 0, 0, 0)
gjList.ZIndex = 19
local gjListLayout = Instance.new("UIListLayout", gjList)
gjListLayout.Padding = UDim.new(0, 6)
gjListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	gjList.CanvasSize = UDim2.new(0, 0, 0, gjListLayout.AbsoluteContentSize.Y + 8)
end)

local currentMwTab = "CHATS"
local renderMessagesWindowList = nil

local function setRoomBadge(mode, labelText, col)
	activeChatMode = mode
	roomBtn.Text = labelText
	roomBtn.TextColor3 = col
	roomStroke.Color = col
end

local function showNiceToast(msgText, col)
	playNotifSound(0.95)
	local oldT = gui:FindFirstChild("NiceToastBanner")
	if oldT then oldT:Destroy() end
	local toast = Instance.new("Frame", gui)
	toast.Name = "NiceToastBanner"
	toast.Size = UDim2.new(0, 300, 0, 46)
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 74)
	toast.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	toast.ZIndex = 30
	Instance.new("UICorner", toast).CornerRadius = UDim.new(0, 10)
	local st = Instance.new("UIStroke", toast)
	st.Color = col or Color3.fromRGB(255, 209, 102)
	local lbl = Instance.new("TextLabel", toast)
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Position = UDim2.new(0, 8, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = msgText
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12.5
	lbl.TextWrapped = true
	lbl.ZIndex = 31
	task.delay(3, function()
		if toast and toast.Parent then toast:Destroy() end
	end)
end

TeleportService.TeleportInitFailed:Connect(function(plr, teleportResult, errorMessage)
	if plr == player then
		local isFull = (teleportResult == Enum.TeleportResult.GameFull) or (string.find(string.lower(tostring(errorMessage)), "full") ~= nil)
		showNiceToast(isFull and "✨ السيرفر ممتلئ حالياً!" or "⚠️ تعذر الدخول للسيرفر حالياً ✨", Color3.fromRGB(255, 209, 102))
	end
end)
local function renderGlobalJoinList()
	for _, c in ipairs(gjList:GetChildren()) do
		if c:IsA("Frame") or c:IsA("TextLabel") then c:Destroy() end
	end
	for uid, uInfo in pairs(globalUsersCache) do
		if uid ~= tostring(player.UserId) then
			local row = Instance.new("Frame", gjList)
			row.Size = UDim2.new(1, -4, 0, 34)
			row.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
			row.ZIndex = 20
			Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

			local lbl = Instance.new("TextLabel", row)
			lbl.Size = UDim2.new(1, -72, 1, 0)
			lbl.Position = UDim2.new(0, 10, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 11.5
			lbl.TextColor3 = Color3.fromRGB(235, 238, 245)
			lbl.Text = tostring(uInfo.displayName or uInfo.name) .. " (@" .. tostring(uInfo.name) .. ")"
			lbl.ZIndex = 21

			local joinBtn = Instance.new("TextButton", row)
			joinBtn.Size = UDim2.new(0, 52, 0, 24)
			joinBtn.Position = UDim2.new(1, -58, 0.5, -12)
			joinBtn.BackgroundColor3 = (uInfo.jobId == game.JobId) and Color3.fromRGB(60, 65, 80) or Color3.fromRGB(40, 165, 95)
			joinBtn.Text = (uInfo.jobId == game.JobId) and "معك" or "دخول"
			joinBtn.TextColor3 = Color3.new(1, 1, 1)
			joinBtn.Font = Enum.Font.GothamBold
			joinBtn.TextSize = 11
			joinBtn.ZIndex = 21
			Instance.new("UICorner", joinBtn).CornerRadius = UDim.new(0, 6)

			joinBtn.MouseButton1Click:Connect(function()
				if uInfo.jobId == game.JobId then
					showNiceToast("😊 هذا اللاعب معك بنفس السيرفر!", Color3.fromRGB(100, 210, 255))
					return
				end
				if uInfo.jobId and uInfo.jobId ~= "" then
					showNiceToast("🚀 جاري نقلك لسيرفر " .. tostring(uInfo.displayName or uInfo.name), Color3.fromRGB(6, 214, 160))
					pcall(function()
						TeleportService:TeleportToPlaceInstance(tonumber(uInfo.placeId) or game.PlaceId, tostring(uInfo.jobId), player)
					end)
				end
			end)
		end
	end
end

local function createPlayerCard(uInfo, subStatusText)
	local uidStr = tostring(uInfo.userId)
	local uName = tostring(uInfo.name or "Player")
	local dName = tostring(uInfo.displayName or uName)
	local pRole = getRole(uName)
	local pProf = allUsersProfiles[uidStr] or {}

	local card = Instance.new("TextButton", mwList)
	card.Size = UDim2.new(1, -4, 0, 44)
	card.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
	card.AutoButtonColor = false
	card.Text = ""
	card.ZIndex = 17
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local av = Instance.new("ImageLabel", card)
	av.Size = UDim2.new(0, 32, 0, 32)
	av.Position = UDim2.new(0, 8, 0.5, -16)
	av.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	av.Image = (pProf.avatarId and pProf.avatarId ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(pProf.avatarId) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. uidStr .. "&w=150&h=150")
	av.ZIndex = 18
	Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)

	local nameLbl = Instance.new("TextLabel", card)
	nameLbl.Size = UDim2.new(1, -105, 0, 17)
	nameLbl.Position = UDim2.new(0, 46, 0, 5)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.TextColor3 = (pRole == "KING" and Color3.fromRGB(255, 215, 0)) or (pRole == "QUEEN" and Color3.fromRGB(255, 110, 180)) or Color3.new(1, 1, 1)
	nameLbl.Text = formatRoleName(dName, pRole, uName)
	nameLbl.ZIndex = 18

	local subLbl = Instance.new("TextLabel", card)
	subLbl.Size = UDim2.new(1, -105, 0, 14)
	subLbl.Position = UDim2.new(0, 46, 0, 23)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 10
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextColor3 = Color3.fromRGB(155, 160, 175)
	subLbl.Text = subStatusText
	subLbl.ZIndex = 18

	card.MouseButton1Click:Connect(function()
		dmTargetUser = { userId = uidStr, name = uName, displayName = dName }
		recentDMs[uidStr] = { userId = uidStr, name = uName, displayName = dName, jobId = uInfo.jobId, placeId = uInfo.placeId }
		setRoomBadge("PRIVATE_DM", "🔒 " .. dName, Color3.fromRGB(255, 209, 102))
		msgsWindow.Visible = false
	end)
end

renderMessagesWindowList = function()
	for _, c in ipairs(mwList:GetChildren()) do
		if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
	end
	tabChatsBtn.BackgroundColor3 = (currentMwTab == "CHATS") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabChatsBtn.TextColor3 = (currentMwTab == "CHATS") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	tabServerBtn.BackgroundColor3 = (currentMwTab == "SERVER") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabServerBtn.TextColor3 = (currentMwTab == "SERVER") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)
	tabOnlineBtn.BackgroundColor3 = (currentMwTab == "ONLINE") and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(32, 34, 44)
	tabOnlineBtn.TextColor3 = (currentMwTab == "ONLINE") and Color3.fromRGB(20, 20, 25) or Color3.fromRGB(210, 215, 225)

	local query = string.lower(tostring(searchBox.Text or ""):gsub("%s", ""))
	if currentMwTab == "CHATS" then
		for _, info in pairs(recentDMs) do
			if query == "" or string.find(string.lower(info.name .. info.displayName), query, 1, true) then
				createPlayerCard(info, "@" .. info.name .. " • محادثة خاصة")
			end
		end
	elseif currentMwTab == "SERVER" then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and (query == "" or string.find(string.lower(p.Name .. p.DisplayName), query, 1, true)) then
				createPlayerCard({ userId = p.UserId, name = p.Name, displayName = p.DisplayName, jobId = game.JobId, placeId = game.PlaceId }, activeUsersCache[tostring(p.UserId)] and "🟢 متصل في 2pac chat" or "⚪ في السيرفر")
			end
		end
	elseif currentMwTab == "ONLINE" then
		for uid, uInfo in pairs(globalUsersCache) do
			if uid ~= tostring(player.UserId) and (query == "" or string.find(string.lower(tostring(uInfo.name) .. tostring(uInfo.displayName)), query, 1, true)) then
				createPlayerCard({ userId = uid, name = uInfo.name, displayName = uInfo.displayName, jobId = uInfo.jobId, placeId = uInfo.placeId }, (uInfo.jobId == game.JobId) and "🟢 معك في السيرفر" or "🌐 في سيرفر آخر")
			end
		end
	end
end

tabChatsBtn.MouseButton1Click:Connect(function() currentMwTab = "CHATS" renderMessagesWindowList() end)
tabServerBtn.MouseButton1Click:Connect(function() currentMwTab = "SERVER" renderMessagesWindowList() end)
tabOnlineBtn.MouseButton1Click:Connect(function() currentMwTab = "ONLINE" renderMessagesWindowList() end)
searchBox:GetPropertyChangedSignal("Text"):Connect(function() renderMessagesWindowList() end)
local profileWin = Instance.new("Frame", gui)
profileWin.Size = UDim2.new(0, 275, 0, 255)
profileWin.AnchorPoint = Vector2.new(0.5, 0.5)
profileWin.Position = UDim2.new(0.5, 0, 0.5, 0)
profileWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
profileWin.Visible = false
profileWin.ZIndex = 20
Instance.new("UICorner", profileWin).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", profileWin).Color = Color3.fromRGB(100, 210, 255)
makeDraggable(profileWin, profileWin)

local pwTitle = Instance.new("TextLabel", profileWin)
pwTitle.Size = UDim2.new(1, -36, 0, 28)
pwTitle.Position = UDim2.new(0, 12, 0, 4)
pwTitle.BackgroundTransparency = 1
pwTitle.Text = "👤 بروفايلي"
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
pwClose.MouseButton1Click:Connect(function() profileWin.Visible = false end)

local bioBox = Instance.new("TextBox", profileWin)
bioBox.Size = UDim2.new(1, -24, 0, 48)
bioBox.Position = UDim2.new(0, 12, 0, 36)
bioBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
bioBox.TextColor3 = Color3.new(1, 1, 1)
bioBox.Text = userBioText
bioBox.PlaceholderText = "اكتب نبذة عنك..."
bioBox.TextWrapped = true
bioBox.Font = Enum.Font.Gotham
bioBox.TextSize = 11.5
bioBox.ZIndex = 21
Instance.new("UICorner", bioBox).CornerRadius = UDim.new(0, 8)

local avatarBox = Instance.new("TextBox", profileWin)
avatarBox.Size = UDim2.new(1, -24, 0, 28)
avatarBox.Position = UDim2.new(0, 12, 0, 92)
avatarBox.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
avatarBox.TextColor3 = Color3.new(1, 1, 1)
avatarBox.Text = customAvatarId
avatarBox.PlaceholderText = "ID صورة رمزية (اختياري)"
avatarBox.Font = Enum.Font.Gotham
avatarBox.TextSize = 11
avatarBox.ZIndex = 21
Instance.new("UICorner", avatarBox).CornerRadius = UDim.new(0, 8)

local themeBtn = Instance.new("TextButton", profileWin)
themeBtn.Size = UDim2.new(1, -24, 0, 28)
themeBtn.Position = UDim2.new(0, 12, 0, 126)
themeBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 56)
themeBtn.Text = "🎨 الثيم: " .. ((THEMES[selectedThemeIndex] or THEMES[1]).name)
themeBtn.TextColor3 = Color3.fromRGB(255, 209, 102)
themeBtn.Font = Enum.Font.GothamBold
themeBtn.TextSize = 11.5
themeBtn.ZIndex = 21
Instance.new("UICorner", themeBtn).CornerRadius = UDim.new(0, 8)
themeBtn.MouseButton1Click:Connect(function()
	selectedThemeIndex = (selectedThemeIndex % #THEMES) + 1
	local th = THEMES[selectedThemeIndex] or THEMES[1]
	frame.BackgroundColor3 = th.bg
	header.BackgroundColor3 = th.head
	frameStroke.Color = th.stroke
	themeBtn.Text = "🎨 الثيم: " .. th.name
	saveLocalSettings()
end)

local saveProfileBtn = Instance.new("TextButton", profileWin)
saveProfileBtn.Size = UDim2.new(1, -24, 0, 30)
saveProfileBtn.Position = UDim2.new(0, 12, 0, 160)
saveProfileBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
saveProfileBtn.Text = "حفظ التعديلات"
saveProfileBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
saveProfileBtn.Font = Enum.Font.GothamBold
saveProfileBtn.TextSize = 12
saveProfileBtn.ZIndex = 21
Instance.new("UICorner", saveProfileBtn).CornerRadius = UDim.new(0, 8)
saveProfileBtn.MouseButton1Click:Connect(function()
	userBioText = bioBox.Text ~= "" and bioBox.Text or userBioText
	customAvatarId = avatarBox.Text:gsub("%D", "")
	saveLocalSettings()
	profileWin.Visible = false
	showNiceToast("✅ تم تحديث البروفايل!", Color3.fromRGB(6, 214, 160))
end)

local roleInfoLbl = Instance.new("TextLabel", profileWin)
roleInfoLbl.Size = UDim2.new(1, -24, 0, 22)
roleInfoLbl.Position = UDim2.new(0, 12, 0, 198)
roleInfoLbl.BackgroundTransparency = 1
roleInfoLbl.Text = "الرتبة: " .. getRole(player.Name)
roleInfoLbl.TextColor3 = Color3.fromRGB(255, 209, 102)
roleInfoLbl.Font = Enum.Font.GothamBold
roleInfoLbl.TextSize = 11.5
roleInfoLbl.ZIndex = 21

local userCardWin = Instance.new("Frame", gui)
userCardWin.Size = UDim2.new(0, 250, 0, 195)
userCardWin.AnchorPoint = Vector2.new(0.5, 0.5)
userCardWin.Position = UDim2.new(0.5, 0, 0.5, 0)
userCardWin.BackgroundColor3 = Color3.fromRGB(22, 23, 30)
userCardWin.Visible = false
userCardWin.ZIndex = 24
Instance.new("UICorner", userCardWin).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", userCardWin).Color = Color3.fromRGB(255, 209, 102)
makeDraggable(userCardWin, userCardWin)

local ucClose = Instance.new("TextButton", userCardWin)
ucClose.Size = UDim2.new(0, 24, 0, 24)
ucClose.Position = UDim2.new(1, -28, 0, 6)
ucClose.BackgroundTransparency = 1
ucClose.Text = "✕"
ucClose.TextColor3 = Color3.fromRGB(255, 107, 107)
ucClose.Font = Enum.Font.GothamBold
ucClose.TextSize = 13
ucClose.ZIndex = 25
ucClose.MouseButton1Click:Connect(function() userCardWin.Visible = false end)

local ucAvatar = Instance.new("ImageLabel", userCardWin)
ucAvatar.Size = UDim2.new(0, 48, 0, 48)
ucAvatar.Position = UDim2.new(0.5, -24, 0, 14)
ucAvatar.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
ucAvatar.ZIndex = 25
Instance.new("UICorner", ucAvatar).CornerRadius = UDim.new(1, 0)

local ucName = Instance.new("TextLabel", userCardWin)
ucName.Size = UDim2.new(1, -20, 0, 20)
ucName.Position = UDim2.new(0, 10, 0, 66)
ucName.BackgroundTransparency = 1
ucName.TextColor3 = Color3.new(1, 1, 1)
ucName.Font = Enum.Font.GothamBold
ucName.TextSize = 13
ucName.ZIndex = 25

local ucBio = Instance.new("TextLabel", userCardWin)
ucBio.Size = UDim2.new(1, -24, 0, 46)
ucBio.Position = UDim2.new(0, 12, 0, 90)
ucBio.BackgroundColor3 = Color3.fromRGB(30, 32, 42)
ucBio.TextColor3 = Color3.fromRGB(210, 215, 230)
ucBio.Font = Enum.Font.Gotham
ucBio.TextSize = 11
ucBio.TextWrapped = true
ucBio.ZIndex = 25
Instance.new("UICorner", ucBio).CornerRadius = UDim.new(0, 8)

local ucDmBtn = Instance.new("TextButton", userCardWin)
ucDmBtn.Size = UDim2.new(1, -24, 0, 30)
ucDmBtn.Position = UDim2.new(0, 12, 0, 148)
ucDmBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
ucDmBtn.Text = "📩 مراسلة خاصة"
ucDmBtn.TextColor3 = Color3.new(1, 1, 1)
ucDmBtn.Font = Enum.Font.GothamBold
ucDmBtn.TextSize = 12
ucDmBtn.ZIndex = 25
Instance.new("UICorner", ucDmBtn).CornerRadius = UDim.new(0, 8)

local selectedCardUser = nil
local function openUserProfileCard(uid, uName, dName, avId)
	selectedCardUser = { userId = tostring(uid), name = tostring(uName), displayName = tostring(dName) }
	ucName.Text = tostring(dName)
	local prof = allUsersProfiles[tostring(uid)]
	ucBio.Text = (prof and prof.bio and prof.bio ~= "") and prof.bio or "لا توجد نبذة"
	local finalAv = (avId and tostring(avId) ~= "") and avId or (prof and prof.avatarId)
	ucAvatar.Image = (finalAv and tostring(finalAv) ~= "") and ("rbxthumb://type=Asset&id=" .. tostring(finalAv) .. "&w=150&h=150") or ("rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150")
	userCardWin.Visible = true
end
ucDmBtn.MouseButton1Click:Connect(function()
	if selectedCardUser then
		dmTargetUser = selectedCardUser
		recentDMs[selectedCardUser.userId] = selectedCardUser
		setRoomBadge("PRIVATE_DM", "🔒 " .. selectedCardUser.displayName, Color3.fromRGB(255, 209, 102))
		userCardWin.Visible = false
	end
end)

local aboutWin = Instance.new("Frame", gui)
aboutWin.Size = UDim2.new(0, 330, 0, 360)
aboutWin.AnchorPoint = Vector2.new(0.5, 0.5)
aboutWin.Position = UDim2.new(0.5, 0, 0.5, 0)
aboutWin.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
aboutWin.Visible = false
aboutWin.ZIndex = 26
Instance.new("UICorner", aboutWin).CornerRadius = UDim.new(0, 14)
local abStroke = Instance.new("UIStroke", aboutWin)
abStroke.Thickness = 2
abStroke.Color = Color3.fromRGB(160, 100, 255)
local abGrad = Instance.new("UIGradient", abStroke)
abGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 195, 70)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(160, 90, 240)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 195, 70))
})
makeDraggable(aboutWin, aboutWin)

local abHeader = Instance.new("TextLabel", aboutWin)
abHeader.Size = UDim2.new(1, -40, 0, 26)
abHeader.Position = UDim2.new(0, 14, 0, 6)
abHeader.BackgroundTransparency = 1
abHeader.Text = "عنا"
abHeader.TextColor3 = Color3.fromRGB(220, 225, 235)
abHeader.Font = Enum.Font.GothamBold
abHeader.TextSize = 13
abHeader.TextXAlignment = Enum.TextXAlignment.Left
abHeader.ZIndex = 27

local abClose = Instance.new("TextButton", aboutWin)
abClose.Size = UDim2.new(0, 24, 0, 24)
abClose.Position = UDim2.new(1, -30, 0, 6)
abClose.BackgroundTransparency = 1
abClose.Text = "✕"
abClose.TextColor3 = Color3.fromRGB(255, 107, 107)
abClose.Font = Enum.Font.GothamBold
abClose.TextSize = 14
abClose.ZIndex = 27
abClose.MouseButton1Click:Connect(function() aboutWin.Visible = false end)

local secDevsLbl = Instance.new("TextLabel", aboutWin)
secDevsLbl.Size = UDim2.new(1, -24, 0, 22)
secDevsLbl.Position = UDim2.new(0, 12, 0, 32)
secDevsLbl.BackgroundTransparency = 1
secDevsLbl.Text = "المطورين"
secDevsLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
secDevsLbl.Font = Enum.Font.GothamBold
secDevsLbl.TextSize = 14
secDevsLbl.ZIndex = 27

local function makeDevCard(yPos, username)
	local card = Instance.new("Frame", aboutWin)
	card.Size = UDim2.new(1, -28, 0, 64)
	card.Position = UDim2.new(0, 14, 0, yPos)
	card.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	card.ZIndex = 27
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	Instance.new("UIStroke", card).Color = Color3.fromRGB(70, 75, 95)

	local av = Instance.new("ImageLabel", card)
	av.Size = UDim2.new(0, 48, 0, 48)
	av.Position = UDim2.new(1, -58, 0.5, -24)
	av.BackgroundColor3 = Color3.fromRGB(15, 16, 22)
	av.Image = "rbxthumb://type=AvatarHeadShot&id=1&w=150&h=150"
	av.ZIndex = 28
	Instance.new("UICorner", av).CornerRadius = UDim.new(1, 0)
	task.spawn(function()
		local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(username) end)
		if ok and uid then av.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(uid) .. "&w=150&h=150" end
	end)

	local rLbl = Instance.new("TextLabel", card)
	rLbl.Size = UDim2.new(1, -74, 0, 22)
	rLbl.Position = UDim2.new(0, 10, 0, 10)
	rLbl.BackgroundTransparency = 1
	rLbl.Text = "المطور"
	rLbl.TextColor3 = Color3.new(1, 1, 1)
	rLbl.Font = Enum.Font.GothamBold
	rLbl.TextSize = 14
	rLbl.TextXAlignment = Enum.TextXAlignment.Right
	rLbl.ZIndex = 28

	local uLbl = Instance.new("TextLabel", card)
	uLbl.Size = UDim2.new(1, -74, 0, 18)
	uLbl.Position = UDim2.new(0, 10, 0, 34)
	uLbl.BackgroundTransparency = 1
	uLbl.Text = "@" .. username
	uLbl.TextColor3 = Color3.fromRGB(170, 175, 190)
	uLbl.Font = Enum.Font.Gotham
	uLbl.TextSize = 12
	uLbl.TextXAlignment = Enum.TextXAlignment.Right
	uLbl.ZIndex = 28
end
makeDevCard(60, "malk_55117")
makeDevCard(132, "IV_SEE")

local secTikLbl = Instance.new("TextLabel", aboutWin)
secTikLbl.Size = UDim2.new(1, -24, 0, 22)
secTikLbl.Position = UDim2.new(0, 12, 0, 204)
secTikLbl.BackgroundTransparency = 1
secTikLbl.Text = "حسابات التيك توك"
secTikLbl.TextColor3 = Color3.fromRGB(255, 215, 0)
secTikLbl.Font = Enum.Font.GothamBold
secTikLbl.TextSize = 14
secTikLbl.ZIndex = 27

local function makeTiktokRow(yPos, tikUser)
	local box = Instance.new("Frame", aboutWin)
	box.Size = UDim2.new(1, -28, 0, 42)
	box.Position = UDim2.new(0, 14, 0, yPos)
	box.BackgroundColor3 = Color3.fromRGB(24, 28, 42)
	box.ZIndex = 27
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 10)
	Instance.new("UIStroke", box).Color = Color3.fromRGB(100, 210, 255)

	local tLbl = Instance.new("TextLabel", box)
	tLbl.Size = UDim2.new(1, -105, 1, 0)
	tLbl.Position = UDim2.new(0, 12, 0, 0)
	tLbl.BackgroundTransparency = 1
	tLbl.Text = "🎵 " .. tikUser
	tLbl.TextColor3 = Color3.new(1, 1, 1)
	tLbl.Font = Enum.Font.GothamBold
	tLbl.TextSize = 13
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.ZIndex = 28

	local copyBtn = Instance.new("TextButton", box)
	copyBtn.Size = UDim2.new(0, 82, 0, 28)
	copyBtn.Position = UDim2.new(1, -90, 0.5, -14)
	copyBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	copyBtn.Text = "نسخ اليوزر"
	copyBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	copyBtn.Font = Enum.Font.GothamBold
	copyBtn.TextSize = 11.5
	copyBtn.ZIndex = 28
	Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 7)
	copyBtn.MouseButton1Click:Connect(function()
		if setclipboard then pcall(function() setclipboard(tikUser) end) end
		showNiceToast("📋 تم نسخ اليوزر: " .. tikUser, Color3.fromRGB(6, 214, 160))
	end)
end
makeTiktokRow(232, "sandiha.1021")
makeTiktokRow(282, "ll_kurdi_ll")

local footerRights = Instance.new("TextLabel", aboutWin)
footerRights.Size = UDim2.new(1, 0, 0, 20)
footerRights.Position = UDim2.new(0, 0, 1, -24)
footerRights.BackgroundTransparency = 1
footerRights.Text = "الحقوق © 2pac chat"
footerRights.TextColor3 = Color3.fromRGB(255, 215, 0)
footerRights.Font = Enum.Font.GothamBold
footerRights.TextSize = 11.5
footerRights.ZIndex = 27
local logsWin = Instance.new("Frame", gui)
logsWin.Size = UDim2.new(0, 350, 0, 290)
logsWin.AnchorPoint = Vector2.new(0.5, 0.5)
logsWin.Position = UDim2.new(0.5, 0, 0.5, 0)
logsWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
logsWin.Visible = false
logsWin.ZIndex = 28
Instance.new("UICorner", logsWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", logsWin).Color = Color3.fromRGB(255, 77, 109)
makeDraggable(logsWin, logsWin)

local lwTitle = Instance.new("TextLabel", logsWin)
lwTitle.Size = UDim2.new(1, -110, 0, 32)
lwTitle.Position = UDim2.new(0, 12, 0, 4)
lwTitle.BackgroundTransparency = 1
lwTitle.Text = "📜 سجل أوامر الإدارة والمطورين"
lwTitle.TextColor3 = Color3.fromRGB(255, 209, 102)
lwTitle.Font = Enum.Font.GothamBold
lwTitle.TextSize = 12
lwTitle.TextXAlignment = Enum.TextXAlignment.Left
lwTitle.ZIndex = 29

local toggleEspBtn = Instance.new("TextButton", logsWin)
toggleEspBtn.Size = UDim2.new(0, 74, 0, 24)
toggleEspBtn.Position = UDim2.new(1, -106, 0, 8)
toggleEspBtn.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
toggleEspBtn.Text = "رادار: شغال"
toggleEspBtn.TextColor3 = Color3.fromRGB(15, 17, 24)
toggleEspBtn.Font = Enum.Font.GothamBold
toggleEspBtn.TextSize = 10.5
toggleEspBtn.ZIndex = 29
Instance.new("UICorner", toggleEspBtn).CornerRadius = UDim.new(0, 6)
toggleEspBtn.MouseButton1Click:Connect(function()
	espEnabled = not espEnabled
	toggleEspBtn.Text = espEnabled and "رادار: شغال" or "رادار: متوقف"
	toggleEspBtn.BackgroundColor3 = espEnabled and Color3.fromRGB(6, 214, 160) or Color3.fromRGB(255, 107, 107)
	for _, b in ipairs(playerGui:GetChildren()) do
		if string.sub(b.Name, 1, 11) == "2PAC_LOGESP" then
			b.Enabled = espEnabled
		end
	end
end)

local lwClose = Instance.new("TextButton", logsWin)
lwClose.Size = UDim2.new(0, 24, 0, 24)
lwClose.Position = UDim2.new(1, -28, 0, 8)
lwClose.BackgroundTransparency = 1
lwClose.Text = "✕"
lwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
lwClose.Font = Enum.Font.GothamBold
lwClose.TextSize = 14
lwClose.ZIndex = 29
lwClose.MouseButton1Click:Connect(function()
	logsWin.Visible = false
end)

local lwList = Instance.new("ScrollingFrame", logsWin)
lwList.Position = UDim2.new(0, 10, 0, 40)
lwList.Size = UDim2.new(1, -20, 1, -48)
lwList.BackgroundTransparency = 1
lwList.BorderSizePixel = 0
lwList.ScrollBarThickness = 3
lwList.CanvasSize = UDim2.new(0, 0, 0, 0)
lwList.ZIndex = 29
local lwLayout = Instance.new("UIListLayout", lwList)
lwLayout.Padding = UDim.new(0, 5)
lwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	lwList.CanvasSize = UDim2.new(0, 0, 0, lwLayout.AbsoluteContentSize.Y + 8)
end)

local function addLogEntry(actor, cmdStr, targetStr)
	local line = string.format("[%s] %s -> %s (%s)", os.date("%H:%M:%S"), tostring(actor), tostring(cmdStr), tostring(targetStr ~= "" and targetStr or "الكل"))
	local row = Instance.new("TextLabel", lwList)
	row.Size = UDim2.new(1, -6, 0, 26)
	row.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
	row.Text = "  " .. line
	row.TextColor3 = Color3.fromRGB(240, 240, 245)
	row.Font = Enum.Font.GothamMedium
	row.TextSize = 11
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.TextTruncate = Enum.TextTruncate.AtEnd
	row.ZIndex = 30
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
end

local cmdsWin = Instance.new("Frame", gui)
cmdsWin.Size = UDim2.new(0, 355, 0, 310)
cmdsWin.AnchorPoint = Vector2.new(0.5, 0.5)
cmdsWin.Position = UDim2.new(0.5, 0, 0.5, 0)
cmdsWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
cmdsWin.Visible = false
cmdsWin.ZIndex = 26
Instance.new("UICorner", cmdsWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", cmdsWin).Color = Color3.fromRGB(255, 110, 180)
makeDraggable(cmdsWin, cmdsWin)

local cwTitle = Instance.new("TextLabel", cmdsWin)
cwTitle.Size = UDim2.new(1, -40, 0, 32)
cwTitle.Position = UDim2.new(0, 14, 0, 4)
cwTitle.BackgroundTransparency = 1
cwTitle.Text = "📓 دفتر أوامر المطور والإدارة"
cwTitle.TextColor3 = Color3.fromRGB(255, 209, 102)
cwTitle.Font = Enum.Font.GothamBold
cwTitle.TextSize = 13.5
cwTitle.TextXAlignment = Enum.TextXAlignment.Left
cwTitle.ZIndex = 27

local cwClose = Instance.new("TextButton", cmdsWin)
cwClose.Size = UDim2.new(0, 28, 0, 28)
cwClose.Position = UDim2.new(1, -32, 0, 6)
cwClose.BackgroundTransparency = 1
cwClose.Text = "✕"
cwClose.TextColor3 = Color3.fromRGB(255, 107, 107)
cwClose.Font = Enum.Font.GothamBold
cwClose.TextSize = 15
cwClose.ZIndex = 27
cwClose.MouseButton1Click:Connect(function()
	cmdsWin.Visible = false
end)

local cwList = Instance.new("ScrollingFrame", cmdsWin)
cwList.Position = UDim2.new(0, 10, 0, 40)
cwList.Size = UDim2.new(1, -20, 1, -48)
cwList.BackgroundTransparency = 1
cwList.BorderSizePixel = 0
cwList.ScrollBarThickness = 4
cwList.CanvasSize = UDim2.new(0, 0, 0, 0)
cwList.ZIndex = 27
local cwLayout = Instance.new("UIListLayout", cwList)
cwLayout.Padding = UDim.new(0, 6)
cwLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	cwList.CanvasSize = UDim2.new(0, 0, 0, cwLayout.AbsoluteContentSize.Y + 10)
end)

local COMMANDS_DATA = {
	{ cmd = "/logs", put = "/logs", desc = "📜 [مطور] فتح سجل مراقبة أوامر الإدارة", dev = true },
	{ cmd = "/tag اسم لقب | /untag اسم", put = "/tag ", desc = "🏷️ [مطور] وضع لقب مضحك للاعب في الشات أو إزالته", dev = true },
	{ cmd = "/givedev اسم | /removedev اسم", put = "/givedev ", desc = "⚡ [مطور] منح أو سحب رتبة مطور مؤقت", dev = true },
	{ cmd = "/giveadmin اسم | /removeadmin اسم", put = "/giveadmin ", desc = "👑 [مطور] منح أو سحب رتبة أدمن مؤقتة", dev = true },
	{ cmd = "/ban اسم سبب | /unban اسم", put = "/ban ", desc = "🔨 [مطور] حظر دائم للاعب أو فك الحظر", dev = true },
	{ cmd = "/kick اسم رسالة", put = "/kick ", desc = "🚪 [مطور] طرد اللاعب من السيرفر نهائياً", dev = true },
	{ cmd = "/say اسم رسالة", put = "/say ", desc = "💬 [مطور] إرسال رسالة وهمية باسم أي لاعب", dev = true },
	{ cmd = "/global نص الإعلان", put = "/global ", desc = "🌍 [مطور] إرسال إعلان ملكي في كل السيرفرات", dev = true },
	{ cmd = "/slowmode ثواني", put = "/slowmode ", desc = "⏳ [مطور] وضع كولداون للرسائل (1.5 افتراضي)", dev = true },
	{ cmd = "/jumpscare اسم", put = "/jumpscare ", desc = "👻 [مطور] إظهار فزعة وصوت مرعب للاعب", dev = true },
	{ cmd = "/jail اسم | /unjail اسم", put = "/jail ", desc = "⛓️ [مطور] سجن اللاعب داخل قفص زجاجي أو فكه", dev = true },
	{ cmd = "/nuke اسم", put = "/nuke ", desc = "☢️ [مطور] تفجير ضوئي حول اللاعب وطيرانه", dev = true },
	{ cmd = "/fling اسم | /spin اسم", put = "/fling ", desc = "🌪️ [مطور] قذف اللاعب أو تدويره بسرعة", dev = true },
	{ cmd = "/speed اسم رقم | /jumpower اسم رقم", put = "/speed ", desc = "⚡ [مطور] تغيير سرعة أو قفزة اللاعب", dev = true },
	{ cmd = "/blind اسم | /unblind اسم", put = "/blind ", desc = "🕶️ [مطور] تعمية شاشة اللاعب أو إعادتها", dev = true },
	{ cmd = "/crash اسم", put = "/crash ", desc = "💥 [مطور] تجميد لعبة اللاعب وإخراجه", dev = true },
	{ cmd = "/kill اسم", put = "/kill ", desc = "💀 [إدارة] قتل شخصية اللاعب عن بُعد", dev = false },
	{ cmd = "/alert اسم رسالة", put = "/alert ", desc = "🚨 [إدارة] إظهار تحذير وسط شاشة اللاعب", dev = false },
	{ cmd = "/warn اسم سبب", put = "/warn ", desc = "⚠️ [إدارة] توجيه إنذار رسمي للاعب بالشات", dev = false },
	{ cmd = "/bring اسم | /tp اسم", put = "/bring ", desc = "🧲 [إدارة] سحب اللاعب إليك أو الانتقال إليه", dev = false },
	{ cmd = "/freeze اسم | /unfreeze اسم", put = "/freeze ", desc = "🧊 [إدارة] تجميد أو فك تجميد حركة اللاعب", dev = false },
	{ cmd = "/freezechat اسم | /unfreezechat اسم", put = "/freezechat ", desc = "❄️ [إدارة] تجميد أو فك تجميد شات اللاعب", dev = false },
	{ cmd = "/mute اسم | /unmute اسم", put = "/mute ", desc = "🔇 [إدارة] كتم أو فك الكتم عن اللاعب", dev = false },
	{ cmd = "/kickchat اسم", put = "/kickchat ", desc = "👢 [إدارة] إغلاق واجهة الشات عند اللاعب", dev = false },
	{ cmd = "/2pac نص الإعلان", put = "/2pac ", desc = "📢 [إدارة] إعلان ملكي أعلى الشاشة للسيرفر", dev = false },
	{ cmd = "/lock | /unlock | /clear", put = "/lock", desc = "🔒 [إدارة] قفل/فتح الشات أو مسح الرسائل", dev = false }
}

for _, item in ipairs(COMMANDS_DATA) do
	local row = Instance.new("TextButton", cwList)
	row.Size = UDim2.new(1, -6, 0, 50)
	row.BackgroundColor3 = item.dev and Color3.fromRGB(34, 28, 46) or Color3.fromRGB(28, 32, 44)
	row.Text = ""
	row.ZIndex = 28
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 9)
	local rStroke = Instance.new("UIStroke", row)
	rStroke.Color = item.dev and Color3.fromRGB(199, 125, 255) or Color3.fromRGB(100, 210, 255)
	rStroke.Transparency = 0.55

	local cLbl = Instance.new("TextLabel", row)
	cLbl.Size = UDim2.new(1, -16, 0, 20)
	cLbl.Position = UDim2.new(0, 10, 0, 4)
	cLbl.BackgroundTransparency = 1
	cLbl.Text = item.cmd
	cLbl.TextColor3 = item.dev and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(100, 210, 255)
	cLbl.Font = Enum.Font.GothamBold
	cLbl.TextSize = 13
	cLbl.TextXAlignment = Enum.TextXAlignment.Left
	cLbl.ZIndex = 29

	local dLbl = Instance.new("TextLabel", row)
	dLbl.Size = UDim2.new(1, -16, 0, 18)
	dLbl.Position = UDim2.new(0, 10, 0, 26)
	dLbl.BackgroundTransparency = 1
	dLbl.Text = item.desc
	dLbl.TextColor3 = Color3.fromRGB(220, 225, 240)
	dLbl.Font = Enum.Font.GothamMedium
	dLbl.TextSize = 11.5
	dLbl.TextXAlignment = Enum.TextXAlignment.Left
	dLbl.ZIndex = 29

	row.MouseButton1Click:Connect(function()
		input.Text = item.put
		cmdsWin.Visible = false
		input:CaptureFocus()
	end)
end
local autoFrame = Instance.new("ScrollingFrame", frame)
autoFrame.Size = UDim2.new(1, -20, 0, 82)
autoFrame.Position = UDim2.new(0, 10, 1, -124)
autoFrame.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
autoFrame.BorderSizePixel = 0
autoFrame.ScrollBarThickness = 2
autoFrame.Visible = false
autoFrame.ZIndex = 23
Instance.new("UICorner", autoFrame).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", autoFrame).Color = Color3.fromRGB(100, 210, 255)
local acLayout = Instance.new("UIListLayout", autoFrame)
acLayout.Padding = UDim.new(0, 2)
acLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	autoFrame.CanvasSize = UDim2.new(0, 0, 0, acLayout.AbsoluteContentSize.Y + 4)
end)

local messages = Instance.new("ScrollingFrame", frame)
messages.Position = UDim2.new(0, 10, 0, 40)
messages.Size = UDim2.new(1, -20, 1, -86)
messages.BackgroundTransparency = 1
messages.BorderSizePixel = 0
messages.ScrollBarThickness = 3
messages.ScrollBarImageColor3 = Color3.fromRGB(100, 210, 255)
messages.CanvasSize = UDim2.new(0, 0, 0, 0)

local layout = Instance.new("UIListLayout", messages)
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	messages.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
	messages.CanvasPosition = Vector2.new(0, messages.CanvasSize.Y.Offset)
end)

local replyBar = Instance.new("Frame", frame)
replyBar.Position = UDim2.new(0, 10, 1, -60)
replyBar.Size = UDim2.new(1, -20, 0, 18)
replyBar.BackgroundColor3 = Color3.fromRGB(30, 36, 52)
replyBar.Visible = false
replyBar.ZIndex = 6
Instance.new("UICorner", replyBar).CornerRadius = UDim.new(0, 5)

local replyLabel = Instance.new("TextLabel", replyBar)
replyLabel.Size = UDim2.new(1, -22, 1, 0)
replyLabel.Position = UDim2.new(0, 6, 0, 0)
replyLabel.BackgroundTransparency = 1
replyLabel.TextColor3 = Color3.fromRGB(255, 209, 102)
replyLabel.Font = Enum.Font.Gotham
replyLabel.TextSize = 10
replyLabel.TextXAlignment = Enum.TextXAlignment.Left
replyLabel.TextTruncate = Enum.TextTruncate.AtEnd
replyLabel.ZIndex = 7

local cancelReplyBtn = Instance.new("TextButton", replyBar)
cancelReplyBtn.Size = UDim2.new(0, 18, 1, 0)
cancelReplyBtn.Position = UDim2.new(1, -18, 0, 0)
cancelReplyBtn.BackgroundTransparency = 1
cancelReplyBtn.Text = "✕"
cancelReplyBtn.TextColor3 = Color3.fromRGB(255, 107, 107)
cancelReplyBtn.Font = Enum.Font.GothamBold
cancelReplyBtn.TextSize = 11
cancelReplyBtn.ZIndex = 7
cancelReplyBtn.MouseButton1Click:Connect(function()
	replyingToData = nil
	replyBar.Visible = false
	messages.Size = UDim2.new(1, -20, 1, -86)
end)

local function addMessageToUI(senderName, text, colorHex, roleType, senderUserId, avatarImgId, replyQuote, rawUsername)
	local cleanName = tostring(senderName or ""):gsub("<", ""):gsub(">", "")
	local cleanText = tostring(text or ""):gsub("<", ""):gsub(">", "")
	local isMentioned = string.find(string.lower(cleanText), "@" .. string.lower(player.Name), 1, true) ~= nil
	local isRoyal = (roleType == "KING" or roleType == "QUEEN")

	local holder = Instance.new("Frame", messages)
	holder.Size = UDim2.new(1, -6, 0, 34)
	holder.BackgroundColor3 = isMentioned and Color3.fromRGB(55, 45, 20) or ((roleType == "DEV") and Color3.fromRGB(16, 17, 24) or (isRoyal and Color3.fromRGB(30, 22, 35) or Color3.fromRGB(22, 25, 34)))
	holder.BackgroundTransparency = (roleType == "DEV" or isRoyal or isMentioned) and 0.25 or 0.92
	holder.BorderSizePixel = 0
	Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 8)

	local replyTapBtn = Instance.new("TextButton", holder)
	replyTapBtn.Size = UDim2.new(1, -28, 1, 0)
	replyTapBtn.BackgroundTransparency = 1
	replyTapBtn.Text = ""
	replyTapBtn.ZIndex = 3
	replyTapBtn.MouseButton1Click:Connect(function()
		if cleanText ~= "" then
			replyingToData = { sender = cleanName, text = cleanText }
			replyLabel.Text = "↩️ رد على " .. cleanName .. ": " .. cleanText
			replyBar.Visible = true
			messages.Size = UDim2.new(1, -20, 1, -106)
		end
	end)

	local copyMsgBtn = Instance.new("TextButton", holder)
	copyMsgBtn.Size = UDim2.new(0, 20, 0, 20)
	copyMsgBtn.Position = UDim2.new(1, -24, 0, 7)
	copyMsgBtn.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
	copyMsgBtn.BackgroundTransparency = 0.45
	copyMsgBtn.Text = "📋"
	copyMsgBtn.TextSize = 11
	copyMsgBtn.ZIndex = 4
	Instance.new("UICorner", copyMsgBtn).CornerRadius = UDim.new(0, 5)
	copyMsgBtn.MouseButton1Click:Connect(function()
		if setclipboard and cleanText ~= "" then
			pcall(function() setclipboard(cleanText) end)
			showNiceToast("📋 تم نسخ الرسالة!", Color3.fromRGB(100, 210, 255))
		end
	end)

	if roleType == "DEV" or isRoyal or isMentioned then
		local devStroke = Instance.new("UIStroke", holder)
		devStroke.Color = (roleType == "KING" and Color3.fromRGB(255, 215, 0)) or (roleType == "QUEEN" and Color3.fromRGB(255, 110, 180)) or (isMentioned and Color3.fromRGB(255, 209, 102) or Color3.fromRGB(255, 255, 255))
		devStroke.Thickness = 1.2
	end

	local avatarImg = Instance.new("ImageButton", holder)
	avatarImg.Size = UDim2.new(0, 26, 0, 26)
	avatarImg.Position = UDim2.new(0, 4, 0, 4)
	avatarImg.BackgroundColor3 = Color3.fromRGB(30, 34, 46)
	avatarImg.BorderSizePixel = 0
	avatarImg.ZIndex = 4
	Instance.new("UICorner", avatarImg).CornerRadius = UDim.new(1, 0)
	local avStroke = Instance.new("UIStroke", avatarImg)
	avStroke.Color = (roleType == "DEV" and Color3.fromRGB(255, 215, 0)) or Color3.fromRGB(90, 105, 135)
	avStroke.Thickness = 1

	if avatarImgId and tostring(avatarImgId) ~= "" then
		avatarImg.Image = "rbxthumb://type=Asset&id=" .. tostring(avatarImgId) .. "&w=150&h=150"
	elseif senderUserId and tonumber(senderUserId) then
		avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(senderUserId) .. "&w=150&h=150"
	else
		avatarImg.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(player.UserId) .. "&w=150&h=150"
	end

	avatarImg.MouseButton1Click:Connect(function()
		if senderUserId and tostring(senderUserId) ~= tostring(player.UserId) then
			openUserProfileCard(senderUserId, rawUsername or cleanName, cleanName, avatarImgId)
		else
			profileWin.Visible = true
		end
	end)

	local namePrefix = (roleType == "DEV" and '<font color="#ffd166"><b>⚡ ' .. cleanName .. ':</b></font> ') or (roleType == "KING" and '<font color="#ffd700"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "QUEEN" and '<font color="#ff6eb4"><b>👑 ' .. cleanName .. ':</b></font> ') or (roleType == "ADMIN" and '<font color="#ffd166"><b>🛡️ ' .. cleanName .. ':</b></font> ') or ('<font color="' .. (colorHex or "#ffd166") .. '"><b>' .. cleanName .. ':</b></font> ')

	local yOffset = 4
	if replyQuote and tostring(replyQuote) ~= "" then
		local qLbl = Instance.new("TextLabel", holder)
		qLbl.Size = UDim2.new(1, -64, 0, 14)
		qLbl.Position = UDim2.new(0, 36, 0, 2)
		qLbl.BackgroundTransparency = 1
		qLbl.Text = "╭ ↩️ " .. tostring(replyQuote):gsub("<", ""):gsub(">", "")
		qLbl.TextColor3 = Color3.fromRGB(175, 185, 205)
		qLbl.Font = Enum.Font.Gotham
		qLbl.TextSize = 10
		qLbl.TextXAlignment = Enum.TextXAlignment.Left
		qLbl.TextTruncate = Enum.TextTruncate.AtEnd
		yOffset = 16
	end

	local label = Instance.new("TextLabel", holder)
	label.Size = UDim2.new(1, -64, 0, 20)
	label.Position = UDim2.new(0, 36, 0, yOffset)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13

	label.Text = namePrefix .. '<font color="#ffffff">' .. cleanText .. '</font>'
	local lines = math.max(1, math.ceil((#cleanName + #cleanText + 6) / 27))
	label.Size = UDim2.new(1, -64, 0, lines * 19)
	holder.Size = UDim2.new(1, -6, 0, math.max(34, yOffset + (lines * 19) + 5))
end

local mutedUsers = {}
local spinConn = nil
local jailFolder = nil

local function clearAllChatMessages()
	for _, child in ipairs(messages:GetChildren()) do
		if child:IsA("TextButton") or child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
	end
end

local blindFrame = Instance.new("Frame", gui)
blindFrame.Size = UDim2.new(1, 0, 1, 0)
blindFrame.BackgroundColor3 = Color3.new(0, 0, 0)
blindFrame.Visible = false
blindFrame.ZIndex = 99

local scareFrame = Instance.new("Frame", gui)
scareFrame.Size = UDim2.new(1, 0, 1, 0)
scareFrame.BackgroundColor3 = Color3.new(0, 0, 0)
scareFrame.Visible = false
scareFrame.ZIndex = 100
local scareImg = Instance.new("ImageLabel", scareFrame)
scareImg.Size = UDim2.new(1, 0, 1, 0)
scareImg.BackgroundTransparency = 1
scareImg.Image = "rbxassetid://133296676"
scareImg.ZIndex = 101

local unreadDot = Instance.new("Frame", extMsgsBtn)
unreadDot.Size = UDim2.new(0, 8, 0, 8)
unreadDot.Position = UDim2.new(1, -4, 0, -2)
unreadDot.BackgroundColor3 = Color3.fromRGB(255, 65, 85)
unreadDot.Visible = false
Instance.new("UICorner", unreadDot).CornerRadius = UDim.new(1, 0)

local input = Instance.new("TextBox", frame)
input.Position = UDim2.new(0, 10, 1, -38)
input.Size = UDim2.new(1, -82, 0, 30)
input.BackgroundColor3 = Color3.fromRGB(26, 30, 42)
input.TextColor3 = Color3.new(1, 1, 1)
input.PlaceholderText = "اكتب رسالتك..."
input.PlaceholderColor3 = Color3.fromRGB(150, 155, 170)
input.ClearTextOnFocus = false
input.Text = ""
input.Font = Enum.Font.GothamBold
input.TextSize = 12.5
input.ZIndex = 8
Instance.new("UICorner", input).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", input).Color = Color3.fromRGB(60, 70, 95)

local send = Instance.new("TextButton", frame)
send.Position = UDim2.new(1, -68, 1, -38)
send.Size = UDim2.new(0, 46, 0, 30)
send.BackgroundColor3 = Color3.fromRGB(0, 180, 216)
send.TextColor3 = Color3.new(1, 1, 1)
send.Font = Enum.Font.GothamBold
send.TextSize = 12.5
send.Text = "إرسال"
send.ZIndex = 12
Instance.new("UICorner", send).CornerRadius = UDim.new(0, 8)
local function fastGetJson(url)
	local ok, raw = pcall(function() return game:HttpGet(url, true) end)
	if ok and raw and raw ~= "" and raw ~= "null" then
		local decOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if decOk then return data end
	end
	return nil
end

local function pushToFirebase(msgText, targetUserId, colorHex, cmdType, cmdTarget, replyQuote, isGlobal, customSenderName, customDisplay)
	if not idToken then return end
	local serverChannel = isGlobal and "GLOBAL_STREAM_CHANNEL" or ((game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId)))
	local postUrl = DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. idToken
	local payload = {
		senderId = tostring(player.UserId),
		senderName = customSenderName or player.Name,
		displayName = customDisplay or player.DisplayName,
		text = msgText or "",
		targetId = targetUserId and tostring(targetUserId) or "ALL",
		colorHex = colorHex or "#ffd166",
		avatarId = customAvatarId,
		replyQuote = replyQuote or "",
		cmdType = cmdType or "MSG",
		cmdTarget = cmdTarget or "",
		time = os.time()
	}
	task.spawn(function()
		local res = sendRequest(postUrl, "POST", payload)
		if res and res.name then seenMsgIds[res.name] = true end
	end)
end

input:GetPropertyChangedSignal("Text"):Connect(function()
	local txt = tostring(input.Text or "")
	for _, c in ipairs(autoFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	if string.sub(txt, 1, 1) == "/" and #txt >= 1 and not string.find(txt, " ") then
		local q = string.lower(txt)
		local hits = 0
		for _, item in ipairs(COMMANDS_DATA) do
			if string.find(string.lower(item.put), q, 1, true) == 1 then
				hits = hits + 1
				local btn = Instance.new("TextButton", autoFrame)
				btn.Size = UDim2.new(1, -6, 0, 22)
				btn.BackgroundColor3 = Color3.fromRGB(34, 38, 52)
				btn.Text = "  " .. item.put .. "  (" .. item.desc .. ")"
				btn.TextColor3 = Color3.fromRGB(255, 209, 102)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 10.5
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.TextTruncate = Enum.TextTruncate.AtEnd
				btn.ZIndex = 24
				Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
				btn.MouseButton1Click:Connect(function()
					input.Text = item.put
					autoFrame.Visible = false
					input:CaptureFocus()
				end)
			end
		end
		autoFrame.Visible = (hits > 0)
	elseif string.match(txt, "@(%S*)$") then
		local prefix, q = string.match(txt, "^(.*)@(%S*)$")
		q = string.lower(q or "")
		local hits = 0
		for _, p in ipairs(Players:GetPlayers()) do
			if q == "" or string.find(string.lower(p.Name), q, 1, true) then
				hits = hits + 1
				local btn = Instance.new("TextButton", autoFrame)
				btn.Size = UDim2.new(1, -6, 0, 22)
				btn.BackgroundColor3 = Color3.fromRGB(34, 38, 52)
				btn.Text = "  @" .. p.Name .. " (" .. p.DisplayName .. ")"
				btn.TextColor3 = Color3.fromRGB(100, 210, 255)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 11
				btn.TextXAlignment = Enum.TextXAlignment.Left
				btn.ZIndex = 24
				Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
				btn.MouseButton1Click:Connect(function()
					input.Text = prefix .. "@" .. p.Name .. " "
					autoFrame.Visible = false
					input:CaptureFocus()
				end)
			end
		end
		autoFrame.Visible = (hits > 0)
	else
		autoFrame.Visible = false
	end
end)

local lastSendTick = 0
local function sendMessage()
	if tick() - lastSendTick < 0.2 then return end
	local msg = tostring(input.Text or "")
	if msg:gsub("%s", "") == "" then return end
	lastSendTick = tick()
	autoFrame.Visible = false

	if not idToken then
		showNiceToast("⏳ جاري الاتصال بالسيرفر...", Color3.fromRGB(255, 209, 102))
		return
	end
	local myRole = getRole(player.Name)
	local isStaff = isStaffRole(myRole)
	local isDev = (myRole == "DEV")
	if myChatFrozen and not isStaff then input.Text = "" return end
	if #msg > 150 and not isStaff then
		showNiceToast("⚠️ الرسالة طويلة جداً (150 حرف كحد أقصى)", Color3.fromRGB(255, 107, 107))
		return
	end

	if string.sub(msg, 1, 1) == "/" then
		input.Text = ""
		if not isStaff then addMessageToUI("2pac chat", "الأوامر للإدارة فقط!", "#ff6b6b") return end
		local lowerMsg = string.lower(msg)
		if lowerMsg == "/logs" and isDev then
			closeAllPopups(logsWin)
			logsWin.Visible = true
			return
		elseif string.sub(lowerMsg, 1, 5) == "/tag " and isDev then
			local t, tagW = string.match(string.sub(msg, 6), "^(%S+)%s+(.+)$")
			if t and tagW and not isOwner(t) then
				customChatTags[string.lower(t)] = tagW
				addMessageToUI("2pac chat", "🏷️ تم وضع لقب [" .. tagW .. "] لـ: " .. t, "#ffd166")
				pushToFirebase(tagW, nil, "#ffd166", "SETTAG", t, "", true)
			end
			return
		elseif string.sub(lowerMsg, 1, 7) == "/untag " and isDev then
			local t = string.sub(msg, 8):gsub("%s", "")
			if t ~= "" then
				customChatTags[string.lower(t)] = nil
				addMessageToUI("2pac chat", "🏷️ تم إزالة اللقب عن: " .. t, "#06d6a0")
				pushToFirebase("", nil, "#06d6a0", "UNTAG", t, "", true)
			end
			return
		elseif string.sub(lowerMsg, 1, 6) == "/2pac " then
			local a = string.sub(msg, 7)
			if a:gsub("%s", "") ~= "" then
				showCenterAnnouncement(formatRoleName(player.DisplayName, myRole, player.Name), myRole, a)
				pushToFirebase(a, nil, "#ffffff", "ANNOUNCE", "", "", false)
			end
			return
		elseif string.sub(lowerMsg, 1, 8) == "/global " and isDev then
			local a = string.sub(msg, 9)
			if a:gsub("%s", "") ~= "" then
				showCenterAnnouncement(formatRoleName(player.DisplayName, myRole, player.Name), myRole, a)
				pushToFirebase(a, nil, "#ffffff", "GLOBAL_ANNOUNCE", "", "", true)
			end
			return
		elseif string.sub(lowerMsg, 1, 10) == "/slowmode " and isDev then
			slowModeSeconds = math.max(0, tonumber(string.sub(msg, 11):gsub("%s", "")) or 1.5)
			addMessageToUI("2pac chat", "⏳ الكولداون: " .. tostring(slowModeSeconds) .. " ثانية", "#ffd166")
			pushToFirebase(tostring(slowModeSeconds), nil, "#ffd166", "SLOWMODE", "", "", false)
			return
		elseif lowerMsg == "/clear" then
			clearAllChatMessages()
			pushToFirebase("", nil, "#ffd166", "CLEAR", "", "", false)
			return
		elseif lowerMsg == "/lock" then
			chatLocked = true
			addMessageToUI("2pac chat", "🔒 تم قفل الشات.", "#ff6b6b")
			pushToFirebase("", nil, "#ff6b6b", "LOCK", "", "", false)
			return
		elseif lowerMsg == "/unlock" then
			chatLocked = false
			addMessageToUI("2pac chat", "🔓 تم فتح الشات.", "#06d6a0")
			pushToFirebase("", nil, "#06d6a0", "UNLOCK", "", "", false)
			return
		elseif string.sub(lowerMsg, 1, 4) == "/tp " then
			local t = string.lower(string.sub(msg, 5):gsub("%s", ""))
			for _, p in ipairs(Players:GetPlayers()) do
				if string.find(string.lower(p.Name), t, 1, true) and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
					player.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
					addMessageToUI("2pac chat", "تم الانتقال إلى: " .. p.DisplayName, "#06d6a0")
					return
				end
			end
			return
		elseif string.sub(lowerMsg, 1, 7) == "/bring " then
			local t = string.sub(msg, 8):gsub("%s", "")
			addMessageToUI("2pac chat", "🧲 سحب: " .. t, "#ffd166")
			pushToFirebase("", nil, "#ffd166", "BRING", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/kick " and isDev then
			local t, r = string.match(string.sub(msg, 7), "^(%S+)%s*(.*)$")
			if t then
				addMessageToUI("2pac chat", "🚪 طرد: " .. t, "#ff6b6b")
				pushToFirebase(r ~= "" and r or "تم طردك من قبل المطور", nil, "#ff6b6b", "KICK", t, "", false)
			end
			return
		elseif string.sub(lowerMsg, 1, 5) == "/ban " and isDev then
			local t, r = string.match(string.sub(msg, 6), "^(%S+)%s*(.*)$")
			if t and not isOwner(t) then
				local br = r ~= "" and r or "أنت محظور نهائياً"
				task.spawn(function() sendRequest(DB_URL .. "/banned/" .. string.lower(t) .. ".json?auth=" .. idToken, "PUT", { reason = br }) end)
				addMessageToUI("2pac chat", "🔨 حظر دائم: " .. t, "#ff4d6d")
				pushToFirebase(br, nil, "#ff4d6d", "KICK", t, "", true)
			end
			return
		elseif string.sub(lowerMsg, 1, 7) == "/unban " and isDev then
			local t = string.sub(msg, 8):gsub("%s", "")
			if t ~= "" then
				task.spawn(function() sendRequest(DB_URL .. "/banned/" .. string.lower(t) .. ".json?auth=" .. idToken, "DELETE") end)
				addMessageToUI("2pac chat", "✅ فك الحظر: " .. t, "#06d6a0")
			end
			return
		elseif string.sub(lowerMsg, 1, 6) == "/kill " then
			local t = string.sub(msg, 7):gsub("%s", "")
			addMessageToUI("2pac chat", "💀 قتل: " .. t, "#ff6b6b")
			pushToFirebase("", nil, "#ff6b6b", "KILL", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 7) == "/alert " then
			local t, a = string.match(string.sub(msg, 8), "^(%S+)%s+(.+)$")
			if t and a then pushToFirebase(a, nil, "#ffd166", "ALERT", t, "", false) end
			return
		elseif string.sub(lowerMsg, 1, 6) == "/warn " then
			local t, w = string.match(string.sub(msg, 7), "^(%S+)%s+(.+)$")
			if t and w then
				addMessageToUI("⚠️ إنذار", "إلى @" .. t .. ": " .. w, "#ffd166")
				pushToFirebase("⚠️ إنذار إلى @" .. t .. ": " .. w, nil, "#ffd166", "MSG", "", "", false, "2pac chat", "⚠️ إنذار الإدارة")
			end
			return
		elseif string.sub(lowerMsg, 1, 8) == "/freeze " then
			pushToFirebase("", nil, "#64d2ff", "FREEZE", string.sub(msg, 9):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 10) == "/unfreeze " then
			pushToFirebase("", nil, "#06d6a0", "UNFREEZE", string.sub(msg, 11):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 12) == "/freezechat " then
			pushToFirebase("", nil, "#64d2ff", "FREEZECHAT", string.sub(msg, 13):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 14) == "/unfreezechat " then
			pushToFirebase("", nil, "#06d6a0", "UNFREEZECHAT", string.sub(msg, 15):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 9) == "/givedev " and isDev then
			local t = string.sub(msg, 10):gsub("%s", "")
			tempDevs[string.lower(t)] = true
			addMessageToUI("2pac chat", "⚡ مطور مؤقت: " .. t, "#ffd166")
			pushToFirebase("", nil, "#ffd166", "GIVEDEV", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 11) == "/removedev " and isDev then
			local t = string.sub(msg, 12):gsub("%s", "")
			if not isOwner(t) then
				tempDevs[string.lower(t)] = nil
				pushToFirebase("", nil, "#ff6b6b", "REMOVEDEV", t, "", false)
			end
			return
		elseif string.sub(lowerMsg, 1, 11) == "/giveadmin " and isDev then
			local t = string.sub(msg, 12):gsub("%s", "")
			tempAdmins[string.lower(t)] = true
			addMessageToUI("2pac chat", "👑 أدمن مؤقت: " .. t, "#ffd166")
			pushToFirebase("", nil, "#ffd166", "GIVEADMIN", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 13) == "/removeadmin " and isDev then
			local t = string.sub(msg, 14):gsub("%s", "")
			tempAdmins[string.lower(t)] = nil
			pushToFirebase("", nil, "#ff6b6b", "REMOVEADMIN", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 5) == "/say " and isDev then
			local fn, ft = string.match(string.sub(msg, 6), "^(%S+)%s+(.+)$")
			if fn and ft then
				addMessageToUI(fn, ft, "#64d2ff", "USER", 1, "", "", fn)
				pushToFirebase(ft, nil, "#64d2ff", "MSG", "", "", false, fn, fn)
			end
			return
		elseif string.sub(lowerMsg, 1, 11) == "/jumpscare " and isDev then
			pushToFirebase("", nil, "#ff4d6d", "JUMPSCARE", string.sub(msg, 12):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/jail " and isDev then
			pushToFirebase("", nil, "#64d2ff", "JAIL", string.sub(msg, 7):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 8) == "/unjail " and isDev then
			pushToFirebase("", nil, "#06d6a0", "UNJAIL", string.sub(msg, 9):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/nuke " and isDev then
			pushToFirebase("", nil, "#ff9f1c", "NUKE", string.sub(msg, 7):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 7) == "/fling " and isDev then
			pushToFirebase("", nil, "#ffd166", "FLING", string.sub(msg, 8):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/spin " and isDev then
			pushToFirebase("", nil, "#c77dff", "SPIN", string.sub(msg, 7):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 7) == "/speed " and isDev then
			local t, v = string.match(string.sub(msg, 8), "^(%S+)%s+(%d+)$")
			if t and v then pushToFirebase(v, nil, "#06d6a0", "SPEED", t, "", false) end
			return
		elseif string.sub(lowerMsg, 1, 10) == "/jumpower " and isDev then
			local t, v = string.match(string.sub(msg, 11), "^(%S+)%s+(%d+)$")
			if t and v then pushToFirebase(v, nil, "#06d6a0", "JUMPPOWER", t, "", false) end
			return
		elseif string.sub(lowerMsg, 1, 7) == "/blind " and isDev then
			pushToFirebase("", nil, "#ff6b6b", "BLIND", string.sub(msg, 8):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 9) == "/unblind " and isDev then
			pushToFirebase("", nil, "#06d6a0", "UNBLIND", string.sub(msg, 10):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 7) == "/crash " and isDev then
			pushToFirebase("", nil, "#ff6b6b", "CRASH", string.sub(msg, 8):gsub("%s", ""), "", false)
			return
		elseif string.sub(lowerMsg, 1, 6) == "/mute " then
			local t = string.sub(msg, 7):gsub("%s", "")
			mutedUsers[string.lower(t)] = true
			pushToFirebase("", nil, "#ffd166", "MUTE", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 8) == "/unmute " then
			local t = string.sub(msg, 9):gsub("%s", "")
			mutedUsers[string.lower(t)] = nil
			pushToFirebase("", nil, "#06d6a0", "UNMUTE", t, "", false)
			return
		elseif string.sub(lowerMsg, 1, 10) == "/kickchat " then
			pushToFirebase("", nil, "#ff6b6b", "KICKCHAT", string.sub(msg, 11):gsub("%s", ""), "", false)
			return
		end
		return
	end

	if (chatLocked or mutedUsers[string.lower(player.Name)]) and not isStaff then
		input.Text = ""
		addMessageToUI("2pac chat", "الدردشة مقفلة أو أنت مكتوم.", "#ff6b6b")
		return
	end
	if slowModeSeconds > 0 then
		local rem = slowModeSeconds - (tick() - lastPublicMsgTick)
		if rem > 0 then
			showNiceToast("⏳ انتظر " .. string.format("%.1f", rem) .. " ثانية (مضاد سبام)", Color3.fromRGB(255, 209, 102))
			return
		end
	end
	lastPublicMsgTick = tick()

	input.Text = ""
	local quoteStr = replyingToData and (replyingToData.sender .. ": " .. replyingToData.text) or ""
	replyingToData = nil
	replyBar.Visible = false
	messages.Size = UDim2.new(1, -20, 1, -86)

	local chosenStyle = NAME_STYLES[selectedStyleIndex] or NAME_STYLES[1]
	local displayName = formatRoleName(player.DisplayName, myRole, player.Name)
	if activeChatMode == "PRIVATE_DM" and dmTargetUser then
		addMessageToUI("🔒 إلى " .. dmTargetUser.displayName, msg, "#ffd166", myRole, player.UserId, customAvatarId, quoteStr, player.Name)
		pushToFirebase(msg, dmTargetUser.userId, chosenStyle.hex, "MSG", "", quoteStr, true)
	else
		addMessageToUI(displayName, msg, chosenStyle.hex, myRole, player.UserId, customAvatarId, quoteStr, player.Name)
		updateOverheadBubble(player, msg, false)
		pushToFirebase(msg, nil, chosenStyle.hex, "MSG", "", quoteStr, false)
	end
end

send.Activated:Connect(sendMessage)
send.MouseButton1Click:Connect(sendMessage)
input.FocusLost:Connect(function(enter) if enter then sendMessage() end end)
extMsgsBtn.MouseButton1Click:Connect(function() unreadDot.Visible = false end)
local aurasWin = Instance.new("Frame", gui)
aurasWin.Size = UDim2.new(0, 345, 0, 315)
aurasWin.AnchorPoint = Vector2.new(0.5, 0.5)
aurasWin.Position = UDim2.new(0.5, 0, 0.5, 0)
aurasWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
aurasWin.Visible = false
aurasWin.ZIndex = 26
Instance.new("UICorner", aurasWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", aurasWin).Color = Color3.fromRGB(160, 100, 255)
makeDraggable(aurasWin, aurasWin)

local msqWin = Instance.new("Frame", gui)
msqWin.Size = UDim2.new(0, 340, 0, 300)
msqWin.AnchorPoint = Vector2.new(0.5, 0.5)
msqWin.Position = UDim2.new(0.5, 0, 0.5, 0)
msqWin.BackgroundColor3 = Color3.fromRGB(18, 20, 28)
msqWin.Visible = false
msqWin.ZIndex = 26
Instance.new("UICorner", msqWin).CornerRadius = UDim.new(0, 14)
Instance.new("UIStroke", msqWin).Color = Color3.fromRGB(0, 210, 180)
makeDraggable(msqWin, msqWin)

local currentMyAura = "NONE"
local activeMySongId = ""
local applyPlayerAuraVisual = nil

local function syncMyExtrasToFirebase()
	if not idToken then return end
	local sChan = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))
	task.spawn(function()
		sendRequest(DB_URL .. "/servers/" .. sChan .. "/extras/" .. tostring(player.UserId) .. ".json?auth=" .. idToken, "PUT", {
			aura = currentMyAura,
			songId = activeMySongId,
			time = os.time()
		})
	end)
end

do
	local activeAuraConns = {}
	local AURAS_LIST = {
		{ id = "HEART", name = "💗 قلب نبض", desc = "قلوب وردية تتطاير مع ذيول ضوئية وقلب فوق الراس", col = Color3.fromRGB(255, 75, 165), col2 = Color3.fromRGB(255, 180, 220), mode = "HEART", y = 0.4, rad = 2.9, cnt = 6, tex = "rbxassetid://241594419" },
		{ id = "LOVE", name = "💖 حب ملكي", desc = "تاج قلوب وردي نيون يدور فوق راسك بذيول لامعة", col = Color3.fromRGB(255, 100, 210), col2 = Color3.fromRGB(255, 220, 245), mode = "CROWN", y = 3.1, rad = 1.6, cnt = 6, tex = "rbxassetid://241594419" },
		{ id = "CROWN", name = "👑 تاج الذهب", desc = "تاج ذهب ونجوم تدور حوالين راسك بضياء ذهبي", col = Color3.fromRGB(255, 215, 0), col2 = Color3.fromRGB(255, 245, 160), mode = "CROWN", y = 3.0, rad = 1.5, cnt = 7, tex = "rbxassetid://243098098" },
		{ id = "FIRE", name = "🔥 نار جهنم", desc = "لهب كثيف وكرات نار بذيول مشتعلة وإضاءة أرضية", col = Color3.fromRGB(255, 105, 25), col2 = Color3.fromRGB(255, 200, 60), mode = "ORBIT", y = 0.5, rad = 3.0, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
		{ id = "BLUE_FIRE", name = "🔵 نار زرقاء", desc = "لهب أزرق نيون بارد يصعد بشكل لولبي حولك", col = Color3.fromRGB(35, 165, 255), col2 = Color3.fromRGB(160, 230, 255), mode = "SPIRAL", y = 0.2, rad = 2.7, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
		{ id = "LIGHTNING", name = "⚡ برق ساطع", desc = "خيوط برق وكرات طاقة سريعة جداً حول الجسم", col = Color3.fromRGB(70, 220, 255), col2 = Color3.fromRGB(220, 250, 255), mode = "FAST", y = 0.7, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
		{ id = "GALAXY", name = "🌌 مجرة كونية", desc = "حلقات كواكب مائلة بذيول بنفسجية مثل زحل", col = Color3.fromRGB(165, 85, 255), col2 = Color3.fromRGB(100, 200, 255), mode = "TILT", y = 0.5, rad = 3.4, cnt = 8, tex = "rbxassetid://243098098" },
		{ id = "BLACK_HOLE", name = "🕳️ ثقب أسود", desc = "هالة سوداء بنفسجية تنبض وتتسع حولك", col = Color3.fromRGB(125, 35, 220), col2 = Color3.fromRGB(30, 10, 60), mode = "PULSE", y = 0.4, rad = 3.2, cnt = 7, tex = "rbxassetid://243660364" },
		{ id = "ANGEL", name = "🕊️ هالة الملاك", desc = "هالة بيضاء سماوية وحلقة نور ملائكية فوق الراس", col = Color3.fromRGB(235, 248, 255), col2 = Color3.fromRGB(255, 255, 255), mode = "CROWN", y = 3.2, rad = 1.4, cnt = 8, tex = "rbxassetid://243098098" },
		{ id = "DEMON", name = "😈 هالة الشيطان", desc = "حلقات مزدوجة حمراء دموية ونار مظلمة", col = Color3.fromRGB(225, 20, 45), col2 = Color3.fromRGB(255, 90, 40), mode = "DOUBLE", y = 0.5, rad = 2.9, cnt = 6, fire = true, tex = "rbxassetid://243660364" },
		{ id = "RAINBOW", name = "🌈 قوس قزح", desc = "ألوان طيف متغيرة باستمرار بذيول قوس قزح", col = Color3.fromRGB(255, 90, 255), col2 = Color3.fromRGB(100, 255, 255), mode = "RAINBOW", y = 0.6, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
		{ id = "EMERALD", name = "💚 زمرد سام", desc = "طاقة خضراء نيون تصعد حولك بذيول زمردية", col = Color3.fromRGB(10, 220, 155), col2 = Color3.fromRGB(170, 255, 220), mode = "SPIRAL", y = 0.3, rad = 2.8, cnt = 6, tex = "rbxassetid://243098098" },
		{ id = "TORNADO", name = "🌪️ إعصار الرياح", desc = "دوامة رياح بيضاء سريعة تلتف من الأسفل للأعلى", col = Color3.fromRGB(195, 215, 235), col2 = Color3.fromRGB(255, 255, 255), mode = "SPIRAL", y = 0.0, rad = 2.6, cnt = 8, tex = "rbxassetid://243660364" },
		{ id = "ICE", name = "❄️ عاصفة جليد", desc = "خيوط ثلج زرقاء فاتحة وحلقات جليدية مائلة", col = Color3.fromRGB(130, 230, 255), col2 = Color3.fromRGB(235, 252, 255), mode = "TILT", y = 0.7, rad = 3.0, cnt = 7, tex = "rbxassetid://243098098" },
		{ id = "TOXIC", name = "☢️ إشعاع نووي", desc = "حلقات مزدوجة خضراء مشعة عالية السطوع", col = Color3.fromRGB(155, 255, 40), col2 = Color3.fromRGB(220, 255, 150), mode = "DOUBLE", y = 0.5, rad = 3.1, cnt = 6, tex = "rbxassetid://243660364" },
		{ id = "BLOOD_MOON", name = "🌑 قمر الدم", desc = "أقمار حمراء داكنة تدور بهيبة وذيول قرمزية", col = Color3.fromRGB(190, 15, 30), col2 = Color3.fromRGB(255, 80, 90), mode = "TILT", y = 1.0, rad = 3.3, cnt = 6, tex = "rbxassetid://243098098" },
		{ id = "CYBER", name = "🤖 سايبربانك", desc = "ذيول رقمية سماوية ووردية فائقة السرعة", col = Color3.fromRGB(0, 255, 230), col2 = Color3.fromRGB(255, 80, 200), mode = "FAST", y = 0.5, rad = 2.9, cnt = 6, tex = "rbxassetid://243098098" },
		{ id = "SOLAR", name = "☀️ انفجار شمسي", desc = "نور ذهبي ساطع جداً وحلقات شمسية متوسعة", col = Color3.fromRGB(255, 190, 30), col2 = Color3.fromRGB(255, 245, 170), mode = "PULSE", y = 0.6, rad = 3.4, cnt = 8, fire = true, tex = "rbxassetid://243098098" }
	}

	local function clearPlayerAuraVisual(uidStr)
		if activeAuraConns[uidStr] then
			activeAuraConns[uidStr]:Disconnect()
			activeAuraConns[uidStr] = nil
		end
		local plr = Players:GetPlayerByUserId(tonumber(uidStr))
		if plr and plr.Character then
			for _, n in ipairs({ "2PAC_AURA_FOLDER", "2PAC_AURA_HL", "2PAC_AL", "2PAC_AP", "2PAC_AFIRE" }) do
				local old = plr.Character:FindFirstChild(n) or (plr.Character:FindFirstChild("HumanoidRootPart") and plr.Character.HumanoidRootPart:FindFirstChild(n))
				if old then old:Destroy() end
			end
		end
	end

	applyPlayerAuraVisual = function(plr, auraId)
		if not plr or not plr.Character then return end
		local uidStr = tostring(plr.UserId)
		clearPlayerAuraVisual(uidStr)
		if not auraId or auraId == "NONE" or auraId == "" then return end

		local cfg = nil
		for _, item in ipairs(AURAS_LIST) do
			if item.id == auraId then cfg = item break end
		end
		if not cfg then return end

		local char = plr.Character
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local head = char:FindFirstChild("Head")
		if not hrp then return end

		local folder = Instance.new("Folder", char)
		folder.Name = "2PAC_AURA_FOLDER"

		local hl = Instance.new("Highlight", char)
		hl.Name = "2PAC_AURA_HL"
		hl.FillColor = cfg.col
		hl.OutlineColor = cfg.col2
		hl.FillTransparency = 0.65
		hl.OutlineTransparency = 0

		local light = Instance.new("PointLight", hrp)
		light.Name = "2PAC_AL"
		light.Color = cfg.col
		light.Range = 22
		light.Brightness = 3.5

		local pe = Instance.new("ParticleEmitter", hrp)
		pe.Name = "2PAC_AP"
		pe.Texture = cfg.tex
		pe.Color = ColorSequence.new(cfg.col, cfg.col2)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
		pe.Lifetime = NumberRange.new(1.1, 1.8)
		pe.Rate = 24
		pe.Speed = NumberRange.new(2.5, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.LightEmission = 1

		if cfg.fire then
			local fire = Instance.new("Fire", hrp)
			fire.Name = "2PAC_AFIRE"
			fire.Size = 8
			fire.Heat = 14
			fire.Color = cfg.col
			fire.SecondaryColor = cfg.col2
		end

		if cfg.mode == "HEART" and head then
			local bb = Instance.new("BillboardGui", folder)
			bb.Adornee = head
			bb.Size = UDim2.new(0, 42, 0, 42)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
			bb.AlwaysOnTop = true
			local topHeart = Instance.new("TextLabel", bb)
			topHeart.Size = UDim2.new(1, 0, 1, 0)
			topHeart.BackgroundTransparency = 1
			topHeart.Text = "💗"
			topHeart.TextScaled = true
		end

		local orbitParts, trails = {}, {}
		for i = 1, cfg.cnt do
			local p = Instance.new("Part", folder)
			p.Size = Vector3.new(0.45, 0.45, 0.45)
			p.Shape = Enum.PartType.Ball
			p.Material = Enum.Material.Neon
			p.Color = (i % 2 == 0) and cfg.col or cfg.col2
			p.Anchored = true
			p.CanCollide = false

			local a0 = Instance.new("Attachment", p)
			a0.Position = Vector3.new(0, 0.18, 0)
			local a1 = Instance.new("Attachment", p)
			a1.Position = Vector3.new(0, -0.18, 0)

			local tr = Instance.new("Trail", p)
			tr.Attachment0 = a0
			tr.Attachment1 = a1
			tr.Color = ColorSequence.new(cfg.col, cfg.col2)
			tr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
			tr.Lifetime = 0.55
			tr.MinLength = 0.05
			tr.LightEmission = 1

			table.insert(orbitParts, p)
			table.insert(trails, tr)
		end

		local ang = 0
		activeAuraConns[uidStr] = RunService.Heartbeat:Connect(function(dt)
			if not hrp or not hrp.Parent or not folder.Parent then
				clearPlayerAuraVisual(uidStr)
				return
			end
			local spd = (cfg.mode == "FAST") and 5.5 or 3.2
			ang = ang + (dt * spd)
			local count = #orbitParts

			if cfg.mode == "RAINBOW" then
				local rCol = Color3.fromHSV((tick() * 0.4) % 1, 0.9, 1)
				hl.FillColor = rCol
				light.Color = rCol
				pe.Color = ColorSequence.new(rCol)
				for idx, prt in ipairs(orbitParts) do
					prt.Color = rCol
					trails[idx].Color = ColorSequence.new(rCol)
				end
			end

			for idx, part in ipairs(orbitParts) do
				local theta = ang + ((idx - 1) * (math.pi * 2 / math.max(1, count)))
				local r = cfg.rad
				local yOff = cfg.y

				if cfg.mode == "PULSE" then
					r = cfg.rad + (math.sin(ang * 2.5) * 0.9)
					yOff = cfg.y + (math.cos(ang * 2 + idx) * 0.35)
				elseif cfg.mode == "SPIRAL" then
					yOff = -1.6 + (((ang * 0.9 + idx) % 4.2))
					r = cfg.rad * (0.65 + (yOff + 1.6) * 0.16)
				elseif cfg.mode == "TILT" then
					yOff = cfg.y + (math.sin(theta) * 1.45)
				elseif cfg.mode == "DOUBLE" then
					local dir = (idx % 2 == 0) and 1 or -1
					theta = (ang * dir) + idx
					yOff = (idx % 2 == 0) and 1.4 or -0.7
				else
					yOff = cfg.y + (math.sin(ang * 2.4 + idx) * 0.3)
				end

				part.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(theta) * r, yOff, math.sin(theta) * r))
			end
		end)
	end

	player.CharacterAdded:Connect(function()
		task.wait(1)
		if currentMyAura ~= "NONE" then applyPlayerAuraVisual(player, currentMyAura) end
	end)

	local awTitle = Instance.new("TextLabel", aurasWin)
	awTitle.Size = UDim2.new(1, -40, 0, 32)
	awTitle.Position = UDim2.new(0, 14, 0, 4)
	awTitle.BackgroundTransparency = 1
	awTitle.Text = "✨ الهالات المتحركة (18 هالة للجميع)"
	awTitle.TextColor3 = Color3.new(1, 1, 1)
	awTitle.Font = Enum.Font.GothamBold
	awTitle.TextSize = 13
	awTitle.TextXAlignment = Enum.TextXAlignment.Left
	awTitle.ZIndex = 27

	local awClose = Instance.new("TextButton", aurasWin)
	awClose.Size = UDim2.new(0, 26, 0, 26)
	awClose.Position = UDim2.new(1, -32, 0, 6)
	awClose.BackgroundTransparency = 1
	awClose.Text = "✕"
	awClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	awClose.Font = Enum.Font.GothamBold
	awClose.TextSize = 14
	awClose.ZIndex = 27
	awClose.MouseButton1Click:Connect(function() aurasWin.Visible = false end)

	local awList = Instance.new("ScrollingFrame", aurasWin)
	awList.Position = UDim2.new(0, 10, 0, 40)
	awList.Size = UDim2.new(1, -20, 1, -48)
	awList.BackgroundTransparency = 1
	awList.BorderSizePixel = 0
	awList.ScrollBarThickness = 3
	awList.CanvasSize = UDim2.new(0, 0, 0, 0)
	awList.ZIndex = 27
	local awLayout = Instance.new("UIListLayout", awList)
	awLayout.Padding = UDim.new(0, 6)
	awLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		awList.CanvasSize = UDim2.new(0, 0, 0, awLayout.AbsoluteContentSize.Y + 8)
	end)

	local auraToggleBtns = {}
	local function updateAuraButtonsUI()
		for id, btn in pairs(auraToggleBtns) do
			local active = (currentMyAura == id)
			btn.Text = active and "طفي" or "شغّل"
			btn.BackgroundColor3 = active and Color3.fromRGB(255, 107, 107) or Color3.fromRGB(240, 242, 248)
			btn.TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(18, 20, 28)
		end
	end

	for _, item in ipairs(AURAS_LIST) do
		local card = Instance.new("Frame", awList)
		card.Size = UDim2.new(1, -6, 0, 50)
		card.BackgroundColor3 = Color3.fromRGB(24, 27, 38)
		card.ZIndex = 28
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		Instance.new("UIStroke", card).Color = Color3.fromRGB(55, 62, 82)

		local dot = Instance.new("Frame", card)
		dot.Size = UDim2.new(0, 22, 0, 22)
		dot.Position = UDim2.new(0, 10, 0.5, -11)
		dot.BackgroundColor3 = item.col
		dot.ZIndex = 29
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)

		local nLbl = Instance.new("TextLabel", card)
		nLbl.Size = UDim2.new(1, -115, 0, 20)
		nLbl.Position = UDim2.new(0, 40, 0, 5)
		nLbl.BackgroundTransparency = 1
		nLbl.Text = item.name
		nLbl.TextColor3 = Color3.new(1, 1, 1)
		nLbl.Font = Enum.Font.GothamBold
		nLbl.TextSize = 12.5
		nLbl.TextXAlignment = Enum.TextXAlignment.Left
		nLbl.ZIndex = 29

		local dLbl = Instance.new("TextLabel", card)
		dLbl.Size = UDim2.new(1, -115, 0, 16)
		dLbl.Position = UDim2.new(0, 40, 0, 26)
		dLbl.BackgroundTransparency = 1
		dLbl.Text = item.desc
		dLbl.TextColor3 = Color3.fromRGB(165, 172, 190)
		dLbl.Font = Enum.Font.Gotham
		dLbl.TextSize = 10
		dLbl.TextXAlignment = Enum.TextXAlignment.Left
		dLbl.TextTruncate = Enum.TextTruncate.AtEnd
		dLbl.ZIndex = 29

		local tBtn = Instance.new("TextButton", card)
		tBtn.Size = UDim2.new(0, 56, 0, 26)
		tBtn.Position = UDim2.new(1, -64, 0.5, -13)
		tBtn.BackgroundColor3 = Color3.fromRGB(240, 242, 248)
		tBtn.Text = "شغّل"
		tBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
		tBtn.Font = Enum.Font.GothamBold
		tBtn.TextSize = 11
		tBtn.ZIndex = 29
		Instance.new("UICorner", tBtn).CornerRadius = UDim.new(0, 7)
		auraToggleBtns[item.id] = tBtn

		tBtn.MouseButton1Click:Connect(function()
			if currentMyAura == item.id then
				currentMyAura = "NONE"
				clearPlayerAuraVisual(tostring(player.UserId))
				showNiceToast("✨ تم إطفاء الهالة", Color3.fromRGB(255, 209, 102))
			else
				currentMyAura = item.id
				applyPlayerAuraVisual(player, item.id)
				showNiceToast("✨ تم تشغيل: " .. item.name, item.col)
			end
			updateAuraButtonsUI()
			syncMyExtrasToFirebase()
		end)
	end
end
do
	local mySound = Instance.new("Sound", SoundService)
	mySound.Name = "2PAC_MY_MUSIC"
	mySound.Looped = true
	mySound.Volume = 1.5

	local VERIFIED_TRACKS = {
		{ name = "Indila - Love Story (Orchestral)", id = "1837879082" },
		{ name = "I'm So In Love With You", id = "1848354536" },
		{ name = "Jennifer Lopez - On The Floor", id = "1846458016" },
		{ name = "Shakira - Waka Waka", id = "1845756489" },
		{ name = "Phonk Drift - Bass Boosted", id = "9045766377" },
		{ name = "Chill Lo-Fi Beats", id = "1841647093" },
		{ name = "Epic Sad Violin / Emotional", id = "1837849285" },
		{ name = "Cyberpunk / Synthwave Night", id = "1846368080" },
		{ name = "Arabian Desert / Oud Vibes", id = "1838667168" },
		{ name = "Raining Tacos (Classic)", id = "142376088" }
	}

	local msqTitle = Instance.new("TextLabel", msqWin)
	msqTitle.Size = UDim2.new(1, -40, 0, 30)
	msqTitle.Position = UDim2.new(0, 14, 0, 4)
	msqTitle.BackgroundTransparency = 1
	msqTitle.Text = "🎵 بحث الأغاني العالمي (يسمعها الجميع)"
	msqTitle.TextColor3 = Color3.fromRGB(0, 210, 180)
	msqTitle.Font = Enum.Font.GothamBold
	msqTitle.TextSize = 12
	msqTitle.TextXAlignment = Enum.TextXAlignment.Left
	msqTitle.ZIndex = 27

	local msqClose = Instance.new("TextButton", msqWin)
	msqClose.Size = UDim2.new(0, 26, 0, 26)
	msqClose.Position = UDim2.new(1, -32, 0, 6)
	msqClose.BackgroundTransparency = 1
	msqClose.Text = "✕"
	msqClose.TextColor3 = Color3.fromRGB(255, 107, 107)
	msqClose.Font = Enum.Font.GothamBold
	msqClose.TextSize = 14
	msqClose.ZIndex = 27
	msqClose.MouseButton1Click:Connect(function() msqWin.Visible = false end)

	local ytSearchBox = Instance.new("TextBox", msqWin)
	ytSearchBox.Size = UDim2.new(1, -86, 0, 32)
	ytSearchBox.Position = UDim2.new(0, 12, 0, 38)
	ytSearchBox.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
	ytSearchBox.TextColor3 = Color3.new(1, 1, 1)
	ytSearchBox.PlaceholderText = "اكتب اسم الأغنية (مثل love story) أو ID..."
	ytSearchBox.Text = ""
	ytSearchBox.Font = Enum.Font.Gotham
	ytSearchBox.TextSize = 11.5
	ytSearchBox.ZIndex = 28
	Instance.new("UICorner", ytSearchBox).CornerRadius = UDim.new(0, 8)
	Instance.new("UIPadding", ytSearchBox).PaddingLeft = UDim.new(0, 8)

	local ytSearchBtn = Instance.new("TextButton", msqWin)
	ytSearchBtn.Size = UDim2.new(0, 64, 0, 32)
	ytSearchBtn.Position = UDim2.new(1, -76, 0, 38)
	ytSearchBtn.BackgroundColor3 = Color3.fromRGB(255, 209, 102)
	ytSearchBtn.Text = "بحث 🔎"
	ytSearchBtn.TextColor3 = Color3.fromRGB(18, 20, 28)
	ytSearchBtn.Font = Enum.Font.GothamBold
	ytSearchBtn.TextSize = 11.5
	ytSearchBtn.ZIndex = 28
	Instance.new("UICorner", ytSearchBtn).CornerRadius = UDim.new(0, 8)

	local searchResultsList = Instance.new("ScrollingFrame", msqWin)
	searchResultsList.Position = UDim2.new(0, 12, 0, 76)
	searchResultsList.Size = UDim2.new(1, -24, 1, -120)
	searchResultsList.BackgroundTransparency = 1
	searchResultsList.BorderSizePixel = 0
	searchResultsList.ScrollBarThickness = 3
	searchResultsList.CanvasSize = UDim2.new(0, 0, 0, 0)
	searchResultsList.ZIndex = 27
	local srLayout = Instance.new("UIListLayout", searchResultsList)
	srLayout.Padding = UDim.new(0, 5)
	srLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		searchResultsList.CanvasSize = UDim2.new(0, 0, 0, srLayout.AbsoluteContentSize.Y + 8)
	end)

	local stopSongBtn = Instance.new("TextButton", msqWin)
	stopSongBtn.Size = UDim2.new(1, -24, 0, 30)
	stopSongBtn.Position = UDim2.new(0, 12, 1, -38)
	stopSongBtn.BackgroundColor3 = Color3.fromRGB(255, 107, 107)
	stopSongBtn.Text = "⏹️ إيقاف الأغنية الحالية"
	stopSongBtn.TextColor3 = Color3.new(1, 1, 1)
	stopSongBtn.Font = Enum.Font.GothamBold
	stopSongBtn.TextSize = 12
	stopSongBtn.ZIndex = 28
	Instance.new("UICorner", stopSongBtn).CornerRadius = UDim.new(0, 8)

	local function playSharedSong(songId, titleStr)
		local cleanId = tostring(songId):gsub("%D", "")
		if cleanId == "" then return end
		mySound:Stop()
		activeMySongId = cleanId
		mySound.SoundId = "rbxassetid://" .. cleanId
		mySound.TimePosition = 0
		mySound:Play()
		syncMyExtrasToFirebase()
		if idToken and titleStr and tostring(titleStr) ~= "" then
			task.spawn(function()
				sendRequest(DB_URL .. "/shared_songs/" .. cleanId .. ".json?auth=" .. idToken, "PUT", { name = tostring(titleStr), id = cleanId })
			end)
		end
		showNiceToast("🎵 يشتغل الآن: " .. tostring(titleStr or cleanId), Color3.fromRGB(0, 210, 180))
	end

	stopSongBtn.MouseButton1Click:Connect(function()
		mySound:Stop()
		activeMySongId = ""
		syncMyExtrasToFirebase()
		showNiceToast("⏹️ تم إيقاف الأغنية", Color3.fromRGB(255, 107, 107))
	end)

	local function addSongResultRow(trackId, trackName)
		local btn = Instance.new("TextButton", searchResultsList)
		btn.Size = UDim2.new(1, -6, 0, 34)
		btn.BackgroundColor3 = Color3.fromRGB(28, 32, 44)
		btn.Text = "  🔊 " .. tostring(trackName)
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11.5
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.ZIndex = 29
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
		btn.MouseButton1Click:Connect(function()
			playSharedSong(trackId, trackName)
		end)
	end

	local function doGlobalSongSearch()
		local q = tostring(ytSearchBox.Text or "")
		if q:gsub("%s", "") == "" then return end
		for _, c in ipairs(searchResultsList:GetChildren()) do
			if c:IsA("TextButton") or c:IsA("TextLabel") then c:Destroy() end
		end

		local directId = q:gsub("%D", "")
		if #directId >= 6 and directId == q:gsub("%s", "") then
			playSharedSong(directId, "Audio #" .. directId)
			return
		end

		local ql = string.lower(q)
		local seenIds = {}
		local hitsCount = 0

		for _, item in ipairs(VERIFIED_TRACKS) do
			if string.find(string.lower(item.name), ql, 1, true) then
				seenIds[item.id] = true
				hitsCount = hitsCount + 1
				addSongResultRow(item.id, item.name)
			end
		end

		local waitLbl = Instance.new("TextLabel", searchResultsList)
		waitLbl.Size = UDim2.new(1, 0, 0, 24)
		waitLbl.BackgroundTransparency = 1
		waitLbl.Text = "⏳ جاري جلب نتائج إضافية..."
		waitLbl.TextColor3 = Color3.fromRGB(255, 209, 102)
		waitLbl.Font = Enum.Font.GothamBold
		waitLbl.TextSize = 11
		waitLbl.ZIndex = 28

		task.spawn(function()
			if idToken then
				local cloudSongs = fastGetJson(DB_URL .. "/shared_songs.json?auth=" .. idToken)
				if type(cloudSongs) == "table" then
					for sid, sInfo in pairs(cloudSongs) do
						if type(sInfo) == "table" and sInfo.name and not seenIds[tostring(sid)] then
							if string.find(string.lower(tostring(sInfo.name)), ql, 1, true) then
								seenIds[tostring(sid)] = true
								hitsCount = hitsCount + 1
								addSongResultRow(tostring(sid), tostring(sInfo.name))
							end
						end
					end
				end
			end

			local encoded = HttpService:UrlEncode(q)
			local u = "https://search." .. "roproxy" .. ".com/catalog/json?CatalogContext=2&Category=9&Keyword=" .. encoded .. "&ResultsPerPage=20"
			local ok, raw = pcall(function() return game:HttpGet(u, true) end)
			if ok and raw and raw ~= "" then
				local dOk, data = pcall(function() return HttpService:JSONDecode(raw) end)
				if dOk and type(data) == "table" then
					for _, it in ipairs(data) do
						local aid = it.AssetId and tostring(it.AssetId)
						if aid and it.Name and not seenIds[aid] then
							seenIds[aid] = true
							hitsCount = hitsCount + 1
							addSongResultRow(aid, tostring(it.Name))
						end
					end
				end
			end

			if waitLbl then waitLbl:Destroy() end

			if hitsCount == 0 then
				local noLbl = Instance.new("TextLabel", searchResultsList)
				noLbl.Size = UDim2.new(1, 0, 0, 34)
				noLbl.BackgroundTransparency = 1
				noLbl.Text = "ماكو نتائج لهذا الاسم، جرّب love story أو اكتب ID الأغنية"
				noLbl.TextColor3 = Color3.fromRGB(255, 107, 107)
				noLbl.Font = Enum.Font.Gotham
				noLbl.TextSize = 11
				noLbl.ZIndex = 28
			end
		end)
	end

	ytSearchBtn.MouseButton1Click:Connect(doGlobalSongSearch)
	ytSearchBox.FocusLost:Connect(function(enter) if enter then doGlobalSongSearch() end end)
end
local appliedAurasCache = {}
local othersSoundsCache = {}

local function closeAllPopups(exceptWin)
	if exceptWin ~= msgsWindow then msgsWindow.Visible = false end
	if exceptWin ~= globalJoinWin then globalJoinWin.Visible = false end
	if exceptWin ~= profileWin then profileWin.Visible = false end
	if exceptWin ~= cmdsWin then cmdsWin.Visible = false end
	if exceptWin ~= aboutWin then aboutWin.Visible = false end
	if exceptWin ~= logsWin then logsWin.Visible = false end
	if exceptWin ~= aurasWin then aurasWin.Visible = false end
	if exceptWin ~= msqWin then msqWin.Visible = false end
end

toggle.MouseButton1Click:Connect(function() frame.Visible = not frame.Visible end)
roomBtn.MouseButton1Click:Connect(function()
	if activeChatMode == "PRIVATE_DM" then
		dmTargetUser = nil
		setRoomBadge("SERVER_PUBLIC", "🌐 عام", Color3.fromRGB(100, 210, 255))
	else
		closeAllPopups(msgsWindow)
		msgsWindow.Visible = true
		currentMwTab = "CHATS"
		renderMessagesWindowList()
	end
end)
extMsgsBtn.MouseButton1Click:Connect(function()
	closeAllPopups(msgsWindow)
	msgsWindow.Visible = not msgsWindow.Visible
	if msgsWindow.Visible then renderMessagesWindowList() end
end)
extGlobalBtn.MouseButton1Click:Connect(function()
	closeAllPopups(globalJoinWin)
	globalJoinWin.Visible = not globalJoinWin.Visible
	if globalJoinWin.Visible then renderGlobalJoinList() end
end)
extAvatarBtn.MouseButton1Click:Connect(function()
	closeAllPopups(profileWin)
	profileWin.Visible = not profileWin.Visible
end)
extStyleBtn.MouseButton1Click:Connect(function()
	selectedStyleIndex = (selectedStyleIndex % #NAME_STYLES) + 1
	local st = NAME_STYLES[selectedStyleIndex] or NAME_STYLES[1]
	extStyleStroke.Color = st.color
	saveLocalSettings()
	showNiceToast("🎨 لون اسمك الآن: " .. st.name, st.color)
end)
extCmdsBtn.MouseButton1Click:Connect(function()
	closeAllPopups(cmdsWin)
	cmdsWin.Visible = not cmdsWin.Visible
end)
extAurasBtn.MouseButton1Click:Connect(function()
	closeAllPopups(aurasWin)
	aurasWin.Visible = not aurasWin.Visible
end)
extMusicBtn.MouseButton1Click:Connect(function()
	closeAllPopups(msqWin)
	msqWin.Visible = not msqWin.Visible
end)
extAboutBtn.MouseButton1Click:Connect(function()
	closeAllPopups(aboutWin)
	aboutWin.Visible = not aboutWin.Visible
end)

local uiHidden = false
hideAllBtn.MouseButton1Click:Connect(function()
	uiHidden = not uiHidden
	toggle.Visible = not uiHidden
	menuCircleBtn.Visible = not uiHidden
	extBar.Visible = not uiHidden
	frame.Visible = not uiHidden
	if uiHidden then closeAllPopups(nil) end
	hideAllBtn.Text = uiHidden and "🙈" or "👁️"
end)

task.spawn(function()
	task.wait(0.5)
	if not authFirebase() then
		title.Text = "● فشل الاتصال"
		return
	end

	if not isOwner(player.Name) then
		local banCheck = fastGetJson(DB_URL .. "/banned/" .. string.lower(player.Name) .. ".json?auth=" .. idToken)
		if type(banCheck) == "table" and banCheck.reason then
			player:Kick(tostring(banCheck.reason))
			return
		end
	end

	addMessageToUI("2pac chat", "تم الاتصال بنجاح! 👑", "#64d2ff")
	local serverChannel = (game.JobId ~= "" and game.JobId) or ("place_" .. tostring(game.PlaceId))

	task.spawn(function()
		while gui and gui.Parent do
			pcall(function()
				local uPayload = { name = player.Name, displayName = player.DisplayName, bio = userBioText, avatarId = customAvatarId, jobId = game.JobId, placeId = game.PlaceId, lastSeen = os.time() }
				sendRequest(DB_URL .. "/servers/" .. serverChannel .. "/users/" .. tostring(player.UserId) .. ".json?auth=" .. idToken, "PUT", uPayload)
				sendRequest(DB_URL .. "/global_users/" .. tostring(player.UserId) .. ".json?auth=" .. idToken, "PUT", uPayload)
			end)
			task.wait(12)
		end
	end)

	local function processMsgs(msgsData, isGlobalStream)
		if type(msgsData) ~= "table" then return end
		local sorted = {}
		for id, m in pairs(msgsData) do
			if not seenMsgIds[id] and type(m) == "table" then
				seenMsgIds[id] = true
				if (m.time or 0) >= sessionStartTime then table.insert(sorted, m) end
			end
		end
		table.sort(sorted, function(a, b) return (a.time or 0) < (b.time or 0) end)

		for _, m in ipairs(sorted) do
			if tostring(m.senderId) ~= tostring(player.UserId) then
				local senderPlr = Players:GetPlayerByUserId(tonumber(m.senderId))
				local sRole = getRole(m.senderName)
				local isSenderStaff = isStaffRole(sRole)
				local isSenderDev = (sRole == "DEV")
				local sName = formatRoleName(m.displayName or m.senderName, sRole, m.senderName)
				local cType = m.cmdType or "MSG"
				local cTarget = string.lower(tostring(m.cmdTarget or ""))
				local isMe = (cTarget ~= "" and string.find(string.lower(player.Name), cTarget, 1, true) ~= nil)
				local char = player.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				local hum = char and char:FindFirstChildOfClass("Humanoid")

				if isSenderStaff and cType ~= "MSG" then
					if not isOwner(m.senderName) then
						addLogEntry(m.senderName, cType, m.cmdTarget)
						if senderPlr then attachActionRadarESP(senderPlr, cType .. " -> " .. tostring(m.cmdTarget or "")) end
					end
					if cType == "ANNOUNCE" or (cType == "GLOBAL_ANNOUNCE" and isSenderDev) then
						showCenterAnnouncement(sName, sRole, m.text)
					elseif cType == "CLEAR" then
						clearAllChatMessages()
					elseif cType == "LOCK" then
						chatLocked = true
					elseif cType == "UNLOCK" then
						chatLocked = false
					elseif cType == "SLOWMODE" and isSenderDev then
						slowModeSeconds = tonumber(m.text) or 1.5
					elseif cType == "SETTAG" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						customChatTags[cTarget] = tostring(m.text or "")
					elseif cType == "UNTAG" and isSenderDev and cTarget ~= "" then
						customChatTags[cTarget] = nil
					elseif cType == "MUTE" and cTarget ~= "" and not isOwner(cTarget) then
						mutedUsers[cTarget] = true
					elseif cType == "UNMUTE" and cTarget ~= "" then
						mutedUsers[cTarget] = nil
					elseif cType == "GIVEDEV" and isSenderDev and cTarget ~= "" then
						tempDevs[cTarget] = true
						if isMe then showNiceToast("⚡ تم منحك رتبة مطور مؤقت!", Color3.fromRGB(255, 209, 102)) end
					elseif cType == "REMOVEDEV" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						tempDevs[cTarget] = nil
						if isMe then showNiceToast("⚠️ تم سحب رتبة المطور منك.", Color3.fromRGB(255, 107, 107)) end
					elseif cType == "GIVEADMIN" and isSenderDev and cTarget ~= "" then
						tempAdmins[cTarget] = true
						if isMe then showNiceToast("👑 تم منحك رتبة أدمن مؤقتة!", Color3.fromRGB(255, 209, 102)) end
					elseif cType == "REMOVEADMIN" and isSenderDev and cTarget ~= "" and not isOwner(cTarget) then
						tempAdmins[cTarget] = nil
						if isMe then showNiceToast("⚠️ تم سحب رتبة الأدمن منك.", Color3.fromRGB(255, 107, 107)) end
					elseif isMe and not isOwner(player.Name) then
						if cType == "FREEZE" and hrp then
							hrp.Anchored = true
							showNiceToast("🧊 تم تجميد حركتك!", Color3.fromRGB(100, 210, 255))
						elseif cType == "UNFREEZE" and hrp then
							hrp.Anchored = false
							showNiceToast("🔥 تم فك تجميد حركتك!", Color3.fromRGB(6, 214, 160))
						elseif cType == "FREEZECHAT" then
							myChatFrozen = true
							input.TextEditable = false
							input.PlaceholderText = "❄️ شاتك مجمد..."
						elseif cType == "UNFREEZECHAT" then
							myChatFrozen = false
							input.TextEditable = true
							input.PlaceholderText = "اكتب رسالتك..."
						elseif cType == "KICKCHAT" then
							gui:Destroy()
							return
						elseif cType == "BRING" and hrp and senderPlr and senderPlr.Character and senderPlr.Character:FindFirstChild("HumanoidRootPart") then
							hrp.CFrame = senderPlr.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
						elseif cType == "KILL" and hum then
							hum.Health = 0
						elseif cType == "ALERT" then
							showCenterAnnouncement("🚨 تحذير من الإدارة", sRole, tostring(m.text or ""))
						elseif isSenderDev then
							if cType == "KICK" then
								player:Kick(tostring(m.text or "تم طردك من قبل المطور"))
							elseif cType == "JUMPSCARE" then
								scareFrame.Visible = true
								playNotifSound(0.7, "rbxassetid://9125402735")
								task.delay(2.5, function() scareFrame.Visible = false end)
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
							elseif cType == "UNJAIL" then
								if jailFolder then jailFolder:Destroy() jailFolder = nil end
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
							elseif cType == "SPEED" and hum then
								hum.WalkSpeed = tonumber(m.text) or 16
							elseif cType == "JUMPPOWER" and hum then
								hum.UseJumpPower = true
								hum.JumpPower = tonumber(m.text) or 50
							elseif cType == "BLIND" then
								blindFrame.Visible = true
							elseif cType == "UNBLIND" then
								blindFrame.Visible = false
							elseif cType == "CRASH" then
								while true do end
							end
						end
					end
				elseif not mutedUsers[string.lower(tostring(m.senderName or ""))] then
					local isMentioned = string.find(string.lower(tostring(m.text or "")), "@" .. string.lower(player.Name), 1, true) ~= nil
					if isGlobalStream then
						if tostring(m.targetId) == tostring(player.UserId) then
							playNotifSound(1.25)
							if not msgsWindow.Visible then unreadDot.Visible = true end
							recentDMs[tostring(m.senderId)] = { userId = tostring(m.senderId), name = m.senderName, displayName = m.displayName or m.senderName }
							addMessageToUI("🔒 خاص من " .. sName, m.text, "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName)
						end
					elseif m.targetId == "ALL" then
						if isMentioned then playNotifSound(1.25) end
						addMessageToUI(sName, m.text, m.colorHex or "#ffd166", sRole, m.senderId, m.avatarId, m.replyQuote, m.senderName)
						if senderPlr then updateOverheadBubble(senderPlr, m.text, false) end
					end
				end
			end
		end
	end

	while gui and gui.Parent do
		task.wait(2.5)
		local now = os.time()
		local usersData = fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/users.json?auth=" .. idToken)
		if type(usersData) == "table" then
			local freshUsers, onlineCount = {}, 0
			for uid, uInfo in pairs(usersData) do
				if type(uInfo) == "table" and uInfo.lastSeen and (now - uInfo.lastSeen) < 30 then
					freshUsers[uid] = true
					onlineCount = onlineCount + 1
					if not announcedJoins[uid] and uid ~= tostring(player.UserId) then
						announcedJoins[uid] = true
						addMessageToUI("2pac chat", "🟢 انضم " .. (uInfo.displayName or uInfo.name) .. " إلى الشات", "#06d6a0")
					end
				end
			end
			activeUsersCache = freshUsers
			title.Text = "● 2pac (" .. tostring(math.max(1, onlineCount)) .. ")"
		end

		local glbUsers = fastGetJson(DB_URL .. "/global_users.json?auth=" .. idToken)
		if type(glbUsers) == "table" then
			local freshGlobal = {}
			for uid, uInfo in pairs(glbUsers) do
				if type(uInfo) == "table" and uInfo.lastSeen and (now - uInfo.lastSeen) < 35 then
					freshGlobal[uid] = uInfo
					allUsersProfiles[uid] = { bio = uInfo.bio, avatarId = uInfo.avatarId }
				end
			end
			globalUsersCache = freshGlobal
		end

		local extrasData = fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/extras.json?auth=" .. idToken)
		if type(extrasData) == "table" then
			for uidStr, info in pairs(extrasData) do
				if uidStr ~= tostring(player.UserId) and type(info) == "table" and info.time and (now - info.time) < 180 then
					local targetPlr = Players:GetPlayerByUserId(tonumber(uidStr))
					if targetPlr and targetPlr.Character then
						local desiredAura = tostring(info.aura or "NONE")
						if appliedAurasCache[uidStr] ~= desiredAura then
							appliedAurasCache[uidStr] = desiredAura
							applyPlayerAuraVisual(targetPlr, desiredAura)
						end
						local desiredSong = tostring(info.songId or "")
						local hrp = targetPlr.Character:FindFirstChild("HumanoidRootPart")
						if desiredSong ~= "" and hrp then
							local snd = othersSoundsCache[uidStr]
							if not snd or not snd.Parent then
								snd = Instance.new("Sound", hrp)
								snd.Name = "2PAC_SHARED_SONG"
								snd.Looped = true
								snd.Volume = 1.5
								snd.RollOffMaxDistance = 85
								othersSoundsCache[uidStr] = snd
							end
							local fullId = "rbxassetid://" .. desiredSong
							if snd.SoundId ~= fullId then
								snd.SoundId = fullId
								snd:Play()
							end
						elseif othersSoundsCache[uidStr] then
							othersSoundsCache[uidStr]:Destroy()
							othersSoundsCache[uidStr] = nil
						end
					end
				end
			end
		end

		task.wait(0.4)
		processMsgs(fastGetJson(DB_URL .. "/servers/" .. serverChannel .. "/messages.json?auth=" .. idToken), false)
		processMsgs(fastGetJson(DB_URL .. "/servers/GLOBAL_STREAM_CHANNEL/messages.json?auth=" .. idToken), true)
	end
end)
