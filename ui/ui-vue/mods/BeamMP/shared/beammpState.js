import { computed, ref } from "vue"
import { useBridge } from "@/bridge"

// useBridge is a Vue composable, so initialise it from useBeamMPState() while
// component setup is active, then retain its API for this shared state module.
let bridgeApi

const DEFAULT_FILTERS = {
  searchText: "",
  playerCountMin: 0,
  playerCountMax: 64,
  sliderMaxModSize: 80530,
  selectedMaps: [],
  selectedServerVersions: [],
  selectedTags: [],
  excludeSelectedTags: false,
  selectedServerLocations: [],
  excludeSelectedServerLocations: false,
  excludeSelectedMaps: false,
  matchAll: true,
}

const tagThemes = {
  Freeroam: "",
  Roleplay: "",
  Economy: "",
  Traffic: "",
  Drift: "",
  Crawling: "",
  Touge: "",
  Offroad: "",
  Challenge: "",
  "Gamemode:Racing": "",
  "Gamemode:Rally": "",
  "Gamemode:Drag": "",
  "Gamemode:Derby": "",
  "Gamemode:Infection": "",
  "Gamemode:Cops-Robbers": "",
  "Gamemode:Delivery": "",
  "Gamemode:Sumo": "",
  Scenarios: "",
  Events: "",
  Modded: "",
  Vanilla: "",
  Moderated: "",
}

const officialMaps = [
  "Automation Test Track",
  "Autotest",
  "Cliff",
  "Derby",
  "Driver Training",
  "East Coast Usa",
  "Garage V2",
  "Glow City",
  "Gridmap",
  "Gridmap V2",
  "Hirochi Raceway",
  "Industrial",
  "Italy",
  "Johnson Valley",
  "Jungle Rock Island",
  "Showroom V2",
  "Small Island",
  "Smallgrid",
  "Template",
  "Utah",
  "West Coast Usa",
]

// LAN: declared before `state` -- its initializer calls loadLanPlayerName at module eval
const LAN_PLAYER_NAME_KEY = "lanPlayerName"

function loadLanPlayerName() {
  try {
    return String(window.localStorage.getItem(LAN_PLAYER_NAME_KEY) || "")
  } catch (error) {
    return ""
  }
}

// LAN p13h122: upstream BeamMP#1022 (open). The game re-evaluates this file whenever it reloads the UI mods (every
// time a file under /ui/ui-vue/mods/ changes, e.g. when a server mod with a Vue UI is mounted while joining). The
// state and the event listeners are kept on globalThis so that a fresh copy carries on with the same connection,
// download progress and server list instead of starting empty while the previous copy's listeners keep updating a
// state nothing displays any more. (LAN: a key a newer copy of this file adds is filled into the kept state.)
const shared = globalThis.__beammpUiShared || (globalThis.__beammpUiShared = { state: null, listenersReady: false })

const freshState = {
  isReady: ref(false),
  tosAccepted: ref(localStorage.getItem("tosAccepted") === "true"),
  launcherConnected: ref(false),
  loggedIn: ref(false),
  loginError: ref(""),
  auth: ref({}),
  beammpMetrics: ref({
    players: "...",
    servers: "...",
    beammpGameVer: "...",
    beammpLauncherVer: "...",
  }),
  servers: ref([]),
  loadingOverlayVisible: ref(false),
  loadingStatus: ref(""),
  downloadingMods: ref([]),
  selectedServerId: ref(""),
  securityPromptVisible: ref(false),
  securityPromptMessage: ref(""),
  filters: ref(loadFilters()),
  favorites: ref([]),
  recents: ref(loadRecents()),
  view: ref("servers"),
  // LAN: the local player name (no BeamMP account on a LAN fork). Persisted in
  // localStorage AND pushed to Lua (the launcher persists it too), same as the
  // 0.38 Angular menu did. NOTE: LAN_PLAYER_NAME_KEY and loadLanPlayerName are
  // declared ABOVE this literal -- the initializer runs at module eval, and a
  // const declared below it would be in its temporal dead zone (the resulting
  // ReferenceError was silently eaten by the try/catch, so the localStorage
  // fast-path always returned "" until the launcher-name seed arrived).
  lanPlayerName: ref(loadLanPlayerName()),
}
if (shared.state) {
  for (const key of Object.keys(freshState)) {
    if (!(key in shared.state)) shared.state[key] = freshState[key]
  }
} else {
  shared.state = freshState
}
const state = shared.state

