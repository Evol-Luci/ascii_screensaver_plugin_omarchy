// Tests for InstallCancellation.js -- the bookkeeping that keeps a cancelled
// install's child exit from being attributed to the next job.
//
// The bug this guards against: the deadline cleared the Process's .job and set
// running = false, then immediately started the next job, which reassigned
// .job. Because stopping a Process only *requests* termination, the old exit
// arrived afterwards and onExited read the new job out of the same mutable
// property -- failing a job that had just started.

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

const JOB = { id: "ocean" };

// --- beginning a cancellation -------------------------------------------

{
  const s = C.create();
  const pending = C.begin(s, JOB, "timed out", { prepareDir: true, download: false });
  check("one running child means one exit to wait for", pending, 1);
  check("cancellation is in progress", C.isCancelling(s), true);
}

{
  const s = C.create();
  check("both running means two exits",
    C.begin(s, JOB, "timed out", { prepareDir: true, download: true }), 2);
}

{
  const s = C.create();
  const pending = C.begin(s, JOB, "timed out", { prepareDir: false, download: false });
  // Nothing is running, so no exit will ever arrive. Counting one here would
  // wedge the queue forever waiting for it.
  check("no running child means nothing to wait for", pending, 0);
  check("and the cancellation is already complete", C.isCancelling(s), false);
}

// --- swallowing the abandoned exits -------------------------------------

{
  const s = C.create();
  C.begin(s, JOB, "timed out", { prepareDir: true, download: true });
  check("prepareDir's abandoned exit is swallowed", C.shouldSwallow(s, "prepareDir"), true);
  check("download's abandoned exit is swallowed", C.shouldSwallow(s, "download"), true);
}

{
  const s = C.create();
  C.begin(s, JOB, "timed out", { prepareDir: true, download: false });
  C.shouldSwallow(s, "prepareDir");
  // THE REGRESSION THAT MATTERS: over-counting would eat a real exit from the
  // next job, which looks like an install that silently never finishes.
  check("a second exit from the same child is NOT swallowed",
    C.shouldSwallow(s, "prepareDir"), false);
  check("and the other child was never abandoned, so its exit is live",
    C.shouldSwallow(s, "download"), false);
}

{
  const s = C.create();
  check("with no cancellation underway nothing is swallowed",
    C.shouldSwallow(s, "download"), false);
}

// --- completing ---------------------------------------------------------

{
  const s = C.create();
  C.begin(s, JOB, "timed out", { prepareDir: true, download: true });
  check("first abandoned exit does not complete it", C.noteAbandonedExit(s), false);
  check("second one does", C.noteAbandonedExit(s), true);
  check("no longer cancelling", C.isCancelling(s), false);
}

{
  const s = C.create();
  C.begin(s, JOB, "timed out", { prepareDir: true, download: false });
  C.noteAbandonedExit(s);
  const taken = C.take(s);
  check("take() hands back the cancelled job and reason",
    [taken.job.id, taken.reason], ["ocean", "timed out"]);
  check("and only once, so the job cannot be failed twice",
    C.take(s).job, null);
}

// --- escalation ---------------------------------------------------------

{
  const s = C.create();
  C.begin(s, JOB, "timed out", { prepareDir: true, download: true });
  // A child that never exits -- including one that failed to launch, where
  // exited may never arrive at all -- must not hold the queue forever.
  check("escalation reports what still has to be killed",
    C.pendingNames(s).sort(), ["download", "prepareDir"]);
  check("forcing completion returns the job", C.forceComplete(s).job.id, "ocean");
  check("and clears the cancelling state", C.isCancelling(s), false);
  check("a late exit after forcing is still swallowed, not attributed",
    C.shouldSwallow(s, "prepareDir"), true);
}

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
