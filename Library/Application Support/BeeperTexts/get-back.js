// Run once per Beeper window session from its developer console.
// Chats with a label named "Get back..." sit at the top of the chat list (below pinned
// chats) under a collapsible "Get back" header, and still appear in date order under "Chats".
// Hover a chat for a button that adds or removes it.
(() => {
  const sessionKey = Symbol.for("custom-css.get-back");
  const labelPattern = /^\s*get\s*back/i;

  window[sessionKey]?.dispose?.();

  function isThread(value) {
    return !!value && typeof value.markAsRead === "function" && !!value.accountStore?.rs?.labelsStore;
  }

  function fiberOf(node) {
    for (const name of Object.getOwnPropertyNames(node)) {
      if (name.startsWith("__reactFiber$")) return node[name];
    }
    return null;
  }

  function threadAbove(fiber, depth = 20) {
    for (let f = fiber; f && depth-- > 0; f = f.return) {
      const props = f.memoizedProps;
      if (props && isThread(props.thread)) return props.thread;
    }
    return null;
  }

  function findAnyThread() {
    for (const node of document.querySelectorAll("section, .sidebar-thread, .message-container")) {
      const fiber = fiberOf(node);
      const thread = fiber && threadAbove(fiber, 40);
      if (thread) return thread;
    }
    return null;
  }

  const seed = findAnyThread();
  if (!seed) {
    console.warn("Couldn't find the chat list. Make sure chats are showing, then paste this again.");
    return;
  }
  const rs = seed.accountStore.rs;
  const labels = rs.labelsStore;
  const wss = rs.mainWSS;

  let labelId = null;
  function currentLabelId() {
    if (labelId && labels.getLabel(labelId) && !labels.getLabel(labelId).isDraft) return labelId;
    labelId = null;
    for (const [id, label] of Object.entries(labels.labels)) {
      if (!label.isDraft && labelPattern.test(label.displayName || "")) {
        labelId = id;
        break;
      }
    }
    return labelId;
  }

  if (!currentLabelId()) {
    console.warn('No "Get back" label yet. Right-click a chat → Label → New Label…, name it "Get Back", then paste this again.');
    return;
  }

  // filteredThreads is a MobX computed value that keeps its own copy of the getter,
  // so swap the function inside that computed rather than the class property.
  function computedFor(object, key) {
    const symbol = Object.getOwnPropertySymbols(object).find(s => s.description === "mobx administration");
    const admin = symbol && object[symbol];
    if (!admin) return null;
    for (const value of Object.values(admin)) {
      if (value instanceof Map && value.has(key)) {
        const computed = value.get(key);
        if (typeof computed?.derivation === "function") return computed;
      }
    }
    return null;
  }

  void wss.filteredThreads;
  const computed = computedFor(wss, "filteredThreads");
  if (!computed) {
    console.warn("Beeper's chat list isn't patchable in this version.");
    return;
  }
  const original = computed.derivation;

  // A get-back chat appears twice, so the copy at the top needs its own row id.
  // The copy forwards everything else to the real chat.
  const realKey = Symbol("custom-get-back-real");
  const copies = new WeakMap();
  function copyOf(thread) {
    let copy = copies.get(thread);
    if (copy) return copy;
    const bound = new Map();
    copy = new Proxy(thread, {
      get(target, prop) {
        if (prop === realKey) return target;
        if (prop === "uniqueThreadID") return `get-back:${target.uniqueThreadID}`;
        const value = Reflect.get(target, prop);
        if (typeof value !== "function") return value;
        const cached = bound.get(prop);
        if (cached?.value === value) return cached.fn;
        const fn = value.bind(target);
        bound.set(prop, { value, fn });
        return fn;
      },
      set(target, prop, value) {
        return Reflect.set(target, prop, value);
      },
    });
    copies.set(thread, copy);
    return copy;
  }
  const realOf = thread => thread?.[realKey] ?? thread;

  // Selecting the top copy selects the real chat.
  const ownSelect = Object.getOwnPropertyDescriptor(wss, "setSelectedThread");
  const select = wss.setSelectedThread;
  // Beeper then scrolls the list to the real chat's dated row, so skip that one scroll
  // when the click came from the copy at the top.
  let keepScrollUntil = 0;
  wss.setSelectedThread = function (thread, ...rest) {
    keepScrollUntil = thread?.[realKey] ? performance.now() + 600 : 0;
    const result = select.call(this, realOf(thread), ...rest);
    // The real row may be off screen, so nothing in the visible list changes; move the
    // highlight here instead of waiting for a list mutation.
    requestAnimationFrame(() => window[sessionKey]?.markRows?.());
    return result;
  };
  const ownScroll = Object.getOwnPropertyDescriptor(wss, "scrollThreadsListToItem");
  const scrollTo = wss.scrollThreadsListToItem;
  if (typeof scrollTo === "function") {
    wss.scrollThreadsListToItem = function (...args) {
      if (performance.now() < keepScrollUntil) return;
      return scrollTo.apply(this, args);
    };
  }

  // Collapsing leaves the copies out of the list entirely. The state lives in a MobX
  // value so Beeper rebuilds the list as soon as it changes.
  const collapsedKey = "custom-get-back-collapsed";
  let initiallyCollapsed = false;
  try {
    initiallyCollapsed = localStorage.getItem(collapsedKey) === "1";
  } catch {}
  function makeBox(value, name) {
    const symbol = Object.getOwnPropertySymbols(wss).find(s => s.description === "mobx administration");
    for (const map of Object.values(wss[symbol] || {})) {
      if (!(map instanceof Map)) continue;
      for (const item of map.values()) {
        if (item && typeof item.enhancer === "function" && typeof item.set === "function" && !item.derivation) {
          const Box = item.constructor;
          return new Box(value, item.enhancer, name);
        }
      }
    }
    let plain = value;
    return { get: () => plain, set: next => (plain = next) };
  }
  const collapsedBox = makeBox(initiallyCollapsed, "customGetBackCollapsed");
  const revision = makeBox(0, "customGetBackRevision");
  const isCollapsed = () => collapsedBox.get();

  // List order: pinned, then copies of get-back chats, then every chat by date.
  computed.derivation = function () {
    const list = original.call(this);
    void revision.get();
    const collapsed = collapsedBox.get();
    if (this.showReminders || this.showScheduled || this.showSnoozed) return list;
    const id = currentLabelId();
    if (!id) return list;
    void labels.getLabel(id)?.rooms;
    const pinned = [];
    const getBack = [];
    const rest = [];
    let others = 0;
    for (const thread of list) {
      if (thread.isPinned) {
        pinned.push(thread);
        continue;
      }
      if (thread.labelIds?.has(id)) {
        if (!collapsed) getBack.push(copyOf(thread));
      }
      else others += 1;
      rest.push(thread);
    }
    return getBack.length && others ? pinned.concat(getBack, rest) : list;
  };

  function nudgeList() {
    try {
      // Mark the cached list stale so Beeper recomputes it with the current sort.
      computed.dependenciesState = 2;
      computed.onBecomeStale?.();
    } catch {}
    const id = currentLabelId();
    if (id) labels.handleLabelSync(id, {});
  }

  // Section headers live inside the list's own rows, so the list measures them.

  const chevron = `<svg viewBox="0 0 12 12" width="10" height="10" aria-hidden="true"><path d="M3 4.5 6 7.5 9 4.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;
  const style = document.createElement("style");
  style.textContent = `.custom-get-back-header{display:flex;align-items:center;gap:6px;box-sizing:border-box;width:100%;min-height:32px;margin:0;padding:8px 16px 4px;border:0;background:transparent;color:var(--color-on-surface-variant,color-mix(in srgb,currentColor 60%,transparent));font:inherit;font-size:13px;font-weight:600;line-height:16px;text-align:left;-webkit-app-region:no-drag}
button.custom-get-back-header{cursor:pointer;border-radius:var(--radius-8,8px)}
button.custom-get-back-header:hover{color:var(--color-on-surface,currentColor)}
.custom-get-back-header svg{flex-shrink:0;transition:transform .15s ease}
.custom-get-back-header[aria-expanded="false"] > svg{transform:rotate(-90deg)}
.custom-get-back-count{min-width:16px;padding:0 5px;border-radius:8px;background:color-mix(in srgb,currentColor 16%,transparent);font-size:11px;font-weight:600;line-height:16px;text-align:center;box-sizing:border-box}
.custom-get-back-faces{display:flex;align-items:center;margin-left:auto;padding-left:6px}
.custom-get-back-face{width:20px;height:20px;margin-left:-6px;border-radius:50%;box-shadow:0 0 0 2px var(--appearance-color-bg-primary,var(--color-background,#111));background:color-mix(in srgb,currentColor 22%,transparent);object-fit:cover;flex-shrink:0;display:flex;align-items:center;justify-content:center;font-size:9px;font-weight:700;color:var(--color-on-surface,currentColor);overflow:hidden}
.custom-get-back-face:first-child{margin-left:0}
.custom-get-back-more{font-size:10px}
.sidebar-thread[data-get-back-selected] .ThreadListItem-module__wrapper:before{content:"";position:absolute;inset:0;background:var(--color-background-selected);border-radius:var(--radius-8);z-index:-1}
.ThreadListItem-module__hoverActions:has(.custom-get-back-toggle){display:flex;align-items:center;gap:0}
.ThreadListItem-module__hoverActions:has(.custom-get-back-toggle)>*,.ThreadListItem-module__hoverActions:has(.custom-get-back-toggle) button{display:inline-flex;align-items:center;justify-content:center;line-height:0;vertical-align:top;margin:0}
.ThreadListItem-module__hoverActions:has(.custom-get-back-toggle) button{padding:6px 3px}
.ThreadListItem-module__hoverActions:has(.custom-get-back-toggle) button svg{display:block}
.custom-get-back-toggle{border:0;background:transparent;color:inherit;cursor:pointer}
.custom-get-back-bookmark[aria-pressed="true"] path{fill:currentColor}`;
  (document.head || document.documentElement).appendChild(style);

  function setCollapsed(next) {
    try {
      localStorage.setItem(collapsedKey, next ? "1" : "0");
    } catch {}
    // The selected chat stays open, but rebuilding the list changes its index.
    // Suppress Beeper's selected-index scroll while the new rows settle.
    keepScrollUntil = performance.now() + 250;
    collapsedBox.set(next);
    requestAnimationFrame(markRows);
  }

  function makeHeader(kind) {
    const header = document.createElement(kind === "get-back" ? "button" : "div");
    header.className = "custom-get-back-header";
    header.dataset.getBackHeader = kind;
    if (kind === "get-back") {
      header.type = "button";
      header.innerHTML = `${chevron}<span>Get back</span><span class="custom-get-back-count"></span><span class="custom-get-back-faces"></span>`;
      for (const type of ["mousedown", "pointerdown", "dblclick"]) header.addEventListener(type, event => event.stopPropagation());
      header.addEventListener("click", event => {
        event.preventDefault();
        event.stopPropagation();
        setCollapsed(!isCollapsed());
      });
    } else {
      header.textContent = "Chats";
    }
    return header;
  }

  function rowFor(thread) {
    if (!thread) return null;
    return document.querySelector(`.sidebar-thread[data-chat-list-id="thread:${CSS.escape(thread.uniqueThreadID)}"]`);
  }

  const maxFaces = 5;
  // Beeper serves chat photos from a local media server; borrow its address from a
  // photo already on screen, the same way the app builds avatar URLs.
  let mediaBase = null;
  function mediaRoot() {
    if (mediaBase) return mediaBase;
    for (const img of document.querySelectorAll('img[src*="/localmxc/"], img[src*="/mxc/"]')) {
      const match = img.src.match(/^(https?:\/\/[^/]+\/[^/]+)\/(?:localmxc|mxc)\//);
      if (match) return (mediaBase = match[1]);
    }
    return null;
  }
  function avatarUrl(thread) {
    let url = thread.displayImgURL;
    if (!url && !thread.isGroup) url = thread.activeParticipants?.find?.(person => !person.isSelf)?.imgURL;
    if (!url) return null;
    if (/^https?:|^data:|^blob:/.test(url)) return url;
    const root = mediaRoot();
    if (!root) return null;
    const converted = url
      .replace("asset://", `${root}/asset/`)
      .replace("localmxc://", `${root}/localmxc/`)
      .replace("mxc://", `${root}/mxc/`);
    if (converted === url) return null;
    return /\/(?:localmxc|mxc)\//.test(converted) ? `${converted}${converted.includes("?") ? "&" : "?"}size=avatar` : converted;
  }
  function paintFaces(container, threads) {
    const shown = threads.slice(0, maxFaces);
    const extra = threads.length - shown.length;
    const key = shown.map(t => `${t.uniqueThreadID}|${avatarUrl(t) || ""}`).join(",") + `+${extra}`;
    if (container.dataset.key === key) return;
    container.dataset.key = key;
    const initial = thread => {
      const span = document.createElement("span");
      span.className = "custom-get-back-face";
      span.textContent = (thread.computedTitle || "?").trim().charAt(0).toUpperCase();
      return span;
    };
    const nodes = shown.map(thread => {
      const src = avatarUrl(thread);
      if (!src) return initial(thread);
      const img = document.createElement("img");
      img.className = "custom-get-back-face";
      img.alt = "";
      img.title = thread.computedTitle || "";
      img.src = src;
      img.addEventListener("error", () => img.replaceWith(initial(thread)), { once: true });
      return img;
    });
    if (extra > 0) {
      const more = document.createElement("span");
      more.className = "custom-get-back-face custom-get-back-more";
      more.textContent = `+${extra}`;
      nodes.push(more);
    }
    container.replaceChildren(...nodes);
  }

  function placeHeader(kind, before, count, threads = []) {
    let header = document.querySelector(`[data-get-back-header="${kind}"]`);
    if (!before?.parentElement) {
      header?.remove();
      return null;
    }
    if (!header) header = makeHeader(kind);
    if (header.nextElementSibling !== before) before.parentElement.insertBefore(header, before);
    if (kind === "get-back") {
      const expanded = isCollapsed() ? "false" : "true";
      if (header.getAttribute("aria-expanded") !== expanded) header.setAttribute("aria-expanded", expanded);
      const counter = header.querySelector(".custom-get-back-count");
      if (counter.textContent !== String(count)) counter.textContent = String(count);
      paintFaces(header.querySelector(".custom-get-back-faces"), threads);
    }
    return header;
  }

  const bookmark = size =>
    `<svg viewBox="0 0 20 20" width="${size}" height="${size}" aria-hidden="true"><path d="M6.25 3.75h7.5c.41 0 .75.34.75.75v12l-4.5-3-4.5 3v-12c0-.41.34-.75.75-.75Z" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round"/></svg>`;
  // Match the archive icon beside it.
  function iconSize(actions) {
    const svg = actions.querySelector("button:not(.custom-get-back-toggle) svg");
    const size = Number(svg?.getAttribute("width")) || Math.round(svg?.getBoundingClientRect().width || 0);
    return size >= 12 && size <= 24 ? size : 20;
  }

  function toggleGetBack(thread) {
    const id = currentLabelId();
    const real = realOf(thread);
    if (!id || !real) return;
    const task = real.labelIds?.has(id) ? labels.removeRoomFromLabel(id, real.id) : labels.addRoomToLabel(id, real.id);
    Promise.resolve(task).catch(error => console.warn("Couldn't change Get back for this chat:", error));
  }

  const check = size =>
    `<svg viewBox="0 0 20 20" width="${size}" height="${size}" aria-hidden="true"><path d="M1.75 10.5l3.5 3.5 7-7.75M9.25 13l1 1 7-7.75" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

  function makeButton(actions, className, svg, onClick) {
    const button = document.createElement("button");
    button.type = "button";
    button.className = `custom-get-back-toggle ${className}`;
    button.innerHTML = svg(iconSize(actions));
    for (const type of ["mousedown", "pointerdown", "dblclick"]) button.addEventListener(type, event => event.stopPropagation());
    button.addEventListener("click", event => {
      event.preventDefault();
      event.stopPropagation();
      const thread = byRowIdNow().get(button.closest(".sidebar-thread")?.getAttribute("data-chat-list-id"));
      if (thread) onClick(realOf(thread));
    });
    return button;
  }

  function markRead(thread) {
    Promise.resolve(thread.markAsRead?.({ force: true, ignoreIdleState: true })).catch(error =>
      console.warn("Couldn't mark this chat as read:", error),
    );
  }

  function placeToggles(byRowId, id) {
    for (const actions of document.querySelectorAll(".sidebar-thread .ThreadListItem-module__hoverActions")) {
      const row = actions.closest(".sidebar-thread");
      const thread = byRowId.get(row?.getAttribute("data-chat-list-id"));
      let button = actions.querySelector(":scope > .custom-get-back-bookmark");
      let read = actions.querySelector(":scope > .custom-get-back-read");
      if (!thread) {
        button?.remove();
        read?.remove();
        continue;
      }
      const real = realOf(thread);

      if (thread.isPinned) {
        button?.remove();
        button = null;
      }
      else if (!button) button = makeButton(actions, "custom-get-back-bookmark", bookmark, toggleGetBack);
      if (button && actions.firstChild !== button) actions.insertBefore(button, actions.firstChild);

      // Mark as read: only on unread chats, between Get back and archive.
      if (real.isUnread) {
        if (!read) {
          read = makeButton(actions, "custom-get-back-read", check, markRead);
          read.title = "Mark as Read";
          read.setAttribute("aria-label", "Mark as Read");
        }
        const after = button ? button.nextSibling : actions.firstChild;
        if (after !== read) actions.insertBefore(read, after);
      } else read?.remove();

      if (!button) continue;
      const on = !!real.labelIds?.has(id);
      const pressed = on ? "true" : "false";
      if (button.getAttribute("aria-pressed") !== pressed) {
        button.setAttribute("aria-pressed", pressed);
        const label = on ? "Remove from Get back" : "Add to Get back";
        button.title = label;
        button.setAttribute("aria-label", label);
      }
    }
  }

  function byRowIdNow() {
    const map = new Map();
    for (const thread of wss.filteredThreads) map.set(`thread:${thread.uniqueThreadID}`, thread);
    return map;
  }

  function markRows() {
    const id = currentLabelId();
    const special = wss.showReminders || wss.showScheduled || wss.showSnoozed;
    const list = id && !special ? wss.threadsForThreadList.unsortableThreads : [];
    const getBack = [];
    let firstOther = null;
    for (const thread of list) {
      if (thread[realKey]) getBack.push(thread);
      else if (!firstOther) firstOther = thread;
    }
    if (id && !special) placeToggles(byRowIdNow(), id);
    const selected = wss.selectedThread;
    for (const row of document.querySelectorAll(".sidebar-thread[data-get-back-selected]")) row.removeAttribute("data-get-back-selected");
    if (selected && getBack.some(copy => copy[realKey] === selected)) {
      rowFor(copyOf(selected))?.setAttribute("data-get-back-selected", "");
    }
    const labelled = [];
    let others = false;
    for (const thread of list) {
      if (thread[realKey]) continue;
      if (thread.labelIds?.has(id)) labelled.push(thread);
      else others = true;
    }
    const count = labelled.length;
    const showSections = count > 0 && others && !!firstOther;
    const chatsHeader = placeHeader("chats", showSections ? rowFor(firstOther) : null);
    // Collapsed, the get-back header sits right above "Chats".
    const anchor = !showSections ? null : getBack.length ? rowFor(getBack[0]) : chatsHeader;
    placeHeader("get-back", anchor, count, labelled);
  }

  let scheduled = false;
  // Only react to changes in the chat list, not the open conversation.
  const inChatList = node => {
    const element = node?.nodeType === 1 ? node : node?.parentElement;
    return !!element?.closest?.("#chat-list-viewport, .virtual-list");
  };
  const observer = new MutationObserver(records => {
    if (scheduled) return;
    const relevant = records.some(
      record =>
        inChatList(record.target) ||
        [...record.addedNodes].some(node => node.nodeType === 1 && (node.matches?.(".virtual-list, #chat-list-viewport") || node.querySelector?.(".virtual-list, #chat-list-viewport"))),
    );
    if (!relevant) return;
    scheduled = true;
    requestAnimationFrame(() => {
      scheduled = false;
      markRows();
    });
  });
  observer.observe(document.body, { childList: true, subtree: true, attributes: true, attributeFilter: ["class"] });

  function dispose() {
    observer.disconnect();
    style.remove();
    for (const header of document.querySelectorAll("[data-get-back-header]")) header.remove();
    for (const row of document.querySelectorAll("[data-get-back-selected]")) row.removeAttribute("data-get-back-selected");
    for (const button of document.querySelectorAll(".custom-get-back-toggle")) button.remove();
    if (ownSelect) Object.defineProperty(wss, "setSelectedThread", ownSelect);
    else delete wss.setSelectedThread;
    if (ownScroll) Object.defineProperty(wss, "scrollThreadsListToItem", ownScroll);
    else delete wss.scrollThreadsListToItem;
    computed.derivation = original;
    revision.set(revision.get() + 1);
  }

  window[sessionKey] = { dispose, markRows };
  nudgeList();
  markRows();
  console.info(`Get back is on for "${labels.getLabel(labelId).displayName}". Those chats now sit at the top until you reply.`);
})();
