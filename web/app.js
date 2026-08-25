const RESOURCE = window.GetParentResourceName ? GetParentResourceName() : 'mxp6_inventory';

const state = {
    open: false,
    items: {},          // shared item definitions from Lua
    columns: 5,
    rows: 6,
    specials: {},       // slot id -> { label, hotkey, accepts }
    specialOrder: [],
    player: { id: 'player', label: 'BACKPACK', slots: 30, maxWeight: 100, weight: 0, items: {} },
    other: null,        // { id, label, slots, maxWeight, weight, items }
    drag: null,
    pendingSplit: null
};

const el = {
    app: document.getElementById('app'),
    leftGrid: document.getElementById('left-grid'),
    rightGrid: document.getElementById('right-grid'),
    leftTitle: document.getElementById('left-title'),
    rightTitle: document.getElementById('right-title'),
    leftWeight: document.getElementById('left-weight'),
    rightWeight: document.getElementById('right-weight'),
    rightPanel: document.getElementById('panel-right'),
    gearValue: document.getElementById('gear-value'),
    tooltip: document.getElementById('tooltip'),
    splitModal: document.getElementById('split-modal'),
    splitInput: document.getElementById('split-input'),
};

function post(name, data = {}) {
    return fetch(`https://${RESOURCE}/${name}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(data)
    }).catch(() => {});
}

function itemDef(name) {
    return state.items[name] || null;
}

function inventoryById(id) {
    if (id === 'player') return state.player;
    return state.other && state.other.id === id ? state.other : null;
}

/* ---------------- rendering ---------------- */

function renderSlotContent(slotEl, entry, slotId, invId) {
    slotEl.innerHTML = '';
    slotEl.classList.remove('filled');
    slotEl.style.removeProperty('--rarity');
    slotEl.draggable = false;

    const special = state.specials[slotId];
    if (special && special.hotkey) {
        const hk = document.createElement('span');
        hk.className = 'hotkey';
        hk.textContent = special.hotkey;
        slotEl.appendChild(hk);
    }

    if (!entry) return;

    const def = itemDef(entry.name) || {};
    slotEl.classList.add('filled');
    slotEl.style.setProperty('--rarity', def.rarityColor || '#8d8d8d');
    slotEl.draggable = true;

    if (def.image) {
        const img = document.createElement('img');
        img.className = 'item-image';
        img.src = `images/${def.image}`;
        img.onerror = () => {
            img.remove();
            const fb = document.createElement('span');
            fb.className = 'item-fallback';
            fb.textContent = def.label || entry.name;
            slotEl.appendChild(fb);
        };
        slotEl.appendChild(img);
    } else {
        const fb = document.createElement('span');
        fb.className = 'item-fallback';
        fb.textContent = def.label || entry.name;
        slotEl.appendChild(fb);
    }

    if (entry.count > 1) {
        const count = document.createElement('span');
        count.className = 'count';
        count.textContent = `x${entry.count}`;
        slotEl.appendChild(count);
    }

    const meta = entry.metadata || {};
    if (def.durability && meta.durability !== undefined) {
        const dur = document.createElement('span');
        dur.className = 'durability';
        dur.textContent = formatDurability(meta.durability);
        slotEl.appendChild(dur);
    }

    if (def.usable || def.type === 'weapon') {
        const dot = document.createElement('span');
        dot.className = 'usable-dot';
        if (meta.ammo === 0) dot.classList.add('empty-ammo');
        slotEl.appendChild(dot);
    }

    slotEl.dataset.inv = invId;
    slotEl.dataset.slot = slotId;
}

function formatDurability(value) {
    // reference UI shows a "mm:ss" style condition readout
    const total = Math.max(0, Math.round(value));
    const left = String(Math.floor(total / 100)).padStart(2, '0');
    const right = String(total % 100).padStart(2, '0');
    return `${left}:${right}`;
}

function buildGrid(container, inv) {
    container.innerHTML = '';
    container.style.setProperty('--cols', state.columns);
    if (!inv) return;

    for (let slot = 1; slot <= inv.slots; slot++) {
        const slotEl = document.createElement('div');
        slotEl.className = 'slot';
        slotEl.dataset.inv = inv.id;
        slotEl.dataset.slot = String(slot);
        attachSlotEvents(slotEl);
        renderSlotContent(slotEl, inv.items[slot], slot, inv.id);
        container.appendChild(slotEl);
    }
}

function renderSpecials() {
    document.querySelectorAll('.slot.special, .slot.gear').forEach((slotEl) => {
        const slotId = slotEl.dataset.slot;
        renderSlotContent(slotEl, state.player.items[slotId], slotId, 'player');
    });
    const gear = state.player.items.gear;
    el.gearValue.textContent = gear ? (gear.metadata && gear.metadata.value !== undefined ? gear.metadata.value : gear.count) : '0';
}

function renderWeights() {
    el.leftTitle.textContent = state.player.label;
    el.leftWeight.textContent = `${state.player.weight.toFixed(2)}/${state.player.maxWeight}`;
    if (state.other) {
        el.rightTitle.textContent = state.other.label;
        el.rightWeight.textContent = `${state.other.weight.toFixed(2)}/${state.other.maxWeight}`;
    }
}

function render() {
    buildGrid(el.leftGrid, state.player);
    el.rightPanel.classList.toggle('hidden', !state.other);
    if (state.other) buildGrid(el.rightGrid, state.other);
    renderSpecials();
    renderWeights();
}

/* ---------------- interaction ---------------- */

function entryOf(invId, slotId) {
    const inv = inventoryById(invId);
    if (!inv) return null;
    return inv.items[slotId] || null;
}

function attachSlotEvents(slotEl) {
    slotEl.addEventListener('dragstart', onDragStart);
    slotEl.addEventListener('dragend', onDragEnd);
    slotEl.addEventListener('dragover', onDragOver);
    slotEl.addEventListener('dragleave', () => slotEl.classList.remove('drag-over', 'invalid'));
    slotEl.addEventListener('drop', onDrop);
    slotEl.addEventListener('mouseenter', onHover);
    slotEl.addEventListener('mousemove', moveTooltip);
    slotEl.addEventListener('mouseleave', hideTooltip);
    slotEl.addEventListener('contextmenu', onRightClick);
}

function normalizeSlot(raw) {
    return state.specials[raw] ? raw : Number(raw);
}

function onDragStart(event) {
    const slotEl = event.currentTarget;
    const slotId = normalizeSlot(slotEl.dataset.slot);
    const entry = entryOf(slotEl.dataset.inv, slotId);
    if (!entry) {
        event.preventDefault();
        return;
    }
    state.drag = { inv: slotEl.dataset.inv, slot: slotId, name: entry.name, count: entry.count, shift: event.shiftKey };
    slotEl.classList.add('dragging');
    hideTooltip();
}

function onDragEnd(event) {
    event.currentTarget.classList.remove('dragging');
    state.drag = null;
    document.querySelectorAll('.drag-over, .invalid').forEach((n) => n.classList.remove('drag-over', 'invalid'));
}

function accepts(slotId, itemName) {
    const special = state.specials[slotId];
    if (!special) return true;
    const def = itemDef(itemName);
    if (!def) return false;
    if (special.accepts === 'any') return true;
    if (special.accepts === 'weapon') return def.type === 'weapon';
    if (special.accepts === 'gear') return def.type === 'gear';
    return false;
}

function onDragOver(event) {
    if (!state.drag) return;
    event.preventDefault();
    const slotEl = event.currentTarget;
    const ok = accepts(normalizeSlot(slotEl.dataset.slot), state.drag.name);
    slotEl.classList.toggle('drag-over', ok);
    slotEl.classList.toggle('invalid', !ok);
}

function onDrop(event) {
    event.preventDefault();
    const slotEl = event.currentTarget;
    slotEl.classList.remove('drag-over', 'invalid');
    if (!state.drag) return;

    const target = { inv: slotEl.dataset.inv, slot: normalizeSlot(slotEl.dataset.slot) };
    const source = state.drag;
    state.drag = null;

    if (source.inv === target.inv && source.slot === target.slot) return;
    if (!accepts(target.slot, source.name)) return;

    if (source.shift && source.count > 1) {
        openSplit(source, target);
        return;
    }

    post('moveItem', {
        fromInventory: source.inv,
        fromSlot: source.slot,
        toInventory: target.inv,
        toSlot: target.slot,
        count: source.count
    });
}

function onRightClick(event) {
    event.preventDefault();
    const slotEl = event.currentTarget;
    const slotId = normalizeSlot(slotEl.dataset.slot);
    const entry = entryOf(slotEl.dataset.inv, slotId);
    if (!entry || slotEl.dataset.inv !== 'player') return;

    const def = itemDef(entry.name);
    if (!def) return;
    if (def.type === 'weapon') {
        post('equipWeapon', { slot: slotId });
    } else if (def.usable) {
        post('useItem', { slot: slotId });
    }
}

/* ---------------- tooltip ---------------- */

function onHover(event) {
    const slotEl = event.currentTarget;
    const entry = entryOf(slotEl.dataset.inv, normalizeSlot(slotEl.dataset.slot));
    if (!entry) return hideTooltip();

    const def = itemDef(entry.name) || {};
    const rows = [
        ['WEIGHT', `${((def.weight || 0) * entry.count).toFixed(2)} kg`],
        ['COUNT', entry.count]
    ];
    const meta = entry.metadata || {};
    if (meta.ammo !== undefined) rows.push(['AMMO', meta.ammo]);
    if (meta.serial) rows.push(['SERIAL', meta.serial]);

    el.tooltip.innerHTML =
        `<span class="tt-name">${def.label || entry.name}</span>` +
        rows.map(([k, v]) => `<span class="tt-row"><span>${k}</span><span>${v}</span></span>`).join('');
    el.tooltip.classList.remove('hidden');
    moveTooltip(event);
}

function moveTooltip(event) {
    if (el.tooltip.classList.contains('hidden')) return;
    const pad = 14;
    const rect = el.tooltip.getBoundingClientRect();
    let x = event.clientX + pad;
    let y = event.clientY + pad;
    if (x + rect.width > window.innerWidth) x = event.clientX - rect.width - pad;
    if (y + rect.height > window.innerHeight) y = event.clientY - rect.height - pad;
    el.tooltip.style.left = `${x}px`;
    el.tooltip.style.top = `${y}px`;
}

function hideTooltip() {
    el.tooltip.classList.add('hidden');
}

/* ---------------- split modal ---------------- */

function openSplit(source, target) {
    state.pendingSplit = { source, target };
    el.splitInput.max = source.count - 1;
    el.splitInput.value = Math.floor(source.count / 2) || 1;
    el.splitModal.classList.remove('hidden');
    el.splitInput.focus();
}

function closeSplit() {
    state.pendingSplit = null;
    el.splitModal.classList.add('hidden');
}

document.getElementById('split-confirm').addEventListener('click', () => {
    if (!state.pendingSplit) return;
    const { source, target } = state.pendingSplit;
    const count = Math.max(1, Math.min(source.count, parseInt(el.splitInput.value, 10) || 1));
    closeSplit();
    post('moveItem', {
        fromInventory: source.inv,
        fromSlot: source.slot,
        toInventory: target.inv,
        toSlot: target.slot,
        count
    });
});

document.getElementById('split-cancel').addEventListener('click', closeSplit);

/* ---------------- global keys ---------------- */

document.addEventListener('keydown', (event) => {
    if (!state.open) return;
    if (event.key === 'Escape') {
        if (!el.splitModal.classList.contains('hidden')) return closeSplit();
        close();
        post('closeInventory');
    }
});

function open(data) {
    state.open = true;
    el.app.classList.remove('hidden');
    update(data);
}

function close() {
    state.open = false;
    state.other = null;
    el.app.classList.add('hidden');
    hideTooltip();
    closeSplit();
}

function update(data) {
    if (data.items) state.items = data.items;
    if (data.specials) state.specials = data.specials;
    if (data.specialOrder) state.specialOrder = data.specialOrder;
    if (data.columns) state.columns = data.columns;
    if (data.player) state.player = Object.assign(state.player, data.player);
    state.other = data.other || null;
    render();
}

// special slots live in the static markup, so they are wired up once here
// instead of on every render like the generated grid slots
document.querySelectorAll('.slot.special, .slot.gear').forEach(attachSlotEvents);

window.addEventListener('message', (event) => {
    const data = event.data || {};
    switch (data.action) {
        case 'open':
            open(data);
            break;
        case 'update':
            if (state.open) update(data);
            break;
        case 'close':
            close();
            break;
        default:
            break;
    }
});

// a drag aborted by the browser never fires dragend, so clear any stale
// state on the next plain mouse release (mouseup does not fire during a drag)
document.addEventListener('mouseup', () => {
    state.drag = null;
});

// dragging an item onto the empty background drops it on the ground
el.app.addEventListener('dragover', (event) => event.preventDefault());
el.app.addEventListener('drop', (event) => {
    event.preventDefault();
    if (!state.drag) return;
    if (event.target.closest('.slot')) return;

    const source = state.drag;
    state.drag = null;
    if (source.inv !== 'player') return;

    post('dropItem', { slot: source.slot, count: source.count });
});
