import assert from "node:assert/strict"
import fs from "node:fs"
import path from "node:path"
import vm from "node:vm"
import { fileURLToPath } from "node:url"

const dir = path.dirname(fileURLToPath(import.meta.url))
const source = fs
  .readFileSync(path.join(dir, "Model.js"), "utf8")
  .replace(/^\.pragma\s+library\s*/m, "")
const ctx = vm.createContext({})
vm.runInContext(source, ctx)

// 1. Backend detection & preferred default (prototype-safe)
const det = ctx.parseBackendsOutput("claude\nagy\nunknown\nconstructor\n", "agy")
assert.deepEqual(Array.from(det.backends), ["claude", "agy"])
assert.equal(det.defaultBackend, "agy")

const fallback = ctx.parseBackendsOutput("claude\n", "agy")
assert.equal(fallback.defaultBackend, "claude")

// 2. Every backend sends prompt over stdin (never argv) with locked-down flags
const secretPrompt = "SUPER_SECRET_DRAFT_TEXT"
for (const name of Array.from(ctx.BACKEND_NAMES)) {
  const inv = ctx.buildInvocation(name, secretPrompt)
  assert.ok(inv, `missing invocation for ${name}`)
  const cmd = Array.from(inv.command)
  assert.equal(cmd.some((a) => a.includes(secretPrompt)), false, `${name} must not leak prompt in argv`)
  assert.equal(inv.stdin.includes(secretPrompt), true, `${name} must pass prompt over stdin`)
}
assert.equal(ctx.buildInvocation("constructor", "x"), null)

const agyInv = ctx.buildInvocation("agy", "hello")
assert.equal(agyInv.stdoutMode, "agy-stream-json")
assert.deepEqual(JSON.parse(agyInv.stdin.trim()), { event: "user", message: { content: "hello" } })
assert.equal(Array.from(agyInv.command).includes("--sandbox"), true)

const claudeCmd = Array.from(ctx.buildInvocation("claude", "hello").command)
assert.equal(claudeCmd.includes("--safe-mode"), true)
assert.equal(claudeCmd.includes("--strict-mcp-config"), true)
assert.equal(claudeCmd[claudeCmd.indexOf("--tools") + 1], "")

const opencodeInv = ctx.buildInvocation("opencode", "hello")
assert.match(opencodeInv.env.OPENCODE_CONFIG_CONTENT, /deny/)

// 3. Voice guide strips comments
const voice = ctx.parseVoiceFile("# comment\n- direct\n  # indented\n- casual\n")
assert.equal(voice, "- direct\n- casual")

// 4. Prompt includes vibe, voice, reply tags, and data-only boundary
const lowerPrompt = ctx.buildPrompt("alles klein bitte", "lower", "- dry humor")
assert.match(lowerPrompt, /VIBE = LOWERCASE/)
assert.match(lowerPrompt, /<voice_guide>/)
assert.match(lowerPrompt, /<user_input>/)
assert.match(lowerPrompt, /alles klein bitte/)

const replyPrompt = ctx.buildPrompt("stimmt gar nicht", "lower", "", "Python is always better than JS")
assert.match(replyPrompt, /<reply_context>/)
assert.match(replyPrompt, /Python is always better than JS/)
assert.match(replyPrompt, /natural English/)

const dePrompt = ctx.buildPrompt("just ship it", "clean", "", "", "de")
assert.match(dePrompt, /natural German/)
assert.equal(ctx.validLang("invalid"), "en")
assert.equal(ctx.validLang("JA"), "ja")

// 5. JSON parsing (clean, fenced, agy stream-json, non-JSON rejected, oversized rejected)
const clean = ctx.parseVariants('{"variants":[{"text":"hello world"}]}', "text")
assert.equal(clean.ok, true)
assert.equal(clean.variants[0].text, "hello world")

const fenced = ctx.parseVariants('```json\n{"variants":[{"text":"yo"}]}\n```', "text")
assert.equal(fenced.ok, true)
assert.equal(fenced.variants[0].text, "yo")

const agyStream = [
  '{"event":"init","init":{"cwd":"/var/empty"}}',
  '{"event":"result","result":{"status":"SUCCESS","response":"{\\"variants\\":[{\\"text\\":\\"ship it\\"}]}"}}'
].join("\n")
const agyParsed = ctx.parseVariants(agyStream, "agy-stream-json")
assert.equal(agyParsed.ok, true)
assert.equal(agyParsed.variants[0].text, "ship it")

const agyErr = '{"event":"result","result":{"status":"ERROR","error":"auth required"}}'
const agyErrParsed = ctx.parseVariants(agyErr, "agy-stream-json")
assert.equal(agyErrParsed.ok, false)
assert.equal(agyErrParsed.errorText, "auth required")

const nonJson = ctx.parseVariants("Error: not logged in", "text")
assert.equal(nonJson.ok, false)
assert.equal(nonJson.errorCode, "badJson")

const oversized = ctx.parseVariants("a".repeat(ctx.MAX_RESPONSE_CHARS + 1), "text")
assert.equal(oversized.ok, false)
assert.equal(oversized.errorCode, "tooLarge")

// 6. Markup sanitization regression test (Plugin UI Safety)
const dirty = ctx.plainText('<img src="https://example.invalid/x">hello\n<b>world</b>', 100)
assert.equal(dirty.includes("<"), false)
assert.equal(dirty.includes(">"), false)

// 7. Superwhisper JSON parsing
const sw = ctx.parseSuperwhisperRead('{"session_id":781,"inserted_text":"Hallo Welt"}')
assert.equal(sw.sessionId, "781")
assert.equal(sw.text, "Hallo Welt")

// 8. X Intent URL encoding
assert.equal(ctx.xIntentUrl("hello world & more"), "https://x.com/intent/post?text=hello%20world%20%26%20more")

// 9. i18n key parity
const i18nDir = path.join(dir, "i18n")
const enKeys = Object.keys(JSON.parse(fs.readFileSync(path.join(i18nDir, "en.json"), "utf8"))).sort()
for (const file of fs.readdirSync(i18nDir).filter((f) => f.endsWith(".json"))) {
  const catalog = JSON.parse(fs.readFileSync(path.join(i18nDir, file), "utf8"))
  assert.deepEqual(Object.keys(catalog).sort(), enKeys, `${file} keys should match en.json`)
}

console.log("ALL MODEL.JS TESTS PASSED")
