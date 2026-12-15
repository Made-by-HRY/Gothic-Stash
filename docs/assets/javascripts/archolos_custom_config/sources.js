/**
 * Source files packed into the custom config ZIP.
 *
 * `path` is relative to SOURCE_ROOT and is also the path inside the ZIP.
 * `patch: false` copies the file unchanged (no settings are applied).
 * `copies` are additional ZIP paths that receive the same content.
 */

// Resolved relative to this module, so it doesn't depend on the page URL.
export const SOURCE_ROOT = new URL("../../sources/archolos/", import.meta.url);

export const ZIP_NAME_PREFIX = "TheChroniclesOfMyrtana";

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
