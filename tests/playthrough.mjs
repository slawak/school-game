// Run from any directory with Node 18 or newer: node tests/playthrough.mjs
import assert from 'node:assert/strict';
import { gameFixture } from './browser-fixture.mjs';

const bindings = {
  left: ['ArrowLeft','ArrowLeft',14],
  right: ['ArrowRight','ArrowRight',15],
  up: ['ArrowUp','ArrowUp',12],
  down: ['ArrowDown','ArrowDown',13],
  jump: ['Space',' ',0],
  act: ['KeyE','e',2],
};

class Player {
  constructor(game, kind) {
    this.game = game;
    this.kind = kind;
    this.held = new Set();
    if (kind === 'gamepad') this.pad = game.connectPad();
  }

  update(actions = []) {
    const next = new Set(actions);
    for (const [action, [code, key, button]] of Object.entries(bindings)) {
      const down = next.has(action);
      if (down === this.held.has(action)) continue;
      if (this.kind === 'keyboard') {
        this.game.key(down ? 'keydown' : 'keyup', code, key);
      } else if (this.kind === 'touch') {
        this.game.pointer(down ? 'pointerdown' : 'pointerup', action, button + 101);
      } else {
        this.pad.buttons[button] = { pressed:down, touched:down, value:Number(down) };
      }
    }
    this.held = next;
  }

  step(actions = [], frames = 1) {
    this.update(actions);
    this.game.frames(frames);
    return this.game.snapshot();
  }
}

function takeUntil(player, predicate, decide, limit, label) {
  let s = player.game.snapshot();
  for (let frame=0; frame<limit; frame++) {
    if (predicate(s)) return s;
    s = player.step(decide(s, frame));
  }
  throw Error(label + ' timed out: ' + JSON.stringify(s));
}

function goToDoor(player, room) {
  const doorX = player.game.snapshot().doors[room];
  takeUntil(player, s => Math.abs(s.x - doorX) < 10, s => [s.x < doorX ? 'right' : 'left'], 600, 'Walk to door');
  player.step([], 2);
  player.step(['act'], 2);
  const state = player.step([], 2);
  assert.equal(state.room, room);
  assert.equal(state.mode, 'level');
}

function jumpCheck(player) {
  const start = player.game.snapshot();
  const rising = player.step(['right','jump'], 7);
  assert.ok(rising.x > start.x, 'Move right while jumping');
  assert.ok(rising.y < start.y, 'Jump lifted student');
  const released = player.step(['right'], 7);
  assert.ok(released.x > rising.x, 'Releasing jump preserves right');
  player.step([], 55);
}

function clearRoom(player, room) {
  goToDoor(player, room);
  jumpCheck(player);
  if (room === 0) {
    const respawn = takeUntil(player,
      s => s.events.some(e => e.type === 'hurt' && e.detail === 'fall'),
      () => ['right'], 400, 'Fall into first gap');
    assert.ok(Math.abs(respawn.x - respawn.checkpoint) < 8, 'Falling returns to the checkpoint');
    player.step([], 30);
  }
  let launch = 0;
  let previousX = -1;
  let attempts = 0;
  const arrived = takeUntil(player, s => s.mode === 'boss', (s) => {
    if (previousX - s.x > 80) attempts++;
    previousX = s.x;
    const wantsJump = [[520,605],[915,1005]].some(([left]) => s.x >= left-65 && s.x < left-30);
    if (wantsJump && !launch) launch = 20;
    const actions = launch > 0 ? ['right','jump'] : ['right'];
    if (launch) launch--;
    return actions;
  }, 2700, 'Reach teacher');
  assert.ok(arrived.bossHp > 0);
  const encountered = new Set();
  const bossStart = arrived.simTime;
  const finished = takeUntil(player, s => ['clear','complete','hall'].includes(s.mode), (s, frame) => {
    for (const event of s.events) {
      if (event.type === 'attack' && event.t >= bossStart-0.01) encountered.add(event.detail);
    }
    const actions = [];
    if (s.x < 1410) actions.push('right');
    if (frame > 190 && frame % 12 < 8) actions.push('act');
    return actions;
  }, 2200, 'Defeat teacher');
  const names = [['Equation volley','Parabola arc'],['Staff wave','Downbeat'],['Flying folio','Bookmark rain']][room];
  for (const name of names) assert.ok(encountered.has(name), 'Teacher fired ' + name);
  assert.ok(finished.stamps[room], 'Victory records subject stamp');
  console.log(player.kind, 'room', room+1, 'state', finished.mode, 'course respawns', attempts, 'attacks', [...encountered].join(','));
  player.step([], 2);
  return finished;
}

