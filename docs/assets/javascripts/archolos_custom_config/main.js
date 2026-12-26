/**
 * Archolos custom config page: mounts the controls declared in Markdown and builds the ZIP.
 *
 * What can be configured lives in settings.js, which files are packed in sources.js,
 * the control types in controls.js, INI patching in ini.js, plugin section fields in plugin_fields.js,
 * building the files in build.js, the ZIP name in zip_name.js (tested in tests/js/).
 * This file is the DOM glue and rarely needs changes.
 *
 * Requires JSZip and FileSaver.js (window.JSZip, window.saveAs) to be loaded by the page.
 */
import { buildFiles, resolveConfig } from "./build.js";
import { toBinaryString } from "./ini.js";
import { mountPluginFields } from "./plugin_fields.js";
import { SETTINGS } from "./settings.js";
import { EDITIONS, SOURCE_ROOT, VARIANTS_FILE } from "./sources.js";
import { zipFileName } from "./zip_name.js";

const DEBUG = ["127.0.0.1", "localhost"].includes(window.location.hostname);
const CONTROL_CLASS = "config-control";

// region Store

function createStore(settings) {
    const values = {};
    const listeners = {};

    const store = {
        get: key => values[key],
        set(key, value) {
            values[key] = value;
            for (const listener of listeners[key]) {
                listener(value);
            }
        },
        subscribe(key, listener) {
            if (!listeners[key]) {
                throw new Error(`Unknown setting '${key}'`);
            }
            listeners[key].push(listener);
        },
        /** Register a value that isn't in settings.js (e.g. plugin fields). */
        define(key, value) {
            if (key in values) {
                throw new Error(`Setting '${key}' already defined`);
            }
            values[key] = structuredClone(value);
            listeners[key] = [];
        },
        snapshot: () => structuredClone(values),
    };

    for (const [key, setting] of Object.entries(settings)) {
        store.define(key, setting.default);
    }
    return store;
}

// endregion

// region Controls

/** Replace every `[data-setting]` placeholder from Markdown with its control. */
function mountControls(root, store) {
    for (const placeholder of root.querySelectorAll("[data-setting]")) {
        const key = placeholder.dataset.setting;
        const setting = SETTINGS[key];
        if (!setting) {
            console.warn(`Custom config: unknown setting '${key}'`, placeholder);
            continue;
        }

        const name = placeholder.dataset.control ?? Object.keys(setting.controls)[0];
        const createControl = setting.controls[name];
        if (!createControl) {
            console.warn(`Custom config: setting '${key}' has no control '${name}'`, placeholder);
            continue;
        }

        const control = createControl({ key, store });
        control.classList.add(CONTROL_CLASS);
        control.dataset.setting = key;
        placeholder.replaceWith(control);
    }
}

/** `[data-visible-if="settingKey"]` elements are hidden while the setting is falsy. */
function bindVisibility(root, store) {
    for (const element of root.querySelectorAll("[data-visible-if]")) {
        const key = element.dataset.visibleIf;
        if (!(key in store.snapshot())) {
            console.warn(`Custom config: unknown setting '${key}' in data-visible-if`, element);
            continue;
        }
        const sync = value => { element.hidden = !value; };
        sync(store.get(key));
        store.subscribe(key, sync);
    }
}

/**
 * `[data-select-all="settingKey settingKey"]` buttons tick all the listed checkbox settings,
 * or untick them (with the `data-deselect-label` text) when all are already ticked.
 */
function bindSelectAll(root, store) {
    for (const button of root.querySelectorAll("[data-select-all]")) {
        const keys = button.dataset.selectAll.split(" ");
        const selectLabel = button.textContent;
        const allSelected = () => keys.every(key => store.get(key));
        const sync = () => { button.textContent = allSelected() ? button.dataset.deselectLabel : selectLabel; };
        sync();
        for (const key of keys) store.subscribe(key, sync);

        button.addEventListener("click", () => {
            const value = !allSelected();
            for (const key of keys) store.set(key, value);
        });
    }
}

/**
 * A click anywhere in a settings row toggles its checkbox, or focuses its input or dropdown.
 * Bound per row, not once on the document: iOS Safari only sends clicks on plain text to handlers below <body>.
 * The control is looked up on click, because plugin fields are mounted later.
 */
