import { z as apiDebug, o as MSG_API_ERROR, p as MSG_API_RESPONSE, r as MSG_HEALTH_OK, q as MSG_HEALTH_FAIL, A as eventsDebug, j as MSG_EVENT, B as promptDebug, f as MSG_PROMPT_ERROR, h as MSG_PROMPT_DONE, b as browser, m as MSG_ACTIVE_TAB_CHANGED, n as MSG_TABS_LIST, l as MSG_TAB_CONTENT, k as MSG_TAB_CONTENT_ERROR, C as MSG_TABS_ERROR, M as MSG_SET_DEVELOPER_MODE, e as enableDebug, d as disableDebug, y as MSG_ABORT_PROMPT, v as MSG_SEND_PROMPT, x as MSG_UNSUBSCRIBE_EVENTS, w as MSG_SUBSCRIBE_EVENTS, u as MSG_EXTRACT_TAB_CONTENT, t as MSG_GET_TABS, a as MSG_API_REQUEST, c as MSG_HEALTH_CHECK } from "./assets/protocol-B0G2vb7g.js";
async function handleHealthCheck(port, message) {
  const serverUrl = message.serverUrl || "http://localhost:4096";
  const authHeader = message.auth;
  try {
    const headers = authHeader ? { Authorization: authHeader } : {};
    const res = await fetch(`${serverUrl}/global/health`, { headers });
    const data = await res.json();
    port.postMessage({ type: MSG_HEALTH_OK, data });
  } catch (err) {
    port.postMessage({ type: MSG_HEALTH_FAIL, error: err.message });
  }
}
async function handleApiRequest(port, message) {
  const serverUrl = message.serverUrl || "http://localhost:4096";
  const authHeader = message.auth;
  try {
    const { path, options = {} } = message;
    apiDebug("api-request: %O", { path, method: options.method, body: options.body });
    const headers = {
      "Content-Type": "application/json",
      ...authHeader ? { Authorization: authHeader } : {},
      ...options.headers || {}
    };
    const res = await fetch(`${serverUrl}${path}`, { ...options, headers });
    apiDebug("api-response: %O", { status: res.status, contentType: res.headers.get("content-type") });
    const contentType = res.headers.get("content-type") || "";
    let data = null;
    if (contentType.includes("application/json")) {
      data = await res.json();
      apiDebug("api-response data: %s", JSON.stringify(data).substring(0, 200));
    } else if (contentType.includes("text/html") || contentType.includes("text/plain")) {
      const text = await res.text();
      apiDebug("non-JSON response: %s", text.substring(0, 500));
      port.postMessage({ type: MSG_API_ERROR, id: message.id, error: `Server returned ${res.status}: ${text.substring(0, 200)}` });
      return;
    }
    port.postMessage({ type: MSG_API_RESPONSE, id: message.id, data });
  } catch (err) {
    console.error("[api] api-error:", err);
    port.postMessage({ type: MSG_API_ERROR, id: message.id, error: err.message });
  }
}
let sseAbortController = null;
let subscribedSessionId = null;
let sidebarPort$1 = null;
function setSidebarPort$1(port) {
  sidebarPort$1 = port;
}
function subscribeEvents(sessionId) {
  eventsDebug("subscribe-events: session=%s", sessionId);
  subscribedSessionId = sessionId;
  if (!sseAbortController) {
    connectSSE();
  }
}
function unsubscribeEvents() {
  eventsDebug("unsubscribe-events");
  subscribedSessionId = null;
}
function connectSSE() {
  if (sseAbortController) {
    sseAbortController.abort();
  }
  const controller = new AbortController();
  sseAbortController = controller;
  eventsDebug("connecting to SSE stream: %s/global/event", "http://localhost:4096");
  const readStream = async () => {
    try {
      const headers = { Accept: "text/event-stream" };
      const response = await fetch(`http://localhost:4096/global/event`, {
        headers,
        signal: controller.signal
      });
      if (!response.ok) {
        eventsDebug("SSE connection failed: status=%d", response.status);
        return;
      }
      eventsDebug("SSE connected");
      const reader = response.body.getReader();
      const decoder = new TextDecoder();
      let buffer = "";
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const lines = buffer.split("\n");
        buffer = lines.pop() || "";
        for (const line of lines) {
          if (line.startsWith("data: ")) {
            try {
              const event = JSON.parse(line.slice(6));
              forwardEvent(event);
            } catch {
            }
          }
        }
      }
    } catch (e) {
      if (e.name !== "AbortError" && !controller.signal.aborted) {
        eventsDebug("SSE error, reconnecting in 3s: %s", e.message);
        setTimeout(connectSSE, 3e3);
      }
    }
  };
  readStream();
}
function forwardEvent(event) {
  if (!subscribedSessionId || !sidebarPort$1) return;
  const payload = event == null ? void 0 : event.payload;
  if (!payload) return;
  const props = payload.properties || {};
  const sessionId = props.sessionID;
  if (sessionId && sessionId !== subscribedSessionId) return;
  eventsDebug("forwarding event: type=%s", payload.type);
  sidebarPort$1.postMessage({ type: MSG_EVENT, event });
}
let activePrompt = null;
async function handleSendPrompt(port, message) {
  var _a, _b, _c;
  if (activePrompt) {
    promptDebug("aborting previous prompt");
    activePrompt.controller.abort();
    activePrompt = null;
  }
  const controller = new AbortController();
  const promptId = message.id || 0;
  activePrompt = { id: promptId, controller };
  const serverUrl = message.serverUrl || "http://localhost:4096";
  const sessionId = message.sessionId || "";
  const text = message.text || "";
  const system = message.system;
  const authHeader = message.auth;
  promptDebug("send-prompt: session=%s id=%d", sessionId, promptId);
  const body = { parts: [{ type: "text", text }] };
  if (system) body.system = system;
  const fetchHeaders = { "Content-Type": "application/json" };
  if (authHeader) fetchHeaders.Authorization = authHeader;
  try {
    const response = await fetch(`${serverUrl}/session/${sessionId}/message`, {
      method: "POST",
      headers: fetchHeaders,
      body: JSON.stringify(body),
      signal: controller.signal
    });
    if (!response.ok) {
      promptDebug("prompt error: status=%d", response.status);
      port.postMessage({ type: MSG_PROMPT_ERROR, id: promptId, error: `Failed to get response (${response.status})` });
      activePrompt = null;
      return;
    }
    const contentType = response.headers.get("content-type") || "";
    promptDebug("response content-type: %s", contentType);
    if (contentType.includes("text/event-stream")) {
      const reader = response.body.getReader();
      const decoder = new TextDecoder();
      let buffer = "";
      let modelID = "";
      while (true) {
        const { done, value } = await reader.read();
        if (done) break;
        buffer += decoder.decode(value, { stream: true });
        const lines = buffer.split("\n");
        buffer = lines.pop() || "";
        for (const line of lines) {
          if (line.startsWith("data: ")) {
            const data = line.slice(6);
            if (data === "[DONE]") continue;
            try {
              const parsed = JSON.parse(data);
              const payloadType = (_a = parsed.payload) == null ? void 0 : _a.type;
              const props = (_b = parsed.payload) == null ? void 0 : _b.properties;
              if (payloadType === "message.updated" && ((_c = props == null ? void 0 : props.info) == null ? void 0 : _c.modelID)) {
                modelID = props.info.modelID;
                promptDebug("modelID: %s", modelID);
              }
              if (payloadType === "message.part.updated" && (props == null ? void 0 : props.part)) {
                const part = props.part;
                if (part.type === "step-finish") {
                  promptDebug("step-finish, sending prompt-done");
                  port.postMessage({ type: MSG_PROMPT_DONE, id: promptId, modelID });
                }
              }
            } catch {
            }
          }
        }
      }
      promptDebug("stream ended, sending prompt-done modelID=%s", modelID);
      port.postMessage({ type: MSG_PROMPT_DONE, id: promptId, modelID });
    } else {
      const data = await response.json();
      promptDebug("non-SSE response, sending prompt-done");
      port.postMessage({ type: MSG_PROMPT_DONE, id: promptId, data });
    }
  } catch (e) {
    if (e.name !== "AbortError") {
      promptDebug("prompt exception: %s", e.message);
      port.postMessage({ type: MSG_PROMPT_ERROR, id: promptId, error: e.message });
    }
  }
  activePrompt = null;
}
function abortPrompt() {
  if (activePrompt) {
    promptDebug("abort-prompt called");
    activePrompt.controller.abort();
    activePrompt = null;
  }
}
const internalPrefixes = [
  "about:",
  "moz-extension:",
  "chrome://",
  "chrome-extension:"
];
function isInternalUrl(url) {
  if (!url) return true;
  return internalPrefixes.some((prefix) => url.startsWith(prefix));
}
let tabUpdateTimer = null;
let sidebarPort = null;
function setSidebarPort(port) {
  sidebarPort = port;
}
function filterTabs(tabs) {
  return tabs.filter((t) => {
    if (!t.url) return false;
    if (isInternalUrl(t.url)) return false;
    return true;
  });
}
async function sendTabs() {
  if (!sidebarPort) return;
  try {
    const tabs = await browser.tabs.query({});
    sidebarPort.postMessage({ type: MSG_TABS_LIST, tabs: filterTabs(tabs) });
  } catch (err) {
    console.error("Failed to send tabs:", err);
  }
}
function scheduleTabUpdate() {
  if (tabUpdateTimer) clearTimeout(tabUpdateTimer);
  tabUpdateTimer = setTimeout(sendTabs, 500);
}
async function handleGetTabs(port) {
  try {
    const tabs = await browser.tabs.query({});
    port.postMessage({ type: MSG_TABS_LIST, tabs: filterTabs(tabs) });
  } catch (err) {
    port.postMessage({ type: MSG_TABS_ERROR, error: err.message });
  }
}
async function handleExtractTabContent(port, tabId) {
  try {
    const results = await browser.tabs.sendMessage(tabId, { type: "extract-content" });
    port.postMessage({ type: MSG_TAB_CONTENT, tabId, content: results });
  } catch {
    try {
      await browser.scripting.executeScript({
        target: { tabId },
        files: ["content/extract.js"]
      });
      const results = await browser.tabs.sendMessage(tabId, { type: "extract-content" });
      port.postMessage({ type: MSG_TAB_CONTENT, tabId, content: results });
    } catch (err) {
      port.postMessage({ type: MSG_TAB_CONTENT_ERROR, tabId, error: err.message });
    }
  }
}
function setupTabListeners() {
  browser.tabs.onRemoved.addListener(scheduleTabUpdate);
  browser.tabs.onUpdated.addListener((_tabId, changeInfo, _tab) => {
    if (changeInfo.status === "complete") {
      scheduleTabUpdate();
    }
  });
  browser.tabs.onActivated.addListener(async (activeInfo) => {
    if (!sidebarPort) return;
    sidebarPort.postMessage({ type: MSG_ACTIVE_TAB_CHANGED, tabId: activeInfo.tabId });
  });
  browser.windows.onFocusChanged.addListener(async (windowId) => {
    if (!sidebarPort || windowId < 0) return;
    try {
      const tabs = await browser.tabs.query({ active: true, currentWindow: true });
      if (tabs.length > 0) {
        sidebarPort.postMessage({ type: MSG_ACTIVE_TAB_CHANGED, tabId: tabs[0].id });
      }
    } catch (err) {
      console.error("Failed to get active tab on window focus:", err);
    }
  });
}
function setupPortListener() {
  browser.runtime.onConnect.addListener((port) => {
    if (port.name === "opencode-sidebar") {
      setSidebarPort$1(port);
      setSidebarPort(port);
      port.onDisconnect.addListener(() => {
        setSidebarPort$1(null);
        setSidebarPort(null);
        abortPrompt();
      });
      port.onMessage.addListener((message) => {
        handleMessage(port, message);
      });
      sendTabs();
    }
  });
}
async function handleMessage(port, message) {
  switch (message.type) {
    case MSG_HEALTH_CHECK:
      await handleHealthCheck(port, message);
      break;
    case MSG_API_REQUEST:
      await handleApiRequest(port, message);
      break;
    case MSG_GET_TABS:
      await handleGetTabs(port);
      break;
    case MSG_EXTRACT_TAB_CONTENT:
      if (message.tabId !== void 0) {
        await handleExtractTabContent(port, message.tabId);
      }
      break;
    case MSG_SUBSCRIBE_EVENTS:
      if (message.sessionId) {
        subscribeEvents(message.sessionId);
      }
      break;
    case MSG_UNSUBSCRIBE_EVENTS:
      unsubscribeEvents();
      break;
    case MSG_SEND_PROMPT:
      await handleSendPrompt(port, message);
      break;
    case MSG_ABORT_PROMPT:
      abortPrompt();
      break;
    case MSG_SET_DEVELOPER_MODE:
      if (message.enabled) {
        enableDebug();
      } else {
        disableDebug();
      }
      break;
  }
}
setupPortListener();
setupTabListeners();
