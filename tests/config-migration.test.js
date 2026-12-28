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

// 11. sortAnimationsForSidebar: descending weight, highest at top
check("sort descending by weight",
  M.sortAnimationsForSidebar(
    ["low", "mid", "high", "zero", "top"],
    {
      animations: [
        { name: "low", enabled: true, weight: 1 },
        { name: "mid", enabled: true, weight: 5 },
        { name: "high", enabled: true, weight: 9 },
        { name: "zero", enabled: true, weight: 0 },
        { name: "top", enabled: true, weight: 10 }
      ]
    },
    true,
    {}
  ),
  ["top", "high", "mid", "low", "zero"]
);

// 12. sortAnimationsForSidebar: spectrum pinned at bottom even with max weight 20
check("spectrum pinned at bottom when weight is 20",
  M.sortAnimationsForSidebar(
    ["spectrum", "low", "zero", "top"],
    {
      animations: [
        { name: "spectrum", enabled: true, weight: 20 },
        { name: "low", enabled: true, weight: 1 },
        { name: "zero", enabled: true, weight: 0 },
        { name: "top", enabled: true, weight: 10 }
      ]
    },
    true,
    {}
  ),
  ["top", "low", "zero", "spectrum"]
);

// 13. sortAnimationsForSidebar: spectrum pinned at bottom when tied at weight 0
check("spectrum pinned at bottom when tied at weight 0",
  M.sortAnimationsForSidebar(
    ["spectrum", "alpha", "zeta"],
    {
      animations: [
        { name: "spectrum", enabled: true, weight: 0 },
        { name: "alpha", enabled: false, weight: 0 },
        { name: "zeta", enabled: false, weight: 0 }
      ]
    },
    true,
    {}
  ),
  ["alpha", "zeta", "spectrum"]
);

// 14. sortAnimationsForSidebar: equal-weight tie-breaking (enabled before disabled, then title case-insensitive)
check("tie-break enabled before disabled then display title",
  M.sortAnimationsForSidebar(
    ["m_dis", "z_en", "a_dis", "b_en"],
    {
      animations: [
        { name: "m_dis", enabled: false, weight: 5 },
        { name: "z_en", enabled: true, weight: 5 },
        { name: "a_dis", enabled: false, weight: 5 },
        { name: "b_en", enabled: true, weight: 5 }
      ]
    },
    true,
    { m_dis: "Moon", z_en: "zebra", a_dis: "aurora", b_en: "Bonsai" }
  ),
  ["b_en", "z_en", "a_dis", "m_dis"]
);

// 15. sortAnimationsForSidebar: missing config entry uses resolveEntry defaults
check("missing entry uses default weight 5 and enabled from userConfigExists",
  M.sortAnimationsForSidebar(
    ["missing_id", "cfg_en_5", "cfg_dis_5", "high"],
    {
      animations: [
        { name: "cfg_en_5", enabled: true, weight: 5 },
        { name: "cfg_dis_5", enabled: false, weight: 5 },
        { name: "high", enabled: true, weight: 8 }
      ]
    },
    true,
    { missing_id: "Alpha", cfg_en_5: "Beta", cfg_dis_5: "Gamma", high: "High" }
  ),
  ["high", "cfg_en_5", "missing_id", "cfg_dis_5"]
);

check("missing entry enabled on fresh config",
  M.sortAnimationsForSidebar(
    ["missing_id", "cfg_en_5", "cfg_dis_5"],
    {
      animations: [
        { name: "cfg_en_5", enabled: true, weight: 5 },
        { name: "cfg_dis_5", enabled: false, weight: 5 }
      ]
    },
    false,
    { missing_id: "Alpha", cfg_en_5: "Beta", cfg_dis_5: "Gamma" }
  ),
  ["missing_id", "cfg_en_5", "cfg_dis_5"]
);

// 16. sortAnimationsForSidebar: does not mutate input array
var originalOrder = ["spectrum", "c", "a", "b"];
var sortedOrder = M.sortAnimationsForSidebar(
  originalOrder,
  { animations: [{ name: "b", enabled: true, weight: 10 }] },
  true,
  {}
);
check("input array not mutated", originalOrder, ["spectrum", "c", "a", "b"]);
check("sorted copy returned", sortedOrder, ["b", "a", "c", "spectrum"]);

// 17. sortAnimationsForSidebar: non-array returns empty array
check("non-array returns []", M.sortAnimationsForSidebar(null, {}, true, {}), []);

console.log("PASS — " + passed + "/" + passed + " checks passed");
