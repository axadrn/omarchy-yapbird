# yapbird

Write X (x.com) posts from your Omarchy bar.

Ramble or type a rough idea in any language. Get 3 clean posts in your target language (English by default, switchable to DE, ES, FR, PT, IT, NL, PL, JA, KO, ZH). Click a card to copy and open x.com ready to post.

Uses your existing AI CLI subscription (`agy`, `claude`, `codex`, `gemini`, or `opencode`). No API keys. No AI slop.

![yapbird screenshot](preview.png)

## Install

```bash
omarchy plugin add https://github.com/axadrn/omarchy-yapbird --enable
```

## Use

1. Click the bird icon in your bar (or press your shortcut).
2. Type or dictate a rough thought in any language.
3. Pick your AI CLI, output language (`EN`, `DE`, ...), and style (`Clean`, `Lower`, `Rant`, `Short`).
4. Press `Ctrl+Enter` to get 3 variants (`Faithful`, `Punchy`, `Short`).
5. Click a card to copy it and open `x.com/intent/post`. Use **Copy** for clipboard only.

### Reply to a post on x.com

Highlight any post in your browser and open **yapbird**. It grabs the highlighted text automatically as reply context (click `x` to dismiss, or `↓` to turn it into a draft). Clicking a generated reply copies it and closes the panel so you can paste straight into X.

### Your own voice

Click **Voice** in the panel header to edit `~/.config/yapbird/voice.md`. Put a few tone rules or past posts there. It stays outside the plugin folder so updates never overwrite it.

## Optional Hyprland shortcuts

Add to `~/.config/hypr/bindings.lua` and run `hyprctl reload`:

```lua
-- Open yapbird
o.bind("SUPER + ALT + X", "yapbird", { panel = "axadrn.yapbird" })

-- 1-key voice-to-post with Superwhisper (press once to talk, press again to generate)
o.bind("SUPER + ALT + T", "yapbird (Dictate)", "omarchy-shell axadrn.yapbird dictate")
```

## Requirements

- One AI CLI on `PATH`: `agy`, `claude`, `codex`, `gemini`, or `opencode`
- `wl-clipboard` (`wl-copy` and `wl-paste`)
- Optional: `superwhisper` for 1-key dictation

## Update / Remove

```bash
omarchy plugin update axadrn.yapbird
omarchy plugin remove axadrn.yapbird
```
