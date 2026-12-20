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

const RESOLUTIONS = [
    { width: 800, height: 600 },
    { width: 1280, height: 720 },
    { width: 1920, height: 1080 },
    { width: 2560, height: 1440 },
    { width: 3840, height: 2160 },
];

export const SETTINGS = {
    resolution: {
        default: { width: 1280, height: 720 },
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

    // Gamepad support, [ZGAMEPAD] also has a `Version` key that isn't a user setting
    gamepadEnabled: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ ZGAMEPAD: { Enabled: value } }),
    },

    gamepadVibration: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ ZGAMEPAD: { Vibration: value } }),
    },

    gamepadHintsIconScale: {
        default: 0.35,
        controls: { number: numberInput({ step: 0.05, min: 0 }) },
        ini: value => ({ ZGAMEPAD: { HintsIconScale: value } }),
    },

    // Game options (Gothic.ini [GAME])
    invCatG1Mode: {
        default: true,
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

    // Screen resolution used to center the game window, null = don't center.
    screenResolution: {
        default: null,
        controls: { text: resolutionText({ optional: true, placeholderFrom: "resolution" }) },
        ini: (screen, { resolution }) => {
            const { x, y } = centeredWindowPosition(screen, resolution);
            return { DEBUG: { WindowPosX: x, WindowPosY: y } };   // SystemPack.ini
        },
    },

    // The same limit everywhere, 0 = no limit
    fpsLimit: {
        default: 61,
        controls: { number: numberInput({ min: 0, integer: true }) },
        ini: value => ({
            ENGINE: { zMaxFPS: value },         // Gothic.ini, matches both its ZMAXFPS and zMaxFPS lines
            PARAMETERS: { FPS_Limit: value },   // SystemPack.ini
            General: { FpsLimit: value },       // GD3D11/UserSettings.ini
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
};

function centeredWindowPosition(screen, game) {
    if (!screen) {
        return { x: 0, y: 0 };
    }
    // X and Y are swapped in SystemPack.ini
    return {
        x: Math.round((screen.height - game.height) / 2),
        y: Math.round((screen.width - game.width) / 2),
    };
}
