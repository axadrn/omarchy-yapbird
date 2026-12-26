import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

BarWidget {
  id: root
  moduleName: "axadrn.yapbird"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Panel open/close contract required by Bar.findPanelWidget & { panel = "axadrn.yapbird" }.
  property bool opened: false
  property bool popoutSwitchClosing: false

  // Auto-detected local AI CLIs + persisted choices (stored in user's shell.json).
  property var backends: []
  property string preferredAgent: ""
  property string selectedBackend: String(root.setting("backend", ""))
  readonly property string selectedVibe: {
    var v = String(root.setting("vibe", "clean"))
    return Model.VIBES.indexOf(v) !== -1 ? v : "clean"
  }
  readonly property string selectedLang: Model.validLang(root.setting("lang", "en"))

  // Personal voice guide loaded live from ~/.config/yapbird/voice.md (outside plugin).
  property string voiceGuide: ""

  // Live UI state.
  property string draftText: ""
  property string replyContext: ""
  property var variants: []
  readonly property bool generating: genProc.running
  property bool recording: false
  property bool transcribing: false
  property string errorText: ""
  property int copiedIndex: -1

  // Internal bounded stream buffers and process state.
  property string _detectBuf: ""
  property string _genStdout: ""
  property string _genStderr: ""
  property string _genAbort: ""
  property string _genBackend: ""
  property string _genStdoutMode: "text"
  property bool _genStarted: false
  property bool _genPending: false

  property string _clipBuf: ""
  property bool _clipSilent: false
  property string _dismissedSelection: ""
  property string _lastGrabbedSelection: ""

  property string _swSnapBuf: ""
  property string _swOutBuf: ""
  property string _swBeforeSession: ""
  property string _swBeforeText: ""
  property int _swPollTries: 0
  property bool _swCanceled: false

  readonly property var langOptions: Model.languageOptions()

  readonly property var vibeOptions: [
    { value: "clean", label: strings.t("vibe.clean") },
    { value: "lower", label: strings.t("vibe.lower") },
    { value: "rant", label: strings.t("vibe.rant") },
    { value: "short", label: strings.t("vibe.short") }
  ]

  readonly property string homeDir: Quickshell.env("HOME") || ""
  readonly property string xdgConfigHome: Quickshell.env("XDG_CONFIG_HOME") || (homeDir ? homeDir + "/.config" : "")
  readonly property string voiceDir: xdgConfigHome ? xdgConfigHome + "/yapbird" : ""
  readonly property string voicePath: voiceDir ? voiceDir + "/voice.md" : ""
  readonly property string defaultAgentPath: xdgConfigHome ? xdgConfigHome + "/omarchy/defaults/agent" : ""

  // Shared uniform control height so every button and dropdown lines up cleanly.
  readonly property int controlHeight: Style.space(28)
  readonly property color fg: Commons.Color.popups.text
  readonly property color muted: Qt.darker(fg, 1.55)
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent

  function persistSetting(key, value) {
    var entry = { id: root.moduleName }
    for (var k in root.settings) {
      if (k !== "id") entry[k] = root.settings[k]
    }
    entry[key] = value
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function") {
      root.bar.shell.updateEntryInline(root.moduleName, entry)
    }
  }

  function setDraft(text) {
    var clean = String(text || "")
    root.draftText = clean
    var content = panel.loadedContent
    if (content && content.inputArea) {
      content.inputArea.text = clean
      content.inputArea.cursorPosition = clean.length
      content.inputArea.forceActiveFocus()
    }
  }

  function open(skipSelectionGrab) {
    root.opened = true
    root.detectBackends()
    if (!skipSelectionGrab) root.grabPrimarySelection()
    Qt.callLater(function() {
      var content = panel.loadedContent
      if (content && content.inputArea) content.inputArea.forceActiveFocus()
    })
  }

  function close() {
    root.opened = false
  }

  function toggle() {
    if (root.recording) {
      root.dictate()
      return
    }
    if (root.opened) root.close()
    else root.open()
  }

  function closeForPopoutSwitch() {
    root.popoutSwitchClosing = true
    root.close()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }

  function selectBackend(name) {
    var clean = Model.plainText(name, 32).toLowerCase()
    if (!clean || clean === root.selectedBackend || root.backends.indexOf(clean) === -1) return
    root.selectedBackend = clean
    root.persistSetting("backend", clean)
  }

  function selectVibe(vibe) {
    if (Model.VIBES.indexOf(vibe) === -1 || vibe === root.selectedVibe) return
    root.persistSetting("vibe", vibe)
    if (root.variants.length > 0 && root.draftText.trim() !== "" && !root.generating) {
      root.generate()
    }
  }

  function selectLang(code) {
    var clean = Model.validLang(code)
    if (clean === root.selectedLang) return
    root.persistSetting("lang", clean)
    if (root.variants.length > 0 && root.draftText.trim() !== "" && !root.generating) {
      root.generate()
    }
  }

  function detectBackends() {
    if (detectProc.running) return
    root._detectBuf = ""
    detectProc.command = [
      "sh", "-c",
      'PATH="$HOME/.local/bin:$PATH"; for b in agy claude codex gemini opencode; do command -v "$b" >/dev/null 2>&1 && printf "%s\\n" "$b"; done'
    ]
    detectProc.running = true
  }

  function abortGenerate(reason) {
    if (root._genAbort !== "") return
    root._genAbort = reason
    genTimeout.stop()
    root._genStdout = ""
    root._genStderr = ""
    genProc.pendingPrompt = ""
    if (genProc.running) genProc.signal(15)
    if (reason === "tooLarge") {
      root.errorText = Model.plainText(strings.t("error.tooLarge"), 240)
    } else if (reason === "timeout") {
      root.errorText = Model.plainText(
        strings.t("error.timeout").arg(Model.plainText(root._genBackend || root.selectedBackend || "AI", 24)),
        240
      )
    }
  }

  function generate() {
    var text = root.draftText.trim()
    if (!text) {
      root.errorText = strings.t("error.empty")
      return
    }
    if (!root.selectedBackend) {
      root.errorText = strings.t("error.noBackend")
      return
    }
    if (genProc.running) {
      root._genPending = true
      root.abortGenerate("cancel")
      return
    }

    var prompt = Model.buildPrompt(text, root.selectedVibe, root.voiceGuide, root.replyContext, root.selectedLang)
    var inv = Model.buildInvocation(root.selectedBackend, prompt)
    if (!inv) {
      root.errorText = strings.t("error.noBackend")
      return
    }

    root.errorText = ""
    root.copiedIndex = -1
    root._genStdout = ""
    root._genStderr = ""
    root._genAbort = ""
    root._genBackend = root.selectedBackend
    root._genStdoutMode = inv.stdoutMode
    root._genStarted = false
    root._genPending = false

    var env = inv.env
    var basePath = Quickshell.env("PATH") || "/usr/local/bin:/usr/bin:/bin"
    if (root.homeDir) env.PATH = root.homeDir + "/.local/bin:" + basePath

    genTimeout.restart()
    genProc.pendingPrompt = inv.stdin
    genProc.environment = env
    genProc.stdinEnabled = true
    genProc.command = ["timeout", "-k", "2", "60"].concat(inv.command)
    genProc.running = true
  }

  function cancelGenerate() {
    root._genPending = false
    root.abortGenerate("cancel")
  }

  // Send text to wl-copy via stdin so clipboard copies stay out of argv.
  function copyToClipboard(text) {
    if (!text) return
    if (copyProc.running) copyProc.signal(9)
    copyProc.pendingText = text
    copyProc.stdinEnabled = true
    copyProc.command = ["wl-copy"]
    copyProc.running = true
  }

  // Click card = Copy to clipboard + Open X compose (or Copy & close when replying).
  function activateVariant(index) {
    if (index < 0 || index >= root.variants.length) return
    var tweet = String(root.variants[index].text || "")
    if (!tweet) return
    root.copyToClipboard(tweet)
    if (root.replyContext === "") {
      Quickshell.execDetached(["xdg-open", Model.xIntentUrl(tweet)])
    }
    root.close()
  }

  // Pre-fill visible "Replying to:" banner from highlighted text (never sent until Go).
  function grabPrimarySelection() {
    if (clipProc.running) clipProc.signal(9)
    root._clipSilent = true
    root._clipBuf = ""
    clipProc.command = [
      "sh", "-c",
      'timeout 1 wl-paste --primary --type text/plain --no-newline 2>/dev/null | head -c 8192'
    ]
    clipProc.running = true
  }

  function toggleReplyFromClipboard() {
    if (root.replyContext !== "") {
      root._dismissedSelection = root.replyContext
      root.replyContext = ""
      return
    }
    if (clipProc.running) clipProc.signal(9)
    root.errorText = ""
    root._clipSilent = false
    root._clipBuf = ""
    clipProc.command = [
      "sh", "-c",
      'text=$(timeout 1 wl-paste --primary --type text/plain --no-newline 2>/dev/null | head -c 8192); if [ -n "$text" ]; then printf "%s" "$text"; else timeout 1 wl-paste --type text/plain --no-newline 2>/dev/null | head -c 8192; fi'
    ]
    clipProc.running = true
  }

  function dismissReply() {
    root._dismissedSelection = root.replyContext
    root.replyContext = ""
  }

  function useReplyAsDraft() {
    if (!root.replyContext) return
    var moved = root.replyContext
    root._dismissedSelection = moved
    root.replyContext = ""
    root.setDraft(moved)
  }

  // Secondary Copy button = Copy to clipboard only (keep panel open).
  function copyOnly(index) {
    if (index < 0 || index >= root.variants.length) return
    var tweet = String(root.variants[index].text || "")
    if (!tweet) return
    root.copyToClipboard(tweet)
    root.copiedIndex = index
    copiedResetTimer.restart()
  }

  // Open personal ~/.config/yapbird/voice.md in user's default editor (create template if missing).
  function openVoiceConfig() {
    if (!root.voiceDir || !root.voicePath) return
    root.close()
    Quickshell.execDetached([
      "sh", "-c",
      'mkdir -p "$1" && { [ -f "$2" ] || printf "%s\\n" "$3" > "$2"; } && exec omarchy-launch-editor "$2"',
      "_",
      root.voiceDir,
      root.voicePath,
      Model.VOICE_TEMPLATE
    ])
  }

  function stopDictationProcs() {
    root._swCanceled = true
    swStopDelayTimer.stop()
    swStopTimeout.stop()
    swPollTimer.stop()
    if (swSnapshotProc.running) swSnapshotProc.signal(9)
    if (swStopProc.running) swStopProc.signal(9)
    if (swReadProc.running) swReadProc.signal(9)
    root._swSnapBuf = ""
    root._swOutBuf = ""
    root.transcribing = false
  }

  function clearAll() {
    if (genProc.running) root.cancelGenerate()
    root.stopDictationProcs()
    if (root.recording) {
      root.recording = false
      Quickshell.execDetached(["superwhisper", "stop"])
    }
    if (root.replyContext !== "") root._dismissedSelection = root.replyContext
    root.replyContext = ""
    root.variants = []
    root.errorText = ""
    root.copiedIndex = -1
    root.setDraft("")
  }

  // ---- Direct 1-key Talk-to-Tweet (panel stays closed while talking) ------
  function dictate() {
    if (root.transcribing || swSnapshotProc.running) return
    root.errorText = ""

    if (!root.recording) {
      root._swCanceled = false
      root._swSnapBuf = ""
      swStopTimeout.restart()
      swSnapshotProc.command = ["superwhisper", "read"]
      swSnapshotProc.running = true
    } else {
      if (genProc.running) root.cancelGenerate()
      root.recording = false
      root.transcribing = true
      root.variants = []
      root.open(true)
      root.setDraft("")
      swStopDelayTimer.restart()
    }
  }

  function handleSuperwhisperOutput(raw, isStop, exitCode) {
    var res = Model.parseSuperwhisperRead(raw)
    if (res.text !== "" && (res.sessionId !== root._swBeforeSession || res.text !== root._swBeforeText)) {
      root.finishDictation(res.text)
    } else if (isStop) {
      if (exitCode !== 0 && root.transcribing) {
        root.transcribing = false
      } else if (root.transcribing) {
        swPollTimer.restart()
      }
    }
  }

  function finishDictation(spokenText) {
    if (!root.transcribing) return
    swStopTimeout.stop()
    swPollTimer.stop()
    root.transcribing = false
    var clean = String(spokenText || "").trim()
    if (!clean) return
    root.setDraft(clean)
    root.generate()
  }

  Component.onCompleted: {
    if (root.bar) root.detectBackends()
  }

  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  ShellIpc {
    target: "axadrn.yapbird"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function dictate(): void { root.dictate() }
    function clear(): void { root.clearAll() }
  }

  // ---- Live config FileViews (100% pure QML) ------------------------------
  FileView {
    id: voiceFile
    path: root.voicePath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.voiceGuide = Model.parseVoiceFile(text())
    onLoadFailed: root.voiceGuide = ""
  }

  FileView {
    id: defaultAgentFile
    path: root.defaultAgentPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.preferredAgent = String(text() || "").trim().toLowerCase()
    onLoadFailed: root.preferredAgent = ""
  }

  // ---- Auto-detect installed AI CLIs (bounded) ----------------------------
  Process {
    id: detectProc
    running: false
    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._detectBuf.length + chunk.length > Model.MAX_DETECT_CHARS) {
          detectProc.signal(9)
          return
        }
        root._detectBuf += chunk
      }
    }
    onExited: {
      var res = Model.parseBackendsOutput(root._detectBuf, root.preferredAgent)
      root._detectBuf = ""
      root.backends = res.backends
      if (res.backends.indexOf(root.selectedBackend) === -1) {
        root.selectedBackend = res.defaultBackend
      }
    }
  }

  // ---- Clipboard writer via stdin (clipboard copies stay out of argv) -----
  Process {
    id: copyProc
    running: false
    property string pendingText: ""
    onStarted: {
      if (stdinEnabled) {
        write(pendingText)
        pendingText = ""
        stdinEnabled = false
      }
    }
  }

  // ---- Primary selection / clipboard reader (bounded) ---------------------
  Process {
    id: clipProc
    running: false
    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._clipBuf.length + chunk.length > Model.MAX_CLIPBOARD_CHARS) {
          var remaining = Math.max(0, Model.MAX_REPLY_CHARS - root._clipBuf.length)
          if (remaining > 0) root._clipBuf += chunk.slice(0, remaining)
          clipProc.signal(9)
          return
        }
        root._clipBuf += chunk
      }
    }
    onExited: function(code) {
      var clip = root._clipBuf.trim().slice(0, Model.MAX_REPLY_CHARS)
      root._clipBuf = ""
      if (!clip) {
        if (!root._clipSilent && (code !== 0 || root.replyContext === "")) {
          root.errorText = strings.t("error.clipboardEmpty")
        }
        return
      }
      if (root._clipSilent) {
        if (clip === root._dismissedSelection || clip === root._lastGrabbedSelection) return
        root._lastGrabbedSelection = clip
      }
      root.replyContext = clip
      root.errorText = ""
    }
  }

  // ---- AI CLI execution (stdin only, /var/empty, locked down, bounded) ----
  Process {
    id: genProc
    running: false
    workingDirectory: "/var/empty"
    property string pendingPrompt: ""

    onStarted: {
      root._genStarted = true
      if (stdinEnabled) {
        write(pendingPrompt)
        pendingPrompt = ""
        stdinEnabled = false
      }
    }

    onRunningChanged: {
      if (!running && !root._genStarted && root._genAbort === "") {
        genTimeout.stop()
        root._genStdout = ""
        root._genStderr = ""
        genProc.pendingPrompt = ""
        root.errorText = strings.t("error.noBackend")
      }
    }

    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._genAbort !== "") return
        if (root._genStdout.length + chunk.length > Model.MAX_RESPONSE_CHARS) {
          root.abortGenerate("tooLarge")
          return
        }
        root._genStdout += chunk
      }
    }

    stderr: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._genStderr.length >= 512) return
        root._genStderr += chunk.slice(0, 512 - root._genStderr.length)
      }
    }

    onExited: function(code) {
      genTimeout.stop()
      var out = root._genStdout
      var err = Model.plainText(root._genStderr, 240)
      var aborted = root._genAbort !== ""
      var backendLabel = Model.plainText(root._genBackend || root.selectedBackend || "AI", 24)
      var mode = root._genStdoutMode
      root._genStdout = ""
      root._genStderr = ""
      genProc.pendingPrompt = ""
      if (root._genPending) {
        root._genPending = false
        Qt.callLater(root.generate)
        return
      }
      if (aborted) return
      if (code !== 0) {
        root.errorText = code === 124
          ? strings.t("error.timeout").arg(backendLabel)
          : (code === 127 ? strings.t("error.noBackend") : (err || Model.plainText(out, 240) || ("exit " + code)))
        return
      }
      var res = Model.parseVariants(out, mode)
      if (res.ok) {
        root.variants = res.variants
        root.errorText = ""
      } else if (res.errorText) {
        root.errorText = res.errorText
      } else if (err !== "") {
        root.errorText = err
      } else {
        var msg = strings.t("error." + res.errorCode)
        root.errorText = msg.indexOf("%1") !== -1 ? msg.arg(backendLabel) : msg
      }
    }
  }

  Timer {
    id: genTimeout
    interval: 65000
    onTriggered: root.abortGenerate("timeout")
  }

  // ---- Direct 1-key Superwhisper dictation processes (bounded) ------------
  Process {
    id: swSnapshotProc
    running: false
    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._swSnapBuf.length + chunk.length > Model.MAX_SW_CHARS) {
          swSnapshotProc.signal(9)
          return
        }
        root._swSnapBuf += chunk
      }
    }
    onExited: {
      swStopTimeout.stop()
      var raw = root._swSnapBuf
      root._swSnapBuf = ""
      if (root._swCanceled) return
      var snap = Model.parseSuperwhisperRead(raw)
      root._swBeforeSession = snap.sessionId
      root._swBeforeText = snap.text
      root.recording = true
      swStartProc.command = ["superwhisper", "start"]
      swStartProc.running = true
    }
  }

  Process {
    id: swStartProc
    running: false
    onExited: function(code) {
      if (code !== 0) root.recording = false
    }
  }

  Timer {
    id: swStopDelayTimer
    interval: 120
    onTriggered: {
      root._swPollTries = 0
      root._swOutBuf = ""
      swStopTimeout.restart()
      swStopProc.command = ["superwhisper", "stop"]
      swStopProc.running = true
    }
  }

  Timer {
    id: swStopTimeout
    interval: 10000
    onTriggered: root.stopDictationProcs()
  }

  Process {
    id: swStopProc
    running: false
    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._swOutBuf.length + chunk.length > Model.MAX_SW_CHARS) {
          swStopProc.signal(9)
          return
        }
        root._swOutBuf += chunk
      }
    }
    onExited: function(code) {
      swStopTimeout.stop()
      var raw = root._swOutBuf
      root._swOutBuf = ""
      root.handleSuperwhisperOutput(raw, true, code)
    }
  }

  Timer {
    id: swPollTimer
    interval: 250
    repeat: true
    onTriggered: {
      root._swPollTries += 1
      if (root._swPollTries > 40) {
        root.stopDictationProcs()
        return
      }
      if (!swReadProc.running) {
        root._swOutBuf = ""
        swReadProc.command = ["superwhisper", "read"]
        swReadProc.running = true
      }
    }
  }

  Process {
    id: swReadProc
    running: false
    stdout: SplitParser {
      splitMarker: ""
      onRead: function(chunk) {
        if (root._swOutBuf.length + chunk.length > Model.MAX_SW_CHARS) {
          swReadProc.signal(9)
          return
        }
        root._swOutBuf += chunk
      }
    }
    onExited: function(code) {
      var raw = root._swOutBuf
      root._swOutBuf = ""
      root.handleSuperwhisperOutput(raw, false, code)
    }
  }

  Timer {
    id: copiedResetTimer
    interval: 1500
    onTriggered: root.copiedIndex = -1
  }

  // ---- Bar button with custom playful BirdIcon ----------------------------
  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    active: root.recording
    tooltipText: root.recording
      ? Model.plainText(strings.t("tooltip.recording"), 120)
      : (root.generating
        ? Model.plainText(strings.t("tooltip.thinking").arg(Model.plainText(root.selectedBackend || "AI", 24)), 120)
        : Model.plainText(strings.t("tooltip"), 120))
    iconComponent: Component {
      Item {
        BirdIcon {
          anchors.centerIn: parent
          iconSize: Math.round(button.iconSize * 1.12)
          color: root.recording ? root.urgent : button.foreground
          chirping: root.recording
        }
      }
    }
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.clearAll()
      else root.toggle()
    }
  }

  // ---- Keyboard-driven panel ----------------------------------------------
  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: panel.loadedContent ? panel.loadedContent.inputArea : null
    contentWidth: panel.fittedContentWidth(Style.space(450))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: Item {
      id: contentRoot
      property alias inputArea: inputArea
      implicitHeight: mainColumn.implicitHeight
      anchors.fill: parent

      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Escape) {
          if (backendDropdown.popupOpen) backendDropdown.close()
          else if (langDropdown.popupOpen) langDropdown.close()
          else if (vibeDropdown.popupOpen) vibeDropdown.close()
          else root.close()
          event.accepted = true
        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            && (event.modifiers & Qt.ControlModifier)) {
          root.generate()
          event.accepted = true
        } else if (event.key === Qt.Key_V && (event.modifiers & Qt.AltModifier)) {
          root.toggleReplyFromClipboard()
          event.accepted = true
        } else if (!inputArea.activeFocus && root.variants.length > 0) {
          if (event.text === "1") { root.activateVariant(0); event.accepted = true }
          else if (event.text === "2") { root.activateVariant(1); event.accepted = true }
          else if (event.text === "3") { root.activateVariant(2); event.accepted = true }
        }
      }

      Flickable {
        id: panelScroll
        anchors.fill: parent
        contentWidth: width
        contentHeight: mainColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: mainColumn
          width: panelScroll.width
          spacing: Style.space(10)

          // 1. Header: Bird icon + Title | Backend Dropdown + Output Lang Dropdown + Voice
          RowLayout {
            width: parent.width
            spacing: Style.space(6)

            BirdIcon {
              iconSize: Style.space(18)
              color: root.fg
              chirping: root.recording
              Layout.alignment: Qt.AlignVCenter
            }

            PlainText {
              text: strings.t("title")
              font.pixelSize: Style.font.subtitle
              font.bold: true
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
            }

            Dropdown {
              id: backendDropdown
              visible: root.backends.length > 0
              showLabel: false
              options: root.backends
              rowHeight: root.controlHeight
              popupRowHeight: root.controlHeight
              implicitWidth: Style.space(96)
              Layout.preferredWidth: Style.space(96)
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onChanged: function(v) { root.selectBackend(v) }
              onPopupOpenChanged: {
                if (!popupOpen && root.opened && inputArea) inputArea.forceActiveFocus()
              }

              Binding {
                target: backendDropdown
                property: "value"
                value: root.selectedBackend
              }
            }

            Dropdown {
              id: langDropdown
              showLabel: false
              options: root.langOptions
              rowHeight: root.controlHeight
              popupRowHeight: root.controlHeight
              implicitWidth: Style.space(66)
              Layout.preferredWidth: Style.space(66)
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onChanged: function(v) { root.selectLang(v) }
              onPopupOpenChanged: {
                if (!popupOpen && root.opened && inputArea) inputArea.forceActiveFocus()
              }

              Binding {
                target: langDropdown
                property: "value"
                value: root.selectedLang
              }
            }

            Button {
              text: strings.t("voice")
              tooltipText: Model.plainText(strings.t("voice.tooltip"), 120)
              bordered: true
              fontSize: Style.font.caption
              horizontalPadding: Style.space(10)
              verticalPadding: 0
              implicitHeight: root.controlHeight
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onClicked: root.openVoiceConfig()
            }
          }

          // 1b. Optional Reply-to-Clipboard banner
          BorderSurface {
            visible: root.replyContext !== ""
            width: parent.width
            implicitHeight: replyRow.implicitHeight + Style.space(10)
            radius: Style.cornerRadius
            color: Style.selectedFillFor(root.fg, root.accent)
            borderSpec: Border.controlSpec("selected", root.fg, root.accent)

            RowLayout {
              id: replyRow
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.margins: Style.space(8)
              spacing: Style.space(6)

              PlainText {
                text: strings.t("replyingTo").arg(Model.plainText(root.replyContext, 120))
                color: root.fg
                font.pixelSize: Style.font.caption
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
              }

              Button {
                text: "↓"
                tooltipText: Model.plainText(strings.t("reply.toDraft"), 80)
                bordered: false
                fontSize: Style.font.caption
                horizontalPadding: Style.space(6)
                verticalPadding: 0
                implicitHeight: Style.space(20)
                Layout.preferredHeight: Style.space(20)
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.useReplyAsDraft()
              }

              Button {
                text: "×"
                bordered: false
                fontSize: Style.font.caption
                horizontalPadding: Style.space(6)
                verticalPadding: 0
                implicitHeight: Style.space(20)
                Layout.preferredHeight: Style.space(20)
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.dismissReply()
              }
            }
          }

          // 2. Input box: auto-grows cleanly up to ~9 lines, then scrolls with cursor
          BorderSurface {
            width: parent.width
            height: Math.max(
              Style.space(84),
              Math.min(Style.space(220), Math.ceil(inputArea.implicitHeight) + Style.space(6))
            )
            radius: Style.cornerRadius
            color: Style.controlFill(inputArea.activeFocus, inputArea.hovered, root.fg, root.accent)
            borderSpec: Border.controlSpec(
              inputArea.activeFocus ? "focus" : (inputArea.hovered ? "hover-cursor" : "normal"),
              root.fg,
              root.accent
            )

            Flickable {
              id: inputScroll
              anchors.fill: parent
              anchors.margins: Style.space(2)
              contentWidth: width
              contentHeight: inputArea.implicitHeight
              clip: true
              boundsBehavior: Flickable.StopAtBounds
              interactive: contentHeight > height

              ScrollBar.vertical: ScrollBar {
                policy: inputScroll.contentHeight > inputScroll.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
              }

              TextArea {
                id: inputArea
                width: inputScroll.width
                height: Math.max(inputScroll.height, implicitHeight)
                text: root.draftText
                placeholderText: root.replyContext !== "" ? strings.t("placeholder.reply") : strings.t("placeholder")
                wrapMode: TextEdit.Wrap
                textFormat: TextEdit.PlainText
                color: root.fg
                selectionColor: Style.selectionFillFor(root.fg, root.accent)
                selectedTextColor: root.fg
                placeholderTextColor: root.muted
                font.family: Style.font.family
                font.pixelSize: Style.font.body
                leftPadding: Style.space(8)
                rightPadding: Style.space(8)
                topPadding: Style.space(6)
                bottomPadding: Style.space(6)
                background: null

                onTextChanged: {
                  if (root.draftText !== text) root.draftText = text
                }

                onCursorRectangleChanged: {
                  var r = cursorRectangle
                  if (inputScroll.contentY > r.y) {
                    inputScroll.contentY = Math.max(0, r.y)
                  } else if (inputScroll.contentY + inputScroll.height < r.y + r.height) {
                    inputScroll.contentY = Math.max(0, r.y + r.height - inputScroll.height)
                  }
                }

                Keys.onPressed: function(event) {
                  if (event.key === Qt.Key_Escape) {
                    root.close()
                    event.accepted = true
                  } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                      && (event.modifiers & Qt.ControlModifier)) {
                    root.generate()
                    event.accepted = true
                  } else if (event.key === Qt.Key_V && (event.modifiers & Qt.AltModifier)) {
                    root.toggleReplyFromClipboard()
                    event.accepted = true
                  }
                }
              }
            }
          }

          // 3. ONE unified action row: Vibe Dropdown + Reply + Clear | Go
          RowLayout {
            width: parent.width
            spacing: Style.space(6)

            Dropdown {
              id: vibeDropdown
              showLabel: false
              options: root.vibeOptions
              rowHeight: root.controlHeight
              popupRowHeight: root.controlHeight
              implicitWidth: Style.space(94)
              Layout.preferredWidth: Style.space(94)
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onChanged: function(v) { root.selectVibe(v) }
              onPopupOpenChanged: {
                if (!popupOpen && root.opened && inputArea) inputArea.forceActiveFocus()
              }

              Binding {
                target: vibeDropdown
                property: "value"
                value: root.selectedVibe
              }
            }

            Button {
              text: strings.t("reply")
              tooltipText: Model.plainText(strings.t("reply.tooltip"), 120)
              bordered: true
              selected: root.replyContext !== ""
              fontSize: Style.font.caption
              horizontalPadding: Style.space(10)
              verticalPadding: 0
              implicitHeight: root.controlHeight
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onClicked: root.toggleReplyFromClipboard()
            }

            Button {
              visible: root.draftText.length > 0 || root.variants.length > 0 || root.replyContext !== ""
              text: strings.t("clear")
              bordered: true
              fontSize: Style.font.caption
              horizontalPadding: Style.space(10)
              verticalPadding: 0
              implicitHeight: root.controlHeight
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onClicked: root.clearAll()
            }

            Item { Layout.fillWidth: true }

            Button {
              text: root.generating ? strings.t("cancel") : strings.t("go")
              bordered: true
              selected: !root.generating
              foreground: root.generating ? root.urgent : root.fg
              fontSize: Style.font.caption
              horizontalPadding: Style.space(14)
              verticalPadding: 0
              implicitHeight: root.controlHeight
              Layout.preferredHeight: root.controlHeight
              Layout.alignment: Qt.AlignVCenter
              onClicked: {
                if (root.generating) root.cancelGenerate()
                else root.generate()
              }
            }
          }

          // 4. Status or error line (only when needed)
          PlainText {
            visible: root.generating || root.transcribing || root.errorText !== ""
            width: parent.width
            text: root.errorText !== ""
              ? root.errorText
              : (root.transcribing
                ? strings.t("transcribing")
                : strings.t("thinking").arg(Model.plainText(root.selectedBackend || "AI", 24)))
            color: root.errorText !== "" ? root.urgent : root.muted
            font.pixelSize: Style.font.caption
            wrapMode: Text.Wrap
          }

          // 5. Results: 3 clean clickable tweet cards (click = Copy & Open X)
          PanelSeparator {
            visible: root.variants.length > 0
            foreground: root.fg
          }

          Column {
            visible: root.variants.length > 0
            width: parent.width
            spacing: Style.space(8)

            Repeater {
              model: root.variants

              delegate: BorderSurface {
                id: card
                required property var modelData
                required property int index

                readonly property bool isCopied: root.copiedIndex === index
                readonly property int charCount: String(modelData.text || "").length
                readonly property bool tooLong: charCount > 280

                width: parent.width
                implicitHeight: cardColumn.implicitHeight + Style.space(20)
                radius: Style.cornerRadius
                color: cardMouse.containsMouse
                  ? Style.hoverFillFor(root.fg, root.accent)
                  : (isCopied ? Style.selectedFillFor(root.fg, root.accent) : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.04))
                borderSpec: Border.controlSpec(
                  cardMouse.containsMouse ? "hover-cursor" : (isCopied ? "selected" : "normal"),
                  root.fg,
                  root.accent
                )

                Behavior on color { ColorAnimation { duration: Style.duration(120) } }

                MouseArea {
                  id: cardMouse
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.activateVariant(card.index)
                }

                Column {
                  id: cardColumn
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.top: parent.top
                  anchors.margins: Style.space(10)
                  spacing: Style.space(6)

                  RowLayout {
                    width: parent.width
                    spacing: Style.space(8)

                    PlainText {
                      text: "#" + (card.index + 1)
                      color: card.isCopied ? root.accent : root.muted
                      font.pixelSize: Style.font.caption
                      font.bold: true
                      Layout.alignment: Qt.AlignVCenter
                    }

                    PlainText {
                      text: Commons.I18n.formatNumber(card.charCount) + " / " + Commons.I18n.formatNumber(280)
                      color: card.tooLong ? root.urgent : root.muted
                      font.pixelSize: Style.font.caption
                      Layout.alignment: Qt.AlignVCenter
                    }

                    Item { Layout.fillWidth: true }

                    Button {
                      z: 2
                      text: card.isCopied ? strings.t("copied") : strings.t("copy")
                      bordered: true
                      selected: card.isCopied
                      fontSize: Style.font.caption
                      horizontalPadding: Style.space(8)
                      verticalPadding: 0
                      implicitHeight: Style.space(22)
                      Layout.preferredHeight: Style.space(22)
                      Layout.alignment: Qt.AlignVCenter
                      onClicked: root.copyOnly(card.index)
                    }
                  }

                  PlainText {
                    width: parent.width
                    text: String(card.modelData.text || "")
                    wrapMode: Text.Wrap
                    lineHeight: 1.28
                  }
                }
              }
            }
          }

          // 6. Quiet footer: shortcut hint
          PlainText {
            width: parent.width
            text: root.replyContext !== "" ? strings.t("hint.reply") : strings.t("hint")
            color: root.muted
            font.pixelSize: Style.font.caption
            horizontalAlignment: Text.AlignRight
          }
        }
      }
    }
  }
}
