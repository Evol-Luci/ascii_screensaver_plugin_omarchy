// Pure helpers for preserving existing user animation configs across plugin
// updates (no external dependencies; works in both QML and Node).

var FORMER_BUILTINS = [
  "attractor", "blackhole", "campfire", "crawl", "cyber_deck", "fluid",
  "gameoflife", "glitch_field", "jellyfish", "mandelbrot", "oscilloscope",
  "planet", "vinyl", "volcano", "waterfall", "windchimes"
];

function isFormerBuiltin(name) {
  return FORMER_BUILTINS.indexOf(String(name || "")) !== -1;
}

function findMissingEnabledLegacy(config, bundledIds, userInstalledIds) {
  if (!config || typeof config !== "object") return [];
  var bundled = Array.isArray(bundledIds) ? bundledIds : [];
  var installed = Array.isArray(userInstalledIds) ? userInstalledIds : [];
  var removed = Array.isArray(config.removedBuiltins) ? config.removedBuiltins : [];
  var anims = Array.isArray(config.animations) ? config.animations : [];
  var out = [];

  for (var i = 0; i < FORMER_BUILTINS.length; i++) {
    var id = FORMER_BUILTINS[i];
    if (removed.indexOf(id) !== -1) continue;
    if (bundled.indexOf(id) !== -1) continue;
    if (installed.indexOf(id) !== -1) continue;

    var wantsIt = false;
    if (config.mode === "single" && config.selectedAnimation === id) {
      wantsIt = true;
    } else {
      for (var j = 0; j < anims.length; j++) {
        var entry = anims[j];
        if (entry && entry.name === id && entry.enabled !== false) {
          wantsIt = true;
          break;
        }
      }
    }
    if (wantsIt) out.push(id);
  }
  return out;
}

function resolveEntry(config, name, userConfigExists) {
  var list = (config && Array.isArray(config.animations)) ? config.animations : [];
  for (var i = 0; i < list.length; i++) {
    if (list[i] && list[i].name === name) return list[i];
  }
  var hasExistingAnims = userConfigExists === true && list.length > 0;
  return {
    name: name,
    enabled: !hasExistingAnims,
    weight: 5,
    params: ({})
  };
}

function clampWeight(value) {
  var n = Number(value);
  if (!isFinite(n)) return 5;
  var r = Math.round(n);
  if (r < 0) return 0;
  if (r > 20) return 20;
  return r;
}

function sortAnimationsForSidebar(names, config, userConfigExists, titlesMap) {
  if (!Array.isArray(names)) return [];
  var items = names.slice().map(function(name) {
    var entry = resolveEntry(config, name, userConfigExists);
    var weight = (entry && entry.weight !== undefined && entry.weight !== null)
      ? clampWeight(entry.weight) : 5;
    var enabled = entry ? (entry.enabled !== false) : true;
    var title = String((titlesMap && titlesMap[name]) || name).toLowerCase();
    return {
      name: name,
      isSpectrum: name === "spectrum",
      weight: weight,
      enabled: enabled,
      title: title
    };
  });

  items.sort(function(a, b) {
    if (a.isSpectrum !== b.isSpectrum) return a.isSpectrum ? 1 : -1;
    if (a.weight !== b.weight) return b.weight - a.weight;
    if (a.enabled !== b.enabled) return (a.enabled ? 0 : 1) - (b.enabled ? 0 : 1);
    if (a.title < b.title) return -1;
    if (a.title > b.title) return 1;
    if (a.name < b.name) return -1;
    if (a.name > b.name) return 1;
    return 0;
  });

  return items.map(function(item) { return item.name; });
}

if (typeof module !== "undefined") {
  module.exports = {
    FORMER_BUILTINS: FORMER_BUILTINS,
    isFormerBuiltin: isFormerBuiltin,
    findMissingEnabledLegacy: findMissingEnabledLegacy,
    resolveEntry: resolveEntry,
    clampWeight: clampWeight,
    sortAnimationsForSidebar: sortAnimationsForSidebar
  };
}
