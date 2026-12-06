'use strict';
// World-space coordinates use the student's feet. Input adapters share named actions.
const rooms=[
 {name:'Mathematics',short:'Math',teacher:'Professor Delta',icon:'Σ',ink:'#be603e',light:'#f5c181',board:'#305b4b',attacks:['Equation volley','Parabola arc']},
 {name:'Music',short:'Music',teacher:'Maestra Reed',icon:'♫',ink:'#397e74',light:'#a1d6b7',board:'#364e5e',attacks:['Staff wave','Downbeat']},
 {name:'Literature',short:'Literature',teacher:'Ms. Quill',icon:'Aa',ink:'#87516c',light:'#e6b6bd',board:'#4c4857',attacks:['Flying folio','Bookmark rain']}
];
const doors=[95,310,525], pits=[[520,605],[915,1005]], floorY=405;
const keys=new Set(), held=new Map(), quickTaps=new Set(), prior={}, nowActions={}, events=[];
let state={mode:'hall',room:0,x:95,y:60,vx:0,vy:0,grounded:true,facing:1,hp:4,bossHp:6,
  bossX:1700,bossY:floorY,checkpoint:50,camera:0,attack:'',attackClock:0,cycle:0,
  hurt:0,shoot:0,jumpBuffer:0,coyote:0,t:0,walk:0,simTime:0,paused:false,stamps:[false,false,false],
  missiles:[],planes:[],sparks:[],sound:true,touchSeen:false,touchEnabled:true,flash:0,inputType:'Keyboard',lastDoor:0};
const screenEl=document.getElementById('screen'), actionButton=document.getElementById('action');
const app=document.getElementById('app'), fullscreenButton=document.getElementById('fullscreen');
const fullscreenStatus=document.getElementById('fullscreen-status');
const pauseButtons=['resume','sound','touch-controls','fullscreen'].map(id=>document.getElementById(id));
let pauseSelection=0;
const chiptune=new ChipSound();
try{const data=JSON.parse(localStorage.getItem('after-class.v1')||'{}');
 if(Array.isArray(data.stamps)&&data.stamps.length===3)state.stamps=data.stamps.map(v=>v===true);
 if(typeof data.sound==='boolean')state.sound=data.sound;
 if(typeof data.touchControls==='boolean')state.touchEnabled=data.touchControls;
}catch{}
function save(){try{localStorage.setItem('after-class.v1',JSON.stringify({stamps:state.stamps,sound:state.sound,touchControls:state.touchEnabled}));}catch{}}
function record(type,detail=''){events.push({type,detail,t:+state.simTime.toFixed(2)});if(events.length>80)events.shift();}
function updateSound(){const track=state.mode==='hall'?'hall':['level','boss'].includes(state.mode)?rooms[state.room].short.toLowerCase():null;
 chiptune.update(state.sound,track,state.paused||!!document.hidden);}
