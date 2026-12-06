/* A static shell for Godot's single-threaded Web runtime. A normal Godot
   editor export embeds its own copy of this runtime in the output folder. */
"use strict";

const runtime = "https://godotengine.github.io/godot-demo-projects/2d/platformer/index";
const panel = document.getElementById("loading");
const progress = document.getElementById("progress");
const canvas = document.getElementById("game");
const qa = new URLSearchParams(location.search).get("qa") === "1";
const qaLog = document.getElementById("qa-log");
const messages = [];
let startupFailure = false;
if (qa) {
  qaLog.hidden = false;
  qaLog.textContent = "Agent playthrough · loading";
}
function report(line) {
  if (!qa) return;
  const message = String(line);
  if (/^(Agent playthrough started|PASS|FAIL)/.test(message) || /FAIL (keyboard|touch|gamepad)/.test(message)) {
    messages.push(message);
    qaLog.textContent = messages.join("\n");
    if (message === "PASS all") qaLog.dataset.result = "passed";
    if (/FAIL /.test(message)) qaLog.dataset.result = "failed";
  }
}

function showFailure(message) {
  startupFailure = true;
  panel.hidden = false;
  progress.textContent = message;
}

async function startGame() {
  const script = document.createElement("script");
  script.src = runtime + ".js";
  script.crossOrigin = "anonymous";
  const loaded = new Promise((resolve, reject) => {
    script.onload = resolve;
    script.onerror = () => reject(new Error("The Godot engine download could not start."));
  });
  document.head.appendChild(script);
  await loaded;
  const required = Engine.getMissingFeatures({threads: false});
  // Headless QA still exercises GDScript, 2D physics and the input event system.
  // Normal player sessions always request a graphical runtime.
  const headless = qa && required.some(feature => /webgl/i.test(feature));
  const missing = headless ? required.filter(feature => !/webgl/i.test(feature)) : required;
  if (missing.length) {
    throw new Error("This browser needs " + missing.join(", ") + " to run Godot.");
  }
  const engine = new Engine({
    executable: runtime,
    mainPack: "school.zip",
    canvas,
    canvasResizePolicy: 2,
    focusCanvas: true,
    args: qa ? [...(headless ? ["--headless", "--audio-driver", "Dummy"] : []), "--", "--agent-qa"] : [],
    onPrint(line) {
      console.log(line);
      report(line);
    },
    gdextensionLibs: [],
    onProgress(received, total) {
      if (!startupFailure && total > 0) {
        progress.textContent = "Loading Godot · " + Math.round(100 * received / total) + "%";
      }
    },
    onPrintError(line) {
      console.error(line);
      report(line);
      if (/SCRIPT ERROR|Failed to load main scene|Couldn't load project data|Failed to load script/i.test(line)) {
        showFailure("The Godot project could not start. Use the lightweight edition below.");
      }
    },
    onExit(code) {
      if (code !== 0) {
        report("FAIL Godot runtime exited with code " + code);
        showFailure("The Godot runtime stopped (" + code + ").");
      }
    }
  });
  await engine.startGame();
  if (!startupFailure) {
    panel.hidden = true;
    canvas.focus();
  }
}

startGame().catch(error => {
  console.error(error);
  showFailure(error.message || "The Godot runtime could not load.");
});
