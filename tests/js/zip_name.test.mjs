// Tests of archolos_custom_config/zip_name.js. Run: node --test "tests/js/*.test.mjs"
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { describe, it } from "node:test";

import { defaultValues, resolveConfig } from "../../docs/assets/javascripts/archolos_custom_config/build.js";
import { SOURCE_ROOT, VARIANTS_FILE } from "../../docs/assets/javascripts/archolos_custom_config/sources.js";
import { configHash, zipFileName } from "../../docs/assets/javascripts/archolos_custom_config/zip_name.js";

const { variants } = JSON.parse(await readFile(new URL(VARIANTS_FILE, SOURCE_ROOT), "utf8"));

const FIELDS = [{ storeKey: "ini:UNION_QUICKLOOT/Key", section: "UNION_QUICKLOOT", key: "Key", pluginId: "quickLoot" }];
const config = (changes = {}, variant = variants.en, edition = "steamGog") =>
    resolveConfig({ ...defaultValues(), "ini:UNION_QUICKLOOT/Key": "KEY_V", ...changes }, { edition, fields: FIELDS, variant });
const hash = (...args) => configHash(config(...args));

describe("zipFileName", () => {
    it("has the MotD tag (no Archolos version), the game edition and a reproducible hash", async () => {
        // Pinned: changes only when the settings, their defaults or the hashing change
        assert.equal(await zipFileName(config()), "TheChroniclesOfMyrtana_MotD_Steam-GOG_1eab77ba.zip");
        assert.equal(
            await zipFileName(config({}, variants.en, "addIn")),
            "TheChroniclesOfMyrtana_MotD_Add-in-ModDB_1eab77ba.zip",
        );
    });
});

describe("configHash", () => {
    it("changes with every setting, plugin, plugin field and language", async () => {
        const changes = {
            resolution: { width: 2560, height: 1440 },
            mouseSensitivity: 3,
            mouseRotationScale: 1.5,
            mouseSmoothing: 0,
            screenResolution: { width: 2560, height: 1440 },
            fpsLimit: 144,
            fpsLimitDx11: false,
            fpsLimitGame: true,
            startupWindowed: false,
            itemHighlight: false,
            invCatG1Mode: true,
            playVideos: false,
            showUnreadDocsIndicator: false,
            showSummonUI: false,
            showEnableVomit: true,
            showFoodBonus: false,
            invMaxColumns: 7,
            showWeaponTrails: true,
            hideFocus: true,
            hideTakeAnimation: true,
            pluginZUtilities: true,
            pluginQuickLoot: true,
            pluginMarvinHelper: true,
            pluginZGamepad: true,
        };
        assert.deepEqual(Object.keys(changes).sort(), Object.keys(defaultValues()).sort(), "cover new settings here");

        const hashes = [await hash(), await hash({}, variants.pl), await hash({}, variants.de)];
        for (const [key, value] of Object.entries(changes)) hashes.push(await hash({ [key]: value }));
        hashes.push(await hash({ pluginQuickLoot: true, "ini:UNION_QUICKLOOT/Key": "KEY_F" }));

        assert.equal(new Set(hashes).size, hashes.length);
    });

    it("ignores fields of plugins that aren't included", async () => {
        assert.equal(await hash({ "ini:UNION_QUICKLOOT/Key": "KEY_F" }), await hash());
    });

    it("doesn't depend on the order of sections, keys and plugins", async () => {
        const a = { iniValues: { A: { x: 1, y: 2 }, B: { z: 3 } }, pluginIds: new Set(["p", "q"]), variant: {} };
        const b = { iniValues: { B: { z: 3 }, A: { y: 2, x: 1 } }, pluginIds: new Set(["q", "p"]), variant: { ini: {} } };
        assert.equal(await configHash(a), await configHash(b));
    });
});
