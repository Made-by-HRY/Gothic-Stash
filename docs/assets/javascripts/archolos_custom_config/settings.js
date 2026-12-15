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
 *   ini       (value, allValues) => { IniKey: value }, written into every patched INI file.
 *             Booleans become 1/0, fractional numbers get 2 decimals.
 *   tag       (value, allValues) => string, part of the ZIP file name (in the order of this object)
 *   plugins   (value, allValues) => [pluginId], Union plugin sections (PLUGINS in sources.js) appended
 *             to their file before the INI values are written, so `ini` can target plugin keys too.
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
            zVidResFullscreenX: width,
            zVidResFullscreenY: height,
            Width: width,
            Height: height,
        }),
        tag: ({ width, height }) => `R${width}x${height}`,
    },

    mouseSensitivity: {
        default: 0.5,
        controls: { number: numberInput({ step: 0.5, min: 0 }) },
        ini: value => ({ mouseSensitivity: value }),
        tag: value => `MS${value.toFixed(2)}`,
    },

    mouseRotationScale: {
        default: 2.0,
        controls: { number: numberInput({ step: 0.5, min: 0 }) },
        ini: value => ({ zMouseRotationScale: value }),
        tag: value => `MR${value.toFixed(2)}`,
    },

    mouseSmoothing: {
        default: 3,
        controls: { number: numberInput({ min: 0, integer: true }) },
        ini: value => ({ zSmoothMouse: value }),
        tag: value => `MA${value}`,
    },

    // Screen resolution used to center the game window, null = don't center.
    screenResolution: {
        default: null,
        controls: { text: resolutionText({ optional: true, placeholderFrom: "resolution" }) },
        ini: (screen, { resolution }) => {
            const { x, y } = centeredWindowPosition(screen, resolution);
            return { WindowPosX: x, WindowPosY: y };
        },
        tag: (screen, { resolution }) => {
            const { x, y } = centeredWindowPosition(screen, resolution);
            return `C${x > 0 || y > 0 ? 1 : 0}`;
        },
    },

    invMaxColumns: {
        default: 5,
        controls: { number: numberInput({ min: 0, integer: true }) },
        ini: value => ({ invMaxColumns: value }),
        tag: value => `I${value}`,
    },

    showWeaponTrails: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ zShowWeaponTrails: value }),
        tag: value => `WT${Number(value)}`,
    },

    hideFocus: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ HideFocus: value }),
        tag: value => `HF${Number(value)}`,
    },

    hideTakeAnimation: {
        default: false,
        controls: { checkbox: checkbox() },
        ini: value => ({ No_Take_Anim: value }),
        tag: value => `NA${Number(value)}`,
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
