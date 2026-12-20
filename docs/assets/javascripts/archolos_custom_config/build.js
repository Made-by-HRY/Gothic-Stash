/**
 * Builds the custom config files from the settings' values, without DOM or ZIP, so it can be tested
 * (tests/js/). main.js passes a fetch-based `readSource`, the tests one that reads the repo files.
 *
 * readSource(path) => Promise<binary string>, path relative to SOURCE_ROOT (see ini.js for binary strings).
 */
import { appendSections, mergeIniValues, patchIni } from "./ini.js";
import { collectFieldValues } from "./plugin_fields.js";
import { SETTINGS } from "./settings.js";
import { PLUGINS, SOURCE_FILES } from "./sources.js";

/** { SECTION: { Key: value } } written by the settings in settings.js. */
export function collectIniValues(values, settings = SETTINGS) {
    return mergeIniValues(...Object.entries(settings)
        .filter(([, setting]) => setting.ini)
        .map(([key, setting]) => setting.ini(values[key], values)));
}

/** Ids of the Union plugins (PLUGINS) whose sections are included. */
export function collectPluginIds(values, settings = SETTINGS) {
    const ids = new Set();
    for (const [key, setting] of Object.entries(settings)) {
        for (const id of setting.plugins?.(values[key], values) ?? []) {
            if (!PLUGINS[id]) {
                throw new Error(`Setting '${key}' references unknown plugin '${id}'`);
            }
            ids.add(id);
        }
    }
    return ids;
}

/** Default values of every setting in settings.js. */
export function defaultValues(settings = SETTINGS) {
    return Object.fromEntries(Object.entries(settings).map(([key, setting]) => [key, structuredClone(setting.default)]));
}

/**
 * One file: base file -> append the chosen plugin sections -> user's values -> fixed language values.
 */
export async function buildFile(file, { iniValues, pluginIds, variant, readSource, debug = false }) {
    let text = await readSource(file.path);
    if (file.patch === false) {
        return text;
    }
    const blocks = await Promise.all([...pluginIds]
        .map(id => PLUGINS[id])
        .filter(plugin => plugin.file === file.path)
        .map(async plugin => ({ section: plugin.section, content: await readSource(plugin.source) })));
    text = appendSections(text, blocks);
    text = patchIni(text, iniValues, { filePath: file.path, debug });
    return patchIni(text, variant?.ini?.[file.path] ?? {}, { filePath: file.path, debug });
}

/**
 * Everything that's written over the source files: { iniValues, pluginIds, variant }.
 * values  store snapshot (settings.js keys + plugin field keys)
 * fields  mounted plugin fields, see plugin_fields.js
 * variant one entry of archolos_variants.json
 */
export function resolveConfig(values, { fields = [], variant = {} } = {}) {
    const pluginIds = collectPluginIds(values);
    const iniValues = mergeIniValues(collectIniValues(values), collectFieldValues(fields, values, pluginIds));
    return { iniValues, pluginIds, variant };
}

/** Every file of the ZIP for a resolveConfig() result: Map(zipPath => binary string), copies included. */
export async function buildFiles(config, { readSource, debug = false }) {
    const files = new Map();
    await Promise.all(SOURCE_FILES.map(async file => {
        const content = await buildFile(file, { ...config, readSource, debug });
        for (const path of [file.path, ...(file.copies ?? [])]) {
            files.set(path, content);
        }
    }));
    return files;
}
