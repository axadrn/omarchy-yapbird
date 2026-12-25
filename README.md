# yapbird

Omarchy bar plugin for writing X (x.com) posts from rough thoughts in any language, powered by your local AI CLI.

![yapbird preview](preview.png)

## Features

- Type or dictate a rough idea in any language and get 3 clean variants (`Faithful`, `Punchy`, `Short`).
- Switchable output language (`EN`, `DE`, `ES`, `FR`, `PT`, `IT`, `NL`, `PL`, `JA`, `KO`, `ZH`) and style (`Clean`, `Lower`, `Rant`, `Short`).
- Auto-detects installed AI CLIs (`agy`, `claude`, `codex`, `gemini`, `opencode`) with no extra API keys.
- Click a card to copy and open `x.com/intent/post` directly, or click **Copy** for clipboard only.
- Highlight any post in your browser and open **yapbird** to reply to it automatically.
- Personal voice guide lives outside the plugin at `~/.config/yapbird/voice.md` (click **Voice** to edit).

## Install

```bash
omarchy plugin add https://github.com/axadrn/omarchy-yapbird --enable
```

Update later:

```bash
omarchy plugin update axadrn.yapbird
```

Remove:

```bash
omarchy plugin remove axadrn.yapbird
```

## Shortcuts (optional)

Add to `~/.config/hypr/bindings.lua` and run `hyprctl reload`:

```lua
o.bind("SUPER + ALT + X", "yapbird", { panel = "axadrn.yapbird" })
o.bind("SUPER + ALT + T", "yapbird (Dictate)", "omarchy-shell axadrn.yapbird dictate")
```

## Requirements

- One AI CLI on `PATH` (`agy`, `claude`, `codex`, `gemini`, or `opencode`)
- `wl-clipboard` (`wl-copy` / `wl-paste`)
- Optional: `superwhisper` for `SUPER + ALT + T` dictation

## Tests

```bash
node test_model.mjs
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
```
