import assert from 'node:assert/strict';
import fs from 'node:fs';
import { setImmediate } from 'node:timers/promises';
import { gameFixture } from './browser-fixture.mjs';

const ROOT = new URL('../', import.meta.url);
const read = file => fs.readFileSync(new URL(file, ROOT));
const tracks = ['hall', 'math', 'music', 'literature'];
const effects = ['select', 'door', 'jump', 'throw', 'hit', 'hurt', 'checkpoint', 'attack', 'clear', 'final'];
for (const name of [...tracks, ...effects]) {
  const native = read(`game/audio/${name}.ogg`);
  assert.equal(native.toString('ascii', 0, 4), 'OggS', `${name} is Vorbis audio`);
  assert.ok(native.equals(read(`dist/play/audio/${name}.ogg`)), `${name} is identical in both editions`);
}
for (const [names, size] of [[tracks, [1920, 1080]], [['student', ...tracks.slice(1).map(s => `${s}_teacher`)], [384, 160]]]) {
  for (const name of names) {
    const native = read(`game/art/${name}.png`);
    assert.deepEqual([native.readUInt32BE(16), native.readUInt32BE(20)], size, `${name} is rendered in HD`);
    assert.ok(native.equals(read(`dist/play/art/${name}.png`)), `${name} is identical in both editions`);
  }
}
console.log('PASS shared HD artwork and original audio files');

const starts = [], stops = [], requests = [], busLevels = [];
class AudioContext {
  currentTime = 0;
  state = 'running';
  destination = {};
  decodeAudioData(bytes) { return Promise.resolve(new TextDecoder().decode(bytes)); }
  createGain() {
    return {gain: {value: 1, setTargetAtTime: value => busLevels.push(value)}, connect() {}, disconnect() {}};
  }
  createBufferSource() {
    return {connect() {}, disconnect() {},
      start() { starts.push([this.buffer, !!this.loop]); },
      stop() { stops.push(this.buffer); }};
  }
}
const overrides = { AudioContext, fetch: async url => {
  requests.push(url);
  return {ok: true, arrayBuffer: async () => new TextEncoder().encode(url).buffer};
} };
const storage = new Map(), game = gameFixture(storage, undefined, overrides);
game.frames(2);
assert.equal(game.snapshot().sound, true, 'Sound defaults to on');
assert.deepEqual(requests, [], 'The browser still waits for the first input gesture');
game.win.emit('pointerdown', {pointerType:'mouse'});
await setImmediate();
assert.ok(starts.some(([name, loop]) => name === 'audio/hall.ogg' && loop));

game.key('keydown', 'Enter', 'Enter');
game.frames(3);
game.key('keyup', 'Enter', 'Enter');
await setImmediate();
assert.equal(game.snapshot().mode, 'level');
assert.ok(stops.includes('audio/hall.ogg'));
assert.ok(starts.some(([name, loop]) => name === 'audio/math.ogg' && loop));
assert.ok(starts.some(([name]) => name === 'audio/door.ogg'));

game.key('keydown', 'Space', ' ');
game.frames(3);
game.key('keyup', 'Space', ' ');
await setImmediate();
assert.ok(starts.some(([name]) => name === 'audio/jump.ogg'));
game.elements.get('pause').onclick();
assert.equal(busLevels.at(-1), 0, 'pause silences audio');
game.elements.get('resume').onclick();
assert.equal(busLevels.at(-1), 1, 'resume restores audio');

const reloaded = gameFixture(storage, undefined, overrides);
const requestsBeforeGesture = requests.length;
reloaded.frames(3);
assert.equal(reloaded.snapshot().sound, true);
assert.equal(requests.length, requestsBeforeGesture, 'the saved sound preference still waits for a browser gesture');
reloaded.key('keydown', 'KeyA', 'a');
await setImmediate();
assert.ok(requests.length > requestsBeforeGesture, 'keyboard input unlocks the soundtrack');
reloaded.key('keydown', 'KeyM', 'm');
assert.equal(reloaded.snapshot().sound, false);
const muted = gameFixture(storage, undefined, overrides);
const requestsWhenMuted = requests.length;
muted.win.emit('pointerdown', {pointerType:'touch'});
await setImmediate();
assert.equal(muted.snapshot().sound, false, 'An explicitly saved Off overrides the default');
assert.equal(requests.length, requestsWhenMuted, 'A browser gesture does not unmute the game');
muted.elements.get('pause').onclick();
muted.elements.get('sound').onclick();
muted.elements.get('resume').onclick();
await setImmediate();
assert.equal(muted.snapshot().sound, true, 'Sound can be restored in Pause');
console.log('PASS default-on audio, gesture unlock, track transitions, cues, pause and preference');
