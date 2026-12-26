// Integration tests of archolos_custom_config/build.js with the real source files in docs/assets/sources/.
// Run: node --test "tests/js/*.test.mjs"
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { describe, it } from "node:test";

import { buildFiles, collectIniValues, defaultValues, resolveConfig } from "../../docs/assets/javascripts/archolos_custom_config/build.js";
import { parseIni, splitSections, toBinaryString } from "../../docs/assets/javascripts/archolos_custom_config/ini.js";
import { SETTINGS } from "../../docs/assets/javascripts/archolos_custom_config/settings.js";
import {
    EDITIONS,
    PLUGINS,
    SOURCE_FILES,
    SOURCE_ROOT,
    VARIANTS_FILE,
} from "../../docs/assets/javascripts/archolos_custom_config/sources.js";

const GOTHIC = "system/gothic.ini";
const SYSTEMPACK = "system/systempack.ini";
const USER_SETTINGS = "system/GD3D11/UserSettings.ini";

/** Same contract as fetchSource() in main.js: path relative to SOURCE_ROOT -> binary string. */
const readSource = async path => toBinaryString(new Uint8Array(await readFile(new URL(path, SOURCE_ROOT))));
const { variants, default: defaultVariant } = JSON.parse(await readFile(new URL(VARIANTS_FILE, SOURCE_ROOT), "utf8"));

const build = (changes = {}, options = {}) =>
    buildFiles(resolveConfig({ ...defaultValues(), ...changes }, { edition: "addIn", variant: variants.en, ...options }), { readSource });

/** Changed lines between a source file and a built file, as "old -> new". */
async function changedLines(path, built) {
    const before = (await readSource(path)).split("\r\n");
    const after = built.split("\r\n");
    const changes = [];
    for (let i = 0; i < Math.max(before.length, after.length); i++) {
        if (before[i] !== after[i]) changes.push(`${before[i]} -> ${after[i]}`);
    }
    return changes;
}

describe("source files", () => {
    it("are CRLF only", async () => {
        for (const file of SOURCE_FILES) {
            const text = await readSource(file.path);
            assert.doesNotMatch(text, /[^\r]\n/, `${file.path} has LF line endings`);
        }
    });

    it("are ASCII only, so an editor can't change their encoding", async () => {
        const paths = [...SOURCE_FILES.map(file => file.path), ...Object.values(PLUGINS).map(plugin => plugin.source)];
        for (const path of paths) {
            const text = await readSource(path);
            assert.doesNotMatch(text, /[^\x00-\x7f]/, `${path} has non-ASCII bytes`);
        }
    });

    it("have every key the settings write, in its section", async () => {
        const keys = new Set();
        for (const file of SOURCE_FILES.filter(file => file.patch !== false)) {
            for (const [section, values] of Object.entries(parseIni(await readSource(file.path)))) {
                for (const key of Object.keys(values)) keys.add(`${section}/${key}`);
            }
        }
        const ini = collectIniValues(defaultValues());
        for (const [section, values] of Object.entries(ini)) {
            for (const key of Object.keys(values)) {
                assert.ok(keys.has(`${section}/${key.toLowerCase()}`), `[${section}] ${key} isn't in any patched source file`);
            }
        }
    });

    it("plugin sections aren't in the base files, the game adds them", async () => {
        for (const [id, plugin] of Object.entries(PLUGINS)) {
            assert.equal(parseIni(await readSource(plugin.file))[plugin.section], undefined, id);
        }
    });

    it("plugin templates have exactly their own section", async () => {
        for (const [id, plugin] of Object.entries(PLUGINS)) {
            const names = splitSections(await readSource(plugin.source)).map(({ name }) => name).filter(Boolean);
            assert.deepEqual(names, [plugin.section], id);
        }
    });

    it("every variant override exists in its file and section", async () => {
        assert.ok(variants[defaultVariant]);
        for (const [name, variant] of Object.entries(variants)) {
            for (const [path, sections] of Object.entries(variant.ini)) {
                const parsed = parseIni(await readSource(path));
                for (const [section, values] of Object.entries(sections)) {
                    for (const key of Object.keys(values)) {
                        assert.ok(parsed[section.toUpperCase()]?.[key.toLowerCase()] !== undefined, `${name}: ${path} [${section}] ${key}`);
                    }
                }
            }
        }
    });
});

