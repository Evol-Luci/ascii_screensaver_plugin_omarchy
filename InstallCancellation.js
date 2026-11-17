// Bookkeeping for cancelling an in-flight install.
//
// Quickshell's Process.running = false only *requests* termination; the child's
// `exited` arrives later, through the event loop. The install pipeline keeps the
// current job on the Process itself (`downloadProcess.job`), and `onExited`
// reads that mutable property. So if the queue starts the next job before the
// cancelled child has exited, the next job's properties are already installed
// and the old exit is attributed to it -- failing or advancing a job that just
// started. Clearing `.job` first only protects the window before it is
// reassigned, and `job.finished` does not help because the next job is a
// different, unfinished one.
//
// Two rules come out of that, and this module tracks both:
//
//   1. An exit from an invocation the queue has abandoned is identified as such
//      and ignored, rather than being read against whatever job is current.
//   2. The queue stays in a cancelling state -- no next job is started -- until
//      every abandoned child has actually exited, or escalation gives up.
//
// Keep this file plain JS with no QML imports: tests/install-cancellation.test.js
// requires it directly under Node.

var CHILDREN = ["prepareDir", "download"];

function create() {
  return {
    // Per-child count of exits that belong to abandoned invocations and must
    // be swallowed. Counted rather than a boolean because a cancellation can
    // abandon both children at once, and because an escalated cancellation can
    // still see its exit arrive afterwards.
    swallow: { prepareDir: 0, download: 0 },
    // Exits still expected before the cancellation is finished.
    pending: 0,
    cancelling: false,
    job: null,
    reason: ""
  };
}

// Starts a cancellation. `running` says which children are actually running
// right now; only those will produce an exit.
//
// Reading the live running state matters: counting an exit from a child that
// has already finished would make the next legitimate exit be swallowed
// instead, which looks like an install that silently never completes. The
// caller reads Process.running synchronously, and QML's event loop is
// single-threaded, so no exited handler can interleave between that read and
// this call.
function begin(state, job, reason, running) {
  state.job = job;
  state.reason = reason;
  state.pending = 0;
  for (var i = 0; i < CHILDREN.length; i++) {
    var name = CHILDREN[i];
    if (running && running[name]) {
      state.swallow[name] += 1;
      state.pending += 1;
    }
  }
  state.cancelling = state.pending > 0;
  return state.pending;
}

function isCancelling(state) {
  return state.cancelling === true;
}

// True when this child's exit belongs to an abandoned invocation. Consumes one
// count, so the *next* exit from the same child -- which will belong to a live
// job -- is handled normally.
function shouldSwallow(state, name) {
  if (!state.swallow[name] || state.swallow[name] <= 0) return false;
  state.swallow[name] -= 1;
  return true;
}

// Records that one abandoned child has exited. Returns true when that was the
// last one and the cancellation can now finish.
function noteAbandonedExit(state) {
  if (state.pending > 0) state.pending -= 1;
  if (state.pending === 0 && state.cancelling) {
    state.cancelling = false;
    return true;
  }
  return false;
}

// The children still owed an exit, for escalation to signal.
function pendingNames(state) {
  var out = [];
  for (var i = 0; i < CHILDREN.length; i++) {
    if (state.swallow[CHILDREN[i]] > 0) out.push(CHILDREN[i]);
  }
  return out;
}

// Gives up waiting. Used when a child will not exit -- including one that
// failed to launch, where `exited` may never arrive at all -- so the queue is
// never wedged by a cancellation that cannot finish. The swallow counts are
// deliberately left in place: a late exit must still not be attributed to
// whatever job is current by then.
function forceComplete(state) {
  state.pending = 0;
  state.cancelling = false;
  return take(state);
}

// Hands back the cancelled job exactly once, so it cannot be failed twice.
function take(state) {
  var job = state.job;
  var reason = state.reason;
  state.job = null;
  state.reason = "";
  return { job: job, reason: reason };
}

if (typeof module !== "undefined") {
  module.exports = {
    create: create,
    begin: begin,
    isCancelling: isCancelling,
    shouldSwallow: shouldSwallow,
    noteAbandonedExit: noteAbandonedExit,
    pendingNames: pendingNames,
    forceComplete: forceComplete,
    take: take
  };
}