// LAN: set the name other players see. Persists locally and tells Lua/the launcher.
function setLanPlayerName(name) {
  const trimmed = String(name || "").trim()
  if (!trimmed) return false
  state.lanPlayerName.value = trimmed
  try {
    window.localStorage.setItem(LAN_PLAYER_NAME_KEY, trimmed)
  } catch (error) {
    /* private mode / storage disabled -- the Lua push below still applies it */
  }
  extensionCommand("MPCoreNetwork", "setPlayerName", `"${trimmed.replace(/["\\]/g, "")}"`)
  return true
}

let lastExtensionErrorNotificationAt = 0
const EXTENSION_ERROR_NOTIFICATION_COOLDOWN_MS = 10000
const LUA_IDENTIFIER_PATTERN = /^[A-Za-z_][A-Za-z0-9_]*$/

function engineLua(command, callback) {
  bridgeApi.engineLua(command, callback)
}

function luaCall(command) {
  return new Promise(resolve => {
    engineLua(command, data => resolve(data))
  })
}

function extensionInvocation(extensionName, methodName, args = "") {
  if (!LUA_IDENTIFIER_PATTERN.test(extensionName) || !LUA_IDENTIFIER_PATTERN.test(methodName)) {
    throw new Error(`Invalid BeamMP extension call: ${extensionName}.${methodName}`)
  }

  const callArgs = String(args || "").trim()
  const missingExtension = bridgeApi.serializeToLua(`Extension ${extensionName} is not loaded.`)
  const missingMethod = bridgeApi.serializeToLua(`Method ${extensionName}.${methodName} is not available.`)

  return `(function() `
    + `local _extension = ${extensionName}; `
    + `if not _extension then return {ok=false, error=${missingExtension}} end; `
    + `local _method = _extension.${methodName}; `
    + `if type(_method) ~= "function" then return {ok=false, error=${missingMethod}} end; `
    + `local _ok, _value = pcall(_method${callArgs ? `, ${callArgs}` : ""}); `
    + `if not _ok then return {ok=false, error=tostring(_value)} end; `
    + `return {ok=true, value=_value} `
    + `end)()`
}

function notifyExtensionError(extensionName, methodName, error) {
  const operation = `${extensionName}.${methodName}`
  const detail = String(error || "The Lua call did not return a status.")
  const message = `${operation} failed. ${detail}`
  const now = Date.now()

  console.error(`[BeamMP] ${message}`)
  if (now - lastExtensionErrorNotificationAt < EXTENSION_ERROR_NOTIFICATION_COOLDOWN_MS) return

  lastExtensionErrorNotificationAt = now
  const notification = bridgeApi.serializeToLua({
    type: "error",
    title: "BeamMP error",
    msg: message,
    config: {
      closeButton: true,
      timeOut: 8000,
      extendedTimeOut: 2000,
    },
  })
  engineLua(`guihooks.trigger("toastrMsg", ${notification})`)
}

async function invokeExtension(extensionName, methodName, args = "") {
  let invocation
  try {
    invocation = extensionInvocation(extensionName, methodName, args)
  } catch (error) {
    notifyExtensionError(extensionName, methodName, error?.message)
    return { ok: false }
  }

  const result = await luaCall(invocation)
  if (!result?.ok) {
    notifyExtensionError(extensionName, methodName, result?.error)
    return { ok: false }
  }
  return result
}

async function extensionCommand(extensionName, methodName, args = "") {
  const result = await invokeExtension(extensionName, methodName, args)
  return Boolean(result.ok)
}

