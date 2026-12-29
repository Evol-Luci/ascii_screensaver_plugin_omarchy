import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "MarketplaceValidation.js" as MarketplaceValidation
import "InstallCancellation.js" as InstallCancellation

// Marketplace tab: browses and installs animations from the community repo.
// Everything in index.json is community-submitted and therefore untrusted:
// ids, file names and URLs all go through MarketplaceValidation before they
// reach a filesystem path or a process argument.
ColumnLayout {
  id: root
  spacing: 0

  // Set by Panel.qml — the full list of animation IDs currently in the config
  property var installedIds: []
  // Set by Panel.qml — animation IDs bundled with the plugin and their
  // bundled versions. Installing a built-in only un-hides the bundled copy
  // when the Marketplace version isn't newer; otherwise it downloads the newer
  // version into userAnimationsDir to shadow the bundled built-in.
  property var builtinIds: []
  property var builtinVersions: ({})
  property var installedVersions: ({})
  property var userInstalledIds: []
  // Set by Panel.qml — user animations dir path
  property string userAnimationsDir: ""

  signal animationInstalled(string animId, var schemaEntry)
  signal animationUninstalled(string animId)

  readonly property string indexUrl:
    "https://raw.githubusercontent.com/Evol-Luci/ascii-screensaver-animations/refs/heads/main/index.json"

  property var marketplaceEntries: []   // parsed from index.json
  property string fetchStatus: "idle"   // "idle" | "loading" | "error" | "ready"
  property string fetchError: ""
  property string filterText: ""
  property string sortMode: "alpha" // "alpha", "newest", "random"
  property var _randomPool: []

  function showRandom() {
    var pool = marketplaceEntries.slice()
    for (var i = pool.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1))
      var temp = pool[i]
      pool[i] = pool[j]
      pool[j] = temp
    }
    _randomPool = pool.slice(0, 10)
    sortMode = "random"
  }

  readonly property var filteredEntries: {
    var list = marketplaceEntries.slice()
    
    if (sortMode === "alpha") {
      list.sort(function(a, b) {
        var nameA = (a.name || "").toLowerCase()
        var nameB = (b.name || "").toLowerCase()
        if (nameA < nameB) return -1
        if (nameA > nameB) return 1
        return 0
      })
    } else if (sortMode === "newest") {
      list.reverse()
      list = list.slice(0, 10)
    } else if (sortMode === "random") {
      list = _randomPool
    }

    if (!filterText.trim()) return list
    var q = filterText.toLowerCase()
    return list.filter(function(e) {
      return (e.name || "").toLowerCase().indexOf(q) !== -1
        || (e.description || "").toLowerCase().indexOf(q) !== -1
        || (e.author || "").toLowerCase().indexOf(q) !== -1
    })
  }

  function isInstalled(animId) {
    return root.installedIds.indexOf(animId) !== -1
  }

  function hasUpdate(entry) {
    if (!entry || !entry.id || !isInstalled(entry.id)) return false
    var localVer = root.installedVersions[entry.id] || "1.0.0"
    return MarketplaceValidation.isNewerVersion(entry.version || "1.0.0", localVer)
  }

  property bool _destroying: false

  // --- network fetch ---
  // Fetched via a per-invocation curl Process with --max-filesize rather than
  // XMLHttpRequest: XHR buffers and decodes the entire response body before
  // JS can inspect it, whereas curl aborts during transfer (exit 63) as soon
  // as the byte limit is reached, before UTF-8 decoding or JSON.parse().
  property int _indexFetchSeq: 0
  property var _activeIndexFetch: null
  property var _cancellingFetches: []

  function fetch() {
    if (!MarketplaceValidation.isAllowedSourceUrl(root.indexUrl)) {
      root.fetchStatus = "error"
      root.fetchError = "Refused to fetch marketplace index from disallowed URL."
      return
    }
    if (root._activeIndexFetch) {
      _abortIndexFetch(root._activeIndexFetch)
      root._activeIndexFetch = null
    }
    root.fetchStatus = "loading"
    root.fetchError = ""
    var fetchId = ++root._indexFetchSeq
    var proc = indexFetchProcessComponent.createObject(root, {
      fetchId: fetchId,
      command: [
        "curl", "-sL", "--fail", "--globoff",
        "--proto", "=https", "--proto-redir", "=https",
        "--max-redirs", "5",
        "--max-filesize", String(MarketplaceValidation.MAX_INDEX_BYTES),
        "--max-time", "10",
        root.indexUrl
      ]
    })
    if (!proc) {
      root.fetchStatus = "error"
      root.fetchError = "Could not create process to load marketplace index."
      return
    }
    root._activeIndexFetch = proc
    indexFetchDeadline.restart()
    proc.launchRequested = true
    proc.running = true
  }

  function _abortIndexFetch(proc) {
    if (!proc || proc.cancelled) return
    proc.cancelled = true
    if (proc.running) {
      proc.running = false
      root._cancellingFetches.push(proc)
      indexFetchKillEscalation.restart()
    } else if (!proc.settled) {
      proc.settled = true
      proc.destroy()
    }
  }

  function _removeCancellingFetch(proc) {
    var idx = root._cancellingFetches.indexOf(proc)
    if (idx !== -1) root._cancellingFetches.splice(idx, 1)
    if (root._cancellingFetches.length === 0) indexFetchKillEscalation.stop()
  }

  // Client-side ceiling slightly above curl's --max-time 10 so a stuck fetch
  // cannot leave the tab in "loading" indefinitely.
  Timer {
    id: indexFetchDeadline
    interval: 15000
    repeat: false
    onTriggered: {
      if (!root._activeIndexFetch) return
      var proc = root._activeIndexFetch
      root._activeIndexFetch = null
      _abortIndexFetch(proc)
      root.fetchStatus = "error"
      root.fetchError = "Request timed out — could not load marketplace index."
    }
  }

  Timer {
    id: indexFetchKillEscalation
    interval: 3000
    repeat: false
    onTriggered: {
      var list = root._cancellingFetches.slice()
      root._cancellingFetches = []
      for (var i = 0; i < list.length; i++) {
        var proc = list[i]
        if (!proc || proc.settled) continue
        if (proc.running) {
          proc.signal(9)
        } else {
          proc.settled = true
          proc.destroy()
        }
      }
    }
  }

  Component {
    id: indexFetchProcessComponent
    Process {
      id: fetchProc
      property int fetchId: 0
      property bool launchRequested: false
      property bool sawExited: false
      property bool settled: false
      property bool cancelled: false
      running: false
      stdout: StdioCollector {
        id: fetchCollector
        waitForEnd: true
      }
      onExited: function(code, status) {
        sawExited = true
        if (settled) return
        settled = true
        root._removeCancellingFetch(fetchProc)
        var isActive = !root._destroying && !cancelled && fetchId === root._indexFetchSeq
        if (root._activeIndexFetch === fetchProc) {
          root._activeIndexFetch = null
          indexFetchDeadline.stop()
        }
        if (isActive) {
          if (code === 63) {
            root.fetchStatus = "error"
            root.fetchError = "Marketplace index exceeded the "
              + MarketplaceValidation.MAX_INDEX_BYTES + "-byte transfer limit."
          } else if (code === 28) {
            root.fetchStatus = "error"
            root.fetchError = "Request timed out after 10s — could not load marketplace index."
          } else if (code !== 0) {
            root.fetchStatus = "error"
            root.fetchError = "Could not load marketplace index (curl exit " + code + ")."
          } else {
            // Re-check raw byte length before accessing .text (UTF-8 decode)
            // or calling JSON.parse().
            var rawBytes = fetchCollector.data
            var byteLen = rawBytes && typeof rawBytes.byteLength === "number"
              ? rawBytes.byteLength : -1
            if (!MarketplaceValidation.isIndexWithinByteLimit(byteLen)) {
              root.fetchStatus = "error"
              root.fetchError = "Marketplace index exceeded the "
                + MarketplaceValidation.MAX_INDEX_BYTES + "-byte size limit."
            } else {
              root._parseIndex(fetchCollector.text)
            }
          }
        }
        fetchProc.destroy()
      }
      onRunningChanged: {
        // Quickshell emits no `exited` signal when a Process fails to launch;
        // instead `running` drops back to false without `sawExited`.
        if (running || !launchRequested || sawExited || settled) return
        settled = true
        root._removeCancellingFetch(fetchProc)
        var isActive = !root._destroying && !cancelled && fetchId === root._indexFetchSeq
        if (root._activeIndexFetch === fetchProc) {
          root._activeIndexFetch = null
          indexFetchDeadline.stop()
        }
        if (isActive) {
          root.fetchStatus = "error"
          root.fetchError = "Could not start curl to load marketplace index."
        }
        fetchProc.destroy()
      }
    }
  }

  function _parseIndex(rawJson) {
    try {
      var parsed = JSON.parse(rawJson)
      // Validate before anything is shown or installable. An entry we cannot
      // vouch for is dropped rather than repaired — we cannot know which part
      // of it was intended.
      var checked = MarketplaceValidation.validateIndex(parsed.animations || [], root.userAnimationsDir)
      var entries = []
      var filesById = ({})
      for (var i = 0; i < checked.entries.length; i++) {
        entries.push(checked.entries[i].entry)
        filesById[checked.entries[i].entry.id] = checked.entries[i].files
      }
      root.marketplaceEntries = entries
      root._validatedFiles = filesById
      root.rejectedEntries = checked.rejected
      root.fetchStatus = "ready"
      root._enqueuePendingRestores()
    } catch(e) {
      root.fetchStatus = "error"
      root.fetchError = "Failed to parse marketplace index: " + e
    }
  }

  property var _pendingRestoreIds: []

  function restoreAnimations(ids) {
    if (!ids || ids.length === 0) return
    var pending = []
    for (var i = 0; i < ids.length; i++) {
      var id = String(ids[i] || "")
      if (id !== "" && pending.indexOf(id) === -1) pending.push(id)
    }
    if (pending.length === 0) return
    root._pendingRestoreIds = pending
    if (root.fetchStatus === "ready") {
      root._enqueuePendingRestores()
    } else if (root.fetchStatus !== "loading") {
      root._fetched = true
      root.fetch()
    }
  }

  function _enqueuePendingRestores() {
    if (root._pendingRestoreIds.length === 0) return
    var wanted = root._pendingRestoreIds.slice()
    root._pendingRestoreIds = []
    for (var i = 0; i < wanted.length; i++) {
      var id = wanted[i]
      for (var j = 0; j < root.marketplaceEntries.length; j++) {
        var entry = root.marketplaceEntries[j]
        if (entry && entry.id === id) {
          root.installAnimation(entry)
          break
        }
      }
    }
  }

  // Auto-fetch on first show
  property bool _fetched: false
  onVisibleChanged: {
    if (visible && !_fetched) {
      _fetched = true
      root.fetch()
    }
  }

  // --- Install logic ---
  // Installs are queued and run one at a time. Each child execution (`rm` or
  // `curl`) gets its own Process instance and unique invocation id tracked by
  // InstallCancellation.js, rather than reusing singleton Process objects with
  // shared swallow counters. That binds cancellation strictly to each
  // invocation and handles launch failures explicitly via `onRunningChanged`.
  property var _installJobs: []
  property int _installJobSeq: 0
  property bool _installBusy: false
  property var _cancel: InstallCancellation.create()
  property var _activeProcesses: ({})
  // Ids currently queued or downloading, so a card can show "Installing…"
  // and a second click on the same card doesn't queue a redundant job.
  property var installingIds: []
  // Per-entry validated file list, keyed by animation id, built in
  // _parseIndex. The install path reads destinations from here and never
  // rebuilds a path out of index data.
  property var _validatedFiles: ({})
  // Entries the index offered that we refused, for the "N hidden" note.
  property var rejectedEntries: []
  // Ids whose last install attempt failed, so the card can say so instead of
  // silently claiming success.
  property var failedIds: []
  property string installError: ""

  function installAnimation(entry) {
    if (!entry || !entry.id) return
    var isUserInst = root.userInstalledIds.indexOf(entry.id) !== -1
    var builtinMap = root.builtinVersions
    if (!builtinMap || Object.keys(builtinMap).length === 0) {
      builtinMap = ({})
      for (var bi = 0; bi < root.builtinIds.length; bi++) {
        builtinMap[root.builtinIds[bi]] = "1.0.0"
      }
    }
    if (!MarketplaceValidation.shouldDownloadFromMarketplace(
          entry.id, entry.version || "1.0.0", builtinMap, isUserInst)) {
      root.animationInstalled(entry.id, null)
      return
    }
    if (root.installingIds.indexOf(entry.id) !== -1) return

    // Re-validate at the point of use rather than trusting that this entry
    // came from the filtered list — installAnimation is reachable from the
    // card delegate with whatever modelData holds.
    var checked = MarketplaceValidation.validateEntry(entry, root.userAnimationsDir)
    if (!checked.ok) {
      root.installError = "Refused to install \"" + (entry && entry.id ? entry.id : "(unnamed)")
        + "\": " + checked.reason + "."
      if (entry && entry.id && root.failedIds.indexOf(entry.id) === -1) {
        root.failedIds = root.failedIds.concat([entry.id])
      }
      return
    }

    var stagingDir = root.userAnimationsDir + "/.staging-" + checked.id + "-" + (++root._installJobSeq)
    var stagedFiles = []
    for (var fi = 0; fi < checked.files.length; fi++) {
      var f = checked.files[fi]
      stagedFiles.push({
        url: f.url,
        filename: f.filename,
        dest: f.dest,
        stagingDest: stagingDir + "/" + f.filename
      })
    }

    root.failedIds = root.failedIds.filter(function(id) { return id !== entry.id })
    root.installingIds = root.installingIds.concat([entry.id])
    root._installJobs.push({
      entry: entry,
      id: checked.id,
      files: stagedFiles,
      destDir: root.userAnimationsDir + "/" + checked.id,
      stagingDir: stagingDir,
      fileIndex: 0,
      finished: false
    })
    if (!root._installBusy) _processNextJob()
  }

  function _processNextJob() {
    if (root._installJobs.length === 0) {
      root._installBusy = false
      jobDeadline.stop()
      return
    }
    root._installBusy = true
    jobDeadline.restart()
    _prepareJobDir(root._installJobs[0])
  }

  // curl's --max-time bounds each transfer, not the job, so a hostile source
  // could hold the single install queue for files × 30s. This bounds the whole
  // job and tears the child down, so the queue always comes back.
  Timer {
    id: jobDeadline
    interval: 150000
    repeat: false
    onTriggered: {
      var job = root._installJobs.length > 0 ? root._installJobs[0] : null
      if (!job || job.finished || InstallCancellation.isCancelling(root._cancel)) return
      _beginCancellation(job, "install exceeded the time limit")
    }
  }

  // Abandons the current job's tracked invocations by id and holds the queue
  // until every one settles via `exited`, explicit launch failure, or SIGKILL
  // escalation.
  function _beginCancellation(job, reason) {
    var res = InstallCancellation.begin(root._cancel, job, reason)
    if (res.alreadyCancelling) return
    if (res.immediate) {
      _onInstallFailed(job, reason)
      return
    }
    for (var i = 0; i < res.pendingIds.length; i++) {
      var id = res.pendingIds[i]
      var proc = root._activeProcesses[id]
      if (!proc) {
        _handleInstallLaunchFailed(id, null)
        continue
      }
      proc.onSuccess = null
      if (proc.running) {
        proc.running = false
      } else {
        // Already not running without an exit (e.g. failed launch): resolve
        // explicitly instead of waiting for an `exited` signal that won't come.
        proc.settled = true
        _handleInstallLaunchFailed(id, proc)
      }
    }
    if (InstallCancellation.isCancelling(root._cancel)) {
      killEscalation.restart()
    }
  }

  // A child that ignores SIGTERM must not wedge the queue. Force-complete
  // removes the timed-out invocation ids (retaining no expected-exit counts),
  // SIGKILLs any still-running stragglers, and lets the queue advance. Any
  // late signal for a force-completed id misses `invocations` and is ignored.
  Timer {
    id: killEscalation
    interval: 5000
    repeat: false
    onTriggered: {
      var taken = InstallCancellation.forceComplete(root._cancel)
      for (var i = 0; i < taken.killIds.length; i++) {
        var id = taken.killIds[i]
        var proc = root._activeProcesses[id]
        if (!proc) continue
        proc.onSuccess = null
        if (proc.running) {
          proc.signal(9)
        } else {
          delete root._activeProcesses[id]
          proc.settled = true
          proc.destroy()
        }
      }
      if (taken.job) _onInstallFailed(taken.job, taken.reason)
    }
  }

  Component {
    id: installProcessComponent
    Process {
      id: proc
      property int invocationId: 0
      property string kind: ""
      property string sourceUrl: ""
      property var onSuccess: null
      property bool launchRequested: false
      property bool sawExited: false
      property bool settled: false
      running: false
      onExited: function(code, status) {
        sawExited = true
        if (settled) return
        settled = true
        root._handleInstallExit(invocationId, code, status, proc)
      }
      onRunningChanged: {
        // Quickshell emits no `exited` on launch failure; `running` transitions
        // back to false while `sawExited` stays false. Handle explicitly so
        // live jobs fail immediately and cancellations never wait for a
        // nonexistent exit.
        if (running || !launchRequested || sawExited || settled) return
        settled = true
        root._handleInstallLaunchFailed(invocationId, proc)
      }
    }
  }

  function _spawnInstallProcess(kind, job, argv, sourceUrl, onSuccess) {
    var invocationId = InstallCancellation.register(root._cancel, kind, job)
    var proc = installProcessComponent.createObject(root, {
      invocationId: invocationId,
      kind: kind,
      command: argv,
      sourceUrl: sourceUrl || "",
      onSuccess: onSuccess || null
    })
    if (!proc) {
      InstallCancellation.onLaunchFailed(root._cancel, invocationId)
      _onInstallFailed(job, "could not create " + kind + " process")
      return
    }
    root._activeProcesses[invocationId] = proc
    proc.launchRequested = true
    proc.running = true
  }

  function _handleInstallExit(invocationId, code, status, proc) {
    if (proc && root._activeProcesses[invocationId] === proc) {
      delete root._activeProcesses[invocationId]
    }
    var sourceUrl = proc ? proc.sourceUrl : ""
    var onSuccess = proc ? proc.onSuccess : null
    if (proc) {
      proc.onSuccess = null
      proc.destroy()
    }
    if (root._destroying) return

    var outcome = InstallCancellation.onExit(root._cancel, invocationId)
    if (outcome.action === "ignore") return
    if (outcome.action === "cancelled") {
      if (outcome.completeCancellation) {
        killEscalation.stop()
        if (outcome.job) _onInstallFailed(outcome.job, outcome.reason)
      }
      return
    }

    var job = outcome.job
    if (!job || job.finished) return
    if (outcome.kind === "prepareDir") {
      if (code !== 0) {
        _onInstallFailed(job, "could not prepare staging directory")
        return
      }
      _downloadNextFile(job)
      return
    }
    if (outcome.kind === "download") {
      if (code !== 0) {
        // Previously the callback ran unconditionally, so a failed download
        // counted as a completed install.
        _onInstallFailed(job, "download failed for " + sourceUrl + " (curl exit " + code + ")")
        return
      }
      if (onSuccess) onSuccess()
      return
    }
    if (outcome.kind === "commitDir") {
      if (code !== 0) {
        _onInstallFailed(job, "could not replace animation directory")
        return
      }
      _onInstallComplete(job)
      _finishJob(job)
    }
  }

  function _handleInstallLaunchFailed(invocationId, proc) {
    if (proc && root._activeProcesses[invocationId] === proc) {
      delete root._activeProcesses[invocationId]
    }
    if (proc) {
      proc.onSuccess = null
      proc.destroy()
    }
    if (root._destroying) return

    var outcome = InstallCancellation.onLaunchFailed(root._cancel, invocationId)
    if (outcome.action === "ignore") return
    if (outcome.action === "cancelled") {
      if (outcome.completeCancellation) {
        killEscalation.stop()
        if (outcome.job) _onInstallFailed(outcome.job, outcome.reason)
      }
      return
    }
    if (outcome.action === "launchFailed" && outcome.job) {
      var bin = outcome.kind === "prepareDir" ? "rm" : (outcome.kind === "commitDir" ? "python3" : "curl")
      _onInstallFailed(outcome.job, "could not start " + bin + " process")
    }
  }

  // Download into a separate staging directory so an existing installed
  // animation stays intact if a download fails, times out, or is cancelled.
  // Once every file completes, _commitJobDir atomically swaps staging into
  // destDir and restores the backup if moving fails. Argv/positional args
  // only — never string-interpolated into shell code.
  function _prepareJobDir(job) {
    _spawnInstallProcess("prepareDir", job, ["rm", "-rf", "--", job.stagingDir], "", null)
  }

  function _commitJobDir(job) {
    // True atomic replacement via Linux renameat2(RENAME_EXCHANGE) in stdlib
    // Python so destDir never disappears even if the process is interrupted or
    // cancelled mid-commit. Falls back to signal-masked mv if dest doesn't
    // exist yet (single atomic rename).
    var pyScript =
      "import ctypes, os, shutil, sys\n"
      + "dest, stage = sys.argv[1], sys.argv[2]\n"
      + "if not os.path.isdir(stage):\n"
      + "    sys.exit(1)\n"
      + "if not (os.path.exists(dest) or os.path.islink(dest)):\n"
      + "    os.rename(stage, dest)\n"
      + "    sys.exit(0)\n"
      + "libc = ctypes.CDLL('libc.so.6', use_errno=True)\n"
      + "libc.renameat2.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int, ctypes.c_char_p, ctypes.c_uint]\n"
      + "libc.renameat2.restype = ctypes.c_int\n"
      + "AT_FDCWD, RENAME_EXCHANGE = -100, 2\n"
      + "rc = libc.renameat2(AT_FDCWD, os.fsencode(stage), AT_FDCWD, os.fsencode(dest), RENAME_EXCHANGE)\n"
      + "if rc != 0:\n"
      + "    sys.exit(ctypes.get_errno() or 1)\n"
      + "if os.path.islink(stage) or os.path.isfile(stage):\n"
      + "    os.unlink(stage)\n"
      + "else:\n"
      + "    shutil.rmtree(stage, ignore_errors=True)\n"
    _spawnInstallProcess("commitDir", job, ["python3", "-c", pyScript, job.destDir, job.stagingDir], "", null)
  }

  function _downloadNextFile(job) {
    if (job.fileIndex >= job.files.length) {
      _commitJobDir(job)
      return
    }
    var file = job.files[job.fileIndex]
    _downloadFile(file.url, file.stagingDest, function() {
      job.fileIndex++
      _downloadNextFile(job)
    }, job)
  }

  // --fail so an HTTP error is an error rather than a saved error page,
  // --proto so a redirect cannot leave https, and the two limits so a
  // hostile or broken source cannot fill the disk or hang the queue.
  // --globoff because curl expands [n-m] and {a,b} in the URL itself, so one
  // catalog URL could otherwise become many transfers regardless of the
  // per-entry file limit. --max-time bounds each transfer only, so the
  // whole job is bounded separately by jobDeadline above.
  function _downloadFile(url, dest, callback, job) {
    _spawnInstallProcess("download", job, [
      "curl", "-sL", "--fail", "--globoff",
      "--proto", "=https", "--proto-redir", "=https",
      "--max-redirs", "5",
      "--max-filesize", "10485760",
      "--max-time", "30",
      "--create-dirs", "-o", dest, url
    ], url, callback)
  }

  // Every job ends exactly once. The deadline can fire while a child is
  // mid-exit, so without this a single job could be retired twice and shift
  // the next one off the queue unprocessed.
  function _finishJob(job) {
    if (job.finished) return
    job.finished = true
    jobDeadline.stop()
    root._installJobs.shift()
    root.installingIds = root.installingIds.filter(function(id) { return id !== job.id })
    _processNextJob()
  }

  function _onInstallFailed(job, reason) {
    if (job.finished) return
    if (job.stagingDir) {
      Quickshell.execDetached(["rm", "-rf", "--", job.stagingDir])
    }
    root.installError = "Install of \"" + job.id + "\" failed: " + reason + "."
    if (root.failedIds.indexOf(job.id) === -1) {
      root.failedIds = root.failedIds.concat([job.id])
    }
    _finishJob(job)
  }

  Component.onDestruction: {
    root._destroying = true
    jobDeadline.stop()
    killEscalation.stop()
    indexFetchDeadline.stop()
    indexFetchKillEscalation.stop()
    if (root._activeIndexFetch) {
      root._activeIndexFetch.cancelled = true
      if (root._activeIndexFetch.running) root._activeIndexFetch.running = false
      root._activeIndexFetch = null
    }
    for (var f = 0; f < root._cancellingFetches.length; f++) {
      var fp = root._cancellingFetches[f]
      if (fp && fp.running) fp.running = false
    }
    root._cancellingFetches = []
    var ids = Object.keys(root._activeProcesses)
    for (var i = 0; i < ids.length; i++) {
      var p = root._activeProcesses[ids[i]]
      if (p && p.running) p.running = false
    }
    root._activeProcesses = ({})
    // Clean up any in-flight staging directories once stopped children exit.
    var stagingDirs = []
    for (var j = 0; j < root._installJobs.length; j++) {
      var jb = root._installJobs[j]
      if (jb && jb.stagingDir && stagingDirs.indexOf(jb.stagingDir) === -1) {
        stagingDirs.push(jb.stagingDir)
      }
    }
    if (stagingDirs.length > 0) {
      Quickshell.execDetached(["sh", "-c", "sleep 1; rm -rf -- \"$@\"", "sh"].concat(stagingDirs))
    }
  }

  // Looks up the already-validated local filename for the entry's declared
  // preview, instead of deriving a path from index data a second time.
  function _previewPathFor(job) {
    var declared = job.entry.preview
    if (typeof declared !== "string" || declared === "") return ""
    var wanted = MarketplaceValidation.fileNameFromUrl(declared)
    for (var i = 0; i < job.files.length; i++) {
      if (job.files[i].filename === wanted) return job.files[i].dest
    }
    return ""
  }

  function _onInstallComplete(job) {
    var entry = job.entry
    var params = {}
    var paramsArr = entry.params || []
    for (var i = 0; i < paramsArr.length; i++) {
      var p = paramsArr[i]
      var spec = { type: p.type }
      if (p.defaultValue !== undefined) spec.value = p.defaultValue
      if (p.min !== undefined) spec.min = p.min
      if (p.max !== undefined) spec.max = p.max
      if (p.step !== undefined) spec.step = p.step
      if (p.integer !== undefined) spec.integer = p.integer
      if (p.options !== undefined) spec.options = p.options
      params[p.key] = spec
    }
    var schemaEntry = {
      title: entry.name,
      hint: entry.description || "",
      params: params,
      _source: "marketplace",
      _manifestVersion: entry.version || "1.0.0",
      _author: entry.author || "",
      _preview: _previewPathFor(job)
    }
    root.animationInstalled(entry.id, schemaEntry)
  }

  // --- UI ---
  
  // Toolbar
  RowLayout {
    Layout.fillWidth: true
    Layout.topMargin: Style.spacing.lg
    Layout.bottomMargin: Style.spacing.sm
    spacing: Style.spacing.md

    PanelSectionHeader {
      text: "Marketplace"
    }

    Item { Layout.fillWidth: true }

    TextField {
      id: searchField
      // readOnly, then driven by key events below. An *editable*
      // QQuickTextInput connects the clipboard's dataChanged to
      // q_canPasteChanged, which reads the offered mime data on every
      // clipboard change; Qt's Wayland data-offer reader appends until EOF
      // with a per-read wait and no total byte or time ceiling, so a hostile
      // clipboard client could stall this shell's GUI thread without the user
      // pasting anything. readOnly removes that automatic read while keeping
      // the field's appearance and placeholder.
      readOnly: true
      placeholderText: "Search animations…"
      Layout.preferredWidth: Style.space(160)
      onTextChanged: {
        root.filterText = text
        if (text && root.sortMode !== "alpha") root.sortMode = "alpha"
      }
      Keys.onPressed: function(event) {
        if (event.key === Qt.Key_Backspace) {
          searchField.text = searchField.text.slice(0, -1)
          event.accepted = true
          return
        }
        // Escape is deliberately not handled here: Panel.qml's
        // Shortcut { sequence: "Escape" } closes the panel and resolves before
        // item key handlers, so intercepting it would not work. Backspace
        // clears the filter a character at a time, and clicking away works.
        // One printable character at a time, with a bounded total: nothing
        // here can pull in an arbitrarily large value from elsewhere.
        if (typeof event.text === "string" && event.text.length === 1 && searchField.text.length < 64) {
          var code = event.text.charCodeAt(0)
          if (code >= 0x20 && code !== 0x7f) {
            searchField.text += event.text
            event.accepted = true
          }
        }
      }
    }

    Button {
      text: "A-Z"
      selected: root.sortMode === "alpha"
      onClicked: root.sortMode = "alpha"
    }

    Button {
      text: "10 Newest"
      selected: root.sortMode === "newest"
      onClicked: root.sortMode = "newest"
    }

    Button {
      text: "Random 10"
      selected: root.sortMode === "random"
      onClicked: root.showRandom()
    }

    Button {
      text: root.fetchStatus === "loading" ? "Loading…" : "Refresh"
      enabled: root.fetchStatus !== "loading"
      onClicked: root.fetch()
    }
  }

  // Status / error
  Text {
    Layout.fillWidth: true
    visible: root.fetchStatus === "error"
    text: root.fetchError
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  // An install we refused, or one that failed partway through.
  Text {
    Layout.fillWidth: true
    visible: root.installError !== ""
    text: root.installError
    textFormat: Text.PlainText
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  // Entries the index offered that failed validation. Shown rather than
  // hidden silently, so a malformed submission is visible to the user and
  // reportable upstream.
  Text {
    Layout.fillWidth: true
    visible: root.rejectedEntries.length > 0
    text: root.rejectedEntries.length + (root.rejectedEntries.length === 1
      ? " catalog entry was hidden because it failed validation."
      : " catalog entries were hidden because they failed validation.")
    textFormat: Text.PlainText
    color: Commons.Color.muted
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    wrapMode: Text.WordWrap
  }

  // Animation cards (Flow without a nested ScrollView, so the outer panel ScrollView handles it)
  Flow {
    Layout.fillWidth: true
    padding: Style.spacing.md
    spacing: Style.spacing.md
    visible: root.fetchStatus === "ready"

    Repeater {
      model: root.filteredEntries
      delegate: MarketplaceCard {
        required property var modelData
        entry: modelData
        installed: root.isInstalled(modelData.id)
        updateAvailable: root.hasUpdate(modelData)
        installing: root.installingIds.indexOf(modelData.id) !== -1
        failed: root.failedIds.indexOf(modelData.id) !== -1
        onInstallClicked: root.installAnimation(modelData)
        onUninstallClicked: root.animationUninstalled(modelData.id)
      }
    }
  }
}
