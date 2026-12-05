// Tests for InstallCancellation.js -- per-invocation lifecycle and cancellation
// bookkeeping for install child processes.
//
// Run with: node tests/install-cancellation.test.js

const C = require("../InstallCancellation.js");

let passed = 0;
let failed = 0;

function check(label, got, want) {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (ok) { passed++; } else {
    failed++;
    console.log(`FAIL ${label}\n  got:  ${JSON.stringify(got)}\n  want: ${JSON.stringify(want)}`);
  }
}

const JOB_A = { id: "ocean" };
const JOB_B = { id: "fireworks" };

// --- normal live lifecycle ----------------------------------------------

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  const id2 = C.register(s, "download", JOB_A);
  check("invocation ids are unique and monotonic", id2 > id1, true);

  const r1 = C.onExit(s, id1);
  check("live prepareDir exit is handled for its bound job",
    [r1.action, r1.kind, r1.job.id, r1.completeCancellation],
    ["handle", "prepareDir", "ocean", false]);

  const r2 = C.onExit(s, id2);
  check("live download exit is handled for its bound job",
    [r2.action, r2.kind, r2.job.id, r2.completeCancellation],
    ["handle", "download", "ocean", false]);

  check("duplicate exit for same id is ignored", C.onExit(s, id2).action, "ignore");
}

// --- beginning and completing a cancellation ----------------------------

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  const res = C.begin(s, JOB_A, "timed out");
  check("one live invocation yields one pending id", res, {
    pendingIds: [id1],
    immediate: false,
    alreadyCancelling: false
  });
  check("cancellation is active", C.isCancelling(s), true);
  check("pendingIds reports the cancelling id", C.pendingIds(s), [id1]);

  const dup = C.begin(s, JOB_A, "second trigger");
  check("re-entering begin while cancelling is a no-op", dup, {
    pendingIds: [],
    immediate: false,
    alreadyCancelling: true
  });

  const ex = C.onExit(s, id1);
  check("exit of sole cancelling invocation completes cancellation",
    [ex.action, ex.kind, ex.job.id, ex.reason, ex.completeCancellation],
    ["cancelled", "prepareDir", "ocean", "timed out", true]);
  check("cancellation is cleared after completion", C.isCancelling(s), false);
  check("no pending ids remain", C.pendingIds(s), []);
}

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  const id2 = C.register(s, "download", JOB_A);
  const res = C.begin(s, JOB_A, "timed out");
  check("two live invocations yield two pending ids", res.pendingIds.sort(), [id1, id2].sort());

  const e1 = C.onExit(s, id1);
  check("first cancelled exit does not complete cancellation",
    [e1.action, e1.completeCancellation, e1.job], ["cancelled", false, null]);
  check("still cancelling after first exit", C.isCancelling(s), true);

  const e2 = C.onExit(s, id2);
  check("second cancelled exit completes cancellation and returns job once",
    [e2.action, e2.completeCancellation, e2.job.id, e2.reason],
    ["cancelled", true, "ocean", "timed out"]);
  check("no longer cancelling", C.isCancelling(s), false);
}

{
  const s = C.create();
  const res = C.begin(s, JOB_A, "timed out");
  check("no tracked invocations completes immediately", res, {
    pendingIds: [],
    immediate: true,
    alreadyCancelling: false
  });
  check("not left in cancelling state", C.isCancelling(s), false);
}

// --- explicit launch failures -------------------------------------------

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  const lf = C.onLaunchFailed(s, id1);
  check("live launch failure returns launchFailed immediately with bound job",
    [lf.action, lf.kind, lf.job.id, lf.completeCancellation],
    ["launchFailed", "prepareDir", "ocean", false]);
  check("subsequent signal for same failed id is ignored",
    C.onExit(s, id1).action, "ignore");

  // Next job on a fresh invocation id works normally.
  const id2 = C.register(s, "prepareDir", JOB_B);
  const e2 = C.onExit(s, id2);
  check("next job's exit after prior launch failure is handled normally",
    [e2.action, e2.job.id], ["handle", "fireworks"]);
}

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  C.begin(s, JOB_A, "timed out");
  // Launch failure arrives during cancellation: Quickshell will never emit exited.
  const lf = C.onLaunchFailed(s, id1);
  check("launch failure during cancellation resolves cancellation immediately",
    [lf.action, lf.kind, lf.job.id, lf.reason, lf.completeCancellation],
    ["cancelled", "prepareDir", "ocean", "timed out", true]);
  check("cancellation is cleared", C.isCancelling(s), false);

  const id2 = C.register(s, "prepareDir", JOB_B);
  const e2 = C.onExit(s, id2);
  check("next job's legitimate exit is NOT swallowed after launch failure during cancel",
    [e2.action, e2.job.id], ["handle", "fireworks"]);
}

// --- forced completion & regression for retained expected exits ---------

{
  const s = C.create();
  const id1 = C.register(s, "prepareDir", JOB_A);
  C.begin(s, JOB_A, "timed out");
  const forced = C.forceComplete(s);
  check("forceComplete returns job, reason, and killIds",
    [forced.job.id, forced.reason, forced.killIds],
    ["ocean", "timed out", [id1]]);
  check("cancellation is cleared after forceComplete", C.isCancelling(s), false);
  check("second forceComplete returns null job (no double failure)",
    C.forceComplete(s), { job: null, reason: "", killIds: [] });

  // THE REGRESSION REPORTED AT 4ff1940:
  // Suppose invocation id1 failed to launch and NEVER emits `exited`.
  // The next job starts on a fresh invocation id2 and exits normally.
  // Because forceComplete retained no shared swallow count, id2 MUST be handled.
  const id2 = C.register(s, "prepareDir", JOB_B);
  const e2 = C.onExit(s, id2);
  check("next job's exit is handled even when force-completed invocation never exits",
    [e2.action, e2.kind, e2.job.id], ["handle", "prepareDir", "fireworks"]);
}

{
  const s = C.create();
  const id1 = C.register(s, "download", JOB_A);
  C.begin(s, JOB_A, "timed out");
  C.forceComplete(s);

  // Next job starts before id1's late exit arrives.
  const id2 = C.register(s, "download", JOB_B);

  const late = C.onExit(s, id1);
  check("late exit from force-completed invocation is ignored by id",
    [late.action, late.job], ["ignore", null]);

  const live = C.onExit(s, id2);
  check("active next job's exit is unaffected by late exit from old invocation",
    [live.action, live.kind, live.job.id], ["handle", "download", "fireworks"]);
}

{
  const s = C.create();
  const id1 = C.register(s, "download", JOB_A);
  C.begin(s, JOB_A, "timed out");
  C.forceComplete(s);

  const id2 = C.register(s, "download", JOB_B);
  const lateFail = C.onLaunchFailed(s, id1);
  check("late launch failure from force-completed invocation is ignored",
    lateFail.action, "ignore");

  const live = C.onExit(s, id2);
  check("next job's exit still succeeds after late launch failure on old id",
    [live.action, live.job.id], ["handle", "fireworks"]);
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
