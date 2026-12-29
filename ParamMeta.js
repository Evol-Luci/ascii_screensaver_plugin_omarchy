// Human-facing copy for the settings panel: display labels, value
// formatting, and a one-line description per parameter.
//
// This is deliberately NOT part of params.schema.json. That file is a
// mechanical extraction of each animation's parameter definitions and
// can be regenerated at any time; hand-written copy living there would
// be lost on the next regeneration.

// Descriptions are keyed by parameter name, since names are reused across
// animations (`speed` appears in 27 of them). Where a name genuinely means
// something different in one animation, OVERRIDES wins.
var DESCRIPTIONS = {
  atmosphereColor: "Tint of the hazy shell drawn around the planet's edge.",
  acousticRipples: "Brightness of concentric sound-wave ripples radiating when the clapper strikes a tube.",
  atmosphere: "Mountain air mood: cycle through snowfall, fireflies and starlight, or pin one.",
  atmosphereDensity: "How thick the atmosphere looks. 0 removes it entirely.",
  atmosphereDirection: "Which way the cloud bands drift. Negative reverses them.",
  atmosphereTurbulence: "How much the cloud bands churn and break up as they drift.",
  aurora: "Draw shimmering polar lights over the planet's night side.",
  autoJump: "Automatically fly to a new area of the fractal instead of holding one view.",
  bands: "Number of separate curtains of light in the sky.",
  beamSpeed: "Rotation speed of the Fresnel lighthouse lantern.",
  bootCycle: "Replay the fake boot-up sequence each time the deck restarts.",
  breathCadence: "Guided breathing rhythm (coherent 5.5s, box 4-4-4-4, 4-7-8, or free/off).",
  brightness: "Overall luminosity of the light curtains.",
  bubbleRate: "How often bubbles rise from the tank floor.",
  caustics: "Intensity of shimmering underwater light ribbons.",
  cellSize: "Pixel size of one cell. Smaller cells mean a larger, denser grid.",
  chaos: "Overall instability. Higher values distort the field more violently.",
  charset: "Which characters are used to shade the fractal, darkest to lightest.",
  chassis: "Base housing material supporting the clock tubes, or floating glass only.",
  chimeCount: "Number of hanging tubes in the set.",
  clouds: "Coverage and thickness of the animated cloud deck above the planet surface.",
  cohesion: "How strongly each bird steers toward the centre of its flock.",
  colorCycle: "Speed of continuous palette cycling across the escape-time bands.",
  combJellies: "Include drifting ctenophores with iridescent rainbow cilia waves.",
  complexity: "Number of layered harmonics in the traced curve.",
  condensation: "How much moisture beads and runs on the inside of the glass.",
  corruption: "How much the terminal output glitches and garbles.",
  corruptionRate: "How frequently fresh corruption is injected into the field.",
  crackle: "Frequency of delicate stylus crackle sparks and harmonic wave accents on the record.",
  crackleIntensity: "How often the fire pops and throws sparks.",
  cyclePeriod: "Seconds spent on each traced shape before moving to the next.",
  cycleTime: "Seconds for one full cycle.",
  density: "How much of the scene is filled.",
  dewDensity: "How many dew droplets cling to the threads.",
  diffusion: "How quickly the dye spreads outward through the fluid.",
  diskSize: "Radius of the glowing accretion disk around the hole.",
  dissolveStyle: "How the finished mandala is swept away before being redrawn.",
  doublePendulum: "Hang each chime from a second pivot, producing chaotic swings.",
  driftCurrents: "Strength of the water currents pushing the jellyfish around.",
  dripRate: "How frequently water droplets fall from the cave ceiling and ripple the pool.",
  dustDensity: "How many dust motes drift through the lamplight.",
  dustMotes: "Density of slow incense dust motes sparkling inside the stained-glass light beams.",
  dyeFade: "How slowly the dye fades. Higher values leave longer-lived trails.",
  emberRate: "How many embers lift off the fire and float upward.",
  episode: "Which title crawl to show. -1 picks a different one at random each run.",
  eruptionRate: "How frequently the volcano throws a fresh burst of lava.",
  fading: "Let older pipe segments dim behind the advancing tip.",
  faunaRate: "How much animal life appears and moves through the terrarium.",
  feedRate: "How often food is dropped for the fish to chase.",
  fishCount: "Number of fish swimming in the tank.",
  flameHeight: "How far the flames reach above the logs.",
  flicker: "Authentic occasional neon ballast flicker on older alleyway signs.",
  flickerIntensity: "How unsteadily the tubes glow, like worn neon.",
  floaterFreq: "How often objects drift across the face of the moon.",
  flockSize: "Number of birds in the flock.",
  flowDensity: "How much water is falling. Higher values make a fuller sheet.",
  flowIntensity: "How fast and far the lava flows run down the slope.",
  flowMode: "Fluid choreography: cycle through vortex pairs, colliding jets, Kármán wakes, rising thermals, and symmetric blooms — or pin one.",
  forestSilhouette: "Draw a treeline behind the campfire.",
  fractal: "Choose Mandelbrot, animated Julia, Burning Ship, or cycle through all three.",
  glowColor: "Colour of the gas discharge inside the tubes.",
  glowIntensity: "Strength of the soft halo around bright areas.",
  glowworms: "Show hanging Waitomo-style bioluminescent glowworm silk threads.",
  glyphStyle: "Character style for shading the fluid: hybrid flow and vortex glyphs, classic density ASCII, fine 2x4 Braille wisps, or directional streamlines.",
  growthCycle: "Loop replants and regrows the terrarium; static holds it fully grown.",
  gustFrequency: "How often a gust arrives to set the chimes moving.",
  harmonics: "Cymatic standing-wave symmetry mode (4, 6, 8, or 12-fold, or cycle smoothly).",
  holdTime: "Seconds the finished piece is held on screen before it is redrawn.",
  inclination: "Viewing angle of the disk. 0 is edge-on, 1 is face-on.",
  intensity: "Overall strength of the storm.",
  jellyfishCount: "Number of jellyfish drifting in frame.",
  jets: "Draw the relativistic jets firing from the hole's poles.",
  kelpDensity: "How thickly kelp grows along the back of the tank.",
  koiCount: "Number of articulated koi swimming in the pond.",
  lampGlow: "Brightness of the lamp lighting the turntable.",
  lanternCount: "How many rising sky lanterns fill the river valley night.",
  leafDensity: "How thickly leaves fill the branches.",
  lensing: "Strength of gravitational light bending, back-disk arches, and Einstein-ring star warp.",
  lightning: "How frequently lightning strikes.",
  lilyPads: "Show floating lily pads and blooming lotus flowers.",
  maxIter: "Detail limit for the fractal. Higher resolves finer structure but costs more.",
  mistIntensity: "How much spray hangs in the air at the base of the fall.",
  moons: "Number of phase-shaded orbiting companion moons passing around the planet.",
  moonGlow: "Brightness of the moonlight falling across the web.",
  morphTime: "Seconds spent morphing from one shape into the next.",
  noise: "Amount of signal noise jittering the trace.",
  overtoneRings: "Radiate faint concentric sound-wave rings outward from the singing bowl rim.",
  pacing: "Overall tempo of the scene, from brisk to glacial.",
  palette: "Colour scheme used to draw the animation.",
  pendulumCount: "Number of pendulums in the row.",
  petalRate: "Density of drifting cherry petals and surface ripples.",
  phosphorDecay: "How slowly the trace fades, like screen phosphor. Higher leaves longer tails.",
  pitch: "Tuning of the chimes. Higher values ring brighter.",
  planetColor: "Surface palette of the planet.",
  planetLabels: "Display antique astronomical markers alongside orbiting worlds.",
  planetSize: "How much of the frame the planet fills.",
  plinthStyle: "Turntable deck finish: warm walnut woodgrain, brushed metal, or midnight slate.",
  plantDensity: "How many plants grow inside the terrarium.",
  poisoningSpeed: "How fast the cathode-poisoning routine cycles the unused digits.",
  poolGlow: "Brightness of the reflected crystal light shimmering across the subterranean pool.",
  predator: "Introduce a hunter that scatters the flock.",
  predatorRate: "How often a predator appears to hunt.",
  predatorSpeed: "How fast the predator closes on the flock.",
  preyRate: "How often prey blunders into the web.",
  prompts: "Show subtle contemplative and breathing prompts along the bottom margin.",
  rainbow: "Cast a rainbow through the mist at the base of the fall.",
  rainDensity: "Intensity of falling midnight rain streaks and puddle splash ripples.",
  randomization: "How much each smoke plume varies from the last.",
  renderStyle: "Metalwork rendering style: pure-text Unicode Braille or smooth vector brass.",
  reseedMode: "Which starting pattern is used when the board is reseeded.",
  resolution: "Simulation grid resolution. Higher is finer but more demanding.",
  rings: "Draw a ring system around the planet.",
  riverReflection: "Render shimmering river water reflections and floating lotus krathong lanterns.",
  rotationSpeed: "How fast the camera orbits the attractor.",
  rpm: "Platter playback speed (33 or 45 RPM) controlling angular velocity and strobe pattern.",
  rules: "Cellular automaton rule set: Classic, HighLife, Day and Night, Brian's Brain, Seeds, or cycle.",
  scanBands: "Number of horizontal scan bands tearing across the field.",
  scanlines: "Overlay subtle horizontal cathode-ray scanlines across the terminal.",
  scrollSpeed: "How fast text scrolls up the terminal.",
  seaState: "Wave height and crashing coastal surf intensity.",
  seasonTime: "Seconds for the terrarium to pass through a full year of seasons.",
  separation: "How hard each bird steers away from its neighbours to avoid crowding.",
  shadowDrift: "How widely the submerged Shadow Twin wanders before re-integrating with the light.",
  shapeSet: "Which family of shapes the trace cycles through.",
  ships: "Frequency of distant ASCII starship flybys with flickering ion trails. 0 disables them.",
  showDate: "Display the current day and date strip beneath the clock base.",
  showGears: "Render the meshing brass clockwork gear train and armillary meridian arch.",
  showGraticule: "Show the engraved ASCII CRT measurement grid and live frequency telemetry.",
  showHud: "Display the active strange attractor equation, parameters, and 3D axes.",
  showRibbon: "Connect neighboring pendulum bobs with a glowing Braille phase-wave curve.",
  showSeconds: "Display a seconds pair alongside hours and minutes.",
  showTrails: "Draw faint orbital tracks and fading wakes behind each planet.",
  signalMode: "Underlying mainframe layout: telemetry meters, scrolling hex dump, carrier waveform, or cycle.",
  smokeColor: "Tint of the rising smoke.",
  smokeDensity: "How thick and opaque the smoke is.",
  smokeLifespan: "How long each wisp of smoke lingers before dissipating.",
  soundType: "Material the chimes are struck from, which sets their timbre.",
  spawnRate: "How often a new pipe starts growing.",
  speed: "Overall animation speed.",
  stars: "Number of background stars in the sky.",
  starlight: "Show night sky constellations, crescent moon, headlands, and wet-sand reflections.",
  steam: "Show rising sidewalk vent steam, strolling umbrella pedestrians, and passing headlights.",
  steamDensity: "Density of the billowing locomotive steam plume and sparks.",
  sunbeams: "Cast shifting diagonal volumetric shafts of stained-glass light across the nave.",
  swingAngle: "How far the pendulums swing from vertical.",
  symmetry: "Number of mirrored segments in the mandala.",
  system: "Cycle smoothly through all six strange attractors or pin a single equation.",
  terminalStyle: "Phosphor colour of the terminal.",
  thoughtRipples: "How frequently falling thought-drops send ripples across the mirror pool.",
  tilt: "Camera inclination from dramatic low-angle to overhead planetarium view.",
  timeFormat: "Choose 24-hour military time or 12-hour clock with AM/PM indicator.",
  tracery: "Gothic stonework pattern: radial Gothic, curved Flamboyant, or animated Kaleidoscope.",
  trailLength: "How many points of the path stay visible behind the moving tip.",
  trailFade: "Persistence of luminous phosphor wakes left behind moving cells.",
  trainLength: "Number of passenger coaches pulled behind the steam locomotive.",
  tubeColons: "Show lit colons between the tube pairs.",
  tubeStyle: "Shape of the tube housings.",
  turbulence: "Strength of vorticity confinement that preserves curling eddies and fine swirl detail.",
  vessel: "Japanese stoneware ceramic silhouette — cycle through forms or hold one.",
  viewAngle: "Camera viewing angle in 3D mode (3/4 gallery, down-the-barrel, broadside, overhead, or orbit).",
  viewMode: "Switch between the 3D kinetic brass gantry sculpture and classic flat 2D view.",
  viscosity: "How thick the fluid is. Higher values damp motion faster.",
  wavePace: "How frequently breaking bioluminescent swells wash up the crescent beach.",
  weather: "Cycle through sea fog, squalls and clear nights, or pin one weather state.",
  webSway: "How much the web flexes in the breeze.",
  wind: "Direction and strength of the wind. Negative blows the other way.",
  windDirection: "Which way the draught pushes the smoke. Negative reverses it.",
  windSpeed: "How strongly the draught carries the smoke sideways.",
  windStrength: "How hard the wind pushes the chimes."
};

