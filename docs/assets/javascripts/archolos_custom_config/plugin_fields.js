/**
 * Fields of the Union plugin sections, placed in Markdown by the plugin_fields_table() macro:
 *
 *     [](){ data-ini-field="UNION_QUICKLOOT/LootItems" data-control="checkbox" }
 *
 * data-control  checkbox (1/0), text, or select with data-options="value=label;value=label"
 * data-default  optional page default (INI text), instead of the template's value
 *
 * Defaults are read from the plugin's section template (PLUGINS in sources.js), so the fields
 * only need the section and key. Values are only written when the plugin's section is included.
 */
import { checkbox, optionSelect, textInput } from "./controls.js";
import { parseIni } from "./ini.js";
import { PLUGINS } from "./sources.js";

const STORE_PREFIX = "ini:";

function parseOptions(text = "") {
    return text.split(";").filter(Boolean).map(item => {
        const [value, ...label] = item.split("=");
        return { value, label: label.join("=") || undefined };
    });
}

function createControl(placeholder, defaultValue) {
    switch (placeholder.dataset.control) {
        case "checkbox":
            return { value: defaultValue === "1", factory: checkbox() };
        case "select":
            return { value: defaultValue, factory: optionSelect(parseOptions(placeholder.dataset.options)) };
        default:
            return { value: defaultValue, factory: textInput() };
    }
}

/**
 * Replace the field placeholders with controls, registering each field in the store.
 * Returns the mounted fields: [{ storeKey, section, key, pluginId }].
 */
export async function mountPluginFields(root, store, { fetchSource, controlClass }) {
    const placeholders = [...root.querySelectorAll("[data-ini-field]")];
    if (!placeholders.length) {
        return [];
    }

    const pluginBySection = new Map(Object.entries(PLUGINS).map(([id, plugin]) => [plugin.section.toUpperCase(), id]));
    const templates = new Map();
    const defaultsOf = pluginId => {
        if (!templates.has(pluginId)) {
            templates.set(pluginId, fetchSource(PLUGINS[pluginId].source).then(parseIni));
        }
        return templates.get(pluginId);
    };

    const fields = [];
    for (const placeholder of placeholders) {
        const [rawSection, key] = placeholder.dataset.iniField.split("/");
        const section = rawSection.toUpperCase();
        const pluginId = pluginBySection.get(section);
        const templateValue = pluginId && (await defaultsOf(pluginId))[section]?.[key.toLowerCase()];
        if (templateValue === undefined) {
            console.warn(`Custom config: no plugin template has [${section}] ${key}`, placeholder);
            continue;
        }
        const defaultValue = placeholder.dataset.default ?? templateValue;

        const storeKey = `${STORE_PREFIX}${section}/${key}`;
        const { value, factory } = createControl(placeholder, defaultValue);
        store.define(storeKey, value);
        const control = factory({ key: storeKey, store });
        control.classList.add(controlClass);
        control.dataset.iniField = `${section}/${key}`;
        placeholder.replaceWith(control);
        fields.push({ storeKey, section, key, pluginId });
    }
    return fields;
}

/** { SECTION: { Key: value } } of the fields whose plugin section is included. */
export function collectFieldValues(fields, values, includedPluginIds) {
    const result = {};
    for (const { storeKey, section, key, pluginId } of fields) {
        if (includedPluginIds.has(pluginId)) {
            (result[section] ??= {})[key] = values[storeKey];
        }
    }
    return result;
}
