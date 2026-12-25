import assert from "node:assert/strict"
import fs from "node:fs"
import vm from "node:vm"

// Load QML .pragma library JS module into a clean sandbox.
const source = fs
  .readFileSync(new URL("./Model.js", import.meta.url), "utf8")
  .replace(/^\.pragma\s+library\s*/m, "")
const ctx = vm.createContext({})
vm.runInContext(source, ctx)

// 1. Backend detection & preferred default
const det = ctx.parseBackendsOutput("claude\nagy\nunknown\n", "agy")
assert.deepEqual(Array.from(det.backends), ["claude", "agy"])
assert.equal(det.defaultBackend, "agy")

const fallback = ctx.parseBackendsOutput("claude\n", "agy")
assert.equal(fallback.defaultBackend, "claude")

// 2. Voice guide strips comments
const voice = ctx.parseVoiceFile("# comment\n- direct\n  # indented\n- casual\n")
assert.equal(voice, "- direct\n- casual")

// 3. Prompt includes vibe & voice rules
const lowerPrompt = ctx.buildPrompt("alles klein bitte", "lower", "- dry humor")
assert.match(lowerPrompt, /VIBE = LOWERCASE/)
assert.match(lowerPrompt, /USER VOICE PREFERENCES/)
assert.match(lowerPrompt, /alles klein bitte/)

const rantPrompt = ctx.buildPrompt("nervt mich komplett", "rant", "")
assert.match(rantPrompt, /VIBE = RANT/)

const replyPrompt = ctx.buildPrompt("stimmt gar nicht", "lower", "", "Python is always better than JS")
assert.match(replyPrompt, /TWEET BEING REPLIED TO/)
assert.match(replyPrompt, /Python is always better than JS/)
assert.match(replyPrompt, /USER RAW REACTION/)
assert.match(replyPrompt, /natural English/)

const dePrompt = ctx.buildPrompt("just ship it", "clean", "", "", "de")
assert.match(dePrompt, /natural German/)
assert.equal(ctx.validLang("invalid"), "en")
assert.equal(ctx.validLang("JA"), "ja")

// 4. JSON parsing (clean, fenced, noisy, plain fallback)
const clean = ctx.parseVariants('{"variants":[{"label":"Faithful","text":"hello world"}]}')
assert.equal(clean.ok, true)
assert.equal(clean.variants[0].text, "hello world")

const fenced = ctx.parseVariants('```json\n{"variants":[{"label":"Short","text":"yo"}]}\n```')
assert.equal(fenced.ok, true)
assert.equal(fenced.variants[0].label, "Short")

const plain = ctx.parseVariants("just a raw tweet")
assert.equal(plain.ok, true)
assert.equal(plain.variants[0].text, "just a raw tweet")

// 5. Markup sanitization regression test (Plugin UI Safety)
const dirty = ctx.plainText('<img src="https://example.invalid/x">hello\n<b>world</b>', 100)
assert.equal(dirty.includes("<"), false)
assert.equal(dirty.includes(">"), false)

const dirtyLabel = ctx.parseVariants('{"variants":[{"label":"<b>Bad</b>","text":"ok"}]}')
assert.equal(dirtyLabel.variants[0].label.includes("<"), false)

// 6. Superwhisper JSON parsing
const sw = ctx.parseSuperwhisperRead('{"session_id":781,"inserted_text":"Hallo Welt"}')
assert.equal(sw.sessionId, "781")
assert.equal(sw.text, "Hallo Welt")

// 7. X Intent URL encoding
assert.equal(ctx.xIntentUrl("hello world & more"), "https://x.com/intent/post?text=hello%20world%20%26%20more")

console.log("ALL MODEL.JS TESTS PASSED")
