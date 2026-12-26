/**
 * Source files packed into the custom config ZIP.
 *
 * `path` is relative to SOURCE_ROOT and is also the path inside the ZIP.
 * `patch: false` copies the file unchanged (no settings are applied).
 * `copies` are additional ZIP paths that receive the same content, only in EDITIONS with `copies: true`.
 *
 * Files are handled as raw bytes: the game INIs are Windows-1250 with CRLF line endings,
 * and only the (ASCII) `Key=value` lines of applied settings are rewritten.
 */

// Resolved relative to this module, so it doesn't depend on the page URL.
export const SOURCE_ROOT = new URL("../../sources/archolos/", import.meta.url);

export const ZIP_NAME_PREFIX = "TheChroniclesOfMyrtana";

// Fixed tag of the ZIP name. Not the Archolos version: a version in the name would look like the config
// only works with that one, and confuse people after a patch.
export const ZIP_NAME_TAG = "MotD";

/**
 * Editions of the game, each has its own download button (`data-download="<id>"` in the Markdown).
 * Steam/GOG only needs the files directly in ZENResources/, Add-in/ModDB also the ZEN_VARIANTS subfolders.
 *   zipTag  part of the ZIP name
 *   copies  pack the `copies` of SOURCE_FILES
 */
export const EDITIONS = {
    steamGog: { zipTag: "Steam-GOG", copies: false },
    addIn: { zipTag: "Add-in-ModDB", copies: true },
};

const SYSTEM = "system/";
const GD3D11 = `${SYSTEM}GD3D11/`;
const ZEN_RESOURCES = `${GD3D11}ZENResources/`;

// noinspection SpellCheckingInspection
const ZEN_VARIANTS = [
    "KronikiMyrtany",                                   // Polish Version
    "TheChroniclesOfMyrtana",                           // English Silent
    "TheChroniclesOfMyrtanaPolishVo",                   // English VO
    "DieChronikenVonMyrtana",                           // German Silent
    "DieChronikenVonMyrtanaPolnischeSprachausgabe",     // German VO
    "LeCronacheDiMyrtana",                              // Italian Silent
    "LeCronacheDiMyrtanaDoppiaggioPolacco",             // Italian VO
    "TheChroniclesOfMyrtanaRU",                         // Russian Silent
    "TheChroniclesOfMyrtanaRUPolishVo",                 // Russian VO
    "LasCronicasDeMyrtana",                             // Spanish Silent
    "LasCronicasDeMyrtanaVocesPolaco",                  // Spanish VO
    "LasCronicasDeMyrtanaLatam",                        // Spanish Latin Silent
    "LasCronicasDeMyrtanaLatamVocesPolaco",             // Spanish Latin VO
];

// noinspection SpellCheckingInspection
const ZEN_WORLDS = [
    "ARCHOLOS_MAINLAND.INI",
    "ARCHOLOS_SEWERS.INI",
    "ARCHOLOS_SILVERMINE.INI",
    "ARCHOLOS_VOLFZACKE.INI",
    "ARCHOLOS_ENDGAME.INI",
];

/**
 * Language variants (fixed per-file INI values over the base files), shared with release.py.
 * Picked by the page language (`<html lang>`), see the file for details. Relative to SOURCE_ROOT.
 */
export const VARIANTS_FILE = "../archolos_variants.json";

/**
 * Union plugin sections the user can add. The game appends them with defaults on the first launch,
 * adding them up front lets the user's settings target their keys. `section` is skipped when the
 * target file already has it. `source` is relative to SOURCE_ROOT.
 */
const PLUGINS_ROOT = "../archolos_plugins/";

export const PLUGINS = {
    zUtilities: { file: `${SYSTEM}gothic.ini`, section: "ZUTILITIES", source: `${PLUGINS_ROOT}zutilities.ini` },
    quickLoot: { file: `${SYSTEM}gothic.ini`, section: "UNION_QUICKLOOT", source: `${PLUGINS_ROOT}quickloot.ini` },
    marvinHelper: { file: `${SYSTEM}gothic.ini`, section: "UNION_MARVINHELPER", source: `${PLUGINS_ROOT}marvinhelper.ini` },
    zGamepad: { file: `${SYSTEM}gothic.ini`, section: "ZGAMEPAD", source: `${PLUGINS_ROOT}zgamepad.ini` },
};

export const SOURCE_FILES = [
    { path: `${SYSTEM}gothic.ini` },
    { path: `${SYSTEM}systempack.ini` },
    { path: `${GD3D11}UserSettings.ini` },
    // ZENResources are the same for every game variant, nothing is changed there
    ...ZEN_WORLDS.map(name => ({
        path: `${ZEN_RESOURCES}${name}`,
        patch: false,
        copies: ZEN_VARIANTS.map(variant => `${ZEN_RESOURCES}${variant}/${name}`),
    })),
];
