# yapbird

My English sucks when I type fast, and AI tweet generators turn every normal thought into LinkedIn slop.

**yapbird** is not an AI content generator. It is a tiny Omarchy bar tool that refines your own rough thoughts (spoken or typed, in any language) into natural, authentic X (x.com) posts. Your point stays yours. It just fixes the language and sharpens the wording.

![yapbird preview](preview.png)

## Features

- Refine a rough thought from any language into 3 natural, human options without changing your point.
- Switchable output language (`EN`, `DE`, `ES`, `FR`, `PT`, `IT`, `NL`, `PL`, `JA`, `KO`, `ZH`) and style (`Clean`, `Lower`, `Rant`, `Short`).
- Uses whatever local AI CLI you already have (`agy`, `claude`, `codex`, `gemini`, `opencode`) with no extra API keys.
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

Requires one AI CLI on `PATH` (`agy`, `claude`, `codex`, `gemini`, or `opencode`).

## Tests

```bash
node test_model.mjs
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
```