async function extensionCall(extensionName, methodName, args = "") {
  const result = await invokeExtension(extensionName, methodName, args)
  return result.ok ? result.value : undefined
}

function encodeBase64(input) {
  return btoa(new TextEncoder().encode(input).reduce((acc, byte) => acc + String.fromCharCode(byte), ""))
}

function decodeBase64(input) {
  return new TextDecoder().decode(Uint8Array.from(atob(input), c => c.charCodeAt(0)))
}

function loadRecents() {
  const encoded = localStorage.getItem("recents")
  if (!encoded) return []
  try {
    return JSON.parse(decodeBase64(encoded))
  } catch {
    try {
      return JSON.parse(encoded)
    } catch {
      return []
    }
  }
}

function saveRecents() {
  localStorage.setItem("recents", encodeBase64(JSON.stringify(state.recents.value)))
}

function loadFilters() {
  const fromStorage = JSON.parse(localStorage.getItem("serverListOptions") || "null")
  const merged = {
    ...DEFAULT_FILTERS,
    ...(fromStorage || {}),
  }
  if (!Array.isArray(merged.selectedMaps)) merged.selectedMaps = []
  if (!Array.isArray(merged.selectedServerVersions)) merged.selectedServerVersions = []
  if (!Array.isArray(merged.selectedTags)) merged.selectedTags = []
  if (!Array.isArray(merged.selectedServerLocations)) merged.selectedServerLocations = []
  return merged
}

function saveFilters() {
  localStorage.setItem("serverListOptions", JSON.stringify(state.filters.value))
}

function stripCustomFormatting(name = "") {
  return name.replace(/\^[0-9a-frlmnop*]/gi, "")
}

function smoothMapName(map = "") {
  if (!map) return ""
  const stripped = map.replace("/info.json", "").split("/").pop()
  return String(stripped || "")
    .replace(/_/g, " ")
    .replace(/-/g, " ")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/\b\w/g, m => m.toUpperCase())
}

function formatBytes(bytes = 0, decimals = 2) {
  const numericBytes = Number(bytes)
  if (!Number.isFinite(numericBytes) || numericBytes <= 0) return "0 Bytes"
  const k = 1024
  const dm = decimals < 0 ? 0 : decimals
  const sizes = ["Bytes", "KB", "MB", "GB", "TB", "PB", "EB", "ZB", "YB"]
  const i = Math.floor(Math.log(numericBytes) / Math.log(k))
  return `${parseFloat((numericBytes / Math.pow(k, i)).toFixed(dm))} ${sizes[i]}`
}

function normalizeServer(server, listIndex) {
  const endpoint = `${server?.ip}:${server?.port}`
  // LAN: a renamed favorite carries customName -- prefer it over the server's real
  // name so the rename persists across reloads (rebuilding from sname alone was the
  // original "renames don't stick" bug in the 0.38 menu).
  const displayName = server?.customName || server?.sname || server?.name || ""
  return {
    ...server,
    strippedName: stripCustomFormatting(displayName),
    sortName: stripCustomFormatting(displayName).toLowerCase(),
    mapName: smoothMapName(server?.map || ""),
    endpoint,
    id: Number.isInteger(listIndex) ? `${endpoint}#${listIndex}` : endpoint,
    tagsList: formatServerTags(server?.tags || ""),
  }
}

function modList(mods = "") {
  if (!mods) return []
  return mods
    .split(";")
    .map(m => m.trim())
    .filter(Boolean)
    .map(m => m.split("/").pop().replace(".zip", ""))
    .sort((a, b) => a.localeCompare(b))
}

function formatRawTag(rawTag) {
  const parts = rawTag.trim().split(":")
  return {
    raw: rawTag.trim(),
    text: parts[1] || rawTag.trim(),
    prefix: parts[0],
    theme: tagThemes[rawTag.trim()] ?? null,
  }
}

function formatServerTags(commaList = "") {
  return commaList
    .split(",")
    .map(tag => tag.trim())
    .filter(Boolean)
    .map(formatRawTag)
}

