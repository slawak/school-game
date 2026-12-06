'use strict';
// Pixel art is shared with the Godot project. Keep the HUD inside the visible
// part of the world when a narrow phone viewport follows the student.
const c=screenEl.getContext('2d',{alpha:false});
const imgs={};
function loadArt(name){const im=new Image();im.src='art/'+name+'.png';imgs[name]=im;}
['hall','math','music','literature','student','math_teacher','music_teacher','literature_teacher'].forEach(loadArt);
function picture(name,...args){const im=imgs[name];if(!im||!im.complete||!im.naturalWidth)return false;c.drawImage(im,...args);return true;}
const ink='#193739',cream='#fff0ce',sun='#ffc568';
function box(x,y,w,h,fill){c.fillStyle=fill;c.fillRect(Math.round(x),Math.round(y),w,h);}
function line(x1,y1,x2,y2,stroke,w=2){c.strokeStyle=stroke;c.lineWidth=w;c.beginPath();c.moveTo(x1,y1);c.lineTo(x2,y2);c.stroke();}
function poly(points,fill){c.fillStyle=fill;c.beginPath();c.moveTo(...points[0]);points.slice(1).forEach(p=>c.lineTo(...p));c.closePath();c.fill();}
function label(t,x,y,size,color=cream,align='left',face='700',family='system-ui'){c.font=face+' '+size+'px '+family;c.textAlign=align;c.fillStyle=color;c.fillText(t,x,y);}
function chip(t,x,y,fg=cream,bg=ink){c.font='bold 14px system-ui';let w=c.measureText(t).width+18;box(x,y,w,24,bg);label(t,x+9,y+17,14,fg);return w;}
function hallPos(x,depth){return [275+(x-95)*190/215-(110-depth)*.44,238+(x-95)*47/215+(110-depth)*.84];}
let view={left:0,top:0,w:960,h:540,scale:1};
function resize(){const s=state,r=screenEl.getBoundingClientRect(),displayW=Math.max(1,r.width),displayH=Math.max(1,r.height);
 let density=Math.min(window.devicePixelRatio||1,2),rw=Math.round(displayW*density),rh=Math.round(displayH*density);
 if(screenEl.width!==rw||screenEl.height!==rh){screenEl.width=rw;screenEl.height=rh;}
 const scale=Math.min(rw/Math.min(960,Math.max(470,540*displayW/displayH)),rh/540),w=rw/scale,h=rh/scale;
 let focus=s.mode==='hall'?hallPos(s.x,s.y)[0]:s.x-s.camera+95;
 const left=w<960?Math.max(0,Math.min(960-w,focus-w*.5)):(960-w)*.5;
 const top=(540-h)*.5;view={left,top,w,h,scale};
 c.setTransform(scale,0,0,scale,-left*scale,-top*scale);c.imageSmoothingEnabled=false;
 box(left-1,top-1,w+2,h+2,'#20343d');}
function person(x,y,teacher=false){const s=state;if(!teacher&&s.hurt>0&&(Math.floor(s.hurt*9)%2))return;
 c.save();c.translate(Math.round(x),Math.round(y));const flip=teacher?-1:s.facing;c.scale(flip,1);
 c.fillStyle='#192e3745';c.beginPath();c.ellipse(0,-1,teacher?25:17,5,0,0,Math.PI*2);c.fill();
 const stepper=teacher?0:Math.round(Math.sin(s.walk)*3),k=teacher?1.4:1;c.scale(k,k);
 const spriteName=teacher?['math','music','literature'][s.room]+'_teacher':'student';
 if(drawPortraitSprite(spriteName,teacher,stepper)){c.restore();return;}
 box(-10,-40,20,19,'#412f34');box(-7,-37,17,14,'#dc9d6f');box(6,-32,7,5,'#e1af87');
 box(-9,-42,18,8,'#50373c');box(-4,-40,14,5,'#593e3c');box(6,-34,2,2,ink);
 box(-10,-23,18,18,teacher?rooms[s.room].ink:'#e9bc62');box(-12,-19,5,10,teacher?'#d8cbad':'#608e8b');
 box(-7,-7,6,6+stepper,ink);box(2,-7,6,6-stepper,ink);box(-8,-2+stepper,9,3,'#49393b');box(2,-2-stepper,10,3,'#49393b');c.restore();}
