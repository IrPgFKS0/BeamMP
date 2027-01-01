-- Copyright (C) 2024 BeamMP Ltd., BeamMP team and contributors.
-- Licensed under AGPL-3.0 (or later), see <https://www.gnu.org/licenses/>.
-- SPDX-License-Identifier: AGPL-3.0-or-later

--- MPModManager API.
--- Author of this documentation is Titch
--- @module MPModManager


local M = {}

local serverMods = {} -- multiplayerModName1, multiplayerModName2
local serverModDisplayNames = {} -- raw mod names for the UI (0.39 Vue current-server view)
local whitelist = {"multiplayerbeammp", "beammp", "translations", "beamng_earth"} -- LAN p13h127: + beamng_earth, the copy its own app installs and updates; these mods won't be activated or deactivated
local hasMods = false
-- LAN p13h109: local mods BeamMP turned off this session because the server serves its own copy of the
-- same mod as 'multiplayer'..name (e.g. BeamNG.Earth: the app installs beamng_earth, an Earth server
-- serves beamng_earth.zip). cleanUpSessionMods turns them back on and the served copy off: this build
-- keeps served copies between sessions, and an active served copy beside the player's own copy mounts
-- two versions of one mod in single player once the player's tooling turns its copy back on.
local twinsTurnedOff = {}
local deactivateMod = core_modmanager.deactivateMod

--TODO: build handler for repo mod downloads

function queueExtensionToLoad(extension)  -- temporary workaround for mods still using that function
	guihooks.trigger("toastrMsg", {type="error", title="queueExtensionToLoad", msg="This function is deprecated, please use setExtensionUnloadMode() instead."})
	log('E','queueExtensionToLoad', 'This function is deprecated, please use setExtensionUnloadMode() instead.')
	setExtensionUnloadMode(extension, 'manual')
end

--- Check if a mod is allowed according to the servers mods
-- @param modName string The mod in question to check
-- @return boolean
-- @usage MPModManager.isModAllowed('...')
local function isModAllowed(modName)
	for _,v in pairs(serverMods) do -- checking for server mods
		if string.lower(v) == string.lower(modName) then --[[ log('M', 'isModAllowed', modName .. ' is allowed.') ]] return true end
	end
	--log('W', 'isModAllowed', modName .. ' is not allowed.')
	return false
end

--- Check if a mod is whitelisted according to BeamMP core set E.g. itself, BeamMP.
-- @param modName string The mod in question to check
-- @return boolean
-- @usage MPModManager.isModWhitelisted('...')
local function isModWhitelisted(modName)
	for _,v in pairs(whitelist) do
		if string.lower(v) == string.lower(modName) then --[[log('M', 'isModWhitelisted', modName .. ' is whitelisted.')]] return true end
	end
	return false
end

-- LAN p13h127: the player's own copy of a whitelisted mod stays on in a session, so when the server sends the same mod
-- its copy ('multiplayer'..name) stays off: never two versions of one mod mounted. A player without an own copy, or
-- with it switched off, gets the server's as before.
local function lanOwnCopyRuns(modname)
	local own = string.lower(modname):match("^multiplayer(.+)$")
	if not own or not isModWhitelisted(own) then return false end
	local mod = core_modmanager.getModDB and core_modmanager.getModDB(own)
	return mod ~= nil and mod.active == true and mod.dirname ~= "/mods/multiplayer/"
end

--- Check if a mod is allowed (Calls isModAllowed and isModWhitelist)
-- If it is now allowed we disable it, if it is in the multiplayer folder we also delete it as this is maintained by BeamMP
-- @param mod table The mod in question to check
-- @usage MPModManager.isModAllowed('...')
local function checkMod(mod) --TODO: might have a flaw with repo mods as their name is the repo ID and not the zip name
	--log('M', 'checkMod', 'Checking mod.modname: '..mod.modname)
	local modname = mod.modname
	local modAllowed = isModAllowed(modname)
	local modWhitelisted = isModWhitelisted(modname)

	if modWhitelisted then return end -- don't do anything with whitelisted mods
	if lanOwnCopyRuns(modname) then -- LAN p13h127
		if mod.active then
			log('M', 'checkMod', "LAN: "..modname.." off, the player's own copy of it is active")
			deactivateMod(modname)
		end
		return
	end

	if not modAllowed and mod.active then
		log('W', 'checkMod', "This mod should not be running: "..modname)
		deactivateMod(modname)
		if mod.dirname == '/mods/multiplayer/' then
			core_modmanager.deleteMod(modname)
		elseif isModAllowed('multiplayer'..modname) then
			twinsTurnedOff[modname] = true -- LAN: the server serves this same mod; ours comes back at leave
		end
	elseif modAllowed and not mod.active then
		log('W', 'checkMod', 'Inactive Mod but Should be Active: '..modname)
		core_modmanager.activateMod(modname)--'/mods/'..string.lower(v)..'.zip')
	elseif modAllowed and mod.active then
		log('M', 'checkMod', modname..' is already active. Not doing anything.')
	else
		--log('M', 'checkMod', modname..' is none of the above.')
	end
end

--- BeamNG function from extensions/core/modmanager.lua
-- @param path string The raw mod file path
-- @return string modname The cleaned modname from the mod file path
local function getModNameFromPath(path) 
	local modname = string.lower(path)
	modname = modname:gsub('/mods/', '')
	modname = modname:gsub('repo/', '')
	modname = modname:gsub('unpacked/', '')
	modname = modname:gsub('/', '')
	modname = modname:gsub('.zip$', '')
	return modname
end

--- The mods json object which the game manages.
-- @return table mods The mods according to the game managed db
local function getModList()
	-- LAN p13h121: upstream BeamMP#1027 (open), its getModList part as written (its deferred db.json writes are
	-- not taken). The mod manager's in-memory list is always current and avoids re-reading and parsing db.json,
	-- which is large with many mods. The copy keeps callers that switch mods off while iterating safe.
	if core_modmanager and core_modmanager.getMods and core_modmanager.isReady and core_modmanager.isReady() then
		local mods = {}
		for modname, mod in pairs(core_modmanager.getMods()) do
			mods[modname] = mod
		end
		return mods
	end
	local modsDB = jsonReadFile("mods/db.json")
	return modsDB and modsDB.mods or {}
end

local waitForFilesChanged = false

--- Check the game mod list against BeamMP's expected
local function checkAllMods() --add counters?
	log('M', 'checkAllMods', 'Checking all mods...')
	for modname, mod in pairs(getModList()) do
		checkMod(mod)
	end
end

-- LAN p13h115 (option skipLoadedModsOnJoin, default on since p13h116; off = upstream's loop): this build keeps the served mods mounted between
-- sessions, so at a join nearly every zip in /mods/multiplayer is already mounted, active and unchanged.
-- Re-adding one makes the game read the zip, raise change events for all its files and rewrite mods/db.json
-- (~0.3 s each, ~30 s for 100 mods), and re-adding BeamMP.zip itself or a mod with a Vue page reloads every
-- mod's UI under the server browser (it loses its styles until the loading screen).
-- True for a zip that needs no re-add: BeamMP itself, or a mod the game's DB has active at this path, still
-- mounted, with the size and times it had when it was last added.
local function lanAlreadyLoaded(file)
	local modname = getModNameFromPath(file)
	if isModWhitelisted(modname) then return FS:isMounted(file) end
	local mod = core_modmanager.getModDB and core_modmanager.getModDB(modname)
	if not mod or not mod.active or mod.fullpath ~= file or not FS:isMounted(file) then return false end
	local was, now = mod.stat, FS:stat(file)
	return was ~= nil and now ~= nil and was.filesize == now.filesize and was.modtime == now.modtime and was.createtime == now.createtime
end

-- LAN p13h115: the game records a zip's stat only when it creates the DB entry, so a zip updated under the same
-- name (BeamMP.zip, beamng_earth.zip) would never match again. Called right before a re-add, whose own save
-- of mods/db.json then carries the stat of the file being added.
-- LAN p13h117: a zip replaced on disk while it is mounted (the launcher's sync of an updated server mod) stays
-- mounted on the OLD archive, because the game mounts only what is not mounted: the new version's files are
-- listed but cannot be opened (2026-11-12, beamng_earth.zip: "cannot open /scripts/.../modScript.lua", then
-- ui/apps.lua:129 on its new app.json). Unmounted here, the re-add mounts the file that is on disk now.
local function lanBeforeReAdd(file)
	local mod = core_modmanager.getModDB and core_modmanager.getModDB(getModNameFromPath(file))
	if not mod or mod.fullpath ~= file then return end
	local was, now = mod.stat, FS:stat(file)
	if was and now and FS:isMounted(file) and not (was.filesize == now.filesize and was.modtime == now.modtime and was.createtime == now.createtime) then
		log('W', 'loadServerMods', "LAN: "..tostring(file).." changed on disk while mounted, mounting the new file")
		FS:unmount(file)
	end
	mod.stat = now
end

--- Load the Servers mods, these are put in by the BeamMP Launcher
local function loadServerMods()
	log('W', 'loadServerMods', 'loadServerMods')

	local modsDir = FS:findFiles("/mods/multiplayer", "*.zip", -1, false, false)

    core_jobsystem.create(function(job)
		local amount = #modsDir
        local batchSize = 5
		local core_modmanager_workOffChangedMod = core_modmanager.workOffChangedMod
		local lanSkip = settings.getValue("skipLoadedModsOnJoin") and true or false -- LAN p13h115
		local lanSkipped = 0
        for i = 1, amount, batchSize do
            for j = i, math.min(i + batchSize - 1, amount) do
                if lanOwnCopyRuns(getModNameFromPath(modsDir[j])) then -- LAN p13h127: a new zip would be mounted beside it
                    lanSkipped = lanSkipped + 1
                elseif lanSkip and lanAlreadyLoaded(modsDir[j]) then -- LAN p13h115
                    lanSkipped = lanSkipped + 1
                else
                    if lanSkip then lanBeforeReAdd(modsDir[j]) end
                    -- LAN p13h117: a raise in the game's re-add (its file-change hooks run inside it) used to end
                    -- this job, so the map was never requested and the join hung on every machine
                    local ok, err = pcall(core_modmanager_workOffChangedMod, modsDir[j], 'added')
                    if not ok then log('E', 'loadServerMods', "LAN: adding "..tostring(modsDir[j]).." raised, the join continues: "..tostring(err)) end
                end
            end
            job.sleep(0)
        end
		if lanSkip then log('M', 'loadServerMods', "LAN: "..lanSkipped.." of "..amount.." multiplayer zip(s) already loaded, "..(amount - lanSkipped).." re-added") end
        local ok, err = pcall(checkAllMods) -- LAN p13h117: same reason, the map request below must always go out
        if not ok then log('E', 'loadServerMods', "LAN: checkAllMods raised, the join continues: "..tostring(err)) end
        MPCoreNetwork.requestMap()
    end)
end

--- Verify that the servers mods have been loaded by the game.
-- Currently not properly functioning / missing functionality
local function verifyMods() --TODO: improve and actually implement this
	local verifyTable = {}
	for _,v in pairs(serverMods) do
		verifyTable[v] = false
	end
	for _,v in pairs(getModList()) do
		for _,n in pairs(serverMods) do
			if v.modname == n then verifyTable[n] = true end
		end
	end
end

--- Cleanup the mods from the ended session ready for another.
local function cleanUpSessionMods()
	-- LAN-only build: PERSIST synced mods between sessions. The original here
	-- called core_modmanager.deleteMod() on every multiplayer mod on each
	-- leave/startup, which wiped /mods/multiplayer and forced the launcher to
	-- re-copy (and a fresh client to re-download) the entire set every session.
	-- We keep them on disk instead. We still tally them so hasMods / the
	-- leave-reload flow below behaves exactly as before; we just don't delete.
	-- (Trade-off: the mods stay mounted, so they are also active in single
	-- player. Clear /mods/multiplayer manually if you want them gone, or restore
	-- the core_modmanager.deleteMod(modname) call to get the original behaviour.)
	local mods = getModList() or {}
	-- LAN p13h109: the player's own copies of mods the server also served (twinsTurnedOff): the served
	-- copy off, the player's copy back on, as it was before the session.
	for name in pairs(twinsTurnedOff) do
		local served, own = mods['multiplayer'..name], mods[name]
		if served and served.active then deactivateMod('multiplayer'..name) end
		if own and not own.active then core_modmanager.activateMod(name) end
		log('M', 'cleanUpSessionMods', "LAN build: "..name.." back on, the server's copy of it off")
	end
	twinsTurnedOff = {}
	local count = 0
	for modname, mod in pairs(mods) do
		if mod.dirname == "/mods/multiplayer/" and modname ~= "multiplayerbeammp" then
			hasMods = true
			count = count + 1
			-- core_modmanager.deleteMod(modname) -- disabled: persist mods between sessions
			-- LAN p13h109: a served copy left ACTIVE beside the player's own ACTIVE copy of the same mod (a
			-- start after the player's tooling turned its copy back on): the player's copy wins.
			local own = mods[modname:sub(#"multiplayer" + 1)]
			if mod.active and own and own.active and own.dirname ~= "/mods/multiplayer/" then
				deactivateMod(modname)
				log('M', 'cleanUpSessionMods', "LAN build: "..modname.." off, the player's own copy of it is active")
			end
		end
	end
	log('M', "cleanUpSessionMods", "LAN build: keeping "..count.." multiplayer mod(s) (persistent)")
end

--- Set the servers mods as a string in Lua for loading and checking
-- Called from MPCoreNetwork
-- @param modsString string The mod string from the server
-- @usage MPModManager.setServerMods('...')
local function setServerMods(modsString) 
	if modsString == "" then
		log('M', 'setServerMods', 'Received no mods.')
		serverMods = {}
		serverModDisplayNames = {}
		guihooks.trigger("onBeamMPServerModsChanged", serverModDisplayNames)
		return
	end
	log('W', 'setMods', modsString)
	local mods = {}
	if (modsString) then -- takes: mod1.zip;mod2.zip;mod3.zip, returns a table of mod1,mod2,mod3
		for mod in string.gmatch(modsString, "([^;]+)") do
			local modFileName = mod:gsub("%.zip;*$","")
			table.insert(mods, modFileName)
		end
	end
	log('M', 'setServerMods', 'Server Mods set to: ' .. dumps(mods))
	serverModDisplayNames = {}
	for key, modName in ipairs(mods) do -- mods in a directory deeper than /mods/ have "<directory name> + modname" as their mod name
		serverModDisplayNames[key] = modName -- raw name for the UI (0.39 Vue current-server view)
		mods[key] = string.lower('multiplayer'..modName)
	end
	serverMods = mods
	guihooks.trigger("onBeamMPServerModsChanged", serverModDisplayNames)
end

--- Returns the raw (display) names of the current server's mods. Called by the 0.39
-- Vue UI (current-server view / mods card) through the extension bridge.
-- @usage MPModManager.getServerMods()
local function getServerMods()
	local result = {}
	for index, modName in ipairs(serverModDisplayNames) do
		result[index] = modName
	end
	return result
end

--- A BeamNG event that is called when a mod is loaded by the games mod manager
-- @param mod table The loaded mod information
local function onModActivated(mod)
	log('M', 'onModActivated', mod.modname)
	if MPCoreNetwork.isMPSession() then
		checkMod(mod)
	end
end


local original_registerCoreModule

--- This prevents mods from registering extensions as core modules, which don't get unloaded without a lua reload
local function extensionLoader()
	original_registerCoreModule = registerCoreModule
	registerCoreModule = function(modulePath)
		--log('M', 'extensionLoader', modulePath)
		local debug = debug.getinfo(2)
		--dump(debug)
		debug = string.lower(debug.source)
		if string.match(debug, "beammp") then
			--log('W', 'extensionLoader', "Source is BeamMP! ".. debug)
		original_registerCoreModule(modulePath)
		elseif string.match(debug, "modscript") then
			log('W', 'extensionLoader', "Modscript attempting to register a core module! Falling back to setExtensionUnloadMode(arg, \"auto\") " .. debug)
			extensionName = extensions.luaPathToExtName(modulePath)
			setExtensionUnloadMode(extensionName, "auto")
		else
			log('W', 'extensionLoader', "Source is not BeamMP or a modscript, running original function! " .. debug)
			original_registerCoreModule(modulePath)
		end
	end
end

local original_Unsubscribe

M.repositoryReplacer = function() --TODO: if this function is called onExtensionLoaded core_repository is not loaded yet at that time
	if not core_repository and not core_repository.modUnsubscribe then log('W', 'repositoryReplacer', 'core_repository not loaded yet') return end
	original_Unsubscribe = core_repository.modUnsubscribe
	core_repository.modUnsubscribe = function(mod_id)
		if MPCoreNetwork and MPCoreNetwork.isMPSession() then
			log('W', 'replaceStuff', 'mod_id: ' .. mod_id)
			for k,modName in pairs(serverMods) do
				if modName == mod_id then
					log('W', 'repositoryReplacer', 'You cannot remove session mods! Quit the multiplayer session to remove mods.')
					return
				else
					original_Unsubscribe(mod_id)
				end
			end
		else
			original_Unsubscribe(mod_id)
		end
	end
end

--- Triggered by BeamNG when the lua mod is loaded by the modmanager system.
-- We use this to apply BeamMP defaults, cleanup the mods ahead of mp use and ensure our modloader is used
local function onExtensionLoaded()
	if VersionCheck then
		VersionCheck.onInit = function()
			local modLocation = FS:findOverrides("lua/ge/extensions/VersionCheck.lua")[1]
			local message = "."
			if modLocation ~= nil then
				message = ", the mod is located at: " .. modLocation
			end
			core_jobsystem.create(function(job)
				job.sleep(8)
				guihooks.trigger("toastrMsg", {type="error", title="BeamMP has detected an incompatible mod", msg="Possibly broken lua code has been found and disabled" .. message, config={closeButton=true, timeOut=0, extendedTimeOut=0}}) 
			end)
			print("Possibly malicous lua code has been found and disabled" .. message)
		end
	end

	log('I', 'onExtensionLoaded','Amount of files in content/vehicles/: ' .. tostring(#FS:directoryList("/content/vehicles/")))
	log('I', 'onExtensionLoaded','Amount of files in content/levels/: ' .. tostring(#FS:directoryList("/content/levels/")))
	log('I', 'onExtensionLoaded','Amount of files in content/: ' .. tostring(#FS:directoryList("/content/")))
	extensions.printExtensions()

	cleanUpSessionMods()
	--extensionLoader()
	--M.replaceStuff()
end

--- Triggered by BeamNG when the lua mod is unloaded by the modmanager system.
-- We use this to restore core module defintions
local function onExtensionUnloaded() -- restore functions back to their default values
	--registerCoreModule = original_registerCoreModule and original_registerCoreModule
	if core_repository then core_repository.modUnsubscribe = original_Unsubscribe and original_Unsubscribe end
end

--- This is used to ensure the cleanup of the mods from the mod manager is done at the end of the session.
local function onServerLeave()
	if MPCoreNetwork.isMPSession() or MPCoreNetwork.isGoingMPSession() then
		log('W', 'onServerLeave', 'MPModManager')
		serverMods = {}
		serverModDisplayNames = {}
		guihooks.trigger("onBeamMPServerModsChanged", serverModDisplayNames)
		cleanUpSessionMods() -- removes any leftover session mods
	end
end

local requestLuaReload = false

--- Reload lua but with a 0.5 second delay to allow other states to refresh
local function reloadLuaReloadWithDelay()
	if hasMods then -- don't reload if server doesn't contain mods
		requestLuaReload = true
	end
end
local reloadTimer = 0

--- onUpdate is a game eventloop function. It is called each frame by the game engine.
-- @param dt float
local function onUpdate(dt)
	if requestLuaReload then
		reloadTimer = reloadTimer + dt
		if reloadTimer >= 0.5 then Lua:requestReload() end
	end
end

M.reloadLuaReloadWithDelay = reloadLuaReloadWithDelay
M.cleanUpSessionMods = cleanUpSessionMods
M.isModWhitelisted = isModWhitelisted
M.loadServerMods = loadServerMods
M.setServerMods = setServerMods
M.getServerMods = getServerMods -- 0.39 Vue UI (current-server view / mods card)
M.checkAllMods = checkAllMods
M.isModAllowed = isModAllowed
M.getModList = getModList
M.verifyMods = verifyMods
--events
M.onExtensionLoaded = onExtensionLoaded
M.onExtensionUnloaded = onExtensionUnloaded
M.onModActivated = onModActivated
M.onBeamMPServerLeave = onServerLeave
M.onExit = cleanUpSessionMods
M.onUpdate = onUpdate
M.onInit = function() setExtensionUnloadMode(M, "manual") end

return M
