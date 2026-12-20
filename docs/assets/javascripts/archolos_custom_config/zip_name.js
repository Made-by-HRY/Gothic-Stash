/**
 * Name of the custom config ZIP: `<prefix>_v<Archolos version>_<config hash>.zip`.
 *
 * The hash covers everything that's written over the source files (see resolveConfig() in build.js):
 * settings, included plugins, their fields and the language variant. The same choices always give
 * the same name, and choices without an effect (e.g. fields of a plugin that isn't included) don't change it.
 */
import { formatIniValue } from "./ini.js";
import { ARCHOLOS_VERSION, ZIP_NAME_PREFIX } from "./sources.js";

const HASH_LENGTH = 8;

/** Objects with sorted keys and values as written to the INI files, so only the content matters. */
function canonical(value) {
    if (value === null || typeof value !== "object") {
        return formatIniValue(value);
    }
    return Object.keys(value).sort().map(key => [key, canonical(value[key])]);
}

/** Short SHA-256 (hex) of a resolved config. */
export async function configHash({ iniValues, pluginIds, variant }) {
    const text = JSON.stringify([canonical(iniValues), [...pluginIds].sort(), canonical(variant.ini ?? {})]);
    const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
    return Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, "0")).join("").slice(0, HASH_LENGTH);
}

export async function zipFileName(config) {
    return `${ZIP_NAME_PREFIX}_v${ARCHOLOS_VERSION}_${await configHash(config)}.zip`;
}