function applyFilters(items, view) {
  const f = state.filters.value
  const tags = (f.selectedTags || []).map(tag => String(tag.raw || tag).toLowerCase())
  const maps = f.selectedMaps || []
  const versions = f.selectedServerVersions || []
  const locations = f.selectedServerLocations || []

  return items.filter(server => {
    if (view === "official" && !server.official) return false
    if (view === "featured" && !server.featured) return false
    if (view === "partner" && !server.partner) return false

    if (view === "favorites" && !isFavorite(server)) return false
    if (view === "recent" && !isRecent(server)) return false

    if (f.searchText && !server.strippedName.toLowerCase().includes(f.searchText.toLowerCase())) return false

    const checks = []

    checks.push(Number(server.players || 0) >= Number(f.playerCountMin ?? 0))
    checks.push(Number(server.players || 0) <= Number(f.playerCountMax ?? 100))

    if (server.modstotalsize) {
      checks.push((Number(f.sliderMaxModSize) * 1048576) >= Number(server.modstotalsize))
    }

    if (maps.length > 0) {
      checks.push(f.excludeSelectedMaps
        ? !maps.includes(server.mapName)
        : maps.includes(server.mapName))
    }

    if (versions.length > 0) {
      checks.push(versions.includes(`v${server.version}`))
    }

    if (locations.length > 0) {
      checks.push(f.excludeSelectedServerLocations
        ? !locations.includes(server.location)
        : locations.includes(server.location))
    }

    if (tags.length > 0) {
      const lowerTags = (server.tags || "").toLowerCase().split(",").map(t => t.trim())
      const matched = tags.filter(tag => lowerTags.includes(tag)).length
      checks.push(f.excludeSelectedTags
        ? matched === 0
        : f.matchAll ? matched === tags.length : matched > 0)
    }

    return checks.every(Boolean)
  })
}

function readServerList(data) {
  const list = Array.isArray(data) ? data : []
  state.servers.value = list.map((server, index) => normalizeServer(server, index))
  if (state.selectedServerId.value) {
    const exists = state.servers.value.some(server => server.id === state.selectedServerId.value)
    if (!exists) state.selectedServerId.value = ""
  }
}

function isFavorite(server) {
  return state.favorites.value.some(f => `${f.ip}:${f.port}` === server.endpoint)
}

function isRecent(server) {
  return state.recents.value.some(r => `${r.ip}:${r.port}` === server.endpoint)
}

function addRecent(server) {
  if (!server) return
  const endpoint = `${server.ip}:${server.port}`
  const trimmed = state.recents.value.filter(r => `${r.ip}:${r.port}` !== endpoint)
  const {
    id,
    endpoint: ignoredEndpoint,
    tagsList,
    ...persistedServer
  } = server
  trimmed.push({
    ...persistedServer,
    ip: server.ip,
    port: server.port,
    sname: server.sname || server.name || endpoint,
    strippedName: server.strippedName || stripCustomFormatting(server.sname || server.name || endpoint),
    addTime: Date.now(),
  })
  state.recents.value = trimmed.slice(-50)
  saveRecents()
}

function saveFavorites() {
  const encoded = encodeBase64(JSON.stringify(state.favorites.value))
  extensionCommand("MPConfig", "setFavorites", `'${encoded}'`)
}

async function loadFavorites() {
  const data = await extensionCall("MPConfig", "getFavorites")
  if (!data) {
    state.favorites.value = []
    return
  }
  if (typeof data === "object" && Object.keys(data).length === 0) {
    state.favorites.value = []
    return
  }
  state.favorites.value = Array.isArray(data) ? data : []
}

function addFavorite(server) {
  if (!server) return
  const exists = state.favorites.value.some(f => f.ip === server.ip && f.port === server.port)
  if (exists) return
  state.favorites.value = [...state.favorites.value, {
    ip: server.ip,
    port: server.port,
    sname: server.sname,
    strippedName: server.strippedName,
    location: server.location,
    map: server.map,
    tags: server.tags,
    addTime: Date.now(),
    custom: Boolean(server.custom),
  }]
  saveFavorites()
}

