// Runs only in a pane document's sandboxed isolated preload world. No function or IPC channel is exposed to
// page JS. The native keys belong to this document (including in an out-of-process child), never to a URL.
if (process.type === "renderer" && process.contextIsolated && process.sandboxed && /^(https?:|about:)/.test(location.protocol)) {
  const { ipcRenderer, webFrame } = require("electron")
  const sheets = new Map()
  const forget = id => {
    const keys = sheets.get(id)
    keys?.forEach((key, name) => {
      // Keep the record for live USER keys until the document goes away (see removal below).
      if (name.startsWith("user:")) return
      webFrame.removeInsertedCSS(key)
      keys.delete(name)
    })
    if (!keys?.size) sheets.delete(id)
  }
  ipcRenderer.on("browser-extension:forget-css", (_, id) => forget(id))
  addEventListener("pagehide", () => sheets.forEach((_, id) => forget(id)), { once: true })
  ipcRenderer.on("browser-extension:css", async (_, channel, at, acknowledge) => {
    try {
      if (acknowledge) ipcRenderer.send(`${channel}:received`)
      if (at !== "document_start" && document.readyState === "loading") {
        await new Promise(resolve => addEventListener("DOMContentLoaded", resolve, { once: true }))
      }
      if (at === "document_idle" && document.readyState !== "complete") {
        await new Promise(resolve => requestIdleCallback(resolve, { timeout: 200 }))
      }
      const item = await ipcRenderer.invoke(channel)
      if (!item) return ipcRenderer.send(channel, false)
      const name = `${item.origin}:${item.css}`
      const keys = sheets.get(item.id) ?? new Map()
      if (item.remove) {
        const key = keys.get(name)
        // Electron 44's removal binding always passes Blink's default (author) origin. Do not silently
        // report success or discard a live USER key. Destruction of this document drops its native sheets.
        if (key !== undefined && item.origin === "user") return ipcRenderer.send(channel, "user-removal")
        if (key !== undefined) webFrame.removeInsertedCSS(key)
        keys.delete(name)
        if (!keys.size) sheets.delete(item.id)
      } else if (!keys.has(name)) {
        keys.set(name, webFrame.insertCSS(item.css, { cssOrigin: item.origin }))
        sheets.set(item.id, keys)
      }
      ipcRenderer.send(channel, true)
    } catch { ipcRenderer.send(channel, false) }
  })
}

// Runs in every frame and service worker of the profile's partition, before the page's own script. Chromium gives
// each of them `navigator.setAppBadge` and `clearAppBadge`, and Electron draws what they ask for on the app's
// taskbar button, Dock icon or launcher entry without telling main, over the count the app shows there. A site is not
// the app, so here both resolve and draw nothing, as they do in a browser tab. A frame's initial empty document gets
// no preload (Electron has nothing to run one with), so a page that reaches into such a frame for its `navigator`
// still draws.
{
  // Runs in the page's own world, so it must not use anything from this file's scope.
  const ignore = () => {
    const prototype = Object.getPrototypeOf(globalThis.navigator)

    // Only a secure context has the badge.
    if (prototype.setAppBadge) Object.assign(prototype, { async setAppBadge() {}, async clearAppBadge() {} })
  }

  // Manifest V2 background pages run without context isolation, so this shares their world.
  if (process.contextIsolated === false) ignore()
  else require("electron").contextBridge.executeInMainWorld({ func: ignore })
}

// The browser profile's preload, for every frame and service worker of its partition. In the pages and background
// worker of an installed extension it adds the chrome.* namespaces main implements; anywhere else, such as a web
// page or a site's own service worker, it does nothing. Main writes the namespace list in place of the marker.
const { contextBridge, ipcRenderer } = require("electron")

const namespaces = JSON.parse("[{\"path\":\"runtime\",\"methods\":[],\"events\":[\"onInstalled\"]},{\"path\":\"tabs\",\"methods\":[\"query\",\"get\",\"getCurrent\",\"create\",\"update\",\"remove\",\"highlight\"],\"events\":[\"onCreated\",\"onUpdated\",\"onActivated\",\"onRemoved\",\"onHighlighted\",\"onReplaced\",\"onMoved\"],\"constants\":{\"TAB_ID_NONE\":-1,\"TAB_INDEX_NONE\":-1}},{\"path\":\"windows\",\"methods\":[\"get\",\"getCurrent\",\"getLastFocused\",\"getAll\",\"create\",\"update\",\"remove\"],\"events\":[\"onCreated\",\"onRemoved\",\"onFocusChanged\",\"onBoundsChanged\"],\"constants\":{\"WINDOW_ID_NONE\":-1,\"WINDOW_ID_CURRENT\":-2}},{\"path\":\"tabs\",\"manifest\":2,\"methods\":[\"insertCSS\",\"removeCSS\"],\"events\":[]},{\"path\":\"scripting\",\"manifest\":3,\"permissions\":[\"scripting\"],\"methods\":[\"insertCSS\",\"removeCSS\"],\"events\":[]},{\"path\":\"action\",\"manifest\":3,\"methods\":[\"setTitle\",\"getTitle\",\"setIcon\",\"setPopup\",\"getPopup\",\"setBadgeText\",\"getBadgeText\",\"setBadgeBackgroundColor\",\"getBadgeBackgroundColor\",\"setBadgeTextColor\",\"getBadgeTextColor\",\"enable\",\"disable\",\"isEnabled\",\"getUserSettings\",\"openPopup\"],\"events\":[\"onClicked\",\"onUserSettingsChanged\"]},{\"path\":\"browserAction\",\"manifest\":2,\"methods\":[\"setTitle\",\"getTitle\",\"setIcon\",\"setPopup\",\"getPopup\",\"setBadgeText\",\"getBadgeText\",\"setBadgeBackgroundColor\",\"getBadgeBackgroundColor\",\"setBadgeTextColor\",\"getBadgeTextColor\",\"enable\",\"disable\",\"isEnabled\",\"getUserSettings\",\"openPopup\"],\"events\":[\"onClicked\",\"onUserSettingsChanged\"]},{\"path\":\"pageAction\",\"manifest\":2,\"methods\":[\"setTitle\",\"getTitle\",\"setIcon\",\"setPopup\",\"getPopup\",\"show\",\"hide\"],\"events\":[\"onClicked\",\"onUserSettingsChanged\"]},{\"path\":\"webNavigation\",\"permissions\":[\"webNavigation\"],\"methods\":[\"getFrame\",\"getAllFrames\"],\"events\":[\"onBeforeNavigate\",\"onCommitted\",\"onDOMContentLoaded\",\"onCompleted\",\"onErrorOccurred\",\"onCreatedNavigationTarget\",\"onReferenceFragmentUpdated\",\"onHistoryStateUpdated\",\"onTabReplaced\"]},{\"path\":\"contextMenus\",\"permissions\":[\"contextMenus\"],\"methods\":[\"create\",\"update\",\"remove\",\"removeAll\"],\"events\":[\"onClicked\"],\"sync\":[\"create\"],\"constants\":{\"ACTION_MENU_TOP_LEVEL_LIMIT\":6,\"ContextType\":{\"ALL\":\"all\",\"PAGE\":\"page\",\"FRAME\":\"frame\",\"SELECTION\":\"selection\",\"LINK\":\"link\",\"EDITABLE\":\"editable\",\"IMAGE\":\"image\",\"VIDEO\":\"video\",\"AUDIO\":\"audio\",\"LAUNCHER\":\"launcher\",\"BROWSER_ACTION\":\"browser_action\",\"PAGE_ACTION\":\"page_action\",\"ACTION\":\"action\"},\"ItemType\":{\"NORMAL\":\"normal\",\"CHECKBOX\":\"checkbox\",\"RADIO\":\"radio\",\"SEPARATOR\":\"separator\"}}},{\"path\":\"cookies\",\"permissions\":[\"cookies\"],\"methods\":[\"get\",\"getAll\",\"set\",\"remove\",\"getAllCookieStores\",\"getPartitionKey\"],\"events\":[\"onChanged\"],\"constants\":{\"SameSiteStatus\":{\"NO_RESTRICTION\":\"no_restriction\",\"LAX\":\"lax\",\"STRICT\":\"strict\",\"UNSPECIFIED\":\"unspecified\"}}},{\"path\":\"permissions\",\"methods\":[\"contains\",\"getAll\",\"request\",\"remove\"],\"events\":[\"onAdded\",\"onRemoved\"]},{\"path\":\"notifications\",\"permissions\":[\"notifications\"],\"methods\":[\"create\",\"update\",\"clear\",\"getAll\",\"getPermissionLevel\"],\"events\":[\"onClosed\",\"onClicked\",\"onButtonClicked\",\"onPermissionLevelChanged\",\"onShowSettings\"],\"constants\":{\"TemplateType\":{\"BASIC\":\"basic\",\"IMAGE\":\"image\",\"LIST\":\"list\",\"PROGRESS\":\"progress\"},\"PermissionLevel\":{\"GRANTED\":\"granted\",\"DENIED\":\"denied\"}}},{\"path\":\"storage\",\"permissions\":[\"storage\"],\"methods\":[],\"events\":[\"onChanged\"]},{\"path\":\"storage.sync\",\"permissions\":[\"storage\"],\"methods\":[\"get\",\"set\",\"remove\",\"clear\",\"getBytesInUse\",\"getKeys\",\"setAccessLevel\"],\"events\":[\"onChanged\"],\"constants\":{\"QUOTA_BYTES\":102400,\"QUOTA_BYTES_PER_ITEM\":8192,\"MAX_ITEMS\":512,\"MAX_WRITE_OPERATIONS_PER_HOUR\":1800,\"MAX_WRITE_OPERATIONS_PER_MINUTE\":120}},{\"path\":\"privacy.network.networkPredictionEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.network.webRTCIPHandlingPolicy\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.alternateErrorPagesEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.autofillAddressEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.autofillCreditCardEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.autofillEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.passwordSavingEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.safeBrowsingEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.searchSuggestEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.spellingServiceEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.services.translationServiceEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.websites.hyperlinkAuditingEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.websites.referrersEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.websites.thirdPartyCookiesAllowed\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.websites.doNotTrackEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"privacy.websites.protectedContentEnabled\",\"permissions\":[\"privacy\"],\"methods\":[\"get\",\"set\",\"clear\"],\"events\":[\"onChange\"]},{\"path\":\"sidePanel\",\"permissions\":[\"sidePanel\"],\"methods\":[\"setOptions\",\"getOptions\",\"setPanelBehavior\",\"getPanelBehavior\",\"open\",\"close\"],\"events\":[\"onOpened\",\"onClosed\"]},{\"path\":\"fontSettings\",\"permissions\":[\"fontSettings\"],\"methods\":[\"getFontList\",\"getFont\",\"setFont\",\"clearFont\"]},{\"path\":\"history\",\"permissions\":[\"history\"],\"methods\":[\"search\",\"getVisits\",\"addUrl\",\"deleteUrl\",\"deleteRange\",\"deleteAll\"],\"events\":[\"onVisited\",\"onVisitRemoved\"]},{\"path\":\"bookmarks\",\"permissions\":[\"bookmarks\"],\"methods\":[\"get\",\"getChildren\",\"getRecent\",\"getTree\",\"getSubTree\",\"search\",\"create\",\"move\",\"update\",\"remove\",\"removeTree\"],\"events\":[\"onCreated\",\"onRemoved\",\"onChanged\",\"onMoved\",\"onChildrenReordered\",\"onImportBegan\",\"onImportEnded\"]},{\"path\":\"sessions\",\"permissions\":[\"sessions\"],\"methods\":[\"getRecentlyClosed\",\"getDevices\",\"restore\"],\"events\":[\"onChanged\"],\"constants\":{\"MAX_SESSION_RESULTS\":25}},{\"path\":\"search\",\"permissions\":[\"search\"],\"methods\":[\"query\"]},{\"path\":\"downloads\",\"permissions\":[\"downloads\"],\"methods\":[\"download\",\"search\",\"pause\",\"resume\",\"cancel\",\"getFileIcon\",\"open\",\"show\",\"showDefaultFolder\",\"erase\",\"removeFile\",\"acceptDanger\",\"setUiOptions\"],\"events\":[\"onCreated\",\"onErased\",\"onChanged\",\"onDeterminingFilename\"]},{\"path\":\"identity\",\"permissions\":[\"identity\"],\"methods\":[\"getAuthToken\",\"getProfileUserInfo\",\"getAccounts\",\"removeCachedAuthToken\",\"clearAllCachedAuthTokens\",\"launchWebAuthFlow\",\"getRedirectURL\"],\"events\":[\"onSignInChanged\"]},{\"path\":\"commands\",\"methods\":[\"getAll\"],\"events\":[\"onCommand\",\"onChanged\"]},{\"path\":\"extension\",\"methods\":[\"isAllowedFileSchemeAccess\",\"isAllowedIncognitoAccess\",\"setUpdateUrlData\"]}]")

