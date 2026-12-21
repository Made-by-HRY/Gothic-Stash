/**
 * Reusable controls for settings.js.
 *
 * Each export is configured once and returns a factory: ({ key, store }) => HTMLElement.
 * A control writes parsed values with `store.set(key, value)` and may follow
 * other settings with `store.subscribe(otherKey, callback)`.
 */

export function formatResolution({ width, height }) {
    return `${width}x${height}`;
}

export function parseResolution(text) {
    const match = /^\s*(\d+)\s*[x×]\s*(\d+)\s*$/i.exec(text);
    return match ? { width: Number(match[1]), height: Number(match[2]) } : null;
}

/** Number input. Accepts a comma as the decimal separator. Invalid input is ignored. */
export function numberInput({ step, min, max, integer = false } = {}) {
    return ({ key, store }) => {
        const input = document.createElement("input");
        input.type = "number";
        if (step !== undefined) input.step = String(step);
        if (min !== undefined) input.min = String(min);
        if (max !== undefined) input.max = String(max);
        input.value = String(store.get(key));

        input.addEventListener("change", () => {
            const value = integer
                ? Number.parseInt(input.value, 10)
                : Number.parseFloat(input.value.replace(",", "."));
            if (!Number.isNaN(value)) {
                store.set(key, value);
            }
        });
        return input;
    };
}

export function checkbox() {
    return ({ key, store }) => {
        const input = document.createElement("input");
        input.type = "checkbox";
        const sync = value => { input.checked = Boolean(value); };
        sync(store.get(key));
        store.subscribe(key, sync);   // also changed by the "Select all" button
        input.addEventListener("change", () => store.set(key, input.checked));
        return input;
    };
}

/** Free text input, the value is written as typed. */
export function textInput() {
    return ({ key, store }) => {
        const input = document.createElement("input");
        input.type = "text";
        input.value = String(store.get(key) ?? "");
        input.addEventListener("change", () => store.set(key, input.value.trim()));
        return input;
    };
}

/** Dropdown of fixed values, options: [{ value, label }]. */
export function optionSelect(options) {
    return ({ key, store }) => {
        const select = document.createElement("select");
        for (const { value, label } of options) {
            const option = document.createElement("option");
            option.value = value;
            option.textContent = label === undefined || label === value ? value : `${value} – ${label}`;
            select.append(option);
        }
        select.value = String(store.get(key));
        select.addEventListener("change", () => store.set(key, select.value));
        return select;
    };
}

/**
 * Free text resolution input ("1920x1080").
 * optional:        an empty input resets the value to null
 * placeholderFrom: setting key whose value is shown as placeholder (defaults to own key)
 * fallbackFrom:    setting key shown as placeholder while the own value is empty
 */
export function resolutionText({ optional = false, placeholderFrom, fallbackFrom } = {}) {
    return ({ key, store }) => {
        const input = document.createElement("input");
        input.type = "text";

        const sources = [placeholderFrom ?? key, fallbackFrom].filter(Boolean);
        const showPlaceholder = () => {
            const value = sources.map(source => store.get(source)).find(Boolean);
            input.placeholder = value ? formatResolution(value) : "";
        };
        showPlaceholder();
        for (const source of sources) store.subscribe(source, showPlaceholder);

        input.addEventListener("change", () => {
            const value = parseResolution(input.value);
            if (value) {
                store.set(key, value);
            } else if (optional && input.value.trim() === "") {
                store.set(key, null);
            }
        });
        return input;
    };
}

/**
 * Resolution dropdown. Shows no selection when the value isn't one of the options.
 * fallbackFrom: setting key shown (as a placeholder, `is-placeholder` class) while the own value is empty
 */
export function resolutionSelect(resolutions, { fallbackFrom } = {}) {
    return ({ key, store }) => {
        const select = document.createElement("select");
        for (const resolution of resolutions) {
            const option = document.createElement("option");
            option.value = option.textContent = formatResolution(resolution);
            select.append(option);
        }

        const sync = () => {
            const own = store.get(key);
            const shown = own ?? (fallbackFrom ? store.get(fallbackFrom) : null);
            select.value = shown ? formatResolution(shown) : "";
            select.classList.toggle("is-placeholder", !own && Boolean(shown));
        };
        sync();
        store.subscribe(key, sync);
        if (fallbackFrom) store.subscribe(fallbackFrom, sync);

        select.addEventListener("change", () => store.set(key, parseResolution(select.value)));
        return select;
    };
}
