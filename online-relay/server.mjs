import http from 'node:http';
import { randomBytes, timingSafeEqual } from 'node:crypto';
import { WebSocketServer, WebSocket } from 'ws';
const ROOM=/^[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{8}$/, PEER=/^[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{12}$/;
const MAX=3072, GRACE=20000, MAX_ROOMS=128, RATE=40;
const token=()=>randomBytes(32).toString('hex');
const same=(a,b)=>typeof a==='string'&&/^[a-f0-9]{64}$/.test(a)&&b.length===64&&timingSafeEqual(Buffer.from(a),Buffer.from(b));
export function attachFspeed(server, {path='/fspeed', grace=GRACE, delay=0}={}) {
 const wss=new WebSocketServer({noServer:true,maxPayload:MAX,perMessageDeflate:false});
 const rooms=new Map();
 function send(ws,x){if(ws?.readyState===WebSocket.OPEN&&ws.bufferedAmount<32768)ws.send(JSON.stringify(x));}
 function broadcast(room,msg,except){for(const p of room.members.values())if(p!==except){
    if(delay) setTimeout(()=>send(p.ws,msg),delay); else send(p.ws,msg);
 }}
 function remove(room,p){
    if(!room.members.has(p.uid))return;
    clearTimeout(p.expiry); room.members.delete(p.uid);
    broadcast(room,{p:p.uid,k:'bye'});
    if(p.uid===room.host){for(const q of room.members.values()){clearTimeout(q.expiry);send(q.ws,{control:'error',reason:'Kurucu odadan ayrıldı.'});q.ws?.close(4000,'host left');}rooms.delete(room.code);}
    if(!room.members.size)rooms.delete(room.code);
 }
 server.on('upgrade',(req,socket,head)=>{
    if(new URL(req.url,'http://localhost').pathname!==path)return;
    wss.handleUpgrade(req,socket,head,ws=>wss.emit('connection',ws,req));
 });
 wss.on('connection',ws=>{
    let room,p,helloTimer=setTimeout(()=>ws.close(4000,'hello timeout'),5000),rateStart=Date.now(),count=0;
    const reject=reason=>{send(ws,{control:'error',reason});ws.close(4000,'rejected');};
    ws.alive=true; ws.on('pong',()=>ws.alive=true); ws.on('error',()=>{});
    ws.on('message',raw=>{
       if(raw.length>MAX)return ws.close(1009);
       if(Date.now()-rateStart>=1000){rateStart=Date.now();count=0;}if(++count>RATE)return ws.close(1008,'rate');
       let d;try{d=JSON.parse(raw);}catch{return;} if(!d||typeof d!=='object'||Array.isArray(d))return;
       if(!p){
          if(d.control!=='hello'||!ROOM.test(d.room||'')||!PEER.test(d.peer||'')||typeof d.host!=='boolean')return reject('Geçersiz oda kodu.');
          room=rooms.get(d.room);
          if(room?.members.has(d.peer)){
             const existing=room.members.get(d.peer);
             if(!same(d.resume,existing.resume))return reject('Kimlik doğrulanamadı.');
             if(existing.ws?.readyState===WebSocket.OPEN)existing.ws.close(4001,'replaced');
             p=existing;clearTimeout(p.expiry);p.ws=ws;
          }else{
             if(d.resume)return reject('Oturum süresi doldu.');
             if(d.host){if(room||rooms.size>=MAX_ROOMS)return reject('Oda açılamadı. Yeni kod dene.');room={code:d.room,host:d.peer,members:new Map(),race:''};rooms.set(d.room,room);}
             else if(!room||room.race||room.members.size>=4)return reject('Oda bulunamadı, dolu veya yarış başladı.');
             p={uid:d.peer,resume:token(),ws,expiry:null,sequence:-1};room.members.set(p.uid,p);
          }
          clearTimeout(helloTimer);
          send(ws,{control:'ready',resume:p.resume,host:room.host,reconnected:!!d.resume});
          return;
       }
       if(p.ws!==ws)return;
       if(d.control==='leave'){remove(room,p);p=null;ws.close(1000);return;}
       if(d.p!==p.uid||typeof d.k!=='string')return;
       const host=p.uid===room.host;
       const allowed=new Set(['join','list','busy','ping','pong','loaded','alive','state','finish','bye']);
       if(!allowed.has(d.k)||(['list','busy','pong'].includes(d.k)&&!host))return;
       if(d.k==='bye'){remove(room,p);p=null;ws.close(1000);return;}
       if(d.k==='list'){
          if(!Array.isArray(d.m)||!d.m.length||d.m.length>4||d.m[0]?.[0]!==room.host||d.m.some(x=>!Array.isArray(x)||x.length!==7||!room.members.has(x[0])))return;
          if(d.r){if(!PEER.test(d.r)||room.race&&room.race!==d.r)return;room.race=d.r;}
       }
       if(['state','finish','loaded','alive'].includes(d.k)&&(!room.race||d.r!==room.race))return;
       if(d.k==='state'){
          if(!Array.isArray(d.v)||d.v.length!==13||d.v.some(v=>!Number.isFinite(v)||Math.abs(v)>1e12)||d.v[0]<=p.sequence)return;
          if(Math.hypot(d.v[1],d.v[2],d.v[3])>600000||Math.hypot(d.v[8],d.v[9])>2300)return;
          p.sequence=d.v[0];
       }
       broadcast(room,d,p);
    });
    ws.on('close',()=>{clearTimeout(helloTimer);if(p?.ws===ws){p.ws=null;p.expiry=setTimeout(()=>remove(room,p),grace);p.expiry.unref();}});
 });
 const heartbeat=setInterval(()=>{for(const ws of wss.clients){if(!ws.alive)ws.terminate();else{ws.alive=false;ws.ping();}}},10000);heartbeat.unref();
 return {rooms,wss,close(){clearInterval(heartbeat);for(const room of rooms.values())for(const p of room.members.values())clearTimeout(p.expiry);for(const ws of wss.clients)ws.terminate();wss.close();}};
}
if(import.meta.url==='file://'+process.argv[1]){
 const s=http.createServer((req,res)=>{if(req.url==='/health'||req.url==='/fspeed/health'){res.writeHead(200,{'content-type':'application/json'});res.end('{"ok":true,"service":"fspeed"}');}else{res.writeHead(404);res.end();}});
 attachFspeed(s,{delay:Number(process.env.QA_DELAY_MS||0)});s.listen(Number(process.env.PORT||8787),'0.0.0.0',()=>console.log('F-SPEED RELAY READY'));
}