function returnToHall(player) {
  const state = player.game.snapshot();
  if (state.mode === 'clear' || state.mode === 'complete') {
    player.step(['act'], 2);
    player.step([], 4);
  }
  assert.equal(player.game.snapshot().mode, 'hall');
}

function run(inputs) {
  const store = new Map();
  const game = gameFixture(store);
  game.frames(2);
  assert.equal(game.snapshot().mode, 'hall');
  game.key('keydown','KeyP','p');
  game.frames(2);
  assert.equal(game.snapshot().paused, true);
  const x = game.snapshot().x;
  game.key('keydown','ArrowRight','ArrowRight');
  game.frames(10);
  assert.equal(game.snapshot().x, x, 'Pause freezes movement');
  game.key('keyup','ArrowRight','ArrowRight');
  game.key('keyup','KeyP','p');
  game.frames(2);
  game.elements.get('resume').onclick();
  assert.equal(game.snapshot().paused, false);
  game.win.emit('pointerdown', {pointerType:'touch'});
  game.pointer('pointerdown','left',9);
  game.frames(4);
  game.pointer('pointercancel','left',9);
  game.frames(2);
  assert.equal(game.snapshot().controls.left, false, 'OS-cancelled touch releases the control');
  game.elements.get('pause').onclick();
  game.elements.get('sound').onclick();
  game.elements.get('resume').onclick();
  assert.equal(game.snapshot().sound, false);
  for (const [room, kind] of inputs.entries()) {
    const player = new Player(game, kind);
    if (player.pad) {
      const start = game.snapshot().x;
      player.pad.axes[0] = 0.1;
      game.frames(3);
      assert.equal(game.snapshot().x, start, 'Stick dead zone');
      player.pad.axes[0] = 0.8;
      game.frames(3);
      assert.ok(game.snapshot().x > start, 'Analog stick movement');
      player.pad.axes[0] = 0;
    }
    clearRoom(player, room);
    returnToHall(player);
  }
  const reloaded = gameFixture(store);
  reloaded.frames(2);
  assert.deepEqual(reloaded.snapshot().stamps, [true,true,true]);
  assert.equal(reloaded.snapshot().sound, false, 'Muted preference survived reload');
  console.log('PASS three classrooms, three input paths and persistent progress');
}

