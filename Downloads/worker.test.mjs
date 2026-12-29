import {test} from 'node:test';
import assert from 'node:assert/strict';
import worker from './worker.mjs';

const file = 'LidBrew-2.5.0-universal.dmg';
const path = '/site/en/' + file;
const origin = 'https://montaneh.github.io/lidbrew-site/' + file;
const bytes = Uint8Array.of(1,2,3,4);
globalThis.IdentityTransformStream = TransformStream;
globalThis.FixedLengthStream = class extends TransformStream {
  constructor(expected) {
    let size = 0;
    super({
      transform(chunk,c) { size += chunk.length; c.enqueue(chunk); },
      flush() { assert.equal(size,expected); }
    });
  }
};
async function run(t, options={}) {
  const {route=path,headers={},method='GET',status=200,length=4} = options;
  const writes=[], jobs=[];
  const oldFetch=globalThis.fetch;
  t.after(()=>{globalThis.fetch=oldFetch;});
  globalThis.fetch = async (url,init)=>{
    assert.equal(url,origin);
    assert.equal(init.headers.has('cookie'),false);
    if (options.offline) throw new Error('offline');
    const h = {'Content-Type':'application/octet-stream'};
    if(length) h['Content-Length']=String(length);
    return new Response(method==='HEAD'?null:bytes,{status,headers:h});
  };
  const DB={prepare:()=>({bind:(...params)=>({async run(){
    if(options.dbFailure) throw new Error('write failed');
    writes.push(params);
  }})})};
  const request=new Request('https://downloads.example'+route,{headers,method});
  const response=await worker.fetch(request,{DB},{waitUntil(job){jobs.push(job);}});
  if(options.cancel) await response.body.cancel();
  else if(length===5) await assert.rejects(response.arrayBuffer());
  else if(response.ok && method==='GET') assert.deepEqual(new Uint8Array(await response.arrayBuffer()),bytes);
  await Promise.all(jobs);
  return {response,writes};
}
test('counts full responses with and without Content-Length',async t=>{
  for(const length of [4,0]) {
    const {writes,response}=await run(t,{length,headers:{Cookie:'ignored'}});
    assert.deepEqual(writes,[['2.5.0','site','en']]);
    assert.equal(response.headers.get('Content-Disposition'),'attachment; filename="'+file+'"');
  }
  const {writes}=await run(t,{route:'/github/zh/'+file+'?utm_source=ignored'});
  assert.deepEqual(writes,[['2.5.0','github','zh']]);
});
test('no counts for probes, partial transfers, cancellation, bots or privacy signals',async t=>{
  for(const options of [{method:'HEAD'},{status:206},{cancel:true},{length:5},
    ...[{DNT:'1'},{'Sec-GPC':'1'},{'Sec-Purpose':'prefetch'},{'User-Agent':'Googlebot/2.1'},{Range:'bytes=3-'}].map(headers=>({headers}))]){
    assert.deepEqual((await run(t,options)).writes,[]);
  }
});
test('no public stats or arbitrary proxy, fallback to original on origin errors',async t=>{
  for(const route of ['/stats','/','/site/en/package.zip','/site/en/'+file+'/other']){
    assert.equal((await run(t,{route})).response.status,404);
  }
  assert.equal((await run(t,{method:'POST'})).response.status,405);
  for(const options of [{offline:true},{status:503},{headers:{Range:'bytes=2-'}}]) {
    const {response,writes}=await run(t,options);
    assert.equal(response.headers.get('location'),origin);
    assert.deepEqual(writes,[]);
  }
});
test('D1 errors never break downloads',async t=>{
  const {response,writes}=await run(t,{dbFailure:true});
  assert.equal(response.status,200);
  assert.deepEqual(writes,[]);
});