function bindRowClicks(root) {
    for (const row of root.querySelectorAll("tr:has([data-setting], [data-ini-field])")) {
        let pressed = { x: 0, y: 0 };
        row.addEventListener("mousedown", event => { pressed = { x: event.clientX, y: event.clientY }; });
        row.addEventListener("click", event => {
            // The control itself, links and the ⊕ tooltips keep their own click
            if (event.target.closest(`.${CONTROL_CLASS}, a, .md-annotation`)) {
                return;
            }
            // Dragging over the text only selects it. A selection alone doesn't tell: a click on selected text
            // still has the old one, and a double-click selects a word
            const dragged = Math.hypot(event.clientX - pressed.x, event.clientY - pressed.y) > 4;
            if (dragged && !window.getSelection().isCollapsed) {
                return;
            }
            const control = row.querySelector(`.${CONTROL_CLASS}`);
            if (control?.type === "checkbox") {
                control.click();
            } else {
                control?.focus();
            }
        });
    }
}

// endregion

// region ZIP

const sourceCache = new Map();

/** Source file as a binary string, see ini.js. */
function fetchSource(path) {
    if (!sourceCache.has(path)) {
        const request = fetch(new URL(path, SOURCE_ROOT)).then(async response => {
            if (!response.ok) {
                throw new Error(`${response.status} ${response.url}`);
            }
            return toBinaryString(new Uint8Array(await response.arrayBuffer()));
        });
        // Don't cache failures, so another click can retry
        request.catch(() => sourceCache.delete(path));
        sourceCache.set(path, request);
    }
    return sourceCache.get(path);
}

let variantsRequest;

/** Language variant from archolos_variants.json, `{ ini: { filePath: { SECTION: { Key: value } } } }`. */
async function loadVariant(language) {
    variantsRequest ??= fetch(new URL(VARIANTS_FILE, SOURCE_ROOT)).then(response => {
        if (!response.ok) {
            throw new Error(`${response.status} ${response.url}`);
        }
        return response.json();
    });
    variantsRequest.catch(() => { variantsRequest = undefined; });
    const { default: fallback, variants } = await variantsRequest;
    return variants[language] ?? variants[fallback];
}

async function buildZip(config) {
    const files = await buildFiles(config, { readSource: fetchSource, debug: DEBUG });

    const zip = new window.JSZip();
    for (const [path, content] of files) {
        zip.file(path, content, { binary: true });
    }
    return zip.generateAsync({
        type: "blob",
        compression: "DEFLATE",
        compressionOptions: { level: 6 },
    });
}

/** `[data-download="editionId"]` buttons save the ZIP for that game edition (EDITIONS in sources.js). */
function bindDownloads(root, store, { fieldsReady, language }) {
    const buttons = root.querySelectorAll("[data-download]");
    if (!buttons.length) {
        console.warn("Custom config: no [data-download] buttons found");
    }

    let busy = false;   // shared, one ZIP at a time
    for (const button of buttons) {
        const edition = button.dataset.download;
        if (!EDITIONS[edition]) {
            console.warn(`Custom config: unknown edition '${edition}'`, button);
            continue;
        }

        button.addEventListener("click", async event => {
            event.preventDefault();
            if (busy) {
                return;
            }
            busy = true;
            button.setAttribute("aria-busy", "true");
            try {
                const fields = await fieldsReady;
                // Snapshot before waiting for anything else, so later changes don't end up in this ZIP
                const values = store.snapshot();
                const config = resolveConfig(values, { edition, fields, variant: await loadVariant(language) });
                const [blob, name] = await Promise.all([buildZip(config), zipFileName(config)]);
                window.saveAs(blob, name);
            } catch (error) {
                console.error("Custom config: failed to build the ZIP", error);
            } finally {
                busy = false;
                button.removeAttribute("aria-busy");
            }
        });
    }
}

// endregion

function init() {
    // The page language picks the game variant, e.g. the Polish page builds the Polish version config
    const language = document.documentElement.lang.split("-")[0];
    const store = createStore(SETTINGS);
    mountControls(document, store);
    bindVisibility(document, store);
    bindSelectAll(document, store);
    bindRowClicks(document);

    // Plugin field defaults come from the section templates, the rest of the page doesn't wait for them
    const fieldsReady = mountPluginFields(document, store, { fetchSource, controlClass: CONTROL_CLASS })
        .catch(error => {
            console.error("Custom config: failed to load the plugin fields", error);
            return [];
        });

    bindDownloads(document, store, { fieldsReady, language });
}

if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
} else {
    init();
}
