# Changelog

The newest version is at the top. A release takes its tag from the first `## ` heading, and its description from the text below it.

- Versions are `YYYY.MM.DD.N`, where N counts the releases of that day from 1.
- After a release, start a new section for the next changes. A version can only be released once.
- Keep each entry on one line, GitHub shows line breaks in a release as they are. Use full URLs for links.

Versions before 2026.12.26.1 are only on the [releases page](https://github.com/Made-by-HRY/Gothic-Stash/releases).

## 2026.12.26.1

### Config files

- The FPS limit of 61 is now only set for the DirectX 11 renderer. `Gothic.ini` and `SystemPack.ini` no longer limit the FPS, because the limit in `SystemPack.ini` can cause issues, especially when it's much higher than 60. Without the DirectX 11 renderer, limit the FPS with an external tool instead.

### [Custom config page](https://made-by-hry.github.io/Gothic-Stash/archolos/custom_config/)

- Separate downloads for the Steam/GOG version and the add-in from ModDB.
- New options to choose where the FPS limit is set.
- A click anywhere in a row toggles its checkbox or selects its input field.
- zUtilities: the time multiplier is enabled by default.
- MarvinHelper: the console now opens with SHIFT + the key above Tab (`KEY_GRAVE`) instead of that key alone. SHIFT + F2 still works.

### [Troubleshooting page](https://made-by-hry.github.io/Gothic-Stash/archolos/troubleshooting/)

- New page with a script that checks the Steam or GOG version of the game and helps to fix it. It can also install plugins, renderers and tools.