// Manifest V2 background pages run without context isolation, so this shares their world.
const isolated = process.contextIsolated !== false

// A service worker's preload sees no `location` of its own; its main world does.
const href = String(
  globalThis.location?.href ??
    (isolated ? contextBridge.executeInMainWorld({ func: () => String(globalThis.location?.href) }) : ""),
)

if (href.startsWith("chrome-extension://")) {
  const receiver = { dispatch: undefined, last: undefined }
  ipcRenderer.on("browser-extension:event", (_event, name, args, token) => {
    const dispatched = (token && token === receiver.last) || receiver.dispatch?.(name, args)

    if (!token) return

    if (dispatched) receiver.last = token
    ipcRenderer.send(`browser-extension:received:${token}`, !!dispatched)
  })

  // Main attaches a worker's handlers as it starts, which can land just after the worker's first calls. Each retry
  // waits a round trip to main; a worker's preload has no timers.
  const request = (channel, args, attempt = 0) =>
    ipcRenderer.invoke(channel, ...args).catch((error) => {
      if (attempt >= 200 || !String(error?.message).includes("No handler registered")) throw error

      return request(channel, args, attempt + 1)
    })

  const bridge = {
    invoke: (name, args) => request("browser-extension:call", [name, args]),
    subscribe: (name, listen) => void request("browser-extension:subscribe", [name, listen]).then((install) => {
      // The reply works while a worker is still starting; a pushed event can be dropped before it is running.
      if (name === "runtime.onInstalled" && install) receiver.dispatch?.(name, [install])
    }).catch(() => undefined),
    listen: (dispatch) => {
      receiver.dispatch = dispatch
    },
  }

  // Child frames newly receiving the CSS preload get only the guarded stylesheet calls, not the other shims.
  const api = process.type === "renderer" && process.isMainFrame === false
    ? namespaces.filter(entry => entry.methods.includes("insertCSS")) : namespaces
  if (isolated) contextBridge.executeInMainWorld({ func: install, args: [api, bridge] })
  else install(api, bridge)
}