// Only for names whose meaning genuinely shifts between animations.
var OVERRIDES = {
  bonsai: {
    speed: "How quickly time passes for the tree: growth, seasons and days.",
    palette: "The kind of tree: juniper (evergreen), maple, sakura, flowering cherry, wisteria, or sumi-e ink.",
    leafDensity: "How full and broad the foliage pads grow.",
    holdTime: "Seconds the mature tree is kept before it returns to mist and a new seed falls.",
    style: "Bonsai style: formal upright, informal upright, slanting, cascade, literati, windswept — or a different one each life.",
    seasonTime: "Seconds per season. One day passes each season."
  },
  crawl: {
    speed: "How fast the text crawls up the screen.",
    palette: "Typography and nebula colour: gold, cyan, crimson, emerald, or monochrome."
  },
  blackhole: {
    palette: "Accretion disk heat ramp: gargantua, fire, m87, cool quasar, UV plasma, or monochrome."
  },
  planet: {
    planetColor: "World type: earth, mars, ice, gas giant, lava, ocean, exoplanet, or monochrome."
  },
  gameoflife: {
    speed: "How quickly generations advance.",
    density: "Fraction of cells alive in the starting board.",
    palette: "Colony color theme: spring, autumn, bioluminescent, amber, neon, or monochrome.",
    glyphStyle: "Cell rendering style: organic symbols, classic ASCII, blocks, or 2x4 Braille.",
    reseedMode: "Starting pattern style: mixed, classic, random soup, or 4-fold symmetric."
  },
  pipes: {
    density: "How many pipes grow through the scene at once."
  },
  glitch_field: {
    density: "How much of the frame is covered in glitching characters.",
    palette: "CRT signal theme: terminal, amber, vapor, broadcast, cobalt, or monochrome."
  },
  mandelbrot: {
    speed: "How fast the view zooms into the fractal.",
    palette: "Color ramp: classic, cosmic, fire, ocean, neon, copper, or monochrome.",
    showHud: "Display the active landmark name and exponential magnification factor."
  },
  terrarium: {
    cycleTime: "Minutes for one full day-night cycle. 0 holds a fixed time of day.",
    seasonTime: "Minutes for a full year of seasons. 0 holds the current season.",
    vessel: "Glass enclosure silhouette: corked bell jar, Victorian Wardian case, or dome cloche.",
    palette: "Ecosystem mood: mossy, tropical, desert, autumn, bioluminescent, Victorian, or monochrome."
  },
  nixie: {
    poisoningSpeed: "How frequently the clock runs a cascading slot-machine anti-poisoning sweep. 0 disables it.",
    tubeColons: "Enclose the blinking neon separator bulbs inside slender glass colon tubes."
  },
  aquarium: {
    cycleTime: "Minutes for one full day-night cycle. 0 holds a fixed time of day.",
    palette: "Reef biome and lighting mood: tropical, deepsea, freshwater, twilight, bioluminescent, neon, or monochrome.",
    kelpDensity: "How lushly kelp, seagrass, and reef corals grow across the tank.",
    caustics: "Brightness of sunlit water shafts, surface shimmer, and dancing seabed caustics.",
    wildlife: "How often sea turtles, manta rays, seahorses, jellies, and sand crabs appear."
  },
  fluid: {
    palette: "Fluid dye theme: plasma, ocean, fire, neon, sumi-e ink, or monochrome."
  },
  vinyl: {
    palette: "Record pressing colour: classic black, amber, cobalt, sage, cherry, or monochrome.",
    speed: "Playback speed multiplier for rotation, dust drift, and tonearm tracking."
  },
  volcano: {
    palette: "Volcanic theme: classic magma, blue sulfur, obsidian twilight, neon, or monochrome.",
    lightning: "Frequency of dirty-thunderstorm lightning bolts inside the ash plume.",
    cycleTime: "Minutes per eruption cycle. 0 holds a continuous active eruption."
  },
  windchimes: {
    palette: "Chime material: bronze, brass, silver, bamboo, glass, iron, or monochrome.",
    doublePendulum: "Use a chaotic double pendulum for the central striker clapper.",
    atmosphere: "Porch sky mood: twilight, day, night, or gentle cycle."
  },
  moon: {
    cycleTime: "Minutes for the moon to pass through a whole month of phases. 0 keeps tonight's real moon.",
    constellations: "Show the zodiac constellations along the ecliptic behind the moon.",
    captions: "Name the phase, the sign the moon is in, and a thought for the phase.",
    floaterFreq: "How often an owl, a bat or a skein of geese crosses the moon.",
    stars: "Number of stars in the sky."
  },
  aurora: {
    activity: "How lively the sky is: how long it stays quiet between substorms.",
    bands: "Number of aurora curtains."
  },
  thunderstorm: {
    cycleTime: "Minutes for a whole storm to gather, break, peak and clear. 0 is an endless storm.",
    palette: "The place: plains, tropical coast, desert, arctic, or monochrome."
  },
  campfire: {
    wildlife: "How often the forest's creatures come to the edge of the firelight."
  },
  incense: {
    stickCount: "Number of incense sticks burning in the bowl.",
    glowIntensity: "Brightness of the candlelight.",
    breath: "Let the mandala swell and settle in a slow breathing rhythm (in 4, hold 2, out 6)."
  },
  waterfall: {
    cycleTime: "Minutes for one full day-night cycle. 0 holds a fixed afternoon.",
    wildlife: "How much life visits the gorge: dippers, trout, kingfishers, deer.",
    flowDensity: "How much water pours over the fall. It also swells and ebbs with passing rain."
  },
  boids: {
    cycleTime: "Minutes for one full day, dusk murmuration included. 0 holds a fixed late afternoon.",
    palette: "Season: summer meadow, falling autumn leaves, winter snow, or monochrome.",
    flockSize: "Number of resident starlings. More arrive to join the roost at dusk.",
    predator: "A falcon that circles and stoops on the flock.",
    predatorSpeed: "How fast the falcon dives."
  },
  pendulum_wave: {
    cycleTime: "Seconds before the pendulums realign into their starting row."
  },
  attractor: {
    cycleTime: "Seconds spent on one attractor before switching to another."
  },
  sandmandala: {
    speed: "How quickly the monks lay down new sand.",
    palette: "Mineral pigment theme: tibetan, temple, desert, ocean, jewel, indigo, or monochrome.",
    complexity: "Detail level of lotus rings, palace gates, and braided borders.",
    glyphStyle: "Stippling character set: hybrid sacred symbols, pure ASCII, or fine 2x4 Braille.",
    holdTime: "Seconds the finished mandala is held before dissolving."
  },
  spectrum: {
    style: "Visualizer style: rising equalizer bars, mirrored horizon, flowing waveform ribbons, circular radial burst — or a different one each launch.",
    palette: "Colour gradient from low bass frequencies to bright highs.",
    speed: "How snappily the bars and waveforms react to changes in the audio.",
    sensitivity: "Input gain multiplier. Raise for quiet music; lower if bars pin at the top.",
    bars: "Number of frequency bands across the spectrum.",
    peaks: "How long peak caps hover before falling. 0 hides peak caps."
  }
};