function toggleSound(){state.sound=!state.sound;save();refresh();if(state.sound){chiptune.unlock();chiptune.play('select');}}
function touchControlsVisible(){return state.touchSeen&&state.touchEnabled;}
function toggleTouchControls(){state.touchEnabled=!state.touchEnabled;releaseAll();save();refresh();}
function showFullscreenStatus(message=''){
 fullscreenStatus.textContent=message;
 fullscreenStatus.hidden=!message;
}
function syncFullscreen(){
 const active=document.fullscreenElement===app;
 fullscreenButton.textContent=active?'Exit fullscreen':'Fullscreen';
 fullscreenButton.setAttribute('aria-pressed',String(active));
 showFullscreenStatus();
}
async function toggleFullscreen(byGesture){
 try{
  if(document.fullscreenElement===app)await document.exitFullscreen();
  else if(!document.fullscreenEnabled||!app.requestFullscreen)showFullscreenStatus('Fullscreen is unavailable in this browser.');
  else if(!byGesture)showFullscreenStatus('Click, tap, or press F for fullscreen.');
  else await app.requestFullscreen();
 }catch{showFullscreenStatus('The browser did not allow fullscreen.');}
}
function selectPause(index,focus=false){
 pauseSelection=(index+pauseButtons.length)%pauseButtons.length;
 pauseButtons.forEach((button,i)=>{button.dataset.selected=String(state.paused&&i===pauseSelection);});
 if(focus)pauseButtons[pauseSelection].focus({preventScroll:true});
}
function nearestDoor(){let best=0;for(let i=1;i<doors.length;i++)if(Math.abs(state.x-doors[i])<Math.abs(state.x-doors[best]))best=i;return Math.abs(state.x-doors[best])<82&&state.y>22?best:-1;}
function refresh(){
 let s=state,r=rooms[s.room],d=nearestDoor(),inHall=s.mode==='hall';
 updateSound();
 document.getElementById('where').textContent=inHall?'School corridor':r.name;
 document.getElementById('hint').textContent=inHall?(d>=0?'Enter '+rooms[d].name:'Walk to a classroom door'):(s.mode==='boss'?'Dodge the pattern. Throw paper planes.':'Jump the gaps and reach the teacher.');
 actionButton.textContent=inHall?'Enter':'Throw';document.getElementById('jump').hidden=inHall;
 const showTouch=touchControlsVisible();
 document.getElementById('direction-pad').hidden=!showTouch;
 document.getElementById('touch-actions').hidden=!showTouch;
 document.getElementById('hud-footer').dataset.touchControls=showTouch?'visible':'hidden';
 document.getElementById('sound').textContent=s.sound?'Sound on':'Sound off';
 document.getElementById('sound').setAttribute('aria-pressed',String(s.sound));
 const touchMode=s.touchEnabled?(showTouch?'On':'Auto'):'Off';
 document.getElementById('touch-controls').textContent=`Touch controls: ${touchMode}`;
 document.getElementById('touch-controls').setAttribute('aria-pressed',String(s.touchEnabled));
 document.getElementById('pause-options').hidden=!s.paused;
 let dialog=document.getElementById('dialog'),end=s.mode==='clear'||s.mode==='complete';
 dialog.hidden=!s.paused&&!end;document.getElementById('pause').textContent=s.paused?'Resume':'Pause';
 if(!dialog.hidden){document.getElementById('dialogType').textContent=s.paused?'Recess':(s.mode==='complete'?'School day complete':'Class dismissed');
 document.getElementById('dialogTitle').textContent=s.paused?'Take a breather.':(s.mode==='complete'?'Last bell!':r.name+' passed!');
 document.getElementById('dialogText').textContent=s.paused?'Use ↑ / ↓ or the D-pad to move through options. Press Space or A to select.':s.stamps.filter(Boolean).length+' of 3 class stamps collected. Return to the corridor to choose a classroom.';
 document.getElementById('resume').textContent=s.paused?'Resume':'Back to corridor';}}
function togglePause(){
 if(!['hall','level','boss'].includes(state.mode))return;
 state.paused=!state.paused;
 releaseAll();showFullscreenStatus();refresh();
 selectPause(0,state.paused);
 if(!state.paused)screenEl.focus({preventScroll:true});
}
function leaveRoom(){const s=state; s.mode='hall';s.x=doors[s.room];s.y=60;s.vx=s.vy=0;s.attack='';s.camera=0;s.missiles=[];s.planes=[];s.sparks=[];s.lastDoor=s.room;s.hurt=0;record('hall');refresh();}
function enter(i){if(i<0||i>2)return;Object.assign(state,{mode:'level',room:i,x:65,y:floorY,vx:0,vy:0,grounded:true,facing:1,hp:4,bossHp:6,bossX:1700,bossY:floorY,camera:0,checkpoint:65,attack:'',attackClock:0,cycle:0,hurt:.35,shoot:.3,jumpBuffer:0,coyote:0,missiles:[],planes:[],sparks:[]});record('enter',rooms[i].name);refresh();chiptune.play('door');}
function sparks(x,y,c){for(let i=0;i<8;i++){const a=i*.785;state.sparks.push({x,y,vx:Math.cos(a)*69,vy:Math.sin(a)*66-25,life:.36,c});}}
function hurt(fall){const s=state;if(!fall&&s.hurt>0)return;s.hp--;record('hurt',fall?'fall':'projectile');chiptune.play('hurt');s.hurt=1.45;s.flash=.22;
 if(fall||s.hp<=0){if(s.hp<=0){s.hp=4;if(s.mode==='boss'){s.bossHp=6;s.attackClock=0;s.cycle=0;}record('respawn');}
 s.x=s.checkpoint;s.y=floorY-15;s.vx=s.vy=0;s.grounded=false;s.missiles=[];s.planes=[];}}