// Runs in the extension's own world, so it must not use anything from this file's scope.
function install(namespaces, bridge) {
  const chrome = globalThis.chrome

  if (!chrome?.runtime?.getManifest) return
  const manifest = chrome.runtime.getManifest()
  // Only hides namespaces the extension cannot use; main's `allowed` is the check that refuses a call.
  const declared = new Set([...(manifest.permissions ?? []), ...(manifest.host_permissions ?? [])])
  const listeners = new Map()

  bridge.listen((name, args) => {
    const registered = [...(listeners.get(name) ?? [])]

    for (const listener of registered) {
      try {
        listener(...args)
      } catch (error) {
        console.error(error)
      }
    }

    return registered.length > 0
  })

  const event = (name, native) => ({
    addListener(listener, ...filters) {
      const set = listeners.get(name) ?? new Set()

      native?.addListener(listener, ...filters)

      if (set.size === 0) bridge.subscribe(name, true)
      set.add(listener)
      listeners.set(name, set)
    },
    removeListener(listener) {
      native?.removeListener(listener)
      const set = listeners.get(name)

      if (set?.delete(listener) && set.size === 0) bridge.subscribe(name, false)
    },
    hasListener(listener) {
      return !!listeners.get(name)?.has(listener) || !!native?.hasListener(listener)
    },
    hasListeners() {
      return (listeners.get(name)?.size ?? 0) > 0 || !!native?.hasListeners()
    },
  })

  // ImageData and other host objects become plain data; functions and undefined drop out.
  // SAFETY: these checks marshal arguments from an extension's JavaScript world; they do not validate a method's
  // arguments or grant access. Main checks the caller and decodes each method's wire arguments.
  /* oxlint-disable anti-slop/no-runtime-typeof */
  const clean = (value) => {
    if (typeof ImageData !== "undefined" && value instanceof ImageData)
      return { width: value.width, height: value.height, data: new Uint8Array(value.data) }

    if (Array.isArray(value)) return value.map(clean)

    if (value && typeof value === "object" && !(value instanceof ArrayBuffer) && !ArrayBuffer.isView(value))
      return Object.fromEntries(
        Object.entries(value)
          .filter((entry) => typeof entry[1] !== "function" && entry[1] !== undefined)
          .map((entry) => [entry[0], clean(entry[1])]),
      )

    return typeof value === "function" ? undefined : value
  }

  const call = (name, sync) => {
    const scripting = name === "scripting.insertCSS" || name === "scripting.removeCSS"
    const native = scripting && chrome.scripting?.[name.slice("scripting.".length)]?.bind(chrome.scripting)
    return function (...args) {
      const callback = typeof args.at(-1) === "function" ? args.pop() : undefined

      if (sync && args[0] && typeof args[0] === "object" && args[0].id === undefined)
        args[0] = { ...args[0], id: crypto.randomUUID() }
      const id = sync ? args[0]?.id : undefined

      const result = bridge.invoke(name, clean(args)).then((reply) => {
        if (!reply.ok) throw new Error(reply.message)
        if (scripting) {
          if (!native) throw new Error(`chrome.${name} is unavailable in this runtime.`)
          return native({ ...args[0], target: reply.value })
        }

        return reply.value
      })

      if (!callback) return sync ? id : result
      result.then(
        (value) => callback(value),
        (error) => {
          const last = { message: error?.message ?? String(error) }
          const runtime = chrome.runtime
          const previous = Object.getOwnPropertyDescriptor(runtime, "lastError")
          let read = false
          Object.defineProperty(runtime, "lastError", { configurable: true, get() { read = true; return last } })
          try { callback() } finally {
            if (previous) Object.defineProperty(runtime, "lastError", previous)
            else delete runtime.lastError
            if (!read) console.error(`Unchecked runtime.lastError: ${last.message}`)
          }
        },
      )

      return id
    }
  }

  /* oxlint-enable anti-slop/no-runtime-typeof */

  const define = (target, key, value) => {
    try {
      Object.defineProperty(target, key, { value, configurable: true, enumerable: true, writable: true })
    } catch (error) {
      console.error(`chrome.${key}: ${error?.message ?? error}`)
    }
  }

  // Chromium also gives extensions a `browser` object of its own, which code such as uBlock Origin Lite reads first.
  const roots = [...new Set([chrome, globalThis.browser].filter(Boolean))]

  for (const namespace of namespaces) {
    if (namespace.manifest && namespace.manifest !== manifest.manifest_version) continue

    if (namespace.permissions?.length && !namespace.permissions.some((permission) => declared.has(permission))) continue

    const members = Object.fromEntries([
      ...namespace.methods.map((name) => [name, call(`${namespace.path}.${name}`, namespace.sync?.includes(name))]),
      ...Object.entries(namespace.constants ?? {}),
    ])

    const targets = roots.map((root) => namespace.path.split(".").reduce((parent, key) => {
        if (!parent[key]) define(parent, key, {})

        return parent[key]
      }, root))

    for (const target of new Set(targets)) {
      for (const [name, value] of Object.entries(members)) define(target, name, value)

      for (const name of namespace.events ?? []) {
        // The sync area is ours; native local/session changes must keep their Chromium listener and wake semantics.
        const native = namespace.path === "storage" && name === "onChanged" ? target[name] : undefined
        define(target, name, event(`${namespace.path}.${name}`, native))
      }
    }
  }
}
