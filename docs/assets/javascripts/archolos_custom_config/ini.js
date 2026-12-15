/**
 * INI handling for the custom config ZIP. release.py mirrors patchIni() for the release ZIPs.
 *
 * Files are binary strings (one char per byte), so any encoding passes through unchanged.
 * The game INIs are Windows-1250 with CRLF line endings.
 *
 * INI values are always scoped by section: { SECTION: { Key: value } }.
 * Section and key names are case-insensitive, like the game reads them.
 */

/** Bytes to a binary string (one char per byte), lossless for any encoding. */
export function toBinaryString(bytes) {
    let text = "";
    const chunk = 0x8000;
    for (let i = 0; i < bytes.length; i += chunk) {
        text += String.fromCharCode(...bytes.subarray(i, i + chunk));
    }
    return text;
}

let windows1250;

/** Text (e.g. typed by the user) to a Windows-1250 binary string, unknown characters become "?". */
export function encodeWindows1250(text) {
    if (!windows1250) {
        windows1250 = new Map();
        const decoder = new TextDecoder("windows-1250");
        for (let byte = 0x80; byte <= 0xff; byte++) {
            windows1250.set(decoder.decode(Uint8Array.of(byte)), String.fromCharCode(byte));
        }
    }
    return Array.from(text, char => (char < "\x80" ? char : windows1250.get(char) ?? "?")).join("");
}

export function formatIniValue(value) {
    if (typeof value === "boolean") {
        return value ? "1" : "0";
    }
    if (typeof value === "number" && !Number.isInteger(value)) {
        return value.toFixed(2);
    }
    return encodeWindows1250(String(value));
}

function escapeRegExp(text) {
    return text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

const SECTION_HEADER = /^[ \t]*\[([^\]]+)\]/;
const KEY_LINE = /^[ \t]*([^;\/\[=\s][^=]*?)[ \t]*=(.*)$/;

/**
 * Split into blocks: the lines before the first section (name null), then one block per `[SECTION]`,
 * starting with its header line. Joining all blocks' lines with CRLF gives the file back.
 */
export function splitSections(text) {
    const blocks = [{ name: null, lines: [] }];
    for (const line of text.split(/\r\n|\n/)) {
        const header = SECTION_HEADER.exec(line);
        if (header) {
            blocks.push({ name: header[1].trim().toUpperCase(), lines: [] });
        }
        blocks.at(-1).lines.push(line);
    }
    return blocks;
}

/** { SECTION: { key (lowercase): value } } of a file, first occurrence wins. */
export function parseIni(text) {
    const result = {};
    for (const { name, lines } of splitSections(text)) {
        if (!name) continue;
        const section = (result[name] ??= {});
        for (const line of lines) {
            const match = KEY_LINE.exec(line);
            if (match && !(match[1].toLowerCase() in section)) {
                section[match[1].toLowerCase()] = match[2].trim();
            }
        }
    }
    return result;
}

/** Deep merge of { SECTION: { Key: value } } objects, later ones win, section names are upper-cased. */
export function mergeIniValues(...objects) {
    const merged = {};
    for (const object of objects) {
        for (const [section, values] of Object.entries(object ?? {})) {
            Object.assign((merged[section.toUpperCase()] ??= {}), values);
        }
    }
    return merged;
}

/**
 * Replace the values of `Key=...` lines, every section is patched with its own values only,
 * then the blocks are joined again (CRLF). Keys missing in their section are reported, not added.
 */
export function patchIni(text, values, { filePath = "", debug = false } = {}) {
    const bySection = mergeIniValues(values);
    const blocks = splitSections(text);

    for (const block of blocks) {
        const sectionValues = block.name && bySection[block.name];
        if (!sectionValues) continue;

        const rules = Object.entries(sectionValues).map(([key, value]) => ({
            key,
            regex: new RegExp(`^[ \\t]*${escapeRegExp(key)}[ \\t]*=`, "i"),
            replacement: `${key}=${formatIniValue(value)}`,
            used: false,
        }));
        block.lines = block.lines.map(line => {
            const rule = rules.find(({ regex }) => regex.test(line));
            if (!rule) return line;
            rule.used = true;
            if (debug) console.debug(`${filePath} [${block.name}]`, line, "->", rule.replacement);
            return rule.replacement;
        });
        if (debug) {
            for (const rule of rules.filter(({ used }) => !used)) {
                console.debug(`${filePath} [${block.name}] has no ${rule.key}, not added`);
            }
        }
    }
    return blocks.flatMap(({ lines }) => lines).join("\r\n");
}

/** Append `[SECTION]` blocks (binary strings) that the file doesn't have yet. */
export function appendSections(text, blocks) {
    const present = new Set(splitSections(text).map(({ name }) => name));
    for (const { section, content } of blocks) {
        if (present.has(section.toUpperCase())) continue;
        if (text && !text.endsWith("\n")) {
            text += "\r\n";
        }
        text += content;
        present.add(section.toUpperCase());
    }
    return text;
}
