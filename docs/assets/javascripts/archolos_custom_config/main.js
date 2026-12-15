/**
 * Archolos custom config page: mounts the controls declared in Markdown and builds the ZIP.
 *
 * What can be configured lives in settings.js, which files are packed in sources.js,
 * the control types in controls.js. This file is the generic glue and rarely needs changes.
 *
 * Requires JSZip and FileSaver.js (window.JSZip, window.saveAs) to be loaded by the page.
 */
import { SETTINGS } from "./settings.js";
import { SOURCE_FILES, SOURCE_ROOT, ZIP_NAME_PREFIX } from "./sources.js";

const DEBUG = ["127.0.0.1", "localhost"].includes(window.location.hostname);
const CONTROL_CLASS = "config-control";
const DOWNLOAD_BUTTON_ID = "download-zip-button";

// region Store

function createStore(settings) {
    const values = {};
    const listeners = {};
    for (const [key, setting] of Object.entries(settings)) {
        values[key] = structuredClone(setting.default);
        listeners[key] = [];
    }

    return {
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
        snapshot: () => structuredClone(values),
    };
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

// endregion

// region INI

function collectIniValues(values) {
    const mapping = {};
    for (const [key, setting] of Object.entries(SETTINGS)) {
        if (setting.ini) {
            Object.assign(mapping, setting.ini(values[key], values));
        }
    }
    return mapping;
}

function formatIniValue(value) {
    if (typeof value === "boolean") {
        return value ? "1" : "0";
    }
    if (typeof value === "number" && !Number.isInteger(value)) {
        return value.toFixed(2);
    }
    return String(value);
}

function escapeRegExp(text) {
    return text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

/** Replace `Key=...` lines for every key in the mapping, output uses CRLF line endings. */
function patchIni(text, mapping, filePath) {
    const rules = Object.entries(mapping).map(([key, value]) => ({
        regex: new RegExp(`^[ \\t]*${escapeRegExp(key)}=.*`, "i"),
        replacement: `${key}=${formatIniValue(value)}`,
    }));

    return text
        .split(/\r\n|\n/)
        .map(line => {
            const rule = rules.find(({ regex }) => regex.test(line));
            if (!rule) {
                return line;
            }
            if (DEBUG) console.debug(line, "->", rule.replacement, filePath);
            return line.replace(rule.regex, rule.replacement);
        })
        .join("\r\n");
}

// endregion

// region ZIP

const sourceCache = new Map();

function fetchSource(path) {
    if (!sourceCache.has(path)) {
        const request = fetch(new URL(path, SOURCE_ROOT)).then(response => {
            if (!response.ok) {
                throw new Error(`${response.status} ${response.url}`);
            }
            return response.text();
        });
        // Don't cache failures, so another click can retry
        request.catch(() => sourceCache.delete(path));
        sourceCache.set(path, request);
    }
    return sourceCache.get(path);
}

async function buildZip(values) {
    const zip = new window.JSZip();
    const mapping = collectIniValues(values);

    await Promise.all(SOURCE_FILES.map(async file => {
        const text = await fetchSource(file.path);
        const content = file.patch === false ? text : patchIni(text, mapping, file.path);
        for (const path of [file.path, ...(file.copies ?? [])]) {
            zip.file(path, content);
        }
    }));

    return zip.generateAsync({
        type: "blob",
        compression: "DEFLATE",
        compressionOptions: { level: 6 },
    });
}

function zipFileName(values) {
    const tags = Object.entries(SETTINGS)
        .filter(([, setting]) => setting.tag)
        .map(([key, setting]) => setting.tag(values[key], values));
    return `${ZIP_NAME_PREFIX}_${tags.join("_")}.zip`;
}

// endregion

function init() {
    const store = createStore(SETTINGS);
    mountControls(document, store);

    const button = document.getElementById(DOWNLOAD_BUTTON_ID);
    if (!button) {
        console.warn(`Custom config: #${DOWNLOAD_BUTTON_ID} not found`);
        return;
    }

    let busy = false;
    button.addEventListener("click", async event => {
        event.preventDefault();
        if (busy) {
            return;
        }
        busy = true;
        button.setAttribute("aria-busy", "true");
        try {
            const values = store.snapshot();
            const blob = await buildZip(values);
            window.saveAs(blob, zipFileName(values));
        } catch (error) {
            console.error("Custom config: failed to build the ZIP", error);
        } finally {
            busy = false;
            button.removeAttribute("aria-busy");
        }
    });
}

if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", init);
} else {
    init();
}
