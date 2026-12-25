# yapbird

An Omarchy bar plugin that turns raw thoughts — spoken or typed, in any language — into clean, natural English X posts.

Zero extra API keys. Zero AI slop. Runs on whatever AI CLI you already have (`agy`, `claude`, `codex`, `gemini`, or `opencode`).

![yapbird preview](preview.png)

## Install

```bash
omarchy plugin add https://github.com/axadrn/omarchy-yapbird --enable
```

Update or remove:

```bash
omarchy plugin update axadrn.yapbird
omarchy plugin remove axadrn.yapbird
```

## How it works

1. Open **yapbird** from the bar (or with a shortcut).
2. Type or dictate a raw idea in any language.
3. Pick a vibe (**Clean**, **Lower**, **Rant**, **Short**) and hit **Go** (`Ctrl+Enter`).
4. Click any of the 3 English variants to copy it and open X compose directly (or click **Copy** for clipboard only).

**Replying to a post:** highlight any text in your browser and open **yapbird** — it automatically grabs the highlighted text as reply context (click `×` to dismiss or `↓` to turn it into a draft). Clicking a generated reply copies it and closes the panel so you can paste right away.

## Personal voice (optional)

Your style stays outside the plugin in `~/.config/yapbird/voice.md`. Click **Voice** in the panel header to create and edit it in your default editor.

## Optional shortcuts

Add to `~/.config/hypr/bindings.lua` and run `hyprctl reload`:

```lua
-- Open yapbird panel
o.bind("SUPER + ALT + X", "yapbird", { panel = "axadrn.yapbird" })

-- 1-key dictate with Superwhisper (press once to talk, press again to generate)
o.bind("SUPER + ALT + T", "yapbird (Dictate)", "omarchy-shell axadrn.yapbird dictate")
```

## Requirements

- At least one supported AI CLI on `PATH`: `agy`, `claude`, `codex`, `gemini`, or `opencode`
- `wl-clipboard` (`wl-copy` / `wl-paste`)
- Optional: `superwhisper` for 1-key dictation

## Tests

```bash
node test_model.mjs
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
```
