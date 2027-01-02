// Run after "node WebsiteSource/build.mjs --check". No DMG or network needed.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
const read = file => readFileSync(new URL('../website/'+file,import.meta.url),'utf8');
const site = 'https://montaneh.github.io/lidbrew-site/';
const pages = new Map();
for(const [,url] of read('sitemap.xml').matchAll(/<loc>(.*?)<\/loc>/g)){
  assert.ok(url.startsWith(site) && !/[?#]/.test(url) && url.endsWith('/'),url);
  assert.ok(!pages.has(url),'Duplicate URL: '+url);
  pages.set(url,read(url.slice(site.length)+'index.html'));
}
assert.equal(pages.size,12);
const titles = new Set(), descriptions = new Set();
assert.equal(read('google240cbe3e1e189475.html'),'google-site-verification: google240cbe3e1e189475.html');
const dmgs = new Set();
for(const [url,html] of pages){
  const zh = url.startsWith(site+'zh/');
  const route = url.slice((site+(zh?'zh/':'')).length);
  const alt = site+(zh?'':'zh/')+route;
  assert.ok(pages.has(alt),alt);
  assert.ok(html.includes('<html lang="'+(zh?'zh-CN':'en')+'">'));
  assert.ok(html.includes('<link rel="canonical" href="'+url+'">'),url);
  for (const [code,dir] of [['en',''],['zh-Hans','zh/'],['x-default','']])
    assert.ok(html.includes('hreflang="'+code+'" href="'+site+dir+route+'"'));
  assert.ok(html.includes('property="og:url" content="'+url+'"'));
  assert.ok(html.includes('property="og:image" content="'+site+'share-'+(zh?'zh':'en')+'.png"'));
  assert.equal((html.match(/<h1>.+?<\/h1>/g)||[]).length,1);
  assert.equal((html.match(/<details /g)||[]).length,route?0:14);
  if (!route) {
    assert.ok(html.includes('<details id="phone">') && html.includes('<details id="remote">'),url);
    assert.ok(html.includes('href="guides/codex/#phone"'),url);
    const guard = html.match(/<section id="safeguards"[\s\S]*?<\/section>/)?.[0];
    assert.ok(guard && html.indexOf(guard)<html.indexOf('id="stay-online"'),url);
    assert.ok(html.slice(0,html.indexOf(guard)).includes('href="#safeguards"'));
    for(const [value,unit,id] of [['85','°C','heat'],['30',zh?'分钟':'min','limits'],['60',zh?'秒':'sec','after-tasks']]){
      assert.ok(guard.split('</article>').some(card=>card.includes(value+'<span>'+unit+'</span>') && card.includes('href="#'+id+'"')),id);
    }
    assert.ok(guard.includes(zh?'先关掉「随时在线」':'Turn off Stay online'));
    assert.ok(html.includes('id="stay-online"') && html.includes(zh?'随时在线':'Stay online'));
    assert.equal((html.match(/role="switch"/g)||[]).length,2);
    const outcomes = JSON.parse(html.match(/id="outcomes" type="application\/json">(.+?)<\/script>/)[1]);
    assert.equal(new Set(outcomes).size,4);
    assert.ok(html.includes('id="result">'+outcomes[3]+'</output>'));
  }
  assert.ok(html.includes('href="https://github.com/montaneh/lidbrew"'));
  const graph = JSON.parse(html.match(/<script type="application\/ld\+json">(.+?)<\/script>/)[1])['@graph'];
  const app = graph.find(x=>x['@type']==='SoftwareApplication');
  const page = graph.find(x=>x['@type']==='WebPage');
  assert.equal(page.url,url);
  for (const [seen,value] of [[titles,page.name],[descriptions,page.description]]) {
    assert.ok(value && !seen.has(value),url);
    seen.add(value);
  }
  const homeURL = site+(zh?'zh/':'');
  assert.equal(app.isAccessibleForFree,true);
  assert.equal(app.offers.price,'0');
  assert.equal(app.offers.url,homeURL+'#install');
  if (route) {
    const crumbs = graph.find(x=>x['@type']==='BreadcrumbList');
    assert.equal(page.breadcrumb['@id'],crumbs['@id']);
    assert.deepEqual(crumbs.itemListElement.map(x=>x.item),[homeURL,url]);
  } else assert.equal(page.mainEntity['@id'],app['@id']);
  if (route==='guides/caffeinate/') {
    for (const sample of ['caffeinate -i -t 1800','caffeinate -i -w 1234','caffeinate -i make','id="builder" hidden']) assert.ok(html.includes(sample));
  } else assert.ok(html.includes('guides/caffeinate/'));
  assert.equal(app['@id'],site+'#app');
  assert.equal(app.downloadUrl,site+'LidBrew-'+app.softwareVersion+'-universal.dmg');
  const lang = zh ? 'zh' : 'en';
  const author = 'https://montaneh.github.io/?lang='+lang+'#connect';
  assert.equal(app.author.url,'https://montaneh.github.io/');
  assert.ok(html.includes('<a class="author" href="'+author+'"'));
  const tracked = 'https://lidbrew-downloads.sedanhmt.workers.dev/site/'+lang+'/LidBrew-'+app.softwareVersion+'-universal.dmg';
  dmgs.add(app.downloadUrl);
  for(const [,href] of html.matchAll(/<a [^>]*href="([^"]*)"/g)){
    const linked = new URL(href,url);
    if (linked.href===author || linked.href===tracked) continue;
    if(linked.host==='github.com')continue;
    if(linked.href===app.downloadUrl || linked.href===site+'SHA256.txt')continue;
    const id=linked.hash.slice(1);
    linked.hash='';
    assert.ok(pages.has(linked.href),url+' → '+href);
    if(id)assert.ok(pages.get(linked.href).includes('id="'+id+'"'),url+' → '+href);
  }
  assert.equal(new URL(html.match(/id="lang"[^>]*href="([^"]+)"/)[1],url).href,alt);
  const downloads = [...html.matchAll(/<a [^>]*href="([^"]+)" download/g)].map(m=>new URL(m[1],url).href);
  assert.deepEqual(downloads,route ? [tracked,app.downloadUrl] : [tracked,app.downloadUrl,tracked,app.downloadUrl]);
}
assert.equal(dmgs.size,1);
console.log('Checked '+pages.size+' static pages, language pairs, metadata, fragments and installer links.');
