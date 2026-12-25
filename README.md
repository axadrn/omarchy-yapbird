# yapbird

Ein kleiner, dicker, eingebildeter Vogel für deine Omarchy-Bar.

Du laberst oder tippst eine rohe Idee rein (Deutsch, Denglisch, kaputtes Englisch — egal).
**yapbird** macht 3 saubere englische Posts daraus. Immer bei deinem Kern. Null AI-Gelaber. Und 0 € Extra-API-Kosten, weil er einfach das AI-CLI nutzt, das du eh schon drauf hast (`agy`, `claude`, `codex`, `gemini` oder `opencode`).

---

## Wie funktionieren Omarchy-Plugins? (Kurz & einfach)

Ein Omarchy-Plugin ist einfach ein kleiner Ordner mit ein paar QML-Dateien:

```
~/.config/omarchy/plugins/<user>.<name>/
├── manifest.json    ← Steckbrief (Name, ID, Startdatei)
├── BarWidget.qml    ← Das Icon in der Bar + das Panel
├── Model.js         ← Die Logik (kein Python nötig!)
└── i18n/            ← Sprachen (en.json, de.json, ...)
```

Die Omarchy-Bar (`omarchy-shell`) entdeckt jeden Ordner dort automatisch.
Wenn du das Plugin auf GitHub packst, kann es jeder andere Omarchy-User mit **einem einzigen Befehl** installieren:

```bash
omarchy plugin add https://github.com/axadrn/omarchy-yapbird --enable
```

Später updaten oder wieder löschen:

```bash
omarchy plugin update axadrn.yapbird
omarchy plugin remove axadrn.yapbird
```

Wenn du selbst am Code schraubst, prüfst und schaust du das Plugin so an:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
omarchy agent look plugin ~/.config/omarchy/plugins/axadrn.yapbird
omarchy restart shell   # falls sich neue QML-Dateien nicht von selbst neu laden
```

---

## So spielst du mit yapbird

1. **Aufmachen:** Klick auf den dicken Vogel in der Bar (oder per Shortcut).
2. **Reinlabern oder tippen:** Einfach drauflosschreiben oder deine Diktier-Taste nutzen.
3. **Vibe wählen:**
   - **Clean** — ordentlich mit Groß/Klein & Punkt/Komma
   - **Klein** *(Lower)* — alles klein, locker, Shitpost-Vibe
   - **Rant** — direkt, genervt, ungefiltert
   - **Kurz** *(Short)* — knallharter 1-Zeiler
4. **`Go` (oder `Ctrl + Enter`):** 3 Varianten ploppen auf (`Faithful`, `Punchy`, `Short`).
5. **Klick auf eine Karte:** kopiert den Post **und öffnet direkt X** zum Abschicken. *(Für nur kopieren: kleiner `Copy`-Button rechts.)*

### Auf Posts antworten (ohne `Ctrl+C`!)

- **Markier einfach irgendwo im Browser einen Tweet** und mach `yapbird` auf → der markierte Text landet **automatisch** oben als `Antwort auf: …`.
- Willst du ihn stattdessen umschreiben? Klick auf **`↓`** → schiebt ihn ins Eingabefeld.
- Willst du nicht drauf antworten? Klick auf **`×`**.
- Oder drück **`Alt + V`** / **`Reply`**, um Text aus deiner normalen Zwischenablage zu holen.
- Klick auf eine generierte Antwort kopiert sie und macht das Panel wieder zu — du drückst nur noch `Ctrl + V`.

---

## Deine eigene Stimme (bleibt privat!)

Das Plugin selbst enthält **keine** persönlichen Daten von dir.
Dein eigener Stil liegt getrennt in deiner persönlichen Config:

```
~/.config/yapbird/voice.md
```

Klick einfach oben rechts im Panel auf **`Voice`** — die Datei wird automatisch angelegt und in deinem Editor geöffnet. Schreib dort 3–5 Regeln oder alte Posts von dir rein, speichere, fertig.

---

## Optional: Shortcuts in `~/.config/hypr/bindings.lua`

```lua
-- Panel öffnen
o.bind("SUPER + ALT + X", "yapbird", { panel = "axadrn.yapbird" })

-- 1 Taste zum Diktieren mit Superwhisper (1. Druck: reden, 2. Druck: sofort 3 Posts!)
o.bind("SUPER + ALT + T", "yapbird (Dictate)", "omarchy-shell axadrn.yapbird dictate")
```

Danach `hyprctl reload` — fertig.

---

## Tests

```bash
node test_model.mjs
omarchy plugin validate ~/.config/omarchy/plugins/axadrn.yapbird
```
