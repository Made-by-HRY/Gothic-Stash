/**
 * Settings of the Archolos custom config page.
 *
 * The page layout lives in Markdown (docs/archolos/custom_config.md and its translations).
 * Each control is placed there with an empty link carrying the setting key:
 *
 *     | Mouse sensitivity | [](){ data-setting="mouseSensitivity" } |
 *
 * If a setting offers more than one control, pick one with `data-control`
 * (the first one listed in `controls` is the default):
 *
 *     | [](){ data-setting="resolution" data-control="select" } |
 *
 * Adding a new setting:
 *   1. Add an entry below.
 *   2. Add a placeholder row to the Markdown page(s).
 * A setting without a placeholder on a page still applies its default value.
 *
 * Entry fields:
 *   default   initial value
 *   controls  { name: controlFactory } from controls.js, first one is the default control
 *   ini       (value, allValues) => { SECTION: { IniKey: value } }, written into every patched INI file
 *             that has the key in that section (other sections are never touched, see ini.js).
 *             Booleans become 1/0, fractional numbers get 2 decimals.
 *   plugins   (value, allValues) => [pluginId], Union plugin sections (PLUGINS in sources.js) appended
 *             to their file before the INI values are written, so `ini` can target plugin keys too.
 *
 * Plugin fields don't need entries here: plugin_fields_table() in the Markdown places
 * `[data-ini-field="SECTION/Key"]` placeholders, see plugin_fields.js.
 * `[data-visible-if="settingKey"]` elements are only shown while that setting is truthy.
 */
import { checkbox, numberInput, resolutionSelect, resolutionText } from "./controls.js";

// Common resolutions (2026): 16:9, 16:10 and 21:9 / 32:9 ultrawide
const RESOLUTIONS = [
    { width: 1280, height: 720 },
    { width: 1366, height: 768 },
    { width: 1440, height: 900 },
    { width: 1600, height: 900 },
    { width: 1680, height: 1050 },
    { width: 1920, height: 1080 },
    { width: 1920, height: 1200 },
    { width: 2560, height: 1080 },
    { width: 2560, height: 1440 },
    { width: 2560, height: 1600 },
    { width: 3440, height: 1440 },
    { width: 3840, height: 2160 },
    { width: 5120, height: 1440 },
];

export const SETTINGS = {
    resolution: {
        default: { width: 1920, height: 1080 },
        controls: {
            text: resolutionText(),
            select: resolutionSelect(RESOLUTIONS),
        },
        ini: ({ width, height }) => ({
            VIDEO: { zVidResFullscreenX: width, zVidResFullscreenY: height },   // Gothic.ini
            Display: { Width: width, Height: height },                          // GD3D11/UserSettings.ini
        }),
    },

    mouseSensitivity: {
        default: 0.5,
        controls: { number: numberInput({ step: 0.5, min: 0 }) },
        ini: value => ({ GAME: { mouseSensitivity: value } }),
    },

    mouseRotationScale: {
        default: 2.0,
        controls: { number: numberInput({ step: 0.5, min: 0 }) },
        ini: value => ({ ENGINE: { zMouseRotationScale: value } }),
    },

    mouseSmoothing: {
        default: 3,
        controls: { number: numberInput({ min: 0, integer: true }) },
        ini: value => ({ ENGINE: { zSmoothMouse: value } }),
    },

    // Game options (Gothic.ini [GAME])
    invCatG1Mode: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { invCatG1Mode: value } }),
    },

    playVideos: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { playVideos: value } }),
    },

    showUnreadDocsIndicator: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { showUnreadDocsIndicator: value } }),
    },

    showSummonUI: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { showSummonUI: value } }),
    },

    showEnableVomit: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { showEnableVomit: value } }),
    },

    showFoodBonus: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { showFoodBonus: value } }),
    },

    itemHighlight: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ ENGINE: { zHighLightScale: value } }),
    },

    startupWindowed: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: value => ({ VIDEO: { zStartupWindowed: value } }),
    },

    // Screen resolution used to center the game window, null = don't center. Only for window mode,
    // the page shows its controls only while startupWindowed is ticked.
    screenResolution: {
        default: null,
        controls: {
            // While empty, the game resolution hints at the smallest screen that can center it
            text: resolutionText({ optional: true, fallbackFrom: "resolution" }),
            select: resolutionSelect(RESOLUTIONS, { fallbackFrom: "resolution" }),
        },
        ini: (screen, { resolution, startupWindowed }) => {
            const { x, y } = centeredWindowPosition(startupWindowed ? screen : null, resolution);
            return { DEBUG: { WindowPosX: x, WindowPosY: y } };   // SystemPack.ini
        },
    },

    // 0 = no limit. Written by the two settings below, an unticked one writes 0 to its files
    fpsLimit: {
        default: 61,
        controls: { number: numberInput({ min: 0, integer: true }) },
    },

    fpsLimitDx11: {
        default: true,
        controls: { checkbox: checkbox() },
        ini: (enabled, { fpsLimit }) => ({ General: { FpsLimit: enabled ? fpsLimit : 0 } }),   // GD3D11/UserSettings.ini
    },

    // Off by default: the limit in SystemPack.ini causes issues, see notes/archolos-config.md
    fpsLimitGame: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: (enabled, { fpsLimit }) => ({
            ENGINE: { zMaxFPS: enabled ? fpsLimit : 0 },         // Gothic.ini, matches both its ZMAXFPS and zMaxFPS lines
            PARAMETERS: { FPS_Limit: enabled ? fpsLimit : 0 },   // SystemPack.ini
        }),
    },

    invMaxColumns: {
        default: 5,
        controls: { number: numberInput({ min: 0, integer: true }) },
        ini: value => ({ GAME: { invMaxColumns: value } }),
    },

    showWeaponTrails: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ GAME: { zShowWeaponTrails: value } }),
    },

    hideFocus: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ PARAMETERS: { HideFocus: value } }),   // SystemPack.ini
    },

    hideTakeAnimation: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ PARAMETERS: { No_Take_Anim: value } }),   // SystemPack.ini
    },

    // Union plugins: add the plugin's config section (with its default values) to Gothic.ini
    pluginZUtilities: {
        default: false,
        controls: { checkbox: checkbox() },
        plugins: value => (value ? ["zUtilities"] : []),
    },

    pluginQuickLoot: {
        default: false,
        controls: { checkbox: checkbox() },
        plugins: value => (value ? ["quickLoot"] : []),
    },

    pluginMarvinHelper: {
        default: false,
        controls: { checkbox: checkbox() },
        plugins: value => (value ? ["marvinHelper"] : []),
    },

    pluginZGamepad: {
        default: false,
        controls: { checkbox: checkbox() },
        plugins: value => (value ? ["zGamepad"] : []),
    },
};

function centeredWindowPosition(screen, game) {
    // A window bigger than the screen can't be centered, it would get negative positions
    if (!screen || screen.width < game.width || screen.height < game.height) {
        return { x: 0, y: 0 };
    }
    // X and Y are swapped in SystemPack.ini
    return {
        x: Math.round((screen.height - game.height) / 2),
        y: Math.round((screen.width - game.width) / 2),
    };
}
