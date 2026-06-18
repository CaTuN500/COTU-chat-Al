<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>COTU Chat AI - Beta 1.7</title>
<style>
:root{--bg:#0a0a1a;--p:#1a1a2e;--a:#e94560;--a2:#6c5ce7;--t:#e0e0ff;--ub:#2d2d6b;--ab:#1e1e3a;--ib:#12122a}
*{margin:0;padding:0;box-sizing:border-box}
body{font-family:'Segoe UI',sans-serif;background:#0a0a1a;color:#e0e0ff;height:100vh;display:flex;justify-content:center;align-items:center;overflow:hidden}
.app{width:100%;max-width:800px;height:100vh;background:#1a1a2e;border-radius:24px;box-shadow:0 0 80px rgba(233,69,96,.2);display:flex;flex-direction:column;overflow:hidden}
.h{background:linear-gradient(135deg,#e94560,#6c5ce7);padding:12px 15px;display:flex;align-items:center;gap:10px;flex-shrink:0}
.logo{font-size:20px;font-weight:900;color:#fff;flex:1}
.mode-btn{padding:8px 14px;border-radius:20px;border:2px solid rgba(255,255,255,.5);background:transparent;color:#fff;font-size:12px;cursor:pointer;font-weight:bold;transition:all .3s}
.mode-btn.active{background:#fff;color:#e94560;border-color:#fff}
.new-chat-btn{padding:8px 12px;border-radius:20px;border:2px solid rgba(255,234,167,.5);background:transparent;color:#ffeaa7;font-size:12px;cursor:pointer;font-weight:bold}
.ma{flex:1;padding:15px;padding-bottom:70px;overflow-y:auto;display:flex;flex-direction:column;gap:8px}
.ma::-webkit-scrollbar{width:4px}.ma::-webkit-scrollbar-thumb{background:#e94560;border-radius:2px}
.msg{display:flex;animation:s .2s ease}
@keyframes s{from{opacity:0;transform:translateY(5px)}to{opacity:1;transform:translateY(0)}}
.msg.u{justify-content:flex-end}.msg.a{justify-content:flex-start}
.b{max-width:85%;padding:10px 14px;border-radius:16px;font-size:14px;line-height:1.3}
.u .b{background:#2d2d6b;color:#fff;border-bottom-right-radius:4px}
.a .b{background:#1e1e3a;color:#d0d0ff;border-bottom-left-radius:4px;border:1px solid rgba(233,69,96,.3)}
.ia{padding:10px 12px;padding-bottom:20px;background:#12122a;display:flex;gap:8px;align-items:center;flex-shrink:0}
.ia input{flex:1;padding:12px;border:2px solid rgba(233,69,96,.3);border-radius:25px;background:#0a0a1a;color:#fff;font-size:16px;outline:none}
.ia input:focus{border-color:#e94560}
.btns{width:44px;height:44px;border-radius:50%;border:none;background:#e94560;color:#fff;font-size:18px;cursor:pointer;flex-shrink:0;display:flex;align-items:center;justify-content:center}
.loading{display:flex;gap:4px;padding:10px 14px}
.loading span{width:6px;height:6px;background:#a29bfe;border-radius:50%;animation:load 1.4s infinite}
.loading span:nth-child(2){animation-delay:.2s}.loading span:nth-child(3){animation-delay:.4s}
@keyframes load{0%,80%,100%{opacity:.3;transform:scale(.8)}40%{opacity:1;transform:scale(1.2)}}
.instruments{display:flex;gap:6px;padding:8px 12px;background:#12122a;flex-wrap:wrap;flex-shrink:0}
.inst-btn{padding:6px 12px;border-radius:15px;border:2px solid rgba(255,255,255,.3);background:transparent;color:#fff;font-size:11px;cursor:pointer;font-weight:bold;transition:all .3s}
.inst-btn.active{background:#e94560;border-color:#e94560}
.hidden{display:none!important}
</style>
</head>
<body>
<div class="app">
<div class="h">
<span class="logo">🌊 COTU Chat AI</span>
<button class="mode-btn active" id="modeChat" onclick="setMode('chat')">💬 Общение</button>
<button class="mode-btn" id="modeMusician" onclick="setMode('musician')">🎵 Музыкант</button>
<button class="new-chat-btn" onclick="newChat()">✨ Новый чат</button>
</div>
<div class="ma" id="messages"></div>
<div class="instruments hidden" id="instruments">
<button class="inst-btn active" onclick="выбратьИнструмент('piano',this)">🎹 Пианино</button>
<button class="inst-btn" onclick="выбратьИнструмент('drums',this)">🥁 Барабаны</button>
<button class="inst-btn" onclick="выбратьИнструмент('xylo',this)">🎷 Ксилофон</button>
<button class="inst-btn" onclick="выбратьИнструмент('bass',this)">🎸 Бас</button>
<button class="inst-btn" onclick="выбратьИнструмент('random',this)">🎲 Случайно</button>
<button class="inst-btn" onclick="звукМоря(this)">🌊 Море</button>
</div>
<div class="ia">
<input type="text" id="userInput" placeholder="Напиши или скажи...">
<button class="btns" onclick="hu()">➤</button>
</div>
</div>
<script>
const S={режим:'chat',думает:false,инструмент:'piano',море:null};

const ИНСТРУМЕНТЫ={
piano:{тип:['sine','triangle'],частоты:[262,294,330,349,392,440,494,523],название:'🎹 Пианино'},
drums:{тип:['square','sawtooth'],частоты:[100,120,150,180,200,250,300,400],название:'🥁 Барабаны'},
xylo:{тип:['sine'],частоты:[523,587,659,698,784,880,988,1047],название:'🎷 Ксилофон'},
bass:{тип:['triangle','sawtooth'],частоты:[65,73,82,87,98,110,123,130],название:'🎸 Бас'}
};

function setMode(режим){
S.режим=режим;
document.getElementById('modeChat').classList.toggle('active',режим==='chat');
document.getElementById('modeMusician').classList.toggle('active',режим==='musician');
if(режим==='musician'){
document.getElementById('instruments').classList.remove('hidden');
доб('🎵 <b>Режим Музыкант</b> — выбери инструмент и скажи "музыка"!');
}else{
document.getElementById('instruments').classList.add('hidden');
стопМоре();
доб('💬 <b>Режим Общение</b> — давай болтать!');
}
}

function newChat(){
document.getElementById('messages').innerHTML='';
стопМоре();
if(S.режим==='musician'){
доб('🎵 <b>Новый чат!</b> Режим Музыкант — выбери инструмент!');
}else{
доб('💬 <b>Новый чат!</b> Режим Общение — спрашивай!');
}
}

function выбратьИнструмент(инст,кнопка){
стопМоре();
if(инст==='random'){
const ключи=Object.keys(ИНСТРУМЕНТЫ);
S.инструмент=ключи[Math.floor(Math.random()*ключи.length)];
}else{
S.инструмент=инст;
}
document.querySelectorAll('.inst-btn').forEach(б=>б.classList.remove('active'));
if(кнопка)кнопка.classList.add('active');
доб('Выбран: <b>'+ИНСТРУМЕНТЫ[S.инструмент].название+'</b>');
}

// 🌊 РЕАЛЬНЫЙ ЗВУК МОРЯ
function звукМоря(кнопка){
стопМоре();
document.querySelectorAll('.inst-btn').forEach(б=>б.classList.remove('active'));
if(кнопка)кнопка.classList.add('active');
доб('🌊 <b>Настоящий шум моря!</b> Слушай волны...');
try{
const к=new(window.AudioContext||window.webkitAudioContext)();
const буфер=к.createBuffer(1,к.sampleRate*2,к.sampleRate);
const данные=буфер.getChannelData(0);
for(let и=0;и<данные.length;и++){данные[и]=Math.random()*2-1;}
S.море=setInterval(()=>{
const источник=к.createBufferSource();источник.buffer=буфер;
const фильтр=к.createBiquadFilter();фильтр.type='lowpass';
фильтр.frequency.setValueAtTime(300+Math.random()*200,к.currentTime);
const г=к.createGain();
источник.connect(фильтр);фильтр.connect(г);г.connect(к.destination);
г.gain.setValueAtTime(0.1+Math.random()*0.2,к.currentTime);
г.gain.exponentialRampToValueAtTime(0.001,к.currentTime+1.5+Math.random()*2);
источник.start(к.currentTime);источник.stop(к.currentTime+1.5+Math.random()*2);
},800);
}catch(e){}
}

function стопМоре(){if(S.море){clearInterval(S.море);S.море=null;}}

async function спроситьAI(вопрос){
try{
const r=await fetch('https://text.pollinations.ai/openai',{
method:'POST',headers:{'Content-Type':'application/json'},
body:JSON.stringify({
model:'openai',
messages:[
{role:'system',content:'Ты — COTU Chat AI. Весёлый, умный, всегда отвечаешь. На русском.'},
{role:'user',content:вопрос}
]
})
});
const d=await r.json();
if(d.choices&&d.choices[0])return d.choices[0].message.content;
return null;
}catch(e){return null;}
}

function создатьСвоюМузыку(){
стопМоре();
const инст=ИНСТРУМЕНТЫ[S.инструмент];
const ноты=[];
for(let и=0;и<16;и++){ноты.push(инст.частоты[Math.floor(Math.random()*инст.частоты.length)]);}
игратьНоты(ноты,инст);
return "🎵 Я придумал свою мелодию на "+инст.название+"! Каждый раз новая! 🔥";
}

function игратьНоты(ноты,инст){
try{
const к=new(window.AudioContext||window.webkitAudioContext)();
const р=[0.2,0.3,0.2,0.4,0.3,0.2,0.3,0.2,0.4,0.3,0.2,0.3,0.2,0.4,0.3,0.2];
let в=к.currentTime;
for(let и=0;и<ноты.length;и++){
const о=к.createOscillator();const г=к.createGain();
о.connect(г);г.connect(к.destination);
о.type=инст.тип[и%инст.тип.length];
о.frequency.setValueAtTime(ноты[и],в);
г.gain.setValueAtTime(инст===ИНСТРУМЕНТЫ.bass?0.5:0.3,в);
г.gain.exponentialRampToValueAtTime(0.01,в+р[и]);
о.start(в);о.stop(в+р[и]);в+=р[и];
}
}catch(e){}
}

function показатьТочки(){
const д=document.createElement('div');д.className='msg a';д.id='dots';
д.innerHTML='<div class="loading"><span></span><span></span><span></span></div>';
document.getElementById('messages').appendChild(д);д.scrollIntoView({behavior:'smooth'});
}
function убратьТочки(){const д=document.getElementById('dots');if(д)д.remove();}

async function hu(){
if(S.думает)return;
const в=document.getElementById('userInput');const т=в.value.trim();if(!т)return;
смс(т);в.value='';S.думает=true;
показатьТочки();

if(/(море|океан|волны|прибой)/.test(т.toLowerCase())){
setTimeout(()=>{убратьТочки();звукМоря();доб('🌊 Включаю настоящий шум моря! Слышишь волны?');S.думает=false;в.focus();},400);return;
}
if(S.режим==='musician'&&/(музык|сыграй|мелод|бит|трек|звук)/.test(т.toLowerCase())){
setTimeout(()=>{убратьТочки();доб(создатьСвоюМузыку());S.думает=false;в.focus();},400);return;
}

const ответ=await спроситьAI(т);
setTimeout(()=>{убратьТочки();доб(ответ||"Ха! Интересно! Давай обсудим! 😄");S.думает=false;в.focus();},600);
}

function доб(т){const д=document.createElement('div');д.className='msg a';д.innerHTML='<div class="b">'+т+'</div>';document.getElementById('messages').appendChild(д);д.scrollIntoView({behavior:'smooth'});}
function смс(т){const д=document.createElement('div');д.className='msg u';д.innerHTML='<div class="b">'+т+'</div>';document.getElementById('messages').appendChild(д);д.scrollIntoView({behavior:'smooth'});}

window.onload=function(){
доб('🌊 <b>Привет!</b> Я <b>COTU Beta 1.7</b>!<br><br>💬 <b>Общение</b> — болтаем<br>🎵 <b>Музыкант</b> — инструменты + музыка<br>🌊 <b>Реальное море!</b> — скажи "море" или "волны"!<br>✨ <b>Новый чат</b> — очистить');
document.getElementById('userInput').addEventListener('keypress',e=>{if(e.key==='Enter')hu();});
document.getElementById('userInput').focus();
};
window.hu=hu;window.setMode=setMode;window.newChat=newChat;window.выбратьИнструмент=выбратьИнструмент;window.звукМоря=звукМоря;
</script>
</body>
</html>
