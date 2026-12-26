# yapbird

> Writing on X in a second language adds just enough friction that good thoughts stay in your head. And AI tweet generators turn real thoughts into generic LinkedIn slop.
>
> **yapbird** is not an AI content generator. It is a tiny Omarchy bar tool that refines your own rough thoughts (spoken or typed, in any language) into natural, authentic X (x.com) posts in your target language. Your point and voice stay yours. It just removes the language friction and sharpens the wording.

![yapbird preview](preview.png)

## Features

- Refine a rough thought from any language into 3 natural, human options without changing your point.
- Switchable output language (`EN`, `DE`, `ES`, `FR`, `PT`, `IT`, `NL`, `PL`, `JA`, `KO`, `ZH`) and style (`Clean`, `Lower`, `Rant`, `Short`).
- Uses whatever local AI CLI you already have (`agy`, `claude`, `codex`, `gemini`, `opencode`) with no extra API keys — prompts are sent over `stdin` (never in process arguments) from an isolated `/var/empty` directory with each CLI's strictest text-only / read-only boundary enabled.
- Click a card to copy and open `x.com/intent/post` directly, or click **Copy** for clipboard only.
- Highlight any post in your browser and open **yapbird** to reply to it automatically.
- Personal voice guide lives outside the plugin at `~/.config/yapbird/voice.md` (click **Voice** to edit).

## Install

Requires one local AI CLI on `PATH` (`agy`, `claude`, `codex`, `gemini`, or `opencode`) and `wl-clipboard`. Optional: `superwhisper` for 1-key dictation.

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

## Tests

```bash
node test_model.mjs
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
```