function finish(){const s=state;s.stamps[s.room]=true;save();s.mode=s.stamps.every(Boolean)?'complete':'clear';s.missiles=[];s.planes=[];record('clear',rooms[s.room].name);refresh();chiptune.play(s.mode==='complete'?'final':'clear');}
function projectiles(phase){let s=state,r=s.room;const add=(x,y,vx,vy,kind,delay=0)=>s.missiles.push({x,y,vx,vy,kind,time:-delay,base:y});
 if(r===0&&phase===0){for(let i=0;i<3;i++)add(s.bossX-26,floorY-22,-220,0,'equation',i*.26);}
 else if(r===0){add(s.bossX-20,floorY-56,-150,-275,'arc');add(s.bossX-20,floorY-56,-202,-305,'arc',.26);}
 else if(r===1&&phase===0){for(let i=0;i<3;i++)add(s.bossX-25,floorY-49,-205,0,'note',i*.23);}
 else if(r===1){for(let i=0;i<3;i++)add(s.x+45*(i-1),floorY-218,0,235,'beat',i*.25);}
 else if(phase===0){add(s.bossX-24,floorY-28,-178,0,'book');add(s.bossX-24,floorY-77,-238,0,'book',.4);}
 else{for(let i=0;i<5;i++)add(s.x+77*(i-2),floorY-220,0,220,'bookmark',Math.abs(i-2)*.22);}
 record('attack',rooms[r].attacks[phase]);chiptune.play('attack');}
function readInput(){let gp=null;try{gp=Array.from(navigator.getGamepads?.()||[]).find(p=>p&&p.connected!==false);}catch{}
 const axes=gp?.axes||[],btn=(n)=>!!gp?.buttons[n]?.pressed;
 const pad={left:axes[0]<-.28||btn(14),right:axes[0]>.28||btn(15),up:axes[1]<-.28||btn(12),down:axes[1]>.28||btn(13),jump:btn(0),act:btn(2),pause:btn(9),sound:btn(3)};
 const bindings={left:['ArrowLeft','KeyA'],right:['ArrowRight','KeyD'],up:['ArrowUp','KeyW'],down:['ArrowDown','KeyS'],jump:['Space'],act:['KeyX','KeyE','KeyJ','Enter'],pause:['Escape','KeyP'],sound:[]};
 for(const a in bindings){prior[a]=!!nowActions[a];nowActions[a]=!!pad[a]||quickTaps.has(a)||bindings[a].some(k=>keys.has(k)||quickTaps.has(k))||[...held.values()].includes(a);}
 quickTaps.clear();
 if(Object.values(pad).some(Boolean))state.inputType='Gamepad';for(const el of document.querySelectorAll('[data-act]'))el.classList.toggle('active',!!nowActions[el.dataset.act]);}
const pressed=a=>nowActions[a]&&!prior[a];
const ledges=[{x:260,y:350,w:100},{x:705,y:352,w:114},{x:1090,y:350,w:110}];
function moveInCorridor(dt, horizontal, depth) {
  const doorBeforeMove = nearestDoor();
  state.x = Math.max(15, Math.min(595, state.x + horizontal * 195 * dt));
  state.y = Math.max(0, Math.min(109, state.y + depth * 120 * dt));
  if (horizontal || depth) state.walk += dt * 10;
  if (nearestDoor() !== doorBeforeMove) refresh();
  if (pressed('jump') || pressed('act')) enter(nearestDoor());
}

