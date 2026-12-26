/**
 * Name of the custom config ZIP: `<prefix>_<tag>_<edition>_<config hash>.zip`,
 * e.g. `TheChroniclesOfMyrtana_MotD_Steam-GOG_1eab77ba.zip`.
 *
 * The hash covers everything that's written over the source files (see resolveConfig() in build.js):
 * settings, included plugins, their fields and the language variant. The same choices always give
 * the same name, and choices without an effect (e.g. fields of a plugin that isn't included) don't change it.
 * The game edition isn't hashed, it has its own part: the same choices have the same hash in every edition.
 */
import { formatIniValue } from "./ini.js";
import { EDITIONS, ZIP_NAME_PREFIX, ZIP_NAME_TAG } from "./sources.js";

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
    return `${ZIP_NAME_PREFIX}_${ZIP_NAME_TAG}_${EDITIONS[config.edition].zipTag}_${await configHash(config)}.zip`;
}
