// Generate both languages from the same inputs. No network or third-party packages.
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { home } from './home.mjs';
import { guides } from './guides.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const read = path => readFileSync(join(here, path), 'utf8');
const base = 'https://montaneh.github.io/lidbrew-site/';
const repo = 'https://github.com/montaneh/lidbrew';
// A newer source build must not advertise a DMG that has not shipped yet.
const version = read('../RELEASES.md').match(/^## (\d+\.\d+\.\d+) · Build \d+/m)[1];
if (process.argv.includes('--version')) { console.log(version); process.exit(0); }
const dmgFile = 'LidBrew-'+version+'-universal.dmg';
const files = ['site.css','site.js','mark.png','dawn.webp','dawn-small.webp','before-after.webp','overnight.webp','share-en.png','share-zh.png'];
const urls = [];
const escape = s => s.replaceAll('&','&amp;').replaceAll('"','&quot;').replaceAll('<','&lt;').replaceAll('>','&gt;');
const json = obj => JSON.stringify(obj).replaceAll('<','\\u003c');
const check = process.argv.includes('--check') || process.argv.includes('--manifest');
function emit(name,html){
  const path = join(here,'../website',name);
  if (html.includes('{{') || html.includes('undefined') || /data-t=/.test(html)) throw Error('Incomplete page '+name);
  if (check) {
    if (readFileSync(path,'utf8') !== html) throw Error('Regenerate '+name+' with node WebsiteSource/build.mjs');
  } else {
    mkdirSync(dirname(path),{recursive:true});
    writeFileSync(path,html);
  }
  files.push(name);
}
function tpl(name,vars){
  const get = k => {
    if (typeof vars[k] !== 'string') throw Error('Missing template field '+k);
    return vars[k];
  };
  return read(name+'.html')
    .replace(/ data-t="(\w+)">/g, (_,key) => '>'+escape(get(key)))
    .replace(/{{(\w+)}}/g, (_,key) => get(key));
}
const icon = key => '<svg aria-hidden="true"><use href="#'+key+'"/></svg>';
function render(zh, guide, articles){
  const t = (en,cn) => zh ? cn : en;
  const lang = t('en','zh-CN');
  const downloadURL = 'https://lidbrew-downloads.sedanhmt.workers.dev/site/'+t('en','zh')+'/'+dmgFile;
  const contact = 'https://montaneh.github.io/?lang='+t('en','zh')+'#connect';
  const route = guide?.path ?? '';
  const dir = t('','zh/')+route;
  const root = '../'.repeat(route.split('/').length-1) || './';
  const assets = '../'.repeat(dir.split('/').length-1) || './';
  const other = assets + t('zh/','') + route;
  const enURL = base+route, cnURL = base+'zh/'+route, url = base+dir;
  const share = base+t('share-en.png','share-zh.png');
  const title = guide ? guide.title+' · LidBrew' : t(
    'LidBrew — Run Codex & Claude Code With Your MacBook Closed',
    'LidBrew｜MacBook 合盖运行 Codex 和 Claude Code，随时在线或完工后睡眠');
  const appDescription = t(
    'Keep your MacBook awake for local Codex and Claude Code tasks with the lid closed. Turn off Stay online to let it sleep after the last tracked task.',
    'LidBrew 是开源 Mac 菜单栏工具。授权后可合盖运行 Codex 和 Claude Code，支持温度和任务停滞保护。默认接电时随时在线，关闭后可在任务结束时恢复睡眠。');
  const description = guide?.description ?? guide?.intro ?? t(
    'Keep Codex and Claude Code running with your MacBook closed. Use Codex remote access to pick up the same task on your phone, or let your Mac sleep when done.',
    'LidBrew 让 MacBook 合盖后继续运行 Codex 和 Claude Code。设置好 Codex 远程连接，就能用手机接着做 Mac 上的任务。想让 Mac 忙完就睡，关闭「随时在线」即可。');
  const homeURL = zh ? base+'zh/' : base;
  const crumbs = guide ? {'@type':'BreadcrumbList','@id':url+'#trail',itemListElement:[
    {'@type':'ListItem',position:1,name:'LidBrew',item:homeURL},
    {'@type':'ListItem',position:2,name:guide.label,item:url}
  ]} : null;
  const data = {'@context':'https://schema.org','@graph':[
    {'@type':'WebPage','@id':url+'#page',url,name:title,description,inLanguage:lang,about:{'@id':base+'#app'},
     ...(crumbs ? {breadcrumb:{'@id':crumbs['@id']}} : {mainEntity:{'@id':base+'#app'}})},
    ...(crumbs ? [crumbs] : []),
    {'@type':'SoftwareApplication','@id':base+'#app',name:'LidBrew',url:base,description:appDescription,
     operatingSystem:'macOS 14+',applicationCategory:'UtilitiesApplication',softwareVersion:version,
     isAccessibleForFree:true,offers:{'@type':'Offer',price:'0',priceCurrency:'USD',url:homeURL+'#install'},
     sameAs:[repo,'https://www.producthunt.com/products/lidbrew'],
     downloadUrl:base+dmgFile,image:base+'mark.png',subjectOf:{'@id':repo+'#source'},
     author:{'@type':'Person',name:'Montane',url:'https://montaneh.github.io/'}},
    {'@type':'SoftwareSourceCode','@id':repo+'#source',name:'LidBrew',codeRepository:repo,programmingLanguage:'Swift'}
  ]};
  const vars = {
    ...Object.fromEntries(Object.entries(home(version)).map(([k,v]) => [k,v[+zh]])),
    repo,root,assets,dmgFile,downloadURL,mirror:t('Alternative download','备用下载'),other,otherLang:t('zh-CN','en'),switch:t('中文','EN'),close:t('Close','关闭'),
    guides:t('Guides','指南'),build:t('Build from source','从源码构建'),rights:t('Code & artwork rights','代码与素材授权'),
    buildURL:repo+t('#build-from-source','/blob/main/README.zh-CN.md#从源码构建'),
    seeTest:t('Read the sleep test →','查看睡眠测试 →'),
    demoLabel:t('Interactive demo with sample tasks','交互演示，任务为示例'),prev:t('Previous step','上一步'),next:t('Next step','下一步'),
    running:t('Running','生成中'),taskCount:t('Active tasks · 3','运行中 · 3')
  };
  vars.header = tpl('header',vars);
  const links = articles.filter(x=>x!==guide).map(a =>
    '<a class="tile" href="'+root+a.path+'"><strong>'+a.label+'<span aria-hidden="true">↗</span></strong><span>'+a.teaser+'</span></a>').join('\n');
  const guideLinks = '<section id="guides" class="wrap block"><div class="kicker">'+vars.guides+'</div><h2>'+
    (guide ? t('Read next','继续阅读') : t('Choose how your Mac stays awake.','选择适合你的防睡眠方式。'))+'</h2><div class="tiles">'+links+'</div></section>';
  let body;
  if (guide) {
    const sections = guide.sections.map(([h,p,id])=>'<section'+(id?' id="'+escape(id)+'"':'')+'><h2>'+h+'</h2>'+(p.startsWith('<ol>')?p:'<div>'+p+'</div>')+'</section>').join('\n');
    body = `<div class="guideTop" id="top">${vars.header}
      <div class="reading"><div class="kicker"><a href="${root}">LidBrew</a> / ${guide.label}</div>
      <h1>${guide.title}</h1><p>${guide.intro}</p>
      <small>${guide.reviewed ?? t('Source reviewed Dec 29, 2026','源码核对于 2026 年 12 月 29 日')} · LidBrew ${version}</small></div></div>
      <main><article class="reading">
      ${sections}
      <aside>${t('Before packing your MacBook, stop protection and confirm it has gone to sleep. LidBrew cannot detect a bag.','装包前请结束守护并确认 Mac 已睡眠。LidBrew 无法检测电脑是否已装包。')}</aside>
      <div class="refs">${t('Source','查看源码')} · ${guide.refs.join(' ')}</div>
      <div class="start"><a class="dark get" href="${root}#install">${vars.get}</a><a href="${vars.buildURL}">${vars.build} ↗</a></div>
      <small>${vars.platform}</small></article>${guideLinks}</main>`;
  } else {
    const [mode,state,detail,policy,elapsed] = vars.states[0];
    const panels = (items,icons) => items.map(([h,p],i)=>'<div>'+(icons?icon(icons[i]):'')+'<h3>'+h+'</h3><p>'+p+'</p></div>').join('\n');
    const tags = ['phone','remote','after-tasks','menu-bar','updates','remove','clients','display','history','privacy','limits','safety','permissions','heat'];
    if (vars.questions.length !== tags.length) throw Error('Missing FAQ anchor');
    const clients = [
      ['Codex',t('Direct','直接识别'),'guides/codex/'],
      ['Claude Code · Antigravity',t('Connect & restart','连接后重启'),'compatibility/'],
      [t('Gemini · Doubao · Grok Bot','Gemini · 豆包 · Grok Bot'),t('Experimental','实验性支持'),'compatibility/']
    ];
    body = tpl('home',{...vars,mode,state,detail,policy,elapsed,guideLinks,
      defaultOutcome:escape(vars.outcomes[3]),outcomes:json(vars.outcomes),
      guardCards:vars.guards.map(([id,label,value,unit,copy,link])=>
        '<article><h3>'+escape(label)+'</h3><div class="guardValue">'+escape(value)+'<span>'+escape(unit)+'</span></div>'+
        '<p>'+escape(copy)+'</p><a href="#'+id+'">'+escape(link)+' <span aria-hidden="true">→</span></a></article>').join('\n'),
      clients:'<div class="wrap clients">'+clients.map(([name,status,path])=>'<a href="'+path+'"><b>'+name+'</b><span>'+status+' ↗</span></a>').join('')+'</div>',
      steps:vars.states.map((v,i)=>'<button aria-pressed="'+(i===0)+'" aria-label="'+escape(v[1])+'" title="'+escape(v[1])+'"></button>').join(''),
      states:json(vars.states),flow:panels(vars.flow),cards:panels(vars.cards,['cup','moon','shield']),
      questions:vars.questions.map(([q,a],i)=>'<details id="'+tags[i]+'"><summary>'+escape(q)+'</summary><p>'+escape(a)+'</p></details>').join('\n')
    });
  }
  const previewAlt = t('LidBrew for Mac. Tracked AI tasks run with the lid closed.','LidBrew 让 Mac 合盖后继续运行已跟踪的 AI 任务。');
  const html = `<!doctype html>
<html lang="${lang}"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${escape(title)}</title>
<meta name="description" content="${escape(description)}">
<link rel="canonical" href="${url}">
<link rel="alternate" hreflang="en" href="${enURL}">
<link rel="alternate" hreflang="zh-Hans" href="${cnURL}">
<link rel="alternate" hreflang="x-default" href="${enURL}">
<meta property="og:site_name" content="LidBrew"><meta property="og:type" content="${guide?'article':'website'}">
<meta property="og:locale" content="${t('en_US','zh_CN')}"><meta property="og:url" content="${url}">
<meta property="og:title" content="${escape(title)}"><meta property="og:description" content="${escape(description)}">
<meta property="og:image" content="${share}"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta property="og:image:alt" content="${previewAlt}">
<meta name="twitter:card" content="summary_large_image"><meta name="twitter:image" content="${share}">
<meta name="twitter:title" content="${escape(title)}"><meta name="twitter:description" content="${escape(description)}">
<script type="application/ld+json">${json(data)}</script>
<script>
(() => {
  const params = new URLSearchParams(location.search);
  const lang = params.get('lang')?.toLowerCase().split('-')[0];
  if (lang !== 'zh' && lang !== 'en') return;
  params.delete('lang');
  const url = new URL(lang === 'zh' ? '${assets}zh/${route}' : '${assets}${route}', location.href);
  url.search = params;
  url.hash = location.hash;
  location.replace(url.href);
})();
</script>
<link rel="icon" href="${assets}mark.png">
${guide?'':`<link rel="preload" href="${assets}dawn-small.webp" as="image" media="(max-width:830px)">
<link rel="preload" href="${assets}dawn.webp" as="image" media="(min-width:831px)">`}
<link rel="stylesheet" href="${assets}site.css?v=14">
<noscript><style>#play,.demoControls,#try-controls{display:none}</style></noscript>
<script defer src="${assets}site.js?v=12"></script></head>
<body>${read('icons.svg')}${body}
<footer class="wrap"><a class="brand" href="${root}"><img src="${assets}mark.png" alt=""><div>LidBrew<small>© 2026 Montane</small></div></a>
<div class="refs"><a href="${repo}">GitHub</a><a href="${repo}/issues">${t('Feedback','问题反馈')}</a>
<a href="${repo}/blob/main/RELEASES.md">${t('Release notes','版本说明')}</a><a href="${root}#permissions">${t('Permissions','权限')}</a><a href="${root}#remove">${t('Uninstall','卸载')}</a></div>
<a class="author" href="${contact}" target="_blank" rel="noopener noreferrer">${t('Contact Montane','联系作者 Montane')} <span aria-hidden="true">↗</span></a><a href="#top">${vars.top}</a></footer>
${tpl('dialog',vars)}
</body></html>
`;
  emit(dir+'index.html',html);
  urls.push(url);
}

// Public ownership proof for this Pages prefix only. Keep it out of the sitemap.
const verification = 'google240cbe3e1e189475.html';
emit(verification, 'google-site-verification: '+verification);

for (const zh of [false,true]) {
  const articles = guides(zh);
  for (const guide of [null,...articles]) render(zh,guide,articles);
}
emit('sitemap.xml','<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n'+
  urls.map(url=>'  <url><loc>'+url+'</loc></url>').join('\n')+'\n</urlset>\n');
if (check) for(const path of files) if (!existsSync(join(here,'../website',path))) throw Error('Missing asset '+path);
if (process.argv.includes('--manifest')) console.log(files.join('\n'));
