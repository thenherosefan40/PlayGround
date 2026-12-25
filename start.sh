#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be numeric: $PORT" >&2; exit 1; }

run() { /usr/bin/time -p "$@"; }

package_json="$PROJECT_DIR/package.json"
static_dir=""
if [[ -f "$package_json" ]]; then
  run node -e 'const p=require(process.argv[1]);process.exit(p.scripts&&p.scripts.build?0:1)' "$package_json" && has_build=true || has_build=false
  if [[ -f "$PROJECT_DIR/package-lock.json" ]]; then
    run npm ci --no-audit --no-fund
  else
    run npm install --no-audit --no-fund
  fi
  if [[ "$has_build" == true ]]; then
    run npm run build
    build_dir="${BUILD_DIR:-$PROJECT_DIR/dist}"
    [[ "$build_dir" = /* ]] || build_dir="$PROJECT_DIR/$build_dir"
    static_dir="$(cd "$build_dir" && pwd)"
  elif [[ -f "$PROJECT_DIR/index.html" ]]; then
    static_dir="$PROJECT_DIR"
  else
    echo "package.json has no build script and no root index.html." >&2
    exit 1
  fi
elif [[ -f "$PROJECT_DIR/index.html" ]]; then
  static_dir="$PROJECT_DIR"
elif [[ -f "$PROJECT_DIR/dist/index.html" ]]; then
  static_dir="$PROJECT_DIR/dist"
else
  # Empty remixes still receive a small, playable fallback build. It is generated
  # output only; normal source projects always use their own build above.
  static_dir="$PROJECT_DIR/dist"
  run mkdir -p "$static_dir"
  run bash -c 'cat > "$1/index.html"' _ "$static_dir" <<'HTML'
<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no"><meta name="theme-color" content="#101611"><title>Hollowwood — Acorn Hunt</title>
<style>
:root{color-scheme:dark;--cream:#e9dfc2;--gold:#dda95e;--muted:#9a9d84}*{box-sizing:border-box}html,body{margin:0;width:100%;height:100%;overflow:hidden;background:#101611;color:var(--cream);font-family:Georgia,'Times New Roman',serif}#game{display:block;width:100%;height:100%;touch-action:none}.vignette{position:fixed;inset:0;pointer-events:none;background:radial-gradient(ellipse at center,transparent 30%,#06100c99 100%);box-shadow:inset 0 0 110px #0009}.hud{position:fixed;top:22px;left:25px;right:25px;display:flex;align-items:flex-start;justify-content:space-between;pointer-events:none;text-shadow:0 2px 12px #000}.brand{font-size:12px;letter-spacing:.3em;text-transform:uppercase;color:#c7c1a8}.count{font-size:20px;letter-spacing:.05em}.count b{font-size:28px;color:var(--gold);font-weight:400}.sound{margin-top:8px;font:10px/1.5 system-ui,sans-serif;letter-spacing:.15em;text-transform:uppercase;color:#b9b699;text-align:right}.sound i{display:inline-block;width:6px;height:6px;border-radius:50%;background:#a8b26a;box-shadow:0 0 10px #d5d477;margin-right:6px}.crosshair{position:fixed;left:50%;top:50%;width:14px;height:14px;transform:translate(-50%,-50%);opacity:.65;pointer-events:none}.crosshair:before,.crosshair:after{content:'';position:absolute;background:#e9dfc2aa}.crosshair:before{width:1px;height:14px;left:7px}.crosshair:after{height:1px;width:14px;top:7px}.panel{position:fixed;inset:0;display:grid;place-items:center;background:linear-gradient(#07100a66,#050906a8);padding:24px}.card{width:min(540px,100%);text-align:center;padding:clamp(28px,6vw,58px);border:1px solid #d6bd8050;background:#111912d9;box-shadow:0 22px 100px #0009;backdrop-filter:blur(8px)}.eyebrow{font:10px system-ui,sans-serif;letter-spacing:.34em;text-transform:uppercase;color:var(--gold)}h1{font-size:clamp(44px,9vw,76px);line-height:.92;font-weight:400;margin:18px 0 16px;letter-spacing:-.04em}h1 em{color:#c6a56d;font-weight:400}.desc{max-width:390px;margin:0 auto 26px;color:#c1bea8;font-size:15px;line-height:1.7}.start{border:1px solid #d7b76c;background:#caa35c;color:#17170f;padding:14px 28px;font:11px system-ui,sans-serif;letter-spacing:.22em;text-transform:uppercase;cursor:pointer;transition:.2s}.start:hover{background:#e5c27b;transform:translateY(-2px)}.keys{margin-top:22px;color:#878d77;font:10px/1.8 system-ui,sans-serif;letter-spacing:.08em}.hidden{display:none!important}.warning{position:fixed;left:50%;bottom:24px;transform:translateX(-50%);font:11px system-ui,sans-serif;letter-spacing:.14em;text-transform:uppercase;color:#ddc886;text-shadow:0 2px 8px #000;opacity:0;transition:opacity .4s;pointer-events:none}.warning.on{opacity:1}.touch{display:none;position:fixed;bottom:22px;left:20px;right:20px;justify-content:space-between;align-items:end;pointer-events:none}.pad{display:grid;grid-template-columns:repeat(3,46px);grid-template-rows:repeat(2,42px);gap:4px;pointer-events:auto}.pad button,.look button{background:#152019aa;border:1px solid #b8b18966;color:#e9dfc2;border-radius:5px;font:16px system-ui,sans-serif;touch-action:none}.pad .up{grid-column:2}.pad .left{grid-column:1;grid-row:2}.pad .down{grid-column:2;grid-row:2}.pad .right{grid-column:3;grid-row:2}.look{display:flex;gap:8px;pointer-events:auto}.look button{width:48px;height:48px}.dead h1{color:#bd6d53}.dead .start{background:#bd775e;border-color:#dfa38a}@media(max-width:700px){.hud{top:14px;left:15px;right:15px}.brand{font-size:9px}.count{font-size:17px}.count b{font-size:23px}.touch{display:flex}.keys{display:none}.card{padding:32px 24px}.desc{font-size:14px}}
</style></head><body>
<canvas id="game" aria-label="First-person forest game"></canvas><div class="vignette"></div><div class="hud"><div><div class="brand">Hollowwood · after dusk</div><div class="sound"><i></i><span id="clue">The forest is listening</span></div></div><div class="count"><b id="count">0</b> / 7 acorns</div></div><div class="crosshair"></div><div class="warning" id="warning">Something is close</div>
<div class="panel" id="intro"><section class="card"><div class="eyebrow">A small forest horror</div><h1>Hollow<em>wood</em></h1><p class="desc">Seven acorns lie somewhere in the dark. Find them before the thing in the trees finds you. Listen. If you see it when it gets close, it is already too late.</p><button class="start" id="begin">Enter the woods</button><div class="keys">WASD / ARROWS TO MOVE · MOUSE OR ◀ ▶ TO LOOK<br>COLLECT ALL 7 ACORNS · HEADPHONES RECOMMENDED</div></section></div>
<div class="panel hidden" id="ending"><section class="card"><div class="eyebrow" id="end-eyebrow">The forest exhales</div><h1 id="end-title">You made it.</h1><p class="desc" id="end-copy">The seven acorns are safe. At least for tonight.</p><button class="start" id="again">Walk the woods again</button></section></div>
<div class="touch"><div class="pad"><button class="up" data-key="w">▲</button><button class="left" data-key="a">◀</button><button class="down" data-key="s">▼</button><button class="right" data-key="d">▶</button></div><div class="look"><button data-turn="-1">↶</button><button data-turn="1">↷</button></div></div>
<script>
(()=>{'use strict';const canvas=document.querySelector('#game'),ctx=canvas.getContext('2d'),countEl=document.querySelector('#count'),clue=document.querySelector('#clue'),warning=document.querySelector('#warning'),intro=document.querySelector('#intro'),ending=document.querySelector('#ending');let w=0,h=0,raf=0,playing=false,dead=false,got=0,last=0,audio=null,keys={},trees=[],nuts=[],player={x:0,z:0,a:0},beast={x:2,z:23},seed=71,shake=0;
function rnd(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}function resize(){const d=Math.min(devicePixelRatio||1,2);w=innerWidth;h=innerHeight;canvas.width=Math.floor(w*d);canvas.height=Math.floor(h*d);ctx.setTransform(d,0,0,d,0,0);if(w&&h)drawForest()}addEventListener('resize',resize);resize();
function reset(){seed=71;trees=[];nuts=[];for(let i=0;i<100;i++){const z=8+rnd()*105,x=(rnd()-.5)*(z*.94+15);trees.push({x,z,r:.55+rnd()*.8,shade:rnd()})}for(let i=0;i<7;i++){const z=18+i*9+rnd()*42,x=(rnd()-.5)*(z*.72+8);nuts.push({x,z,taken:false,phase:rnd()*6})}player={x:0,z:0,a:0};beast={x:(rnd()-.5)*5,z:29};got=0;dead=false;countEl.textContent='0';warning.classList.remove('on')}
function start(){if(raf)cancelAnimationFrame(raf);reset();playing=true;intro.classList.add('hidden');ending.classList.add('hidden');if(!audio){audio=new(window.AudioContext||window.webkitAudioContext)();audio.resume()}last=performance.now();raf=requestAnimationFrame(frame)}
document.querySelector('#begin').onclick=start;document.querySelector('#again').onclick=start;
addEventListener('keydown',e=>{const k=e.key.toLowerCase();if(['w','a','s','d','arrowup','arrowdown','arrowleft','arrowright',' '].includes(k))e.preventDefault();keys[k]=true;if(k===' '&&!playing)start()});addEventListener('keyup',e=>keys[e.key.toLowerCase()]=false);canvas.addEventListener('click',()=>{if(playing&&canvas.requestPointerLock)canvas.requestPointerLock()});addEventListener('mousemove',e=>{if(document.pointerLockElement===canvas&&playing)player.a+=e.movementX*.0022});document.querySelectorAll('[data-key]').forEach(b=>{const k=b.dataset.key;for(const ev of ['pointerdown','pointerup','pointercancel','pointerleave'])b.addEventListener(ev,e=>{e.preventDefault();keys[k]=ev==='pointerdown'})});document.querySelectorAll('[data-turn]').forEach(b=>{let timer;const turn=()=>player.a+=Number(b.dataset.turn)*.05;b.addEventListener('pointerdown',e=>{e.preventDefault();turn();timer=setInterval(turn,60)});['pointerup','pointerleave','pointercancel'].forEach(ev=>b.addEventListener(ev,()=>clearInterval(timer)))});
function audioClue(dist){if(!audio)return;const now=audio.currentTime,near=Math.max(0,1-dist/28);if(!audio.osc){audio.osc=audio.createOscillator();audio.gain=audio.createGain();audio.filter=audio.createBiquadFilter();audio.filter.type='lowpass';audio.filter.frequency.value=620;audio.osc.type='sine';audio.osc.frequency.value=48;audio.osc.connect(audio.filter).connect(audio.gain).connect(audio.destination);audio.gain.gain.value=0;audio.osc.start()}audio.gain.gain.setTargetAtTime(near*.065,now,.3);audio.osc.frequency.setTargetAtTime(43+near*22+Math.sin(now*2)*2,now,.2);clue.textContent=dist>35?'The forest is listening':dist>22?'A branch snaps somewhere nearby':dist>12?'Heavy breathing, just beyond the trees':'A wet, hungry chittering';warning.classList.toggle('on',dist<13)}
function project(x,z){const dx=x-player.x,dz=z-player.z,si=Math.sin(player.a),co=Math.cos(player.a),forward=dx*si+dz*co,right=dx*co-dz*si;if(forward<.7)return null;const focal=Math.min(w,h)*.82,scale=focal/forward;return{x:w/2+right*scale,y:h*.49,scale,forward}}
function drawForest(){const sky=ctx.createLinearGradient(0,0,0,h*.62);sky.addColorStop(0,'#111a19');sky.addColorStop(.55,'#26312b');sky.addColorStop(1,'#4c4936');ctx.fillStyle=sky;ctx.fillRect(0,0,w,h*.62);const ground=ctx.createLinearGradient(0,h*.47,0,h);ground.addColorStop(0,'#292f23');ground.addColorStop(.35,'#171e17');ground.addColorStop(1,'#080e0b');ctx.fillStyle=ground;ctx.fillRect(0,h*.47,w,h*.53);const horizon=h*.5;ctx.strokeStyle='#9b916337';ctx.lineWidth=1;for(let i=1;i<12;i++){const y=horizon+(h-horizon)*(i/12)**2;ctx.beginPath();ctx.moveTo(0,y);ctx.lineTo(w,y);ctx.stroke()}for(let i=-7;i<=7;i++){ctx.beginPath();ctx.moveTo(w/2+i*w*.13,horizon);ctx.lineTo(w/2+i*w*.37,h);ctx.stroke()}
const objs=[];for(const t of trees){const p=project(t.x,t.z);if(p&&p.x>-100&&p.x<w+100)objs.push({type:'tree',o:t,p})}for(const n of nuts)if(!n.taken){const p=project(n.x,n.z);if(p&&p.x>-50&&p.x<w+50)objs.push({type:'nut',o:n,p})}const bp=project(beast.x,beast.z);if(bp&&bp.x>-250&&bp.x<w+250)objs.push({type:'beast',o:beast,p:bp});objs.sort((a,b)=>b.p.forward-a.p.forward);
for(const ob of objs){const {p,o}=ob;if(ob.type==='tree'){const tr=Math.min(170,p.scale*o.r*.22),top=Math.min(h*.78,tr*2.7),base=p.y+tr*.7;if(base<h*.47)continue;ctx.fillStyle='#100f0c';ctx.fillRect(p.x-tr*.19,base-top*.39,tr*.38,top*.4);ctx.fillStyle=o.shade>.5?'#101b16':'#142018';ctx.beginPath();ctx.moveTo(p.x,base-top);ctx.lineTo(p.x-tr*.75,base-top*.12);ctx.lineTo(p.x+tr*.8,base-top*.12);ctx.closePath();ctx.fill();ctx.fillStyle='#1b2a1e';ctx.beginPath();ctx.moveTo(p.x,base-top*.77);ctx.lineTo(p.x-tr,base+top*.02);ctx.lineTo(p.x+tr,base+top*.02);ctx.closePath();ctx.fill()}
else if(ob.type==='nut'){const r=Math.max(2,Math.min(18,p.scale*.22)),y=p.y+Math.min(h*.28,p.scale*.72),glow=ctx.createRadialGradient(p.x,y,1,p.x,y,r*3.2);glow.addColorStop(0,'#f4cb70aa');glow.addColorStop(1,'#e1a95000');ctx.fillStyle=glow;ctx.beginPath();ctx.arc(p.x,y,r*3.2,0,7);ctx.fill();ctx.fillStyle='#c89147';ctx.beginPath();ctx.ellipse(p.x,y,r*.68,r,Math.sin(performance.now()/500+o.phase)*.24,0,Math.PI*2);ctx.fill();ctx.fillStyle='#eed096';ctx.beginPath();ctx.ellipse(p.x-r*.17,y-r*.26,r*.23,r*.25,0,0,7);ctx.fill()}
else{const s=Math.min(300,p.scale*1.35),cx=p.x,cy=p.y+s*.18;ctx.save();ctx.translate(cx,cy);ctx.fillStyle='#060807';ctx.shadowColor='#030504';ctx.shadowBlur=s*.18;ctx.beginPath();ctx.ellipse(0,0,s*.31,s*.44,0,0,7);ctx.fill();ctx.beginPath();ctx.ellipse(-s*.27,s*.28,s*.12,s*.48,-.5,0,7);ctx.fill();ctx.beginPath();ctx.ellipse(-s*.21,-s*.43,s*.12,s*.22,-.3,0,7);ctx.ellipse(s*.2,-s*.44,s*.12,s*.23,.3,0,7);ctx.fill();ctx.fillStyle='#a73f32';ctx.shadowColor='#c32920';ctx.shadowBlur=s*.13;ctx.beginPath();ctx.arc(-s*.11,-s*.09,Math.max(2,s*.026),0,7);ctx.arc(s*.11,-s*.09,Math.max(2,s*.026),0,7);ctx.fill();ctx.restore()}}
// distant moonlit shafts and foreground mist
const mist=ctx.createLinearGradient(0,h*.42,0,h*.85);mist.addColorStop(0,'#d7c99512');mist.addColorStop(.5,'#c7c49b0a');mist.addColorStop(1,'#050a0800');ctx.fillStyle=mist;ctx.fillRect(0,h*.4,w,h*.5)}
function frame(now){if(!playing)return;const dt=Math.min(.05,(now-last)/1000);last=now;const forward=(keys.w||keys.arrowup?1:0)-(keys.s||keys.arrowdown?1:0),side=(keys.d?1:0)-(keys.a?1:0);if(keys.arrowleft)player.a-=dt*1.8;if(keys.arrowright)player.a+=dt*1.8;const speed=5.1;player.x+=Math.sin(player.a)*forward*speed*dt+Math.cos(player.a)*side*speed*dt;player.z+=Math.cos(player.a)*forward*speed*dt-Math.sin(player.a)*side*speed*dt;player.x=Math.max(-26,Math.min(26,player.x));player.z=Math.max(0,Math.min(125,player.z));
const dx=player.x-beast.x,dz=player.z-beast.z,dist=Math.hypot(dx,dz);beast.x+=dx/(dist||1)*dt*(1.15+got*.1);beast.z+=dz/(dist||1)*dt*(1.15+got*.1);audioClue(dist);
for(const n of nuts){if(n.taken)continue;if(Math.hypot(player.x-n.x,player.z-n.z)<1.55){n.taken=true;got++;countEl.textContent=got;if(audio){const o=audio.createOscillator(),g=audio.createGain();o.frequency.value=520+got*90;g.gain.value=.08;o.connect(g).connect(audio.destination);o.start();g.gain.exponentialRampToValueAtTime(.001,audio.currentTime+.45);o.stop(audio.currentTime+.5)}if(got===7){win();return}}}
drawForest();const bp=project(beast.x,beast.z);if(dist<4.2&&bp&&Math.abs(bp.x-w/2)<w*.23){lose();return}raf=requestAnimationFrame(frame)}
function win(){playing=false;ending.classList.remove('hidden');document.querySelector('#end-eyebrow').textContent='The forest exhales';document.querySelector('#end-title').innerHTML='You made it.';document.querySelector('#end-copy').textContent='All seven acorns are safe. The thing in the trees fades back into the dark — for tonight.';if(audio)audio.gain?.gain.setTargetAtTime(0,audio.currentTime,.5)}function lose(){playing=false;dead=true;ending.classList.remove('hidden');document.querySelector('#end-eyebrow').textContent='It found you';document.querySelector('#end-title').innerHTML='Too late.';document.querySelector('#end-copy').textContent='You heard it coming. You just looked a moment too long.';ending.querySelector('.card').classList.add('dead')}
// Start screen ambience still renders the forest behind the title.
reset();drawForest();document.documentElement.dataset.appReady='true';document.body.setAttribute('data-app-ready','true');
})();
</script></body></html>
HTML
fi

[[ -n "$static_dir" && -f "$static_dir/index.html" ]] || { echo "Build output is missing index.html: ${static_dir:-unset}" >&2; exit 1; }
static_dir="$(cd "$static_dir" && pwd)"
case "$static_dir/" in "$PROJECT_DIR/"*) ;; *) echo "Static build must be inside PROJECT_DIR." >&2; exit 1 ;; esac
metadata_dir="${OPENCODE_WEB_DIR:-/home/runner/work/_temp/omgithub-web}"
run mkdir -p "$metadata_dir"
run node -e 'const fs=require("node:fs");fs.writeFileSync(process.argv[1],JSON.stringify({project:process.argv[2],directory:process.argv[3]}))' "$metadata_dir/deployment-output.json" "$PROJECT_DIR" "$static_dir"
export STATIC_DIR="$static_dir" PORT

# The server intentionally runs in the foreground so the controller owns its lifecycle.
run node -e '
const http=require("node:http"),fs=require("node:fs"),path=require("node:path");
const root=path.resolve(process.env.STATIC_DIR),types={".html":"text/html; charset=utf-8",".js":"text/javascript; charset=utf-8",".css":"text/css; charset=utf-8",".json":"application/json",".svg":"image/svg+xml",".png":"image/png",".jpg":"image/jpeg",".webp":"image/webp",".ico":"image/x-icon"};
http.createServer((req,res)=>{try{const url=new URL(req.url,"http://localhost"),decoded=decodeURIComponent(url.pathname),candidate=path.resolve(root,"."+decoded);if(candidate!==root&&!candidate.startsWith(root+path.sep)){res.writeHead(403);return res.end("Forbidden")}let file=candidate;if(fs.existsSync(file)&&fs.statSync(file).isDirectory())file=path.join(file,"index.html");if(!fs.existsSync(file)||!fs.statSync(file).isFile()){res.writeHead(404);return res.end("Not found")}res.writeHead(200,{"Content-Type":types[path.extname(file)]||"application/octet-stream","Cache-Control":"no-store","X-Content-Type-Options":"nosniff"});fs.createReadStream(file).pipe(res)}catch(e){res.writeHead(400);res.end("Bad request")}}).listen(Number(process.env.PORT),"0.0.0.0",()=>console.log(`Serving ${root} on 0.0.0.0:${process.env.PORT}`));
'