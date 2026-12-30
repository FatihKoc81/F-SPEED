import test from 'node:test';
import assert from 'node:assert/strict';
import http from 'node:http';
import {WebSocket} from 'ws';
import {attachFspeed} from './server.mjs';
const key='ABCD2345', host='ABCD2345EFGH',guest='BCDE2345FGHJ',third='CDEF2345GHJK';
function recv(ws,match,ms=3000){return new Promise((ok,fail)=>{let timer=setTimeout(()=>{ws.off('message',cb);fail(Error('message timeout'));},ms);function cb(x){let d=JSON.parse(x);if(match(d)){clearTimeout(timer);ws.off('message',cb);ok(d);}}ws.on('message',cb);});}
async function connect(url,peer,hosting,resume=''){let ws=new WebSocket(url);await new Promise((ok,fail)=>{ws.once('open',ok);ws.once('error',fail);});let response=recv(ws,x=>x.control);ws.send(JSON.stringify({control:'hello',room:key,peer,host:hosting,resume}));return [ws,await response];}
test('separate sockets, identity binding, stale state, room lock and resume',async()=>{
 const s=http.createServer();const relay=attachFspeed(s,{grace:2000,delay:40});
 await new Promise(ok=>s.listen(0,'127.0.0.1',ok));const url='ws://127.0.0.1:'+s.address().port+'/fspeed';
 try{
 const [a,ar]=await connect(url,host,true);assert.equal(ar.control,'ready');
 const [b,br]=await connect(url,guest,false);assert.equal(br.control,'ready');
 assert.notEqual(ar.resume,br.resume);
 let packet=recv(a,x=>x.k==='join');b.send(JSON.stringify({p:guest,k:'join',d:[guest,0,0,0,0,0,0]}));assert.equal((await packet).p,guest);
 const forgery=[];a.on('message',x=>forgery.push(JSON.parse(x)));
 b.send(JSON.stringify({p:host,k:'list',m:[]}));
 const race='JKLM2345NPQR';
 packet=recv(b,x=>x.k==='list');a.send(JSON.stringify({p:host,k:'list',r:race,m:[[host,0,0,0,0,0,0],[guest,0,0,0,0,0,0]],s:[0,1,0,0],go:0}));await packet;
 const [c,cr]=await connect(url,third,false);assert.equal(cr.control,'error');c.close();
 packet=recv(b,x=>x.k==='state');a.send(JSON.stringify({p:host,k:'state',r:race,v:[1,0,0,0,0,0,0,10000,0,0,1,0,0]}));await packet;
 a.send(JSON.stringify({p:host,k:'state',r:race,v:[0,0,0,0,0,0,0,10000,0,0,1,0,0]}));
 await new Promise(ok=>setTimeout(ok,100));assert(!forgery.some(x=>x.p===host));
 b.terminate();await new Promise(ok=>setTimeout(ok,100));const [b2,rr]=await connect(url,guest,false,br.resume);assert.equal(rr.resume,br.resume);assert(rr.reconnected);
 packet=recv(b2,x=>x.k==='state');a.send(JSON.stringify({p:host,k:'state',r:race,v:[2,100,0,0,0,0,0,10000,0,0,2,0,0]}));assert.equal((await packet).v[0],2);
 const [fake,fr]=await connect(url,guest,false,'0'.repeat(64));assert.equal(fr.control,'error');fake.close();
 b2.close();a.close();
 }finally{relay.close();await new Promise(ok=>s.close(ok));}
});