// "leafDensity" -> "Leaf Density".
function formatLabel(key) {
  var name = String(key === null || key === undefined ? "" : key);
  if (!name) return "";
  return name
    .replace(/_/g, " ")
    .replace(/([A-Z])/g, " $1")
    .replace(/\s+/g, " ")
    .trim()
    .replace(/(^|\s)\S/g, function (char) { return char.toUpperCase(); });
}

// Whole numbers render bare; fractions get 2dp so a slider readout does not
// jitter between 0.7000000000000001 and 0.7.
function formatValue(value) {
  if (typeof value === "number" && isFinite(value)) {
    return Number.isInteger(value) ? String(value) : value.toFixed(2);
  }
  return String(value === null || value === undefined ? "" : value);
}

// Delays are stored in seconds, but "150" tells the user much less than
// "2m 30s" when they are choosing how long the screen sits idle.
function formatDuration(seconds) {
  var total = Math.max(0, Math.round(Number(seconds) || 0));
  var hours = Math.floor(total / 3600);
  var minutes = Math.floor((total % 3600) / 60);
  var secs = total % 60;

  var parts = [];
  if (hours > 0) parts.push(hours + "h");
  if (minutes > 0) parts.push(minutes + "m");
  if (secs > 0 || parts.length === 0) parts.push(secs + "s");
  return parts.join(" ");
}

// Several params are booleans wearing another type: mostly `select` over
// [0, 1], but `bootCycle` is a range of 0..1 with step 1. Both deserve a
// real toggle rather than a dropdown reading "0" / "1".
function isBooleanParam(spec) {
  if (!spec || typeof spec !== "object") return false;

  if (spec.type === "select") {
    var options = spec.options;
    if (!Array.isArray(options) || options.length !== 2) return false;
    var sorted = options.slice().sort();
    return Number(sorted[0]) === 0 && Number(sorted[1]) === 1
      && typeof options[0] === "number" && typeof options[1] === "number";
  }

  if (spec.type === "range") {
    return Number(spec.min) === 0 && Number(spec.max) === 1 && Number(spec.step) === 1;
  }

  return false;
}

// Dropdowns hand back strings. Writing "8" where the animation expects 8
// (symmetry) or "1" where it expects 1 (jets) silently breaks it, so match
// the type of the schema's own default.
function coerceSelectValue(value, sample) {
  return typeof sample === "number" ? Number(value) : value;
}

function describe(paramName, animationName) {
  var key = String(paramName || "");
  var animation = String(animationName || "");
  var override = OVERRIDES[animation];
  if (override && override[key]) return override[key];
  return DESCRIPTIONS[key] || "";
}

if (typeof module !== "undefined") {
  module.exports = {
    formatLabel: formatLabel,
    formatValue: formatValue,
    formatDuration: formatDuration,
    isBooleanParam: isBooleanParam,
    coerceSelectValue: coerceSelectValue,
    describe: describe
  };
}
