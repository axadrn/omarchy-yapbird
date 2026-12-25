.pragma library

var MAX_INPUT_CHARS = 4000
var MAX_VOICE_CHARS = 4000
var MAX_RESPONSE_BYTES = 65536
var MAX_VARIANT_CHARS = 1000

// Supported local AI CLIs in preference order (all work on existing user subs).
var BACKEND_NAMES = ["agy", "claude", "codex", "gemini", "opencode"]

var BACKEND_ARGS = {
  agy: ["agy", "--disable-slash-commands", "--effort", "low", "--output-format", "text", "-p"],
  claude: ["claude", "--no-session-persistence", "--tools", "", "--output-format", "text", "-p"],
  codex: ["codex", "exec"],
  gemini: ["gemini", "-p"],
  opencode: ["opencode", "run"]
}

var VIBES = ["clean", "lower", "rant", "short"]

var LANGUAGES = [
  { code: "en", label: "EN", name: "English" },
  { code: "de", label: "DE", name: "German" },
  { code: "es", label: "ES", name: "Spanish" },
  { code: "fr", label: "FR", name: "French" },
  { code: "pt", label: "PT", name: "Portuguese" },
  { code: "it", label: "IT", name: "Italian" },
  { code: "nl", label: "NL", name: "Dutch" },
  { code: "pl", label: "PL", name: "Polish" },
  { code: "ja", label: "JA", name: "Japanese" },
  { code: "ko", label: "KO", name: "Korean" },
  { code: "zh", label: "ZH", name: "Chinese" }
]

function validLang(code) {
  var c = String(code || "").trim().toLowerCase()
  for (var i = 0; i < LANGUAGES.length; i++) {
    if (LANGUAGES[i].code === c) return c
  }
  return "en"
}

function languageName(code) {
  var c = validLang(code)
  for (var i = 0; i < LANGUAGES.length; i++) {
    if (LANGUAGES[i].code === c) return LANGUAGES[i].name
  }
  return "English"
}

function languageOptions() {
  var opts = []
  for (var i = 0; i < LANGUAGES.length; i++) {
    opts.push({ value: LANGUAGES[i].code, label: LANGUAGES[i].label })
  }
  return opts
}

var VOICE_TEMPLATE = [
  "# yapbird personal voice",
  "#",
  "# Lives in your personal config (~/.config/yapbird/voice.md), separate from the plugin.",
  "# Lines starting with # are ignored. Keep it short — it is sent with every generation.",
  "",
  "- Direct, human tone (like a builder talking to friends on X)",
  "- Natural everyday English, never stiff or corporate",
  "- Keep my exact point; never soften or exaggerate it",
  "",
  "# Optional: paste 3-5 posts whose voice you like:",
  "# - \"just ship the ugly version first, you learn 10x faster once real people break it\""
].join("\n")

function plainText(raw, maxLen) {
  var limit = maxLen || 240
  return String(raw || "")
    .replace(/[\x00-\x1F\x7F]+/g, " ")
    .replace(/[<>&]/g, "")
    .replace(/\s+/g, " ")
    .trim()
    .slice(0, limit)
}

function parseBackendsOutput(rawStdout, preferredAgent) {
  var found = []
  var lines = String(rawStdout || "").split(/\r?\n/)
  for (var i = 0; i < lines.length; i++) {
    var name = lines[i].trim().toLowerCase()
    if (BACKEND_ARGS[name] && found.indexOf(name) === -1) {
      found.push(name)
    }
  }
  var pref = String(preferredAgent || "").trim().toLowerCase()
  var defaultBackend = (pref && found.indexOf(pref) !== -1)
    ? pref
    : (found.length > 0 ? found[0] : "")

  return {
    backends: found,
    defaultBackend: defaultBackend
  }
}

function parseVoiceFile(rawContent) {
  var lines = String(rawContent || "").split(/\r?\n/)
  var kept = []
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i]
    if (!/^\s*#/.test(line)) kept.push(line)
  }
  return kept.join("\n").trim().slice(0, MAX_VOICE_CHARS)
}

function buildCommand(backend, prompt) {
  var spec = BACKEND_ARGS[backend]
  if (!spec) return null
  var cmd = spec.slice()
  cmd.push(String(prompt || ""))
  return cmd
}

