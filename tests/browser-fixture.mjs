// Minimal browser surface for repeatable input-only playthroughs under Node.
// Rendering and browser layout are intentionally outside this fixture.
import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const gameDirectory = fileURLToPath(new URL('../dist/play/', import.meta.url));

class Surface {
  constructor() {
    this.listeners = new Map();
    this.classList = {
      add() {}, remove() {}, toggle() {},
    };
    this.dataset = {};
    this.style = {};
    this.hidden = false;
  }

  addEventListener(type, handler) {
    if (!this.listeners.has(type)) this.listeners.set(type, []);
    this.listeners.get(type).push(handler);
  }

  emit(type, fields = {}) {
    const event = { type, target: this, currentTarget: this, preventDefault() {}, ...fields };
    for (const callback of this.listeners.get(type) ?? []) callback.call(this, event);
    return event;
  }

  setAttribute(name, value) { this[name] = String(value); }
  setPointerCapture() {}
  releasePointerCapture() {}
  hasPointerCapture() { return true; }
  focus() {}
}

const blankDrawing = new Proxy({}, {
  get(target, prop) {
    if (prop in target) return target[prop];
    if (prop === 'measureText') return value => ({ width: String(value).length * 7 });
    if (prop === 'createLinearGradient' || prop === 'createRadialGradient') {
      return () => ({ addColorStop() {} });
    }
    return () => {};
  },
});

export function gameFixture(storage = new Map(), viewport = {width:960, height:540}, overrides = {}) {
  const html = fs.readFileSync(path.join(gameDirectory, 'index.html'), 'utf8');
  const elements = new Map();
  const buttons = new Map();
  for (const tag of html.matchAll(/<[a-zA-Z][^>]*>/g)) {
    const id = tag[0].match(/\bid="([^"]+)"/)?.[1];
    const action = tag[0].match(/\bdata-act="([^"]+)"/)?.[1];
    if (!id && !action) continue;
    const element = new Surface();
    if (id) { element.id = id; elements.set(id, element); }
    if (action) { element.dataset.act = action; buttons.set(action, element); }
  }

  class PngImage {
    set src(relative) {
      const png = fs.readFileSync(path.join(gameDirectory, relative));
      if (png.toString('ascii', 1, 4) !== 'PNG') throw Error('Expected PNG: ' + relative);
      this.naturalWidth = png.readUInt32BE(16);
      this.naturalHeight = png.readUInt32BE(20);
      this.complete = true;
    }
  }
  const screen = elements.get('screen');
  screen.getBoundingClientRect = () => ({...viewport,left:0,top:0});
  Object.assign(screen, { width: 960, height: 540, getContext: () => blankDrawing });
  const doc = new Surface();
  Object.assign(doc, {
    getElementById: name => elements.get(name),
    querySelector: selector => elements.get(selector.replace(/^#/, '')),
    querySelectorAll: selector => selector.includes('data-act') ? [...buttons.values()] : [],
  });

  const win = new Surface();
  const pending = [];
  let now = 0;
  let pad = null;
  const localStorage = {
    getItem: key => storage.get(key) ?? null,
    setItem: (key, value) => storage.set(key, String(value)),
    removeItem: key => storage.delete(key),
  };
  Object.assign(win, {
    window: win, document: doc, navigator: { getGamepads: () => pad ? [pad] : [] },
    performance: { now: () => now }, localStorage, console, Image:PngImage,
    requestAnimationFrame: callback => pending.push(callback),
    setTimeout, clearTimeout, devicePixelRatio: 1, innerWidth: viewport.width, innerHeight: viewport.height,
    ...overrides,
  });
  const context = vm.createContext(win);
  for (const tag of html.matchAll(/<script src="([^"]+)"/g)) {
    const name = tag[1];
    vm.runInContext(fs.readFileSync(path.join(gameDirectory, name), 'utf8'), context, { filename: name });
  }

  return {
    storage, elements, buttons, win, doc,
    snapshot: () => structuredClone(win.classroomSnapshot()),
    connectPad() {
      pad = {
        index: 0, id: 'Agent standard gamepad', connected: true, mapping: 'standard',
        axes: [0, 0, 0, 0],
        buttons: Array.from({length: 17}, () => ({pressed:false, touched:false, value:0})),
      };
      win.emit('gamepadconnected', { gamepad: pad });
      return pad;
    },
    frames(count) {
      for (let index = 0; index < count; index++) {
        now += 1000 / 60;
        const batch = pending.splice(0);
        if (!batch.length) throw Error('Game stopped scheduling animation frames');
        for (const callback of batch) callback(now);
      }
    },
    key(type, code, key) {
      const fields = { code, key, repeat: false };
      win.emit(type, fields);
      doc.emit(type, fields);
    },
    pointer(type, action, id) {
      const fields = { pointerId:id, pointerType:'touch', button:0, buttons:type === 'pointerdown' ? 1 : 0 };
      const target = buttons.get(action);
      if (!target) throw Error('Missing touch button: ' + action);
      target.emit(type, fields);
      win.emit(type, { ...fields, target });
    },
  };
}
