// Tests of archolos_custom_config/settings.js + build.js value collection. Run: node --test "tests/js/*.test.mjs"
import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
    collectIniValues,
    collectPluginIds,
    defaultValues,
    zipFileName,
} from "../../docs/assets/javascripts/archolos_custom_config/build.js";
import { collectFieldValues } from "../../docs/assets/javascripts/archolos_custom_config/plugin_fields.js";
import { SETTINGS } from "../../docs/assets/javascripts/archolos_custom_config/settings.js";
import { PLUGINS } from "../../docs/assets/javascripts/archolos_custom_config/sources.js";

const withValues = changes => ({ ...defaultValues(), ...changes });

describe("settings defaults", () => {
    it("write the expected INI values", () => {
        assert.deepEqual(collectIniValues(defaultValues()), {
            VIDEO: { zVidResFullscreenX: 1280, zVidResFullscreenY: 720 },
            DISPLAY: { Width: 1280, Height: 720 },
            GAME: { mouseSensitivity: 0.5, invMaxColumns: 5, zShowWeaponTrails: false },
            ENGINE: { zMouseRotationScale: 2, zSmoothMouse: 3 },
            DEBUG: { WindowPosX: 0, WindowPosY: 0 },
            PARAMETERS: { HideFocus: false, No_Take_Anim: false },
        });
    });

    it("include no plugins", () => {
        assert.equal(collectPluginIds(defaultValues()).size, 0);
    });

    it("give the expected ZIP name", () => {
        assert.equal(zipFileName(defaultValues()), "TheChroniclesOfMyrtana_R1280x720_MS0.50_MR2.00_MA3_C0_I5_WT0_HF0_NA0.zip");
    });
});

describe("resolution and window centering", () => {
    it("writes the game resolution to Gothic.ini and UserSettings.ini", () => {
        const ini = collectIniValues(withValues({ resolution: { width: 1920, height: 1080 } }));
        assert.deepEqual(ini.VIDEO, { zVidResFullscreenX: 1920, zVidResFullscreenY: 1080 });
        assert.deepEqual(ini.DISPLAY, { Width: 1920, Height: 1080 });
    });

    it("centers the window, with X and Y swapped like SystemPack.ini expects", () => {
        const values = withValues({ resolution: { width: 1280, height: 720 }, screenResolution: { width: 1920, height: 1080 } });
        assert.deepEqual(collectIniValues(values).DEBUG, { WindowPosX: 180, WindowPosY: 320 });
        assert.match(zipFileName(values), /_C1_/);
    });

    it("doesn't center without a screen resolution", () => {
        assert.deepEqual(collectIniValues(withValues({ screenResolution: null })).DEBUG, { WindowPosX: 0, WindowPosY: 0 });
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