function buildPrompt(rawInput, vibe, voiceGuide, replyContext, outputLang) {
  var input = String(rawInput || "").trim().slice(0, MAX_INPUT_CHARS)
  var replyTo = String(replyContext || "").trim().slice(0, 1500)
  var chosenVibe = VIBES.indexOf(vibe) !== -1 ? vibe : "clean"
  var langName = languageName(outputLang)

  var vibeRule = ""
  if (chosenVibe === "clean") {
    vibeRule = "VIBE = CLEAN: Proper capitalization, clean punctuation, sharp and natural native " + langName + ". No stiffness."
  } else if (chosenVibe === "lower") {
    vibeRule = "VIBE = LOWERCASE / SHITPOST: all lowercase (no capital letters unless shouting an acronym like API/AI), minimal or loose punctuation (skip trailing periods), dry casual internet energy like typing on a phone."
  } else if (chosenVibe === "rant") {
    vibeRule = "VIBE = RANT: Unfiltered, blunt, opinionated edge, conversational frustration or conviction — zero corporate politeness, still strictly sticking to the user's exact point."
  } else if (chosenVibe === "short") {
    vibeRule = "VIBE = SHORT: Ultra-tight, punchy 1-liners under 140 characters each. Zero filler words."
  }

  var intro = replyTo !== ""
    ? "You turn a user's raw reaction (spoken or typed, in ANY language) into natural " + langName + " X (Twitter) REPLIES to a specific post."
    : "You turn a user's raw thought (spoken or typed, in ANY language) into natural " + langName + " X (Twitter) posts."

  var lines = [
    intro,
    "",
    "NON-NEGOTIABLE RULES:",
    "1. Output MUST ALWAYS be in idiomatic, natural " + langName + " — regardless of the input language.",
    "2. STAY 100% FAITHFUL TO THE USER'S CORE THOUGHT. Do NOT invent new opinions, facts, examples, or takeaways. Never turn a casual remark into a motivational speech or generic hot take.",
    "3. ZERO AI SLOP:",
    "   - No hashtags (#...)",
    "   - No emojis unless the user explicitly wrote emojis",
    "   - No em-dashes (—)",
    '   - No clichés ("Here\'s why:", "Game-changer", "Unpopular opinion:", "Let that sink in", "Hot take:", "Let\'s talk about", "In today\'s world", "Great point!", "Love this!")',
    "4. Keep every variant under 280 characters.",
    "5. Return ONLY raw valid JSON with this exact shape (no markdown code fences, no extra text):",
    '{"variants": [{"label": "Faithful", "text": "..."}, {"label": "Punchy", "text": "..."}, {"label": "Short", "text": "..."}]}',
    "",
    "Create 3 variants:",
    '1. "Faithful": 1:1 translation/polish of the user\'s exact thought.',
    '2. "Punchy": Same core thought, sharper rhythm and flow for X.',
    '3. "Short": Tightest version of the exact same core thought.',
    "",
    vibeRule
  ]

  var voice = String(voiceGuide || "").trim()
  if (voice !== "") {
    lines.push("")
    lines.push("USER VOICE PREFERENCES:")
    lines.push(voice.slice(0, MAX_VOICE_CHARS))
  }

  if (replyTo !== "") {
    lines.push("")
    lines.push("TWEET BEING REPLIED TO (context only — do NOT repeat it, reply to it using only the user's reaction):")
    lines.push(replyTo)
  }

  lines.push("")
  lines.push(replyTo !== "" ? "USER RAW REACTION:" : "USER RAW INPUT:")
  lines.push(input)
  return lines.join("\n")
}

function extractJsonObject(raw) {
  var text = String(raw || "").trim()
  text = text.replace(/^```(?:json)?\s*/i, "").replace(/\s*```$/, "").trim()
  try {
    var direct = JSON.parse(text)
    if (direct && typeof direct === "object") return direct
  } catch (e) {}

  var start = text.indexOf("{")
  var end = text.lastIndexOf("}")
  if (start !== -1 && end > start) {
    try {
      var sliced = JSON.parse(text.slice(start, end + 1))
      if (sliced && typeof sliced === "object") return sliced
    } catch (e2) {}
  }
  return null
}

function parseVariants(rawStdout) {
  var text = String(rawStdout || "").slice(0, MAX_RESPONSE_BYTES).trim()
  if (!text) return { ok: false, variants: [], errorCode: "emptyResponse" }

  var parsed = extractJsonObject(text)
  var result = []
  if (parsed && Array.isArray(parsed.variants)) {
    var count = Math.min(3, parsed.variants.length)
    for (var i = 0; i < count; i++) {
      var item = parsed.variants[i]
      if (!item || typeof item !== "object") continue
      var body = String(item.text || "").trim().slice(0, MAX_VARIANT_CHARS)
      if (!body) continue
      result.push({
        label: plainText(item.label || "Tweet", 24) || "Tweet",
        text: body
      })
    }
  }

  if (result.length === 0) {
    // Graceful fallback if a model returned plain text instead of JSON.
    var fallback = text.slice(0, MAX_VARIANT_CHARS)
    if (fallback) {
      result.push({ label: "Tweet", text: fallback })
    }
  }

  return result.length > 0
    ? { ok: true, variants: result, errorCode: "" }
    : { ok: false, variants: [], errorCode: "badJson" }
}

function parseSuperwhisperRead(rawStdout) {
  var obj = extractJsonObject(rawStdout)
  if (!obj) return { sessionId: "", text: "" }
  var sid = String(obj.session_id || obj.createdAt || obj.timestamp || obj.id || "")
  var keys = ["inserted_text", "text", "result", "transcript", "formatted_text", "raw"]
  for (var i = 0; i < keys.length; i++) {
    var val = obj[keys[i]]
    if (typeof val === "string" && val.trim() !== "") {
      return { sessionId: sid, text: val.trim().slice(0, MAX_INPUT_CHARS) }
    }
  }
  return { sessionId: sid, text: "" }
}

function xIntentUrl(tweetText) {
  var clean = String(tweetText || "").trim().slice(0, MAX_VARIANT_CHARS)
  return "https://x.com/intent/post?text=" + encodeURIComponent(clean)
}
