"use strict";

var assert = require("assert");
var M = require("../ConfigMigration.js");

var passed = 0;
function check(label, actual, expected) {
  assert.deepStrictEqual(actual, expected, label + ": expected " + JSON.stringify(expected) + " got " + JSON.stringify(actual));
  passed++;
}

var BUNDLED = [
  "aquarium", "aurora", "boids", "bonsai", "crystals",
  "incense", "moon", "nixie", "pendulum_wave", "pipes",
  "sandmandala", "spectrum", "spiderweb", "terrarium", "thunderstorm"
];

check("FORMER_BUILTINS has 16 entries", M.FORMER_BUILTINS.length, 16);
check("isFormerBuiltin true for crawl", M.isFormerBuiltin("crawl"), true);
check("isFormerBuiltin false for bonsai", M.isFormerBuiltin("bonsai"), false);

// 1. Enabled legacy animation is flagged for restoration
check("enabled legacy animation restored",
  M.findMissingEnabledLegacy({
    mode: "random",
    animations: [
      { name: "crawl", enabled: true, weight: 7 },
      { name: "fluid", enabled: false, weight: 1 },
      { name: "bonsai", enabled: true, weight: 9 }
    ]
  }, BUNDLED, []),
  ["crawl"]
);

// 2. Disabled legacy animation is skipped
check("disabled legacy animation skipped",
  M.findMissingEnabledLegacy({
    mode: "random",
    animations: [{ name: "fluid", enabled: false, weight: 5 }]
  }, BUNDLED, []),
  []
);

// 3. removedBuiltins is respected
check("removedBuiltins respected",
  M.findMissingEnabledLegacy({
    mode: "random",
    removedBuiltins: ["crawl"],
    animations: [{ name: "crawl", enabled: true, weight: 7 }]
  }, BUNDLED, []),
  []
);

// 4. single-mode selectedAnimation is preserved
check("single-mode selectedAnimation preserved",
  M.findMissingEnabledLegacy({
    mode: "single",
    selectedAnimation: "blackhole",
    animations: [{ name: "blackhole", enabled: false, weight: 0 }]
  }, BUNDLED, []),
  ["blackhole"]
);

// 5. Already-installed user animation is skipped
check("already installed user animation skipped",
  M.findMissingEnabledLegacy({
    mode: "random",
    animations: [{ name: "crawl", enabled: true, weight: 7 }]
  }, BUNDLED, ["crawl"]),
  []
);

// 6. Bundled animation is skipped
check("bundled animation skipped",
  M.findMissingEnabledLegacy({
    mode: "random",
    animations: [{ name: "bonsai", enabled: true, weight: 9 }]
  }, BUNDLED, []),
  []
);

// 7. resolveEntry preserves existing entry verbatim
var existingEntry = { name: "bonsai", enabled: false, weight: 9, params: { speed: 2 } };
check("resolveEntry preserves existing entry",
  M.resolveEntry({ animations: [existingEntry] }, "bonsai", true),
  existingEntry
);

// 8. resolveEntry defaults unconfigured animation to enabled:false when userConfigExists is true
check("resolveEntry disables unconfigured for existing user",
  M.resolveEntry({ animations: [existingEntry] }, "crystals", true),
  { name: "crystals", enabled: false, weight: 5, params: {} }
);

// 9. resolveEntry defaults to enabled:true for fresh installs
check("resolveEntry enables for fresh config",
  M.resolveEntry({ animations: [] }, "crystals", false),
  { name: "crystals", enabled: true, weight: 5, params: {} }
);

// 10. clampWeight bounds 0..20
check("clampWeight negative -> 0", M.clampWeight(-4), 0);
check("clampWeight >20 -> 20", M.clampWeight(29), 20);
check("clampWeight rounds float", M.clampWeight(7.6), 8);
check("clampWeight NaN -> 5", M.clampWeight("nope"), 5);

console.log("PASS — " + passed + "/" + passed + " checks passed");
