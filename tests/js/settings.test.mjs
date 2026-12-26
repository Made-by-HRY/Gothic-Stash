// Tests of archolos_custom_config/settings.js + build.js value collection. Run: node --test "tests/js/*.test.mjs"
import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
    collectIniValues,
    collectPluginIds,
    defaultValues,
} from "../../docs/assets/javascripts/archolos_custom_config/build.js";
import { collectFieldValues } from "../../docs/assets/javascripts/archolos_custom_config/plugin_fields.js";
import { SETTINGS } from "../../docs/assets/javascripts/archolos_custom_config/settings.js";
import { PLUGINS } from "../../docs/assets/javascripts/archolos_custom_config/sources.js";

const withValues = changes => ({ ...defaultValues(), ...changes });

describe("settings defaults", () => {
    it("write the expected INI values", () => {
        assert.deepEqual(collectIniValues(defaultValues()), {
            VIDEO: { zVidResFullscreenX: 1920, zVidResFullscreenY: 1080, zStartupWindowed: true },
            DISPLAY: { Width: 1920, Height: 1080 },
            GAME: {
                mouseSensitivity: 0.5,
                invCatG1Mode: false,
                playVideos: true,
                showUnreadDocsIndicator: true,
                showSummonUI: true,
                showEnableVomit: false,
                showFoodBonus: true,
                invMaxColumns: 5,
                zShowWeaponTrails: false,
            },
            ENGINE: { zMouseRotationScale: 2, zSmoothMouse: 3, zHighLightScale: true, zMaxFPS: 0 },
            DEBUG: { WindowPosX: 0, WindowPosY: 0 },
            PARAMETERS: { FPS_Limit: 0,HideFocus: false, No_Take_Anim: false },
            GENERAL: { FpsLimit: 61 },
        });
    });

    it("include no plugins", () => {
        assert.equal(collectPluginIds(defaultValues()).size, 0);
    });
});

describe("resolution and window centering", () => {
    it("writes the game resolution to Gothic.ini and UserSettings.ini", () => {
        const ini = collectIniValues(withValues({ resolution: { width: 1920, height: 1080 } }));
        assert.equal(ini.VIDEO.zVidResFullscreenX, 1920);
        assert.equal(ini.VIDEO.zVidResFullscreenY, 1080);
        assert.deepEqual(ini.DISPLAY, { Width: 1920, Height: 1080 });
    });

    it("centers the window, with X and Y swapped like SystemPack.ini expects", () => {
        const values = withValues({ resolution: { width: 1280, height: 720 }, screenResolution: { width: 1920, height: 1080 } });
        assert.deepEqual(collectIniValues(values).DEBUG, { WindowPosX: 180, WindowPosY: 320 });
    });

    it("doesn't center without a screen resolution", () => {
        assert.deepEqual(collectIniValues(withValues({ screenResolution: null })).DEBUG, { WindowPosX: 0, WindowPosY: 0 });
    });

    it("doesn't center when the screen is smaller than the game resolution", () => {
        const values = withValues({ resolution: { width: 1920, height: 1080 }, screenResolution: { width: 1600, height: 900 } });
        assert.deepEqual(collectIniValues(values).DEBUG, { WindowPosX: 0, WindowPosY: 0 });
    });

    it("doesn't center in fullscreen, the screen resolution only applies to window mode", () => {
        const values = withValues({ startupWindowed: false, screenResolution: { width: 2560, height: 1440 } });
        assert.deepEqual(collectIniValues(values).DEBUG, { WindowPosX: 0, WindowPosY: 0 });
    });
});

describe("FPS limit", () => {
    const limits = changes => {
        const ini = collectIniValues(withValues({ fpsLimit: 144, ...changes }));
        return { dx11: ini.GENERAL.FpsLimit, gothic: ini.ENGINE.zMaxFPS, systemPack: ini.PARAMETERS.FPS_Limit };
    };

    it("is only set for DX11 by default, 0 (no limit) elsewhere", () => {
        assert.deepEqual(limits({}), { dx11: 144, gothic: 0, systemPack: 0 });
    });

    it("follows both checkboxes", () => {
        assert.deepEqual(limits({ fpsLimitGame: true }), { dx11: 144, gothic: 144, systemPack: 144 });
        assert.deepEqual(limits({ fpsLimitDx11: false, fpsLimitGame: true }), { dx11: 0, gothic: 144, systemPack: 144 });
        assert.deepEqual(limits({ fpsLimitDx11: false }), { dx11: 0, gothic: 0, systemPack: 0 });
    });
});

describe("plugins", () => {
    it("every plugin checkbox maps to a known plugin", () => {
        const all = Object.fromEntries(Object.entries(SETTINGS).filter(([, s]) => s.plugins).map(([key]) => [key, true]));
        assert.deepEqual([...collectPluginIds(withValues(all))].sort(), Object.keys(PLUGINS).sort());
    });

    it("field values are only written for included plugins", () => {
        const fields = [
            { storeKey: "ini:UNION_QUICKLOOT/Key", section: "UNION_QUICKLOOT", key: "Key", pluginId: "quickLoot" },
            { storeKey: "ini:UNION_MARVINHELPER/ChangeSelectionThrottleMs", section: "UNION_MARVINHELPER", key: "ChangeSelectionThrottleMs", pluginId: "marvinHelper" },
        ];
        const values = { "ini:UNION_QUICKLOOT/Key": "KEY_F", "ini:UNION_MARVINHELPER/ChangeSelectionThrottleMs": "99" };
        assert.deepEqual(collectFieldValues(fields, values, new Set(["quickLoot"])), { UNION_QUICKLOOT: { Key: "KEY_F" } });
    });
});