function removeFavorite(server) {
  state.favorites.value = state.favorites.value.filter(f => !(f.ip === server.ip && f.port === server.port))
  saveFavorites()
}

// LAN: rename a favorite. Stored in a dedicated customName field (the row's real
// sname is left intact), which normalizeServer prefers when building the display
// name -- so the rename survives a list rebuild. Empty name clears the rename.
function renameFavorite(server, newName) {
  if (!server) return
  const trimmed = String(newName || "").trim().slice(0, 40)
  state.favorites.value = state.favorites.value.map(f => {
    if (f.ip !== server.ip || String(f.port) !== String(server.port)) return f
    const next = { ...f }
    if (trimmed) next.customName = trimmed
    else delete next.customName
    return next
  })
  saveFavorites()
}

function selectServer(serverId) {
  state.selectedServerId.value = state.selectedServerId.value === serverId ? "" : serverId
}

async function refreshConnectionState() {
  state.loggedIn.value = Boolean(await extensionCall("MPCoreNetwork", "isLoggedIn"))
  state.launcherConnected.value = Boolean(await extensionCall("MPCoreNetwork", "isLauncherConnected"))
  state.auth.value = state.loggedIn.value
    ? (await extensionCall("MPCoreNetwork", "getAuthResult")) || {}
    : {}
}

async function requestServerList() {
  extensionCommand("MPCoreNetwork", "requestServerList")
}

async function connectToLauncher() {
  extensionCommand("MPCoreNetwork", "connectToLauncher")
}

async function login(username, password) {
  state.loginError.value = ""
  if (!username || !password) {
    state.loginError.value = "Missing credentials"
    return
  }
  const credentials = { username: username.trim(), password: password.trim() }
  extensionCommand("MPCoreNetwork", "login", bridgeApi.serializeToLua(credentials))
}

async function guestLogin() {
  state.loginError.value = ""
  extensionCommand("MPCoreNetwork", "login")
}

async function logout() {
  extensionCommand("MPCoreNetwork", "logout")
  state.loggedIn.value = false
  state.auth.value = {}
}

async function connectToServer(ip, port, name = "", skipModWarning = false) {
  const useIp = (ip || "127.0.0.1").trim()
  const usePort = Number(port || "30814")
  const endpoint = `${useIp}:${usePort}`
  const listedServer = state.servers.value.find(server => server.endpoint === endpoint)
  addRecent(listedServer || {
    ip: useIp,
    port: usePort,
    sname: name || endpoint,
    strippedName: stripCustomFormatting(name || endpoint),
  })
  state.loadingOverlayVisible.value = true
  state.loadingStatus.value = ""
  state.downloadingMods.value = []
  extensionCommand(
    "MPCoreNetwork",
    "connectToServer",
    `${bridgeApi.serializeToLua(useIp)}, ${usePort}, ${bridgeApi.serializeToLua(name || "")}, ${skipModWarning ? "true" : "false"}`,
  )
}

function closeLoadingOverlay() {
  state.loadingOverlayVisible.value = false
  state.loadingStatus.value = ""
  state.downloadingMods.value = []
  extensionCommand("MPCoreNetwork", "leaveServer")
}

function showSecurityPrompt(message = "") {
  state.securityPromptMessage.value = message || ""
  state.securityPromptVisible.value = true
}

function approveSecurityPrompt() {
  state.securityPromptVisible.value = false
  state.securityPromptMessage.value = ""
  extensionCommand("MPCoreNetwork", "approveModDownload")
}

function rejectSecurityPrompt() {
  state.securityPromptVisible.value = false
  state.securityPromptMessage.value = ""
  extensionCommand("MPCoreNetwork", "rejectModDownload")
  state.loadingOverlayVisible.value = false
}

async function directConnectFromClipboard() {
  return await luaCall("getClipboard()")
}

function openExternal(url) {
  if (!url) return
  extensionCommand("MPCoreNetwork", "openURL", bridgeApi.serializeToLua(String(url)))
}

