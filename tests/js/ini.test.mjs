// Unit tests of archolos_custom_config/ini.js. Run: node --test "tests/js/*.test.mjs"
import assert from "node:assert/strict";
import { describe, it } from "node:test";

import {
    appendSections,
    encodeWindows1250,
    formatIniValue,
    mergeIniValues,
    parseIni,
    patchIni,
    splitSections,
    toBinaryString,
} from "../../docs/assets/javascripts/archolos_custom_config/ini.js";

const crlf = (...lines) => lines.join("\r\n");

describe("splitSections", () => {
    it("keeps the lines before the first section and every section block, in order", () => {
        const text = crlf("; header", "[GAME]", "a=1", "[engine]", "b=2", "");
        const blocks = splitSections(text);
        assert.deepEqual(blocks.map(({ name }) => name), [null, "GAME", "ENGINE"]);
        assert.deepEqual(blocks[2].lines, ["[engine]", "b=2", ""]);
    });

    it("joins back to the same text", () => {
        const text = crlf("x=0", "[A]", "k=v", "", "[B]", "k=w", "");
        assert.equal(splitSections(text).flatMap(({ lines }) => lines).join("\r\n"), text);
    });
});

describe("patchIni", () => {
    const quickLoot = crlf("[GAME]", "Key=game", "invMaxColumns=5", "[UNION_QUICKLOOT]", "Key=MOUSE_BUTTONRIGHT, KEY_V", "");

    it("only changes the key in its own section", () => {
        const result = patchIni(quickLoot, { UNION_QUICKLOOT: { Key: "KEY_F" } });
        assert.equal(result, crlf("[GAME]", "Key=game", "invMaxColumns=5", "[UNION_QUICKLOOT]", "Key=KEY_F", ""));
    });

    it("matches section and key names case-insensitively", () => {
        const result = patchIni(quickLoot, { game: { INVMAXCOLUMNS: 7 } });
        assert.match(result, /\r\nINVMAXCOLUMNS=7\r\n/);
        assert.doesNotMatch(result, /invMaxColumns=5/);
    });

    it("handles spaces around = and indentation", () => {
        const result = patchIni(crlf("[CORE]", "  Language = POL", ""), { CORE: { Language: "ENG" } });
        assert.equal(result, crlf("[CORE]", "Language=ENG", ""));
    });

    it("doesn't match keys that only share a prefix", () => {
        const text = crlf("[GAME]", "mouseSensitivityX=1", "mouseSensitivity=2", "");
        assert.equal(patchIni(text, { GAME: { mouseSensitivity: 3 } }), crlf("[GAME]", "mouseSensitivityX=1", "mouseSensitivity=3", ""));
    });

    it("doesn't add missing keys or sections", () => {
        assert.equal(patchIni(quickLoot, { GAME: { missing: 1 }, NOPE: { Key: 1 } }), quickLoot);
    });

    it("ignores comments", () => {
        const text = crlf("[GAME]", "; Key=comment", "Key=1", "");
        assert.equal(patchIni(text, { GAME: { Key: 2 } }), crlf("[GAME]", "; Key=comment", "Key=2", ""));
    });

    it("writes CRLF line endings, also for LF input", () => {
        assert.equal(patchIni("[A]\nk=1\n", { A: { k: 2 } }), "[A]\r\nk=2\r\n");
    });

    it("keeps non-ASCII bytes (Windows-1250) unchanged", () => {
        const text = toBinaryString(Uint8Array.from([0x5b, 0x41, 0x5d, 0x0d, 0x0a, 0x3b, 0x96, 0xb9, 0x0d, 0x0a, 0x6b, 0x3d, 0x31]));
        const result = patchIni(text, { A: { k: 2 } });
        assert.equal(result, "[A]\r\n;\x96\xb9\r\nk=2");
    });
});

describe("appendSections", () => {
    it("appends missing sections, ensuring a line break before them", () => {
        assert.equal(appendSections("[A]\r\nk=1", [{ section: "B", content: "[B]\r\nx=1\r\n" }]), "[A]\r\nk=1\r\n[B]\r\nx=1\r\n");
    });

    it("skips sections the file already has (case-insensitive)", () => {
        const text = "[A]\r\nk=1\r\n[zutilities]\r\n";
        assert.equal(appendSections(text, [{ section: "ZUTILITIES", content: "[ZUTILITIES]\r\n" }]), text);
    });

    it("doesn't append the same section twice", () => {
        const block = { section: "B", content: "[B]\r\n" };
        assert.equal(appendSections("[A]\r\n", [block, block]), "[A]\r\n[B]\r\n");
    });
});

describe("mergeIniValues", () => {
    it("merges sections case-insensitively, later values win", () => {
        assert.deepEqual(
            mergeIniValues({ game: { a: 1, b: 1 } }, undefined, { GAME: { b: 2 }, Display: { Width: 3 } }),
            { GAME: { a: 1, b: 2 }, DISPLAY: { Width: 3 } },
        );
    });
});

describe("parseIni", () => {
    it("returns { SECTION: { key: value } }, first occurrence wins", () => {
        const text = crlf("[ENGINE]", "ZMAXFPS=0", "zMaxFPS=60", "; c=1", "Name = x y ", "");
        assert.deepEqual(parseIni(text), { ENGINE: { zmaxfps: "0", name: "x y" } });
    });
});

describe("formatIniValue", () => {
    it("formats booleans, fractions, integers and strings", () => {
        assert.equal(formatIniValue(true), "1");
        assert.equal(formatIniValue(false), "0");
        assert.equal(formatIniValue(0.5), "0.50");
        assert.equal(formatIniValue(3), "3");
        assert.equal(formatIniValue("KEY_F"), "KEY_F");
    });

    it("encodes text as Windows-1250", () => {
        assert.equal(formatIniValue("Zapis ąż"), "Zapis \xb9\xbf");
    });
});

describe("encodeWindows1250", () => {
    it("maps Polish letters and replaces unknown characters", () => {
        assert.equal(encodeWindows1250("ąćęłńóśźżĄŻ"), "\xb9\xe6\xea\xb3\xf1\xf3\x9c\x9f\xbf\xa5\xaf");
        assert.equal(encodeWindows1250("a😀b"), "a?b");
        assert.equal(encodeWindows1250("–"), "\x96");
    });
});