function moveInClassroom(dt, horizontal) {
  const s = state;
  const previousY = s.y;
  const targetSpeed = horizontal * 245;
  const acceleration = 1750 * dt;
  s.vx += Math.max(-acceleration, Math.min(acceleration, targetSpeed - s.vx));
  const arenaLeft = s.mode === 'boss' ? 1260 : 14;
  s.x = Math.max(arenaLeft, Math.min(1840, s.x + s.vx * dt));
  s.walk += Math.abs(s.vx) * dt * 0.043;

  // A brief input buffer and coyote window make near-edge jumps forgiving.
  s.jumpBuffer = pressed('jump') ? 0.12 : Math.max(0, s.jumpBuffer - dt);
  s.coyote = s.grounded ? 0.1 : Math.max(0, s.coyote - dt);
  if (s.jumpBuffer > 0 && s.coyote > 0) {
    s.vy = -520;
    s.grounded = false;
    s.coyote = s.jumpBuffer = 0;
    chiptune.play('jump');
    record('jump');
  }
  if (prior.jump && !nowActions.jump && s.vy < -205) s.vy = -205;
  s.vy += 1380 * dt;
  s.y += s.vy * dt;
  s.grounded = false;

  const surfaces = ledges
    .filter(ledge => s.x > ledge.x - 5 && s.x < ledge.x + ledge.w + 5)
    .map(ledge => ledge.y);
  if (!pits.some(([left, right]) => s.x > left && s.x < right)) surfaces.push(floorY);
  for (const height of surfaces) {
    if (s.vy >= 0 && previousY <= height + 0.1 && s.y >= height) {
      s.y = height;
      s.vy = 0;
      s.grounded = true;
      break;
    }
  }
  if (s.y > 570) hurt(true);
  if (s.mode === 'level' && s.x > 1016 && s.checkpoint < 1000) {
    s.checkpoint = 1020;
    record('checkpoint');
    chiptune.play('checkpoint');
  }
  if (s.mode === 'level' && s.x >= 1340) {
    s.mode = 'boss';
    s.checkpoint = 1340;
    s.hp = 4;
    s.attackClock = 0.2;
    s.cycle = 0;
    record('boss');
    refresh();
  }
  s.camera = Math.max(0, Math.min(945, s.x - 380));
}

function updateCombat(dt) {
  const s = state;
  s.shoot -= dt;
  if (nowActions.act && s.shoot <= 0) {
    s.planes.push({x: s.x + s.facing * 14, y: s.y - 28, vx: s.facing * 520, life: 1.55});
    s.shoot = 0.29;
    chiptune.play('throw');
  }
  if (s.mode === 'boss') {
    s.attackClock -= dt;
    if (s.attackClock <= 0) {
      const phase = s.cycle % 2;
      s.attack = rooms[s.room].attacks[phase];
      projectiles(phase);
      s.cycle++;
      s.attackClock = 2.65;
    }
  }
  for (const plane of s.planes) {
    plane.x += plane.vx * dt;
    plane.life -= dt;
    const hitsTeacher = Math.abs(plane.x - s.bossX) < 25
      && plane.y > s.bossY - 86 && plane.y < s.bossY + 1;
    if (s.mode === 'boss' && hitsTeacher) {
      plane.life = 0;
      s.bossHp--;
      sparks(plane.x, plane.y, '#f9c45e');
      record('hit', s.bossHp);
      if (s.bossHp <= 0) { finish(); return; }
      chiptune.play('hit');
    }
  }
  for (const missile of s.missiles) {
    missile.time += dt;
    if (missile.time < 0) continue;
    missile.x += missile.vx * dt;
    if (missile.kind === 'arc') missile.vy += 335 * dt;
    if (missile.kind === 'note') missile.y = missile.base + 22 * Math.sin(missile.time * 7);
    else missile.y += missile.vy * dt;
    if (Math.abs(missile.x - s.x) < 18 && Math.abs(missile.y - (s.y - 26)) < 26) {
      missile.time = 10;
      hurt(false);
    }
  }
  s.planes = s.planes.filter(plane => plane.life > 0);
  s.missiles = s.missiles.filter(missile => missile.time < 6 && missile.y < floorY + 20);
  for (const spark of s.sparks) {
    spark.x += spark.vx * dt;
    spark.y += spark.vy * dt;
    spark.life -= dt;
  }
  s.sparks = s.sparks.filter(spark => spark.life > 0);
}

function step(dt) {
  readInput();
  if (pressed('pause')) togglePause();
  if (pressed('sound')) toggleSound();
  if (state.paused) {
    const direction=Number(pressed('down'))-Number(pressed('up'));
    if(direction)selectPause(pauseSelection+direction,true);
    if(pressed('jump')){
      const selected=pauseButtons[pauseSelection];
      if(selected===fullscreenButton)toggleFullscreen(false);
      else selected.onclick();
    }
    return;
  }
  if (state.mode === 'clear' || state.mode === 'complete') {
    if (pressed('jump') || pressed('act')) leaveRoom();
    return;
  }
  state.simTime += dt;
  state.t += dt;
  state.hurt = Math.max(0, state.hurt - dt);
  state.flash = Math.max(0, state.flash - dt);
  const horizontal = Number(nowActions.right) - Number(nowActions.left);
  const depth = Number(nowActions.up) - Number(nowActions.down);
  if (horizontal) state.facing = horizontal;
  if (state.mode === 'hall') {
    moveInCorridor(dt, horizontal, depth);
    return;
  }
  moveInClassroom(dt, horizontal);
  updateCombat(dt);
}

function releaseAll(){keys.clear();held.clear();quickTaps.clear();}
function capture(e){if(e.code==='KeyF'&&!e.ctrlKey&&!e.altKey&&!e.metaKey){e.preventDefault();if(!e.repeat)toggleFullscreen(true);return;}if(e.code==='KeyM'&&!e.repeat){toggleSound();return;}if(['ArrowUp','ArrowDown','ArrowRight','ArrowLeft','Space','Enter','Escape','KeyP','KeyW','KeyS','KeyA','KeyD','KeyE','KeyX','KeyJ'].includes(e.code)){if(e.target.tagName==='BUTTON'&&(e.code==='Enter'||e.code==='Space')&&e.target.closest('.tools,#dialog'))return;e.preventDefault();if(e.repeat)return;keys.add(e.code);quickTaps.add(e.code);state.inputType='Keyboard';}}
window.addEventListener('keydown',capture);window.addEventListener('keyup',e=>keys.delete(e.code));window.addEventListener('blur',releaseAll);
for(const gesture of ['keydown','pointerdown','pointerup'])window.addEventListener(gesture,()=>chiptune.unlock(),{capture:true});
// Let a first tap hit the existing canvas layout before revealing the footer controls.
window.addEventListener('pointerdown',e=>{if(e.pointerType==='touch'&&!state.touchSeen){state.touchSeen=true;state.inputType='Touch';refresh();}});
document.addEventListener('visibilitychange',()=>{releaseAll();if(document.hidden&&['level','boss'].includes(state.mode)&&!state.paused)togglePause();updateSound();});
for(const el of document.querySelectorAll('[data-act]')){
 el.addEventListener('pointerdown',e=>{if(!touchControlsVisible())return;e.preventDefault();el.setPointerCapture?.(e.pointerId);held.set(e.pointerId,el.dataset.act);quickTaps.add(el.dataset.act);state.inputType=e.pointerType==='touch'?'Touch':'Pointer';});
 for(const type of ['pointerup','pointercancel','lostpointercapture'])el.addEventListener(type,e=>held.delete(e.pointerId));
 el.addEventListener('contextmenu',e=>e.preventDefault());}
document.getElementById('pause').onclick=togglePause;document.getElementById('resume').onclick=()=>state.paused?togglePause():leaveRoom();document.getElementById('sound').onclick=toggleSound;
document.getElementById('touch-controls').onclick=toggleTouchControls;
fullscreenButton.onclick=()=>toggleFullscreen(true);
document.addEventListener('fullscreenchange',syncFullscreen);
pauseButtons.forEach((button,index)=>button.addEventListener('focus',()=>{if(state.paused)selectPause(index);}));
Object.defineProperty(window,'classroomSnapshot',{value:()=>JSON.parse(JSON.stringify({...state,controls:nowActions,doors,pits,grounds:ledges,events})),writable:false});
syncFullscreen();
refresh();