async function getLauncherVersion() {
  return await extensionCall("MPCoreNetwork", "getLauncherVersion")
}

function acceptTos() {
  localStorage.setItem("tosAccepted", "true")
  state.tosAccepted.value = true
  extensionCommand("MPConfig", "acceptTos")
}

function setView(viewName) {
  state.view.value = viewName
}

function updateFilter(patch) {
  state.filters.value = {
    ...state.filters.value,
    ...patch,
  }
  saveFilters()
}

function resetFilters() {
  state.filters.value = {
    ...DEFAULT_FILTERS,
  }
  saveFilters()
}

function clearRecents() {
  state.recents.value = []
  localStorage.removeItem("recents")
}

function onLoadingInfo(payload) {
  const message = payload?.message || ""
  if (!message) return

  if (message.startsWith("Downloading Resource")) {
    const regex = /Downloading Resource (\d+\/\d+): (.+?) \((\d+\.\d+)%\)(?: at (.+))?/
    const match = message.match(regex)
    if (!match) return

    const [_, number, name, progress, speed] = match
    const next = [...state.downloadingMods.value]
    const existing = next.find(m => m.name === name)
    if (existing) {
      existing.progress = Number(progress)
      existing.speed = speed || "..."
    } else {
      next.unshift({ number, name, progress: Number(progress), speed: speed || "..." })
    }
    state.downloadingMods.value = next
    return
  }

  if (message === "done") {
    state.loadingStatus.value = "Done"
    return
  }

  state.loadingStatus.value = message
}

function ensureListeners(events) {
  if (shared.listenersReady) return
  shared.listenersReady = true

  events.on("onBeamMPServerListReceived", data => readServerList(data))
  events.on("onBeamMPInfo", data => {
    state.beammpMetrics.value = {
      ...state.beammpMetrics.value,
      ...(data || {}),
    }
  })
  events.on("LoadingInfo", payload => onLoadingInfo(payload))
  events.on("onBeamMPLoggedIn", () => {
    state.loggedIn.value = true
    state.loginError.value = ""
    requestServerList()
  })
  events.on("onBeamMPLoginState", data => {
    state.loggedIn.value = Boolean(data)
    if (state.loggedIn.value) requestServerList()
  })
  events.on("onBeamMPLoginError", data => {
    state.loginError.value = String(data || "Login failed")
  })
  events.on("onBeamMPLauncherConnected", () => {
    state.launcherConnected.value = true
  })
  events.on("onBeamMPLauncherConnectionLost", () => {
    state.launcherConnected.value = false
  })
  events.on("onBeamMPAuthReceived", data => {
    state.auth.value = data || {}
    // LAN: the launcher's login-check response carries the PERSISTED player name
    // (Core.cpp 'Nc' -> Auth["username"]). localStorage only knows the name if it was
    // set through this menu's own dialog on this machine, so seed from the launcher
    // when we have nothing local. No Lua push -- this already IS the launcher's name.
    const username = String(data?.username || "").trim()
    if (username && !state.lanPlayerName.value) {
      state.lanPlayerName.value = username
      try {
        window.localStorage.setItem(LAN_PLAYER_NAME_KEY, username)
      } catch (error) {
        /* storage disabled -- the ref still carries it for this session */
      }
    }
  })
  events.on("onBeamMPServerJoined", () => {
    state.loadingOverlayVisible.value = false
  })
  events.on("onBeamMPDownloadSecurityPrompt", data => {
    showSecurityPrompt(data?.message || "")
  })
}

const availableTags = computed(() => {
  const tags = new Set()
  state.servers.value.forEach(server => {
    formatServerTags(server.tags || "").forEach(tag => tags.add(tag.raw))
  })
  return [...tags].sort((a, b) => a.localeCompare(b)).map(tag => formatRawTag(tag))
})

