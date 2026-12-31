// A step is one quarter note. The initial context is part of the rendered piece.
const bpm = 128
const intro = 32
const steps = 3 * bpm - intro
const series = (at: (i: number) => number) =>
  Array.from({ length: steps }, (_, i) => Number(at(i).toFixed(2)))

function opening(i: number) {
  const beat = i % 8
  const change = Math.floor(i / 8)
  const bass = [38, 41, 43, 36][change]!
  const pad = [57, 60, 58, 55][change]!
  const pulse = [62, 69, 65, 64, 62, 69, 65, 60][beat]!
  const lead = [74, 74, 77, 76, 76, 72, 69, 69][beat]!
  // MIDI, level, brightness, noise, harmonicity, attack, decay, release, CR, density, tie
  return [
    [[bass + [0, 0, 12, 0, 0, 7, 0, 12][beat]!], beat % 4 ? .55 : .8, .3, 0, 1, 0, .2, .3, 0, .25, 0],
    [[pad], .35, .3, .1, .9, .3, .6, .9, 0, .25, beat ? 1 : 0],
    [[pulse], beat % 2 ? .55 : .3, .7, .1, .8, 0, .1, .2, 0, .25, 0],
    [[lead + [0, 0, 0, 2][change]!], i < 8 ? .12 : .55, .5, 0, 1, .1, .3, .6, 0, .25, [1, 4, 7].includes(beat) ? 1 : 0],
  ]
}

export function nightDrivePreset() {
  // Piecewise linear automation in absolute bars. Surprise peaks at transitions,
  // then settles while the new material is still complex.
  const form = [
    // bar, energy, complexity, surprise
    [8, .32, .23, .02], [23, .55, .37, .13], [24, .76, .48, .42],
    [32, .82, .5, .16], [39, .85, .55, .2], [40, .22, .28, .34],
    [48, .13, .2, .04], [55, .42, .34, .12], [63, .83, .6, .55],
    [64, 1, .65, .26], [76, .95, .59, .14], [80, .75, .46, .32],
    [88, .43, .31, .08], [94, .18, .22, .02], [96, 0, .18, 0],
  ] as const
  const curve = (column: 1 | 2 | 3) => series(i => {
    const bar = (intro + i) / 4
    const right = form.findIndex(point => point[0] > bar)
    const a = form[right - 1]!
    const b = form[right]!
    return a[column] + (b[column] - a[column]) * (bar - a[0]) / (b[0] - a[0])
  })
  const energy = curve(1)
  const complexity = curve(2)
  const surprise = curve(3)
  const levels = (low: number, high: number) => series(i => low + (high - low) * energy[i]!)
  const grid = (value: number) => Math.round(value * 10) / 10
  const targets: Record<string, number[]> = {}
  const profiles: Record<string, Record<string, number[]>> = {}
  for (const [key, scale] of [['area', 1], ['vol', .8], ['brightness', .6], ['tie', .5]] as const) {
    const area = key === 'area'
    targets[area ? 'area_global' : key + '_global_complexity_target'] = series(i => complexity[i]! * scale)
    targets[area ? 'area_center' : key + '_stream_complexity_center'] = series(i => complexity[i]! * scale * .85)
    targets[area ? 'area_spread' : key + '_stream_complexity_span'] = levels(.04, .14)
    targets[area ? 'area_conc' : key + '_concordance'] = levels(.2, -.15)
    profiles[key] = {
      global: series(i => surprise[i]! * scale),
      center: series(i => surprise[i]! * scale * .85),
      span: series(i => surprise[i]! * scale * .4),
    }
  }
  // Keep the four envelopes distinct and each part monophonic.
  const timbre = { accept_params: false, fixed_value_source: 'initial_context_last_step' }
  return {
    initial_context: Array.from({ length: intro }, (_, i) => opening(i)),
    initial_context_bpm: Array(intro).fill(bpm),
    stream_counts: series(() => 4),
    voice_stream_counts: series(() => 0),
    future_bpm: series(() => bpm),
    merge_threshold_ratio: .02,
    dimension_policy: {
      chord_range: { accept_params: false, fixed_value: 0 },
      density: { accept_params: false, fixed_value: .2 },
      noise: timbre, harmonicity: timbre, attack: timbre, decay_sustain: timbre, release: timbre,
      area: true, vol: true, brightness: true,
    },
    recency_center: series(() => .75),
    recency_spread: series(() => .1),
    stream_strength_target: levels(.6, .35),
    stream_strength_spread: series(() => .18),
    note_register_freedom: levels(.02, .16),
    dissonance_target: levels(.08, .33),
    vol_value_target: series(i => grid((.2 + .5 * energy[i]!) * [1, .65, .85, .7][i % 4]! * Math.min(1, (steps - i - 1) / 12))),
    vol_value_radius: series(i => i >= steps - 4 ? 0 : .1),
    brightness_value_target: series(i => grid(.2 + .5 * energy[i]!)),
    brightness_value_radius: series(() => .2),
    tie_value_target: series(i => energy[i]! < .3 ? 1 : .5),
    tie_value_radius: series(() => .5),
    ...targets,
    profiles,
  }
}
