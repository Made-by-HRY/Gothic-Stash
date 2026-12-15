/**
 * Archolos custom config page: mounts the controls declared in Markdown and builds the ZIP.
 *
 * What can be configured lives in settings.js, which files are packed in sources.js,
 * the control types in controls.js. This file is the generic glue and rarely needs changes.
 *
 * Requires JSZip and FileSaver.js (window.JSZip, window.saveAs) to be loaded by the page.
 */
import { SETTINGS } from "./settings.js";
import { PLUGINS, SOURCE_FILES, SOURCE_ROOT, VARIANTS_FILE, ZIP_NAME_PREFIX } from "./sources.js";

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

/**
 * Replace `Key=...` lines for every key in the mapping, output uses CRLF line endings.
 * `text` is a binary string (one char per byte), so any file encoding passes through unchanged.
 */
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

function collectPlugins(values) {
    const ids = new Set();
    for (const [key, setting] of Object.entries(SETTINGS)) {
        for (const id of setting.plugins?.(values[key], values) ?? []) {
            if (!PLUGINS[id]) {
                throw new Error(`Setting '${key}' references unknown plugin '${id}'`);
            }
            ids.add(id);
        }
    }
    return [...ids].map(id => PLUGINS[id]);
}

/** Append `[SECTION]` blocks (binary strings) that the file doesn't have yet. */
function appendSections(text, blocks) {
    for (const { section, content } of blocks) {
        if (new RegExp(`^[ \\t]*\\[${escapeRegExp(section)}\\]`, "im").test(text)) {
            if (DEBUG) console.debug(`[${section}] already present, not appended`);
            continue;
        }
        if (text && !text.endsWith("\n")) {
            text += "\r\n";
        }
        text += content;
    }
    return text;
}

// endregion

// region ZIP

const sourceCache = new Map();

/** Bytes to a binary string (one char per byte), lossless for any encoding. */
function toBinaryString(bytes) {
    let text = "";
    const chunk = 0x8000;
    for (let i = 0; i < bytes.length; i += chunk) {
        text += String.fromCharCode(...bytes.subarray(i, i + chunk));
    }
    return text;
}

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

/** Language variant from archolos_variants.json, `{ ini: { filePath: { Key: value } } }`. */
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

/**
 * Per patched file: base file -> append the chosen plugin sections -> user's settings -> fixed language values.
 */
async function buildFile(file, mapping, plugins, variant) {
    let text = await fetchSource(file.path);
    if (file.patch === false) {
        return text;
    }
    const blocks = await Promise.all(plugins
        .filter(plugin => plugin.file === file.path)
        .map(async plugin => ({ section: plugin.section, content: await fetchSource(plugin.source) })));
    text = appendSections(text, blocks);
    text = patchIni(text, mapping, file.path);
    return patchIni(text, variant.ini?.[file.path] ?? {}, file.path);
}

async function buildZip(values, language) {
    const zip = new window.JSZip();
    const variant = await loadVariant(language);
    const mapping = collectIniValues(values);
    const plugins = collectPlugins(values);

    await Promise.all(SOURCE_FILES.map(async file => {
        const content = await buildFile(file, mapping, plugins, variant);
        for (const path of [file.path, ...(file.copies ?? [])]) {
            zip.file(path, content, { binary: true });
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
    // The page language picks the game variant, e.g. the Polish page builds the Polish version config
    const language = document.documentElement.lang.split("-")[0];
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
            const blob = await buildZip(values, language);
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