describe("default build (English)", async () => {
    const files = await build();

    it("contains every file and copy", () => {
        const expected = SOURCE_FILES.reduce((count, file) => count + 1 + (file.copies?.length ?? 0), 0);
        assert.equal(files.size, expected);
        assert.equal(files.size, 73);
    });

    it("copies unpatched files byte for byte", async () => {
        for (const file of SOURCE_FILES.filter(file => file.patch === false)) {
            const source = await readSource(file.path);
            for (const path of [file.path, ...file.copies]) assert.equal(files.get(path), source, path);
        }
    });

    it("only changes the formatting of defaults in gothic.ini", async () => {
        assert.deepEqual(await changedLines(GOTHIC, files.get(GOTHIC)), [
            "mouseSensitivity=0.5 -> mouseSensitivity=0.50",
            "ZMAXFPS=0 -> zMaxFPS=0",
            "zMouseRotationScale=2.0 -> zMouseRotationScale=2",
        ]);
    });

    it("leaves systempack.ini and UserSettings.ini unchanged", async () => {
        assert.equal(files.get(SYSTEMPACK), await readSource(SYSTEMPACK));
        assert.equal(files.get(USER_SETTINGS), await readSource(USER_SETTINGS));
    });
});

describe("game editions", () => {
    it("Steam/GOG has no subfolders in ZENResources, otherwise the same files as Add-in/ModDB", async () => {
        const steam = await build({}, { edition: "steamGog" });
        assert.deepEqual([...steam.keys()].sort(), [
            "system/GD3D11/UserSettings.ini",
            "system/GD3D11/ZENResources/ARCHOLOS_ENDGAME.INI",
            "system/GD3D11/ZENResources/ARCHOLOS_MAINLAND.INI",
            "system/GD3D11/ZENResources/ARCHOLOS_SEWERS.INI",
            "system/GD3D11/ZENResources/ARCHOLOS_SILVERMINE.INI",
            "system/GD3D11/ZENResources/ARCHOLOS_VOLFZACKE.INI",
            "system/gothic.ini",
            "system/systempack.ini",
        ]);
        const addIn = await build({}, { edition: "addIn" });
        for (const [path, content] of steam) assert.equal(content, addIn.get(path), path);
    });

    it("unknown ones are rejected", () => {
        assert.throws(() => resolveConfig(defaultValues(), { edition: "nope" }), /Unknown edition 'nope'/);
    });

    it("every language of the page has one download button for each", async () => {
        for (const folder of ["docs", "docs_i18n/pl", "docs_i18n/de"]) {
            const page = await readFile(new URL(`../../${folder}/archolos/custom_config.md`, import.meta.url), "utf8");
            const buttons = [...page.matchAll(/data-download="([^"]*)"/g)].map(match => match[1]);
            assert.deepEqual(buttons, Object.keys(EDITIONS), folder);
        }
    });
});

describe("user settings", () => {
    it("are written to their sections", async () => {
        const files = await build({
            resolution: { width: 2560, height: 1440 },
            screenResolution: { width: 3840, height: 2160 },
            mouseSensitivity: 3,
            invMaxColumns: 7,
            hideFocus: true,
        });
        assert.deepEqual(await changedLines(GOTHIC, files.get(GOTHIC)), [
            "mouseSensitivity=0.5 -> mouseSensitivity=3",
            "invMaxColumns=5 -> invMaxColumns=7",
            "zVidResFullscreenX=1920 -> zVidResFullscreenX=2560",
            "zVidResFullscreenY=1080 -> zVidResFullscreenY=1440",
            "ZMAXFPS=0 -> zMaxFPS=0",
            "zMouseRotationScale=2.0 -> zMouseRotationScale=2",
        ]);
        assert.deepEqual(await changedLines(SYSTEMPACK, files.get(SYSTEMPACK)), [
            "WindowPosX=0 -> WindowPosX=360",
            "WindowPosY=0 -> WindowPosY=640",
            "HideFocus=0 -> HideFocus=1",
        ]);
        assert.deepEqual(await changedLines(USER_SETTINGS, files.get(USER_SETTINGS)), [
            "Width=1920 -> Width=2560",
            "Height=1080 -> Height=1440",
        ]);
    });
});