function drawPortraitSprite(name,teacher,stepper){const img=imgs[name];if(!img||!img.complete||!img.naturalWidth)return false;
 const frame=teacher?0:(stepper===0?0:stepper>0?1:2);
 const targetH=teacher?54:48,tw=Math.round(targetH*.8);
 const width=img.naturalWidth/3,height=img.naturalHeight;
 c.drawImage(img,frame*width,0,width,height,-tw/2,-targetH,tw,targetH);return true;}
function hall(){const s=state;picture('hall',0,0,960,540);
 // Paint a small brass plaque above each door with the current stamp.
 doors.forEach((v,i)=>{const [x,y]=hallPos(v,110);if(s.stamps[i]){box(x+18,y-109,24,20,'#efc16b');label('✓',x+30,y-94,17,ink,'center');}});
 let d=nearestDoor();if(d>=0){const [x,y]=hallPos(doors[d],110),bob=Math.round(Math.sin(s.t*3)*2);
  poly([[x-8,y-115+bob],[x+8,y-115+bob],[x,y-107+bob]],sun);}
 const [px,py]=hallPos(s.x,s.y);person(px,py);
 const compact=view.w<650;let x=view.left+18,y=Math.max(6,view.top+14);
 chip('CAMPUS  /  CORRIDOR',x,y,'#e6dabb','#1a3039');label(s.stamps.filter(Boolean).length+' / 3  STAMPS',view.left+view.w-18,y+17,13,'#ffe5a7','right');
 if(d>=0){const title=rooms[d].name+' classroom';c.font='bold 17px system-ui';const width=c.measureText(title).width+33;
  const ax=Math.min(view.left+view.w-width-10,Math.max(view.left+10,px-width*.5));const ay=Math.min(470,py+21);
  box(ax+2,ay+3,width,30,'#10252a88');box(ax,ay,width,30,'#f5e4bd');box(ax,ay,6,30,rooms[d].ink);
  label(title,ax+17,ay+21,17,'#243b37');}
 // Orientation card stays clear of the playable floor.
 const cy=Math.min(501,view.top+view.h-35);
 if(!compact){label('Choose a classroom',view.left+25,cy,26,'#f3e5c4','left','italic bold','Georgia');label('Walk to a door and press Enter, or tap the door.',view.left+25,cy+21,14,'#c7cdbc','left','500');}}
function walkway(x,w){const s=state,gx=Math.floor(x-s.camera),r=rooms[s.room];box(gx,floorY,w,9,'#fbdf9c');box(gx,floorY+8,w,5,'#7c715d');box(gx,floorY+13,w,128,'#485a57');
 c.save();c.beginPath();c.rect(gx,floorY+13,w,133);c.clip();for(let i=-1;i<Math.ceil(w/40)+1;i++){let px=gx+40*i;line(px,floorY+14,px+23,floorY+146,'#5e6b60');if(i%3===0)box(px+8,floorY+20,7,3,r.ink);}c.restore();}
