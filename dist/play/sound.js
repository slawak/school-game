'use strict';

const chipCues = ['select','door','jump','throw','hit','hurt','checkpoint','attack','clear','final'];

class ChipSound {
  constructor() {
    this.buffers = new Map();
    this.context = null;
    this.music = null;
    this.track = null;
    this.revision = 0;
    this.enabled = false;
    this.quiet = false;
  }

  update(enabled, track, quiet) {
    this.enabled = enabled;
    this.quiet = quiet;
    const next = enabled ? track : null;
    if (this.bus) this.bus.gain.setTargetAtTime(enabled && !quiet ? 1 : 0, this.context.currentTime, .02);
    if (next !== this.track) {
      this.track = next;
      this.changeMusic();
    }
  }

  unlock() {
    if (!this.enabled) return;
    try {
      if (!this.context) {
        const Context = window.AudioContext || window.webkitAudioContext;
        if (!Context) return;
        this.context = new Context();
        this.bus = this.context.createGain();
        this.bus.gain.value = this.quiet ? 0 : 1;
        this.bus.connect(this.context.destination);
        this.changeMusic();
        for (const cue of chipCues) this.buffer(cue);
      }
      if (this.context.state !== 'running') this.context.resume().catch(() => {});
    } catch { /* Gameplay stays available if the browser blocks audio. */ }
  }

  buffer(name) {
    if (!this.buffers.has(name)) {
      this.buffers.set(name, fetch(`audio/${name}.ogg`)
        .then(response => {
          if (!response.ok) throw Error(`Missing sound ${name}`);
          return response.arrayBuffer();
        })
        .then(bytes => this.context.decodeAudioData(bytes))
        .catch(() => { this.buffers.delete(name); return null; }));
    }
    return this.buffers.get(name);
  }

  changeMusic() {
    const revision = ++this.revision;
    if (this.music) {
      const { source, gain } = this.music;
      gain.gain.setTargetAtTime(0, this.context.currentTime, .027);
      source.stop(this.context.currentTime + .16);
      this.music = null;
    }
    if (!this.track || !this.context) return;
    this.buffer(this.track).then(buffer => {
      if (!buffer || this.revision !== revision) return;
      const { source, gain } = this.voice(buffer, 0);
      this.music = { source, gain };
      source.loop = true;
      source.start();
      gain.gain.setTargetAtTime(.42, this.context.currentTime, .065);
    });
  }

  voice(buffer, volume) {
    const source = this.context.createBufferSource(), gain = this.context.createGain();
    source.buffer = buffer;
    gain.gain.value = volume;
    source.connect(gain);
    gain.connect(this.bus);
    source.onended = () => { source.disconnect(); gain.disconnect(); };
    return { source, gain };
  }

  play(name) {
    if (!this.enabled || this.quiet || !this.context) return;
    const issued = this.context.currentTime;
    this.buffer(name).then(buffer => {
      if (buffer && this.enabled && !this.quiet && this.context.currentTime - issued < .18)
        this.voice(buffer, .65).source.start();
    });
  }
}