describe("FPS limit", () => {
    it("is written to all four keys when both checkboxes are ticked", async () => {
        const files = await build({ fpsLimit: 144, fpsLimitDx11: true, fpsLimitGame: true });
        assert.deepEqual((await changedLines(GOTHIC, files.get(GOTHIC))).filter(line => /fps/i.test(line)), [
            "ZMAXFPS=0 -> zMaxFPS=144",
            "zMaxFPS=0 -> zMaxFPS=144",
        ]);
        assert.deepEqual(await changedLines(SYSTEMPACK, files.get(SYSTEMPACK)), ["FPS_Limit=0 -> FPS_Limit=144"]);
        assert.deepEqual(await changedLines(USER_SETTINGS, files.get(USER_SETTINGS)), ["FpsLimit=61 -> FpsLimit=144"]);
    });
});

describe("language variants", () => {
    for (const [language, expected] of Object.entries({
        pl: { [SYSTEMPACK]: ["Polish_version=0 -> Polish_version=1"] },
        de: { [GOTHIC]: ["keyboardLayout=00020409 -> keyboardLayout=00000407"] },
    })) {
        it(`${language} only adds its fixed values`, async () => {
            const english = await build();
            const files = await build({}, { variant: variants[language] });
            for (const [path, content] of files) {
                const changes = [];
                const a = english.get(path).split("\r\n"), b = content.split("\r\n");
                for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) changes.push(`${a[i]} -> ${b[i]}`);
                assert.deepEqual(changes, expected[path] ?? [], `${language}: ${path}`);
            }
        });
    }

    it("fixed values win over the user's settings", async () => {
        const files = await build({}, { variant: { ini: { [GOTHIC]: { GAME: { invMaxColumns: 9 } } } } });
        assert.match(files.get(GOTHIC), /\r\ninvMaxColumns=9\r\n/);
    });
});

describe("Union plugins", () => {
    const gothicWith = async (changes, fields = []) => (await build(changes, { fields })).get(GOTHIC);

    it("append the chosen sections with their defaults, in PLUGINS order", async () => {
        const base = (await build()).get(GOTHIC);
        const built = await gothicWith({ pluginQuickLoot: true, pluginZUtilities: true });
        assert.ok(built.startsWith(base));
        const appended = built.slice(base.length);
        assert.equal(appended, (await readSource(PLUGINS.zUtilities.source)) + (await readSource(PLUGINS.quickLoot.source)));
        assert.doesNotMatch(built, /UNION_MARVINHELPER/);
    });

    it("field values change only their own section's keys", async () => {
        const fields = [
            { storeKey: "ini:UNION_QUICKLOOT/Key", section: "UNION_QUICKLOOT", key: "Key", pluginId: "quickLoot" },
            { storeKey: "ini:ZUTILITIES/SaveName", section: "ZUTILITIES", key: "SaveName", pluginId: "zUtilities" },
        ];
        const built = await gothicWith(
            { pluginQuickLoot: true, pluginZUtilities: true, "ini:UNION_QUICKLOOT/Key": "KEY_F", "ini:ZUTILITIES/SaveName": "Zapis ż" },
            fields,
        );
        const keyLines = built.split("\r\n").filter(line => /^Key=/i.test(line));
        assert.deepEqual(keyLines, ["Key=KEY_F"]);
        assert.match(built, /\r\nSaveName=Zapis \xbf\r\n/);
    });

    it("ignore field values of plugins that aren't included", async () => {
        const fields = [{ storeKey: "ini:UNION_QUICKLOOT/Key", section: "UNION_QUICKLOOT", key: "Key", pluginId: "quickLoot" }];
        const built = await gothicWith({ "ini:UNION_QUICKLOOT/Key": "KEY_F" }, fields);
        assert.equal(built, (await build()).get(GOTHIC));
    });

    it("every plugin checkbox setting exists", () => {
        for (const key of ["pluginZUtilities", "pluginQuickLoot", "pluginMarvinHelper", "pluginZGamepad"]) assert.ok(SETTINGS[key]?.plugins, key);
    });

    it("zGamepad appends the section the game writes, with the user's fields", async () => {
        const fields = ["Enabled", "Vibration"].map(key => ({ storeKey: `ini:ZGAMEPAD/${key}`, section: "ZGAMEPAD", key, pluginId: "zGamepad" }));
        const base = (await build()).get(GOTHIC);
        const built = await gothicWith({ pluginZGamepad: true, "ini:ZGAMEPAD/Enabled": true, "ini:ZGAMEPAD/Vibration": false }, fields);
        assert.equal(built, `${base}[ZGAMEPAD]\r\nVersion=1\r\nEnabled=1\r\nVibration=0\r\nHintsIconScale=0.35\r\n`);
    });
});