const availableMaps = computed(() => {
  const maps = new Set()
  const official = new Set()
  state.servers.value.forEach(server => {
    if (server.mapName) maps.add(server.mapName)
    if (server.mapName && officialMaps.includes(server.mapName)) official.add(server.mapName)
  })
  const officialMapsSorted = [...official].sort((a, b) => a.localeCompare(b))
  const otherMapsSorted = [...maps]
    .filter(map => !official.has(map))
    .sort((a, b) => a.localeCompare(b))
  return [...officialMapsSorted, ...otherMapsSorted]
})

const availableVersions = computed(() => {
  const versions = new Set()
  state.servers.value.forEach(server => versions.add(`v${server.version}`))
  return [...versions].sort((a, b) => a.localeCompare(b))
})

const availableLocations = computed(() => {
  const locations = new Set()
  state.servers.value.forEach(server => {
    if (server.location) locations.add(server.location)
  })
  return [...locations].sort((a, b) => a.localeCompare(b))
})

const selectedServer = computed(() => state.servers.value.find(s => s.id === state.selectedServerId.value) || null)

const visibleServers = computed(() => {
  const source = state.view.value === "favorites"
    ? state.favorites.value.map(favorite => {
        const id = `${favorite.ip}:${favorite.port}`
        const liveServer = state.servers.value.find(server => server.endpoint === id)
        return normalizeServer({
          ...favorite,
          ...(liveServer || {}),
        })
      })
    : state.view.value === "recent"
      ? state.recents.value.map(recent => {
          const id = `${recent.ip}:${recent.port}`
          const liveServer = state.servers.value.find(server => server.endpoint === id)
          return normalizeServer({
            ...recent,
            ...(liveServer || {}),
          })
        })
    : state.servers.value
  const byFilter = applyFilters(source, state.view.value)
  if (state.view.value === "recent") {
    const recentMap = Object.fromEntries(state.recents.value.map(r => [`${r.ip}:${r.port}`, r.addTime || 0]))
    return byFilter
      .map((server, index) => ({ server, index }))
      .sort((a, b) => {
        const recentDelta = (recentMap[b.server.endpoint] || 0) - (recentMap[a.server.endpoint] || 0)
        if (recentDelta !== 0) return recentDelta
        return (a.server.sortName || a.server.strippedName || "").localeCompare(b.server.sortName || b.server.strippedName || "", undefined, { numeric: true }) || a.index - b.index
      })
      .map(({ server }) => server)
  }
  return byFilter
    .map((server, index) => ({ server, index }))
    .sort((a, b) => {
      if (state.view.value === "servers") {
        if (a.server.official && b.server.official) {
          return (a.server.sortName || a.server.strippedName || "")
            .localeCompare(b.server.sortName || b.server.strippedName || "", undefined, { numeric: true }) || a.index - b.index
        }
        if (a.server.official) return -1
        if (b.server.official) return 1
      }
      return (a.server.sortName || a.server.strippedName || "")
        .localeCompare(b.server.sortName || b.server.strippedName || "", undefined, { numeric: true }) || a.index - b.index
    })
    .map(({ server }) => server)
})

export function useBeamMPState(events) {
  const { api } = useBridge()
  if (!bridgeApi) bridgeApi = api
  if (events) ensureListeners(events)

  return {
    state,
    acceptTos,
    addFavorite,
    addRecent,
    availableLocations,
    availableMaps,
    officialMaps,
    availableTags,
    availableVersions,
    clearRecents,
    closeLoadingOverlay,
    connectToLauncher,
    connectToServer,
    directConnectFromClipboard,
    extensionCall,
    extensionCommand,
    formatBytes,
    getLauncherVersion,
    guestLogin,
    isFavorite,
    isRecent,
    loadFavorites,
    login,
    logout,
    modList,
    openExternal,
    refreshConnectionState,
    removeFavorite,
    renameFavorite,
    setLanPlayerName,
    requestServerList,
    resetFilters,
    approveSecurityPrompt,
    rejectSecurityPrompt,
    selectServer,
    selectedServer,
    showSecurityPrompt,
    setView,
    smoothMapName,
    updateFilter,
    visibleServers,
  }
}
