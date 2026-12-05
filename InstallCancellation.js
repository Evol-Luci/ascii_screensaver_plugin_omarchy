// Per-invocation lifecycle and cancellation bookkeeping for install children.
//
// Each child process (`rm` to clear an entry directory, `curl` to download a
// file) is created as its own Process instance with a unique monotonically
// increasing invocation id. Binding cancellation to the invocation id rather
// than to a shared per-slot swallow counter eliminates two failure modes:
//
//   1. An old invocation's delayed `exited` signal can never be attributed to
//      a subsequent job's Process instance, because each invocation owns its
//      own id and Process.
//   2. Forced completion (`forceComplete`) deletes the timed-out invocation
//      ids instead of retaining an expected-exit count. If a child failed to
//      launch (where Quickshell emits no `exited` signal) or never reports an
//      exit, nothing is left behind that could swallow the next job's
//      legitimate exit.
//
// Launch failures are handled explicitly via `onLaunchFailed(state, id)`:
//
//   - For a live invocation, the caller fails the job immediately rather than
//     waiting for the full install deadline.
//   - For an invocation currently being cancelled, `onLaunchFailed` resolves
//     the pending cancellation immediately instead of waiting for an `exited`
//     signal that Quickshell will never emit.
//
// Keep this file plain JS with no QML imports: tests/install-cancellation.test.js
// requires it directly under Node.

function create() {
  return {
    nextId: 1,
    // Currently tracked ("live" or "cancelling") invocations keyed by id.
    // Entries are removed on exit, on launch failure, or on forceComplete.
    invocations: {},
    // Active cancellation waiting for the current job's invocations to settle
    // before failing the job and letting the queue advance.
    cancellation: null
  };
}

// Registers a newly created child Process invocation and returns its unique id.
function register(state, kind, job) {
  var id = state.nextId;
  state.nextId += 1;
  state.invocations[id] = {
    id: id,
    kind: kind,
    job: job,
    status: "live"
  };
  return id;
}

function isCancelling(state) {
  return state.cancellation !== null;
}

// Returns the numeric invocation ids still awaited by the active cancellation.
function pendingIds(state) {
  if (!state.cancellation) return [];
  var keys = Object.keys(state.cancellation.pendingIds);
  var out = [];
  for (var i = 0; i < keys.length; i++) out.push(Number(keys[i]));
  return out;
}

// Begins cancelling `job`. Every currently tracked live invocation belonging to
// `job` is transitioned to "cancelling" and recorded in `cancellation.pendingIds`.
//
// Returns `{ pendingIds, immediate, alreadyCancelling }`:
//   - `alreadyCancelling: true` if a cancellation is already underway.
//   - `immediate: true` if `job` has no tracked live invocations (caller can
//     fail `job` immediately without waiting for any child signal).
//   - Otherwise the caller must request termination on each id in `pendingIds`
//     and wait until every one resolves via `onExit`, `onLaunchFailed`, or
//     `forceComplete`.
function begin(state, job, reason) {
  if (state.cancellation !== null) {
    return { pendingIds: [], immediate: false, alreadyCancelling: true };
  }
  var ids = Object.keys(state.invocations);
  var pending = {};
  var list = [];
  for (var i = 0; i < ids.length; i++) {
    var inv = state.invocations[ids[i]];
    if (inv && inv.status === "live" && inv.job === job) {
      inv.status = "cancelling";
      pending[inv.id] = true;
      list.push(inv.id);
    }
  }
  if (list.length === 0) {
    return { pendingIds: [], immediate: true, alreadyCancelling: false };
  }
  state.cancellation = {
    job: job,
    reason: reason,
    pendingIds: pending
  };
  return { pendingIds: list, immediate: false, alreadyCancelling: false };
}

function _resolveCancelling(state, id) {
  if (!state.cancellation) {
    return { action: "ignore", kind: "", job: null, reason: "", completeCancellation: false };
  }
  delete state.cancellation.pendingIds[id];
  if (Object.keys(state.cancellation.pendingIds).length === 0) {
    var job = state.cancellation.job;
    var reason = state.cancellation.reason;
    state.cancellation = null;
    return {
      action: "cancelled",
      kind: "",
      job: job,
      reason: reason,
      completeCancellation: true
    };
  }
  return {
    action: "cancelled",
    kind: "",
    job: null,
    reason: "",
    completeCancellation: false
  };
}

// Handles `Process.exited` for `id`.
//
// Returns `{ action, kind, job, reason, completeCancellation }`:
//   - action === "handle": normal exit for live `job`
//   - action === "cancelled": exit belonged to an actively cancelling invocation
//     (`completeCancellation === true` when it was the last one, handing back
//     `job` and `reason` exactly once)
//   - action === "ignore": invocation was already force-completed or settled
function onExit(state, id) {
  var inv = state.invocations[id];
  if (!inv) {
    return { action: "ignore", kind: "", job: null, reason: "", completeCancellation: false };
  }
  delete state.invocations[id];
  if (inv.status === "live") {
    return {
      action: "handle",
      kind: inv.kind,
      job: inv.job,
      reason: "",
      completeCancellation: false
    };
  }
  var res = _resolveCancelling(state, id);
  res.kind = inv.kind;
  return res;
}

// Handles an explicit process launch failure (`runningChanged` back to false
// without `exited`) for `id`.
//
// Returns `{ action, kind, job, reason, completeCancellation }`:
//   - action === "launchFailed": live invocation failed to start; caller should
//     fail `job` immediately
//   - action === "cancelled": invocation failed to start during cancellation;
//     resolves that pending id immediately since `exited` will never arrive
//   - action === "ignore": invocation was already force-completed or settled
function onLaunchFailed(state, id) {
  var inv = state.invocations[id];
  if (!inv) {
    return { action: "ignore", kind: "", job: null, reason: "", completeCancellation: false };
  }
  delete state.invocations[id];
  if (inv.status === "live") {
    return {
      action: "launchFailed",
      kind: inv.kind,
      job: inv.job,
      reason: "",
      completeCancellation: false
    };
  }
  var res = _resolveCancelling(state, id);
  res.kind = inv.kind;
  return res;
}

// Gives up waiting after escalation timeout. Removes the timed-out invocation
// ids from `invocations` and clears `cancellation`, returning `{ job, reason,
// killIds }`. Any late `exited` or launch-failure signal for those ids will
// miss `invocations` and be ignored; if no signal ever arrives, nothing is
// retained to interfere with later invocations.
function forceComplete(state) {
  if (!state.cancellation) {
    return { job: null, reason: "", killIds: [] };
  }
  var killIds = pendingIds(state);
  for (var i = 0; i < killIds.length; i++) {
    delete state.invocations[killIds[i]];
  }
  var job = state.cancellation.job;
  var reason = state.cancellation.reason;
  state.cancellation = null;
  return { job: job, reason: reason, killIds: killIds };
}

if (typeof module !== "undefined") {
  module.exports = {
    create: create,
    register: register,
    isCancelling: isCancelling,
    pendingIds: pendingIds,
    begin: begin,
    onExit: onExit,
    onLaunchFailed: onLaunchFailed,
    forceComplete: forceComplete
  };
}
