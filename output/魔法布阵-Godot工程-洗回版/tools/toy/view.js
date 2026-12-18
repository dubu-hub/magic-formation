// Keep the canvas full bleed. Only the Godot stage and loading controls use insets.
(() => {
  const probe = document.getElementById('insets');
  const loading = document.getElementById('loading');
  const edges = ['Top', 'Right', 'Bottom', 'Left'];
  let session = null, active = true, notify, scheduled, refreshTimer;
  const view = window.FormationView = {
    top: 0, right: 0, bottom: 0, left: 0,
    bindResize(fn) { notify = fn; schedule(); },
    async fullscreen() {
      const current = session;
      try {
        if (current && current.write) {
          const before = current.applied;
          await current.host.setContainerMode({orientation: 'landscape', immersive: true});
          // A resolved request is not confirmation. Read again if there was no push.
          if (current === session && current.applied === before) queueRefresh();
        } else if (document.fullscreenElement) {
          await document.exitFullscreen();
        } else if (document.documentElement.requestFullscreen) {
          await document.documentElement.requestFullscreen({navigationUI: 'hide'});
          if (screen.orientation && screen.orientation.lock) await screen.orientation.lock('landscape');
        }
      } catch (_) { /* Stay playable even when the host declines fullscreen. */ }
    }
  };
  function measure() {
    scheduled = 0;
    const css = getComputedStyle(probe);
    const area = session && session.state && session.state.safeArea;
    const w = Math.max(1, window.innerWidth), h = Math.max(1, window.innerHeight);
    for (const side of edges) {
      const key = side.toLowerCase(), dim = key === 'top' || key === 'bottom' ? h : w;
      // SDK values are CSS pixels, already including the capsule. A real zero clears old padding.
      const native = area && area[key];
      const px = Number.isFinite(native) && native >= 0 ? native : parseFloat(css['padding' + side]) || 0;
      const inset = Math.min(dim * 0.42, Math.max(0, px));
      view[key] = inset / dim;
      loading.style['padding' + side] = inset + 'px';
    }
    if (notify) notify();
  }
  function schedule() {
    if (active && !scheduled) scheduled = requestAnimationFrame(measure);
  }
  function apply(current, id, next) {
    // Never let an older read or a previous page instance overwrite a newer callback.
    if (current !== session || id <= current.applied || !next) return;
    current.applied = id;
    current.state = next;
    schedule();
  }
  async function readState(current) {
    if (!current.read || current !== session) return;
    const id = ++current.sequence;
    try { apply(current, id, await current.host.getContainerState()); }
    catch (_) { /* Keep the last good state, or CSS insets outside Toy. */ }
  }
  function queueRefresh() {
    schedule();
    const current = session;
    if (!current || !current.read) return;
    clearTimeout(refreshTimer);
    refreshTimer = setTimeout(() => readState(current), 140);
  }
  async function connect() {
    if (!active || !window.toy || session) return;
    const host = window.toy;
    const current = session = {host, sequence: 0, applied: 0};
    async function supported(method) {
      try { return typeof host[method] === 'function' && await host.isSupport(method); }
      catch (_) { return false; }
    }
    const [listen, read, write] = await Promise.all(
      ['onContainerChange', 'getContainerState', 'setContainerMode'].map(supported));
    if (session !== current) return;
    current.read = read;
    current.write = write;
    // Start the snapshot first, then subscribe without waiting on the bridge.
    const initial = readState(current);
    if (listen) {
      try {
        current.off = host.onContainerChange(next => apply(current, ++current.sequence, next));
      } catch (_) { /* Resize and resume still request snapshots. */ }
    }
    if (!write) return;
    // Only bound the wait before requesting landscape. A late snapshot is still useful.
    await Promise.race([initial, new Promise(resolve => setTimeout(resolve, 450))]);
    if (current !== session) return;
    const state = current.state;
    if (state && (state.deviceType === 'desktop' || (state.orientation === 'landscape' && state.immersive))) return;
    await view.fullscreen();
  }
  measure();
  window.addEventListener('resize', queueRefresh);
  window.addEventListener('orientationchange', queueRefresh);
  document.addEventListener('fullscreenchange', queueRefresh);
  if (window.visualViewport) window.visualViewport.addEventListener('resize', queueRefresh);
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden && active) { connect(); queueRefresh(); }
  });
  window.addEventListener('pagehide', () => {
    active = false;
    const previous = session;
    session = null;
    clearTimeout(refreshTimer);
    cancelAnimationFrame(scheduled);
    scheduled = 0;
    if (previous && typeof previous.off === 'function') {
      try { previous.off(); } catch (_) { /* The native bridge may already be gone. */ }
    }
  });
  window.addEventListener('pageshow', () => {
    active = true;
    connect();
    schedule();
  });
  if (window.toy) connect();
  else if (location.protocol === 'https:' || /biliapp|biliandroid|biliios|bilibili/i.test(navigator.userAgent)) {
    const sdk = document.createElement('script');
    sdk.async = true;
    sdk.src = 'https://s1.hdslb.com/bfs/seed/toy/app/sdk/toy-sdk.js';
    sdk.onload = connect;
    document.head.appendChild(sdk);
  }
})();

// Only the Godot loader uses this. The host need not serve Content-Encoding headers.
async function loadFormationAsset(file) {
  if(file!=='index.wasm') return fetch(file);
  const asset=await fetch('./__WASM__');
  if(!asset.ok) return asset;
  const headers={'Content-Type':'application/wasm'};
  if(typeof DecompressionStream==='function') return new Response(asset.body.pipeThrough(new DecompressionStream('gzip')),{headers});
  return new Response(pako.ungzip(new Uint8Array(await asset.arrayBuffer())),{headers});
}