function testTouchVisibility() {
  const store = new Map(), game = gameFixture(store);
  const hidden = () => game.elements.get('direction-pad').hidden;
  const options = game.elements.get('pause-options');
  const touchSetting = game.elements.get('touch-controls');
  assert.equal(hidden(), true, 'Touch controls are hidden before any touch');
  assert.equal(options.hidden, true, 'Sound and touch settings are only in Pause');
  game.elements.get('pause').onclick();
  assert.equal(touchSetting.textContent, 'Touch controls: Auto', 'Pause describes the waiting state');
  touchSetting.onclick();
  assert.equal(touchSetting.textContent, 'Touch controls: Off');
  touchSetting.onclick();
  assert.equal(touchSetting.textContent, 'Touch controls: Auto', 'Re-enabling before touching still waits');
  game.elements.get('resume').onclick();
  game.win.emit('pointerdown', {pointerType:'mouse'});
  game.key('keydown','ArrowRight','ArrowRight');
  game.frames(2);
  game.key('keyup','ArrowRight','ArrowRight');
  const pad=game.connectPad();
  pad.axes[0]=-.8;
  game.frames(2);
  assert.equal(hidden(), true, 'Mouse, keyboard and gamepad do not reveal touch controls');
  game.win.emit('pointerdown', {pointerType:'touch'});
  assert.equal(hidden(), false, 'The first touch reveals the controls');
  game.frames(2);
  assert.equal(game.snapshot().inputType, 'Gamepad');
  assert.equal(hidden(), false, 'Switching back to the gamepad leaves touch controls visible');

  game.elements.get('pause').onclick();
  assert.equal(options.hidden, false);
  assert.equal(touchSetting.textContent, 'Touch controls: On', 'Pause reflects that touch has been detected');
  touchSetting.onclick();
  assert.equal(hidden(), true);
  assert.equal(touchSetting.textContent, 'Touch controls: Off');
  game.win.emit('pointerdown', {pointerType:'touch'});
  assert.equal(hidden(), true, 'An explicit Off stays off on later touches');
  const reloaded = gameFixture(store);
  reloaded.win.emit('pointerdown', {pointerType:'touch'});
  assert.equal(reloaded.elements.get('direction-pad').hidden, true, 'Touch Off survived a reload');
  touchSetting.onclick();
  game.elements.get('resume').onclick();
  assert.equal(hidden(), false, 'Re-enabling restores controls after touch has been detected');
  assert.equal(gameFixture(store).elements.get('direction-pad').hidden, true, 'A fresh session waits for its own first touch');
  console.log('PASS touch visibility, mixed input, pause options, and preferences');
}
testTouchVisibility();

async function testPauseGamepadAndFullscreen() {
  const game=gameFixture(), pad=game.connectPad();
  const app=game.elements.get('app'), fullscreen=game.elements.get('fullscreen');
  const status=game.elements.get('fullscreen-status');
  game.doc.fullscreenEnabled=true;
  app.requestFullscreen=async()=>{
    game.doc.fullscreenElement=app;
    game.doc.emit('fullscreenchange');
  };
  game.doc.exitFullscreen=async()=>{
    game.doc.fullscreenElement=null;
    game.doc.emit('fullscreenchange');
  };
  function press(button) {
    pad.buttons[button].pressed=true;
    game.frames(2);
    pad.buttons[button].pressed=false;
    game.frames(2);
  }
  press(9); // Start
  assert.equal(game.snapshot().paused,true);
  press(13); press(0); // Down, A
  assert.equal(game.snapshot().sound,false);
  press(13); press(0);
  assert.equal(game.snapshot().touchEnabled,false);
  press(13); press(0);
  assert.match(status.textContent,/press F/i,'Browser fullscreen asks for an allowed gesture');
  await fullscreen.onclick();
  assert.equal(game.doc.fullscreenElement,app,'Fullscreen includes the pause menu and touch controls');
  assert.equal(fullscreen.textContent,'Exit fullscreen');
  press(0);
  assert.equal(game.doc.fullscreenElement,null,'Gamepad can exit browser fullscreen');
  game.key('keydown','KeyF','f');
  assert.equal(game.doc.fullscreenElement,app,'Keyboard shortcut enters fullscreen directly');
  press(13); press(0);
  assert.equal(game.snapshot().paused,false,'Down wraps to Resume');
  console.log('PASS gamepad pause navigation and browser fullscreen controls');
}
await testPauseGamepadAndFullscreen();

// Tap the visibly labeled Math door in landscape, portrait and desktop framing.
for (const [width, height, clientX, clientY] of [[844,285,313,96],[390,600,210,200],[960,540,275,194]]) {
  const panel = gameFixture(new Map(), {width,height});
  panel.frames(4);
  const fields = {pointerType:'touch',pointerId:6,clientX,clientY};
  panel.elements.get('screen').emit('pointerdown', fields);
  panel.win.emit('pointerdown', fields);
  assert.equal(panel.snapshot().mode, 'level', 'Tap classroom door at ' + width + '×' + height);
  assert.equal(panel.snapshot().room, 0);
}
console.log('PASS direct door tap at three stage sizes');
const profiles = ['keyboard','touch','gamepad'];
const count = process.argv.includes('--matrix') ? profiles.length : 1;
for (let offset=0; offset<count; offset++) {
  run(profiles.slice(offset).concat(profiles.slice(0,offset)));
}

