// Serve only LidBrew installers, never an arbitrary URL. The signed Sparkle
// feed and the direct Pages fallback do not pass through this endpoint.
const origin = 'https://montaneh.github.io/lidbrew-site/';
const route = /^\/(site|github|check)\/(en|zh)\/(LidBrew-(\d{1,3}\.\d{1,3}\.\d{1,3})-universal\.dmg)$/;
const increment = `INSERT INTO downloads(day,version,channel,language,total)
  VALUES(date('now','+8 hours'),?,?,?,1)
  ON CONFLICT(day,version,channel,language) DO UPDATE SET total = total + 1`;

function eligible(request) {
  const h = request.headers;
  return request.method === 'GET' && !h.has('Range') &&
    h.get('DNT') !== '1' && h.get('Sec-GPC') !== '1' &&
    !['Purpose','Sec-Purpose','X-Moz'].some(k => /prefetch|prerender|preview/i.test(h.get(k))) &&
    !/bot\b|crawler|spider|preview|slurp|headlesschrome|sparkle\//i.test(h.get('User-Agent'));
}

export default {
  async fetch(request, env, ctx) {
    const match = route.exec(new URL(request.url).pathname);
    if (!match) return new Response('Not found', {status:404});
    if (!['GET','HEAD'].includes(request.method)) {
      return new Response(null, {status:405,headers:{Allow:'GET, HEAD'}});
    }
    const [,channel,language,file,version] = match;
    const url = origin + file;
    // Let Pages handle resume requests directly. Its CDN may ignore Range
    // in a subrequest, e.g. when sending a chunked response.
    if (request.headers.has('Range')) return Response.redirect(url,307);
    const headers = new Headers({'Accept-Encoding':'identity'});
    let upstream;
    try {
      upstream = await fetch(url, {method:request.method, headers, redirect:'manual'});
    } catch {
      return Response.redirect(url,302);
    }
    if (![200,206,416].includes(upstream.status)) {
      await upstream.body?.cancel().catch(()=>{});
      return Response.redirect(url,302);
    }
    const output = new Headers({
      'Content-Type':'application/octet-stream',
      'Content-Disposition':'attachment; filename="' + file + '"',
      'Cache-Control':'private, no-store',
      'X-Content-Type-Options':'nosniff',
      'X-Robots-Tag':'noindex'
    });
    for (const key of ['Content-Range','Content-Length','Accept-Ranges','Last-Modified','ETag']) {
      if (upstream.headers.has(key)) output.set(key,upstream.headers.get(key));
    }
    const init = {headers:output,status:upstream.status};
    const size = Number(output.get('Content-Length'));
    if (!eligible(request) || upstream.status !== 200 || !upstream.body ||
        !/^application\/(octet-stream|x-apple-diskimage|x-diskcopy|x-dmg)\b/i.test(upstream.headers.get('Content-Type'))) {
      return new Response(upstream.body,init);
    }
    // The edge sometimes omits Content-Length. Enforce it when present.
    // Otherwise count successful EOF only. A browser save is not observable.
    const stream = size > 0 && Number.isSafeInteger(size) && !upstream.headers.has('Content-Encoding')
      ? new FixedLengthStream(size) : new IdentityTransformStream();
    const delivery = upstream.body.pipeTo(stream.writable);
    ctx.waitUntil(delivery.then(async () => {
      try {
        await env.DB.prepare(increment).bind(version,channel,language).run();
      } catch {
        console.error(JSON.stringify({event:'download_count_failed',version,channel,language}));
      }
    }, () => {}));
    return new Response(stream.readable,init);
  }
};
