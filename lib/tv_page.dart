const String tvPageHtml = r'''
<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Manify TV FX7</title>
<style>

:root{--a:255,118,26;--b:255,218,92;--e:0}
*{box-sizing:border-box}
html,body{width:100%;height:100%;margin:0;overflow:hidden;background:#010103;font-family:Arial,sans-serif}
button,select{font:inherit}
#ekran{position:relative;width:100%;height:100%;overflow:hidden;background:radial-gradient(circle at center,rgba(var(--a),.18),#07070b 46%,#000 100%)}
#ekran:before{content:"";position:absolute;inset:-30%;background:conic-gradient(from 0deg,transparent,rgba(var(--a),.08),transparent 28%,rgba(var(--b),.05),transparent 58%);animation:don 20s linear infinite;pointer-events:none}
body.performans #ekran:before{animation:none;opacity:.58}
canvas{position:absolute;inset:0;width:100%;height:100%}
#sekiller,#efektler{position:absolute;inset:0;pointer-events:none;overflow:hidden}
#sekiller{z-index:3}#efektler{z-index:15}
.baslik{position:absolute;top:4%;left:0;right:0;text-align:center;z-index:20;color:#fff;font-size:clamp(24px,3vw,50px);font-weight:700;letter-spacing:clamp(8px,1.2vw,16px);text-shadow:0 0 18px rgba(var(--a),.7),0 0 40px rgba(var(--a),.35)}
#kontrol{position:absolute;z-index:30;top:18px;right:18px;display:flex;gap:8px;align-items:center;padding:8px;border:1px solid rgba(255,255,255,.16);border-radius:14px;background:rgba(0,0,0,.44);backdrop-filter:blur(12px);opacity:.28;transition:opacity .2s}
#kontrol:hover,#kontrol:focus-within{opacity:1}
#kontrol select,#kontrol button{border:1px solid rgba(var(--a),.55);border-radius:10px;background:#11131a;color:#fff;padding:8px 10px}
#kontrol button{cursor:pointer}
#sesBaslat{position:absolute;z-index:40;left:50%;top:50%;transform:translate(-50%,-50%);display:none;border:1px solid rgba(var(--a),.8);border-radius:999px;background:rgba(0,0,0,.82);color:#fff;padding:15px 24px;font-weight:700;box-shadow:0 0 35px rgba(var(--a),.45);cursor:pointer}
#kapakKutusu{position:absolute;left:50%;top:49%;width:min(29vw,340px);aspect-ratio:1;z-index:10;transform:translate(-50%,-50%);transition:transform .08s linear,filter .1s linear}
#kapakKutusu:before,#kapakKutusu:after{content:"";position:absolute;inset:-10%;border-radius:28%;border:2px solid rgba(var(--a),.48);box-shadow:0 0 45px rgba(var(--a),.45),inset 0 0 30px rgba(var(--a),.18);animation:don 10s linear infinite}
#kapakKutusu:after{inset:-20%;opacity:.42;border-style:dashed;animation-duration:16s;animation-direction:reverse}
#kapak,#yerTutucu{width:100%;height:100%;border-radius:23%;border:2px solid rgba(255,255,255,.25);box-shadow:0 0 30px rgba(var(--a),.7),0 0 100px rgba(var(--a),.3)}
#kapak{display:none;object-fit:cover;opacity:1;transform:scale(1);transition:opacity .42s ease,transform .42s ease,filter .42s ease}
#kapak.kapak-cikis{opacity:0;transform:scale(.92);filter:blur(8px)}
#kapak.kapak-giris{animation:kapakGiris .58s cubic-bezier(.2,.8,.2,1)}
#yerTutucu{display:grid;place-items:center;color:#fff;font-size:clamp(50px,8vw,115px);background:radial-gradient(circle,rgba(var(--b),.4),rgba(var(--a),.13) 47%,rgba(0,0,0,.82))}
.bilgi{position:absolute;left:7%;right:7%;bottom:4.5%;z-index:20;text-align:center;color:#fff;text-shadow:0 2px 12px #000}
#sarki{font-size:clamp(24px,3.3vw,54px);font-weight:700}
#sanatci{margin-top:7px;font-size:clamp(15px,1.8vw,28px);color:rgba(255,255,255,.72)}
#mod{display:inline-block;margin-top:12px;padding:7px 16px;border-radius:999px;border:1px solid rgba(var(--a),.55);background:rgba(0,0,0,.35);font-size:clamp(11px,1.15vw,17px);letter-spacing:2px}
.sekil{position:absolute;left:50%;top:50%;width:var(--s);height:var(--s);opacity:var(--o);transform:translate(-50%,-50%) rotate(var(--r)) translateX(var(--x));animation:yorunge var(--t) linear infinite;animation-delay:var(--d);filter:brightness(calc(.75 + var(--e)*1.5)) drop-shadow(0 0 10px rgba(var(--a),.7))}
.halka{border-radius:50%;border:var(--k) solid rgba(var(--a),.78)}
.dolu{border-radius:50%;background:rgba(var(--b),.7)}
.kare{border:var(--k) solid rgba(var(--b),.75);border-radius:18%;background:rgba(var(--a),.08)}
.ucgen{width:0;height:0;border-left:calc(var(--s)/2) solid transparent;border-right:calc(var(--s)/2) solid transparent;border-bottom:var(--s) solid rgba(var(--a),.72)}
.cizgi{width:calc(var(--s)*1.8);height:var(--k);border-radius:99px;background:rgba(var(--b),.75)}
.ring{position:absolute;left:50%;top:50%;width:80px;height:80px;border:5px solid rgba(var(--a),.95);border-radius:50%;transform:translate(-50%,-50%) scale(.2);box-shadow:0 0 28px rgba(var(--a),1);animation:patla .75s ease-out forwards}
.parca{position:absolute;left:50%;top:50%;width:8px;height:8px;border-radius:50%;background:rgb(var(--b));box-shadow:0 0 16px rgba(var(--a),1);animation:firla .85s ease-out forwards}
.flash{position:absolute;inset:0;box-shadow:inset 0 0 130px rgba(var(--a),.95);animation:flash .35s ease-out forwards}
.sarsinti{animation:sars .18s linear}
body.performans .sekil{filter:brightness(calc(.8 + var(--e)*1.15))}
body.performans #kapakKutusu:after{display:none}
body.performans #kapakKutusu:before{box-shadow:0 0 28px rgba(var(--a),.34)}
body.performans .parca{box-shadow:0 0 7px rgba(var(--a),.8)}
body.performans #kontrol{backdrop-filter:none}
@keyframes don{to{transform:rotate(360deg)}}
@keyframes yorunge{to{transform:translate(-50%,-50%) rotate(calc(var(--r) + 360deg)) translateX(var(--x)) rotate(-360deg)}}
@keyframes patla{to{opacity:0;transform:translate(-50%,-50%) scale(12)}}
@keyframes firla{from{opacity:1;transform:translate(-50%,-50%) rotate(var(--aci)) translateX(0) scale(.5)}to{opacity:0;transform:translate(-50%,-50%) rotate(var(--aci)) translateX(var(--mesafe)) scale(1.8)}}
@keyframes flash{0%{opacity:0}25%{opacity:1}100%{opacity:0}}
@keyframes sars{20%{transform:translate(-8px,5px)}40%{transform:translate(7px,-5px)}60%{transform:translate(-5px,-3px)}80%{transform:translate(4px,4px)}}
@keyframes kapakGiris{0%{opacity:0;transform:scale(.90);filter:blur(10px)}60%{opacity:1;transform:scale(1.035);filter:blur(0)}100%{opacity:1;transform:scale(1);filter:blur(0)}}
</style>
</head>
<body>
<main id="ekran">
<canvas id="canvas"></canvas>
<div id="sekiller"></div>
<div id="efektler"></div>
<div class="baslik">MANIFY</div>

<div id="kontrol">
  <select id="tvModu" title="TV'ye özel görsel mod">
    <option value="telefon">Telefon modu</option>
    <option value="cosmos">TV: Cosmos</option>
    <option value="neon">TV: Neon Grid</option>
    <option value="tunel">TV: Spectrum Tunnel</option>
    <option value="aurora">TV: Aurora</option>
    <option value="laser">TV: Laser Orbit</option>
    <option value="inferno">TV: Inferno</option>
    <option value="ocean">TV: Ocean</option>
  </select>
  <button id="tamEkran">⛶</button>
</div>

<button id="sesBaslat">🔊 TV SESİNİ BAŞLAT</button>
<audio id="tvSes" preload="auto"></audio>

<section id="kapakKutusu">
<img id="kapak" alt="Albüm kapağı">
<div id="yerTutucu">♫</div>
</section>

<section class="bilgi">
<div id="sarki">Şarkı seçilmedi</div>
<div id="sanatci"></div>
<div id="mod">BAĞLANTI BEKLENİYOR</div>
</section>
</main>

<script>
const ekran=document.getElementById('ekran'),c=document.getElementById('canvas'),x=c.getContext('2d'),sekiller=document.getElementById('sekiller'),efektler=document.getElementById('efektler'),kutu=document.getElementById('kapakKutusu'),kapak=document.getElementById('kapak'),yer=document.getElementById('yerTutucu'),tvSes=document.getElementById('tvSes'),sesBaslat=document.getElementById('sesBaslat'),tvModu=document.getElementById('tvModu');
// Akıllı TV tarayıcıları için varsayılan performans ayarları.
// Daha güçlü bir cihazda kaliteyi artırmak istersen PERFORMANS_MODU'nu false yap.
const PERFORMANS_MODU=true;
const HEDEF_FPS=PERFORMANS_MODU?30:60;
const KARE_ARALIGI=1000/HEDEF_FPS;
const DURUM_ARALIGI=PERFORMANS_MODU?300:150;
const MAKS_CANVAS_GENISLIK=PERFORMANS_MODU?1280:1920;
const MAKS_CANVAS_YUKSEKLIK=PERFORMANS_MODU?720:1080;

let w=0,h=0,dpr=1,enerji=0,hedef=0,onceki=0,sonBeat=0,kapakV=-1,sesV=-1,telefonModu='otomatik',calisiyor=false,bass=true,tvSesiAcik=false,sesIzni=false,pozisyonMs=0;
let vurusPulse=0,sonKare=0,ortalamaFps=HEDEF_FPS,sayfaGorunur=true,sonSesSenkronu=0;
let renkA='135,82,255',renkB='255,100,220';
const yildiz=[],alev=[],balon=[],meteor=[],izler=[],kivilcim=[];
const rnd=(a,b)=>a+Math.random()*(b-a);

document.body.classList.toggle('performans',PERFORMANS_MODU);

tvModu.value=localStorage.getItem('manifyTvModu')||'telefon';
tvModu.addEventListener('change', () => {
  localStorage.setItem('manifyTvModu', tvModu.value);

  // Önceki moddan kalan parçacıkları temizle.
  alev.length = 0;
  balon.length = 0;
  meteor.length = 0;
  izler.length = 0;
  kivilcim.length = 0;

  renk(); 
});
document.getElementById('tamEkran').onclick=()=>document.fullscreenElement?document.exitFullscreen():document.documentElement.requestFullscreen();
document.addEventListener('visibilitychange',()=>{sayfaGorunur=!document.hidden;if(sayfaGorunur){sonKare=performance.now();requestAnimationFrame(anim)}});

function aktifMod() {
  // TV menüsünden özel bir mod seçildiyse telefondan gelen modu yok say.
  if (tvModu.value !== 'telefon') {
    return tvModu.value;
  }

  // Sadece "Telefon modu" seçiliyken telefondan gelen modu kullan.
  const mod = String(telefonModu || 'otomatik').toLowerCase();

  // Otomatik mod Inferno/Ocean arasında kendiliğinden geçmez.
  if (mod.includes('otomatik') || mod.includes('auto')) return 'cosmos';
  if (mod.includes('inferno') || mod.includes('alev')) return 'inferno';

  if (
    mod.includes('ocean') ||
    mod.includes('okyanus') ||
    mod.includes('dalga')
  ) return 'ocean';

  if (mod.includes('neon')) return 'neon';
  if (mod.includes('tunel') || mod.includes('tünel')) return 'tunel';
  if (mod.includes('aurora') || mod.includes('kutup')) return 'aurora';
  if (mod.includes('laser') || mod.includes('lazer')) return 'laser';
  if (mod.includes('cosmos') || mod.includes('kozmos')) return 'cosmos';

  return 'cosmos';
}

function resize(){
w=innerWidth;h=innerHeight;
// 4K TV'lerde canvas'ı 4K çizmek yerine 720p üretip ekrana yayıyoruz.
// Bu, görüntüyü büyük ölçüde korurken piksel yükünü ciddi biçimde azaltır.
const kaliteOlcegi=Math.min(1,MAKS_CANVAS_GENISLIK/w,MAKS_CANVAS_YUKSEKLIK/h);
dpr=PERFORMANS_MODU?kaliteOlcegi:Math.min(devicePixelRatio||1,1.25);
c.width=Math.max(1,Math.floor(w*dpr));c.height=Math.max(1,Math.floor(h*dpr));c.style.width=w+'px';c.style.height=h+'px';
x.setTransform(dpr,0,0,dpr,0,0);sekilKur();
}
addEventListener('resize',resize);

function sekilKur(){
sekiller.innerHTML='';
const tur=['halka','dolu','kare','ucgen','cizgi'],adet=w<900?30:48,min=Math.min(w,h);
const gercekAdet=PERFORMANS_MODU?(w<900?16:24):adet;
for(let i=0;i<gercekAdet;i++){
const e=document.createElement('i');e.className='sekil '+tur[i%tur.length];
e.style.setProperty('--s',rnd(8,44)+'px');e.style.setProperty('--x',rnd(min*.20,min*.63)+'px');
e.style.setProperty('--r',rnd(0,360)+'deg');e.style.setProperty('--t',rnd(8,27)+'s');
e.style.setProperty('--d',-rnd(0,20)+'s');e.style.setProperty('--o',rnd(.2,.78));e.style.setProperty('--k',rnd(1,4)+'px');
sekiller.appendChild(e);
}}

function renk(){
const m=aktifMod();
if(m==='inferno'){setRenk('255,68,10','255,215,70')}
else if(m==='ocean'){setRenk('20,150,255','90,245,255')}
else if(m==='neon'){setRenk('0,255,190','255,45,220')}
else if(m==='aurora'){setRenk('50,255,155','110,90,255')}
else if(m==='laser'){setRenk('255,30,110','70,210,255')}
else if(m==='tunel'){setRenk('255,95,20','80,235,255')}
else{setRenk('135,82,255','255,100,220')}
}
function setRenk(a,b){
renkA=a;renkB=b;
document.documentElement.style.setProperty('--a',a);
document.documentElement.style.setProperty('--b',b);
const m=aktifMod();
sekiller.style.opacity=(m==='inferno'||m==='ocean')?'.16':'1';
}

function beat(e){
vurusPulse=Math.max(vurusPulse,Math.min(1,.55+e*.55));
if(aktifMod()==='inferno') kivilcimPatlat(e);
const ringAdedi=PERFORMANS_MODU?(e>.82?2:1):(e>.82?3:2);
for(let j=0;j<ringAdedi;j++){const r=document.createElement('b');r.className='ring';r.style.animationDelay=(j*.08)+'s';efektler.appendChild(r);setTimeout(()=>r.remove(),1000)}
const parcaAdedi=Math.floor(PERFORMANS_MODU?(7+e*13):(12+e*28));
for(let i=0;i<parcaAdedi;i++){const p=document.createElement('b');p.className='parca';p.style.setProperty('--aci',rnd(0,360)+'deg');p.style.setProperty('--mesafe',rnd(110,300+e*420)+'px');const s=rnd(3,9+e*8);p.style.width=s+'px';p.style.height=s+'px';efektler.appendChild(p);setTimeout(()=>p.remove(),1000)}
const f=document.createElement('b');f.className='flash';f.style.opacity=String(Math.min(1,.45+e*.65));f.style.animationDuration=(bass?'.24s':'.35s');efektler.appendChild(f);setTimeout(()=>f.remove(),420);
const titremeEsigi=bass?.38:.64;
if(e>titremeEsigi){ekran.classList.remove('sarsinti');void ekran.offsetWidth;ekran.classList.add('sarsinti');setTimeout(()=>ekran.classList.remove('sarsinti'),190)}
}

function kapakGuncelle(v){
if(v===kapakV)return;
kapakV=v;
kapak.classList.add('kapak-cikis');
const yeniKaynak='/kapak?v='+v+'&t='+Date.now();
setTimeout(()=>{
  kapak.onload=()=>{
    kapak.style.display='block';yer.style.display='none';
    kapak.classList.remove('kapak-cikis');
    kapak.classList.remove('kapak-giris');void kapak.offsetWidth;kapak.classList.add('kapak-giris');
  };
  kapak.onerror=()=>{kapak.classList.remove('kapak-cikis');kapak.style.display='none';yer.style.display='grid'};
  kapak.src=yeniKaynak;
},180);
}

function sesKaynagiGuncelle(v){
if(!tvSesiAcik)return;
if(v===sesV)return;
sesV=v;
tvSes.src='/ses?v='+v+'&t='+Date.now();
tvSes.load();
}

async function sesiUygula(){
if(!tvSesiAcik){tvSes.pause();sesBaslat.style.display='none';return}
if(!sesIzni){sesBaslat.style.display='block';return}
sesBaslat.style.display='none';

const simdi=Date.now();
if(simdi-sonSesSenkronu>1600&&Math.abs((tvSes.currentTime*1000)-pozisyonMs)>1800){
  sonSesSenkronu=simdi;
  try{tvSes.currentTime=pozisyonMs/1000}catch(_){}
}
if(calisiyor){
  if(tvSes.paused){
    try{await tvSes.play()}catch(_){sesIzni=false;sesBaslat.style.display='block'}
  }
}else tvSes.pause();
}

sesBaslat.onclick=async()=>{
sesIzni=true;
try{await tvSes.play();sesBaslat.style.display='none'}catch(_){sesBaslat.textContent='Tekrar dokun: TV SESİNİ BAŞLAT'}
};

async function durum(){
try{
const d=await (await fetch('/durum?t='+Date.now())).json();
document.getElementById('sarki').textContent=d.sarki||'Şarkı seçilmedi';
document.getElementById('sanatci').textContent=d.sanatci||'';
hedef=Math.max(0,Math.min(1,Number(d.enerji||0)));
calisiyor=!!d.calisiyorMu;bass=!!d.bassModu;
const yeniTelefonModu=String(d.mod||'otomatik').toLowerCase();
const modDegisti=yeniTelefonModu!==telefonModu;
telefonModu=yeniTelefonModu;
tvSesiAcik=!!d.tvSesiAcik;pozisyonMs=Number(d.pozisyonMs||0);tvSes.volume=Math.max(0,Math.min(1,Number(d.tvSesSeviyesi??1)));
if(modDegisti)renk();
kapakGuncelle(Number(d.kapakVersiyonu||0));sesKaynagiGuncelle(Number(d.sesVersiyonu||0));
const seciliMod = aktifMod();

const modAdlari = {
  cosmos: 'COSMOS',
  neon: 'NEON GRID',
  tunel: 'SPECTRUM TUNNEL',
  aurora: 'AURORA',
  laser: 'LASER ORBIT',
  inferno: 'INFERNO',
  ocean: 'OCEAN'
};

const gorunen =
  tvModu.value === 'telefon'
    ? (d.mod || 'Otomatik')
    : 'TV: ' + (modAdlari[seciliMod] || seciliMod);
document.getElementById('mod').textContent=String(gorunen).toUpperCase()+' • '+(d.bassModu?'BASS':'RİTİM')+(tvSesiAcik?' • TV SESİ':'');
const art=hedef-onceki,simdi=Date.now();
const esik=bass?.30:.50;
const artisEsigi=bass?.022:.070;
const bekleme=bass?115:230;
const netVurus=art>artisEsigi;
const gucluBass=bass&&hedef>.62&&simdi-sonBeat>185;
if(calisiyor&&hedef>esik&&simdi-sonBeat>bekleme&&(netVurus||gucluBass)){
  beat(Math.max(hedef,bass?.48:.35));
  sonBeat=simdi;
}
onceki=hedef;sesiUygula();
}catch(_){hedef=0;calisiyor=false;document.getElementById('mod').textContent='BAĞLANTI BEKLENİYOR'}
}

function parilti(){
const g=x.createRadialGradient(w/2,h/2,10,w/2,h/2,Math.min(w,h)*(.38+enerji*.20));
g.addColorStop(0,'rgba('+renkB+','+(.12+enerji*.20)+')');
g.addColorStop(1,'rgba('+renkA+',0)');
x.fillStyle=g;x.fillRect(0,0,w,h);
kutu.style.transform='translate(-50%,-50%) scale('+(1+enerji*(bass?.16:.10))+')';
kutu.style.filter='brightness('+(0.92+enerji*.75+vurusPulse*.35)+')';document.documentElement.style.setProperty('--e',enerji.toFixed(3));
const kenarAlfa=Math.min(.72,.04+enerji*.12+vurusPulse*.58);
const kenar=x.createRadialGradient(w/2,h/2,Math.min(w,h)*.30,w/2,h/2,Math.max(w,h)*.76);
kenar.addColorStop(0,'rgba('+renkA+',0)');
kenar.addColorStop(.72,'rgba('+renkA+',0)');
kenar.addColorStop(1,'rgba('+renkB+','+kenarAlfa+')');
x.fillStyle=kenar;x.fillRect(0,0,w,h);
vurusPulse*=bass?.84:.76;
}

function cosmos(t){
const yildizLimiti=PERFORMANS_MODU?72:125;
while(yildiz.length<yildizLimiti)yildiz.push({x:Math.random()*w,y:Math.random()*h,s:rnd(.5,2.8),v:rnd(.1,.7),o:rnd(.3,1)});
if(yildiz.length>yildizLimiti)yildiz.length=yildizLimiti;
for(const z of yildiz){z.y+=z.v*(1+enerji*4);if(z.y>h){z.y=-4;z.x=Math.random()*w}x.beginPath();x.fillStyle='rgba(220,210,255,'+Math.max(.12,z.o*(.48+Math.sin(t*.002+z.x)*.3))+')';x.arc(z.x,z.y,z.s*(1+enerji*.9),0,Math.PI*2);x.fill()}
for(let i=0;i<4;i++){const r=Math.min(w,h)*(.18+i*.075);x.beginPath();x.strokeStyle='rgba(155,105,255,'+(.12+enerji*.16)+')';x.lineWidth=1+enerji*2;x.ellipse(w/2,h/2,r*1.35,r,t*.00008*(i%2?1:-1),0,Math.PI*2);x.stroke()}
if(Math.random()<.012+enerji*.018)meteor.push({x:rnd(-100,w*.7),y:rnd(-80,h*.2),vx:rnd(7,14),vy:rnd(4,9),life:1});
}

function inferno(t){
// Alt bölümde sürekli görünen ateş tabanı.
const taban=x.createLinearGradient(0,h*.38,0,h);
taban.addColorStop(0,'rgba(90,0,0,0)');
taban.addColorStop(.58,'rgba(180,20,0,'+(.10+enerji*.10)+')');
taban.addColorStop(1,'rgba(255,70,0,'+(.34+enerji*.24)+')');
x.fillStyle=taban;x.fillRect(0,h*.34,w,h*.66);

const alevLimit=PERFORMANS_MODU
  ? 48+Math.floor(enerji*38)
  : (ortalamaFps<42?80:ortalamaFps<52?105:125)+Math.floor(enerji*(ortalamaFps<42?70:125));
while(alev.length<alevLimit){
  alev.push({x:Math.random()*w,y:h+rnd(0,55),vx:rnd(-1.25,1.25),vy:-rnd(2.0,6.0),s:rnd(16,48),life:rnd(.72,1.18),d:rnd(.006,.014),faz:rnd(0,Math.PI*2)});
}
for(let i=alev.length-1;i>=0;i--){
  const a=alev[i];
  a.x+=a.vx*(1+enerji*2.0)+Math.sin(t*.004+a.faz)*.55;
  a.y+=a.vy*(1+enerji*2.2);
  a.life-=a.d;
  const r=a.s*(.65+Math.max(0,a.life))*(1+enerji*.75);
  if(PERFORMANS_MODU){
    const alfa=Math.min(.88,Math.max(0,a.life*.78));
    const yesil=Math.floor(62+Math.max(0,a.life)*125);
    x.beginPath();x.fillStyle='rgba(255,'+yesil+',12,'+alfa+')';x.ellipse(a.x,a.y,r*.58,r,0,0,Math.PI*2);x.fill();
  }else{
    const g=x.createRadialGradient(a.x,a.y,0,a.x,a.y,r);
    g.addColorStop(0,'rgba(255,255,205,'+Math.min(1,Math.max(0,a.life))+')');
    g.addColorStop(.24,'rgba(255,218,65,'+Math.max(0,a.life*.98)+')');
    g.addColorStop(.58,'rgba(255,82,8,'+Math.max(0,a.life*.84)+')');
    g.addColorStop(1,'rgba(120,0,0,0)');
    x.beginPath();x.fillStyle=g;x.ellipse(a.x,a.y,r*.68,r,0,0,Math.PI*2);x.fill();
  }
  if(a.life<=0||a.y<h*.25)alev.splice(i,1);
}
}

function kivilcimPatlat(e){
const adet=Math.floor(PERFORMANS_MODU?(7+e*13):(12+e*24));
const kivilcimLimiti=PERFORMANS_MODU?45:90;
for(let i=0;i<adet&&kivilcim.length<kivilcimLimiti;i++){
  const aci=rnd(Math.PI*1.08,Math.PI*1.92),hiz=rnd(3.2,8.5)*(1+e*.8);
  kivilcim.push({x:w/2+rnd(-w*.16,w*.16),y:h*.78+rnd(-18,18),vx:Math.cos(aci)*hiz,vy:Math.sin(aci)*hiz-rnd(1,4),life:1,s:rnd(1.5,4.5)});
}
}

function kivilcimCiz(){
for(let i=kivilcim.length-1;i>=0;i--){
  const p=kivilcim[i];p.x+=p.vx;p.y+=p.vy;p.vy+=.075;p.vx*=.992;p.life-=.025;
  x.beginPath();x.strokeStyle='rgba(255,220,90,'+Math.max(0,p.life)+')';x.lineWidth=p.s;
  x.moveTo(p.x,p.y);x.lineTo(p.x-p.vx*2.4,p.y-p.vy*2.4);x.stroke();
  if(p.life<=0||p.y>h+20||p.x<-20||p.x>w+20)kivilcim.splice(i,1);
}
}

function ocean(t){
// Tüm ekranı hafif deniz mavisine boyayan derinlik katmanı.
const derinlik=x.createLinearGradient(0,0,0,h);
derinlik.addColorStop(0,'rgba(0,35,78,.03)');
derinlik.addColorStop(.45,'rgba(0,95,165,'+(.06+enerji*.06)+')');
derinlik.addColorStop(1,'rgba(0,125,210,'+(.34+enerji*.18)+')');
x.fillStyle=derinlik;x.fillRect(0,0,w,h);

for(let j=0;j<5;j++){
  const bassYukselis=(bass?enerji*enerji:enerji*.55);
  const y0=h*(.56+j*.082)-bassYukselis*(42+j*10),amp=15+j*7+bassYukselis*(48+j*10),sp=t*(.00065+j*.00016)*(1+bassYukselis*.8);
  x.beginPath();x.moveTo(0,h);
  for(let xx=0;xx<=w;xx+=(PERFORMANS_MODU?14:6)){
    const yy=y0+Math.sin(xx*.010+sp*(j+1))*amp+Math.sin(xx*.022-sp*.9)*amp*.34;
    x.lineTo(xx,yy);
  }
  x.lineTo(w,h);x.closePath();
  x.fillStyle='rgba('+(8+j*7)+','+(90+j*18)+','+(175+j*15)+','+(.22+j*.085)+')';x.fill();
  x.strokeStyle='rgba(120,235,255,'+(.20+enerji*.22)+')';x.lineWidth=1.2+enerji*1.8;x.stroke();
}
const balonLimit=PERFORMANS_MODU
  ? 28+Math.floor(enerji*25)
  : (ortalamaFps<42?42:ortalamaFps<52?58:75)+Math.floor(enerji*(ortalamaFps<42?40:75));
while(balon.length<balonLimit)balon.push({x:Math.random()*w,y:rnd(h*.58,h+60),s:rnd(2,12),v:rnd(.45,1.8),faz:rnd(0,Math.PI*2)});
for(let i=balon.length-1;i>=0;i--){
  const b=balon[i];b.y-=b.v*(1+enerji*2.5);b.x+=Math.sin(t*.002+b.faz+b.y*.01)*.7;
  x.beginPath();x.strokeStyle='rgba(175,245,255,'+(.36+enerji*.38)+')';x.lineWidth=1.2;
  x.arc(b.x,b.y,b.s*(1+enerji*.5),0,Math.PI*2);x.stroke();
  if(b.y<h*.25)balon.splice(i,1);
}
}

function neon(t){
x.save();x.translate(w/2,h*.58);x.strokeStyle='rgba(0,255,190,'+(.18+enerji*.28)+')';x.lineWidth=1;
for(let i=-12;i<=12;i++){x.beginPath();x.moveTo(i*55,-h*.08);x.lineTo(i*150,h*.48);x.stroke()}
for(let j=0;j<12;j++){const yy=((j*55+t*.045)%660)-80;x.beginPath();x.moveTo(-w,yy);x.lineTo(w,yy);x.stroke()}
x.restore();
}

function tunel(t){
const cx=w/2,cy=h/2;
for(let i=0;i<22;i++){const p=((i/22+t*.00045*(1+enerji*2))%1),r=p*Math.max(w,h)*.66;x.beginPath();x.strokeStyle='rgba(255,130,40,'+((1-p)*.55)+')';x.lineWidth=1+enerji*3;x.rect(cx-r,cy-r*.56,r*2,r*1.12);x.stroke()}
}

function aurora(t){
for(let k=0;k<(PERFORMANS_MODU?4:5);k++){x.beginPath();for(let xx=0;xx<=w;xx+=(PERFORMANS_MODU?22:10)){const yy=h*.28+k*42+Math.sin(xx*.008+t*.0012+k)*35+Math.sin(xx*.021-t*.0007)*12;x.lineTo(xx,yy)}x.strokeStyle='rgba('+(60+k*25)+','+(255-k*15)+','+(170+k*12)+','+(.11+enerji*.12)+')';x.lineWidth=18+enerji*20;x.stroke()}
}

function laser(t){
const cx=w/2,cy=h/2,n=18;
for(let i=0;i<n;i++){const a=t*.0005+i*Math.PI*2/n,r=Math.min(w,h)*(.2+energySafe()*.08);x.beginPath();x.moveTo(cx+Math.cos(a)*r,cy+Math.sin(a)*r);x.lineTo(cx+Math.cos(a)*w,cy+Math.sin(a)*h);x.strokeStyle='rgba(255,40,120,'+(.12+enerji*.25)+')';x.lineWidth=1+enerji*2.5;x.stroke()}
}
function energySafe(){return Number.isFinite(enerji)?enerji:0}

function meteorCiz(){
for(let i=meteor.length-1;i>=0;i--){const p=meteor[i];p.x+=p.vx*(1+enerji*1.4);p.y+=p.vy*(1+enerji*1.4);p.life-=.015;const g=x.createLinearGradient(p.x,p.y,p.x-p.vx*7,p.y-p.vy*7);g.addColorStop(0,'rgba(255,255,255,'+p.life+')');g.addColorStop(.25,'rgba(180,130,255,'+(p.life*.8)+')');g.addColorStop(1,'rgba(100,50,255,0)');x.strokeStyle=g;x.lineWidth=2.2+enerji*2.5;x.beginPath();x.moveTo(p.x,p.y);x.lineTo(p.x-p.vx*7,p.y-p.vy*7);x.stroke();if(p.life<=0||p.x>w+150||p.y>h+150)meteor.splice(i,1)}
}

function anim(t){
if(!sayfaGorunur)return;
requestAnimationFrame(anim);
if(sonKare&&t-sonKare<KARE_ARALIGI)return;
if(sonKare){const anlik=1000/Math.max(1,t-sonKare);ortalamaFps=ortalamaFps*.94+Math.min(75,anlik)*.06}
sonKare=t;
enerji+=(hedef-enerji)*.16;if(!calisiyor)hedef*=.94;
x.clearRect(0,0,w,h);parilti();
const m=aktifMod();
if(m==='inferno')inferno(t);
else if(m==='ocean')ocean(t);
else if(m==='neon')neon(t);
else if(m==='tunel')tunel(t);
else if(m==='aurora')aurora(t);
else if(m==='laser')laser(t);
else cosmos(t);
if(m==='inferno')kivilcimCiz();
meteorCiz();
}

resize();renk();setInterval(durum,DURUM_ARALIGI);durum();requestAnimationFrame(anim);
</script>
</body>
</html>
''';