function drawLevel(){let s=state,r=rooms[s.room],key=['math','music','literature'][s.room],par=-Math.floor(s.camera*.33)%960;
 for(let i=-1;i<=2;i++)picture(key,par+960*i,0,960,540);
 // Corrugated pit interiors are deliberately darker than landable surfaces.
 for(const [a,b] of pits){let x=a-s.camera;box(x,floorY,b-a,145,'#223b42');for(let i=0;i<b-a;i+=11)poly([[x+i,524],[x+i+5,509],[x+i+10,524]],'#dba97f');}
 walkway(0,520);walkway(605,310);walkway(1005,900);
 for(const l of ledges){const x=l.x-s.camera;box(x,l.y,l.w,7,'#e6b86e');box(x+2,l.y+7,l.w-4,9,'#765b48');box(x+9,l.y+16,6,15,'#896849');box(x+l.w-14,l.y+16,6,15,'#896849');}
 let pole=1035-s.camera;box(pole,floorY-57,3,56,'#384b46');poly([[pole+3,floorY-57],[pole+31,floorY-55],[pole+24,floorY-40],[pole+3,floorY-42]],s.checkpoint>1000?'#d6efaf':'#e6a56c');
 person(s.bossX-s.camera,s.bossY,true);person(s.x-s.camera,s.y);
 for(const p of s.planes){const x=p.x-s.camera,y=p.y,dir=Math.sign(p.vx);poly([[x+14*dir,y-2],[x-10*dir,y-7],[x-5*dir,y],[x-8*dir,y+6]],'#f9efd6');line(x-6*dir,y,x+12*dir,y-2,'#869585',1.5);}
 for(const m of s.missiles){let x=m.x-s.camera,y=m.y;if(m.time<0){if(['beat','bookmark'].includes(m.kind)){line(x,floorY-6,x-5,floorY-14,sun,2);line(x,floorY-6,x+5,floorY-14,sun,2);}continue;}
 if(m.kind==='bookmark'){poly([[x-5,y-14],[x+5,y-14],[x+5,y+14],[x,y+9],[x-5,y+14]],'#cd6d65');}
 else if(m.kind==='book'){c.save();c.translate(x,y);c.rotate(m.time*5);box(-12,-8,24,16,'#d9b786');box(-13,-10,26,4,'#984957');box(-13,6,26,3,'#984957');c.restore();}
 else{const glyph={arc:'Δ',equation:'x²',note:'♫',beat:'♩'}[m.kind];box(x-13,y-12,26,24,r.board);label(glyph,x,y+7,19,'#ffe2a6','center','bold','Georgia');}}
 for(const p of s.sparks)box(p.x-s.camera,p.y,4,4,p.c);
 const ax=view.left+16,ay=Math.max(8,view.top+14);chip('ROOM 10'+(s.room+1)+'  /  '+r.name.toUpperCase(),ax,ay);
 const hx=view.left+view.w-17;for(let i=0;i<4;i++){const x=hx-(4-i)*17;poly([[x,ay+5],[x+5,ay+5],[x+7,ay+8],[x+10,ay+5],[x+14,ay+5],[x+14,ay+12],[x+7,ay+19],[x,ay+12]],i<s.hp?'#f4b39a':'#5b746b');}
 if(s.mode==='boss'){let bx=view.left+view.w/2-132,by=Math.min(485,view.top+view.h-56);
 box(bx,by,264,40,'#203539');label(r.teacher,bx+9,by+17,13,cream);label(s.attack,bx+255,by+17,11,'#ffca85','right');
 box(bx+9,by+25,246,7,'#475653');box(bx+9,by+25,246*s.bossHp/6,7,r.light);}
 if(s.flash>0){c.globalAlpha=s.flash;box(view.left,view.top,view.w,view.h,'#ffc399');c.globalAlpha=1;}}
function render(){resize();if(state.mode==='hall')hall();else drawLevel();}
screenEl.addEventListener('pointerdown',e=>{if(state.mode!=='hall'||state.paused)return;const rect=screenEl.getBoundingClientRect(),wx=(e.clientX-rect.left)*screenEl.width/rect.width/view.scale+view.left,wy=(e.clientY-rect.top)*screenEl.height/rect.height/view.scale+view.top;
 for(let i=0;i<3;i++){const [x,y]=hallPos(doors[i],110);if(Math.abs(wx-x)<39&&wy>y-107&&wy<y+8){state.inputType=e.pointerType==='touch'?'Touch':'Pointer';enter(i);return;}}});
let last=0,remainder=0;
function frame(stamp){if(last)remainder+=Math.min(.10,Math.max(0,(stamp-last)/1000));last=stamp;
 while(remainder>=1/60){step(1/60);remainder-=1/60;}render();requestAnimationFrame(frame);}
requestAnimationFrame(frame);
