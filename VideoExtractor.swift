import Foundation

enum VideoExtractor {
    /// documentStart 注入：捕获 JS 报错、loader 生命周期、全部 fetch/XHR、路由 hash、DOM 尺寸（调试用）
    static let debugScript = """
    (function(){
      var count = 0;
      function post(msg){
        if (count > 400) return;
        count++;
        try { window.webkit.messageHandlers.debug.postMessage(String(msg)); } catch(e){}
      }
      window.addEventListener('error', function(e){
        post('[error] ' + e.message + ' @ ' + (e.filename||'') + ':' + (e.lineno||0));
      });
      window.addEventListener('unhandledrejection', function(e){
        var r = e.reason;
        post('[reject] ' + (r && r.message ? r.message : String(r)));
      });
      var oc = console.log, oe = console.error, ow = console.warn;
      console.log = function(){ post('[log] ' + Array.prototype.slice.call(arguments).join(' ')); oc.apply(console, arguments); };
      console.error = function(){ post('[err] ' + Array.prototype.slice.call(arguments).join(' ')); oe.apply(console, arguments); };
      console.warn = function(){ post('[warn] ' + Array.prototype.slice.call(arguments).join(' ')); ow.apply(console, arguments); };

      // 路由 hash 变化
      window.addEventListener('hashchange', function(){ post('[hash] ' + location.hash); });

      // 追踪 flutter loader 的 load() 结果
      var loaderTimer = setInterval(function(){
        try {
          if (window._flutter && window._flutter.loader && window._flutter.loader.load && !window._flutter.loader.load.__logged) {
            var origLoad = window._flutter.loader.load;
            window._flutter.loader.load = function(opts){
              post('[loader] load() called');
              var p = origLoad.call(this, opts);
              if (p && p.then) {
                p.then(function(){ post('[loader] load() resolved'); }, function(e){ post('[loader] load() rejected: ' + (e && e.message ? e.message : e)); });
              }
              return p;
            };
            window._flutter.loader.load.__logged = true;
            clearInterval(loaderTimer);
          }
        } catch(e){}
      }, 20);

      // 记录全部 fetch
      try {
        var of = window.fetch;
        window.fetch = function(input, init){
          var url = typeof input === 'string' ? input : (input && input.url ? input.url : '');
          post('[fetch->] ' + ((init && init.method) ? init.method : 'GET') + ' ' + url);
          return of.apply(this, arguments).then(function(r){
            post('[fetch<-] ' + r.status + ' ' + url);
            return r;
          }, function(e){ post('[fetch-err] ' + (e && e.message ? e.message : e) + ' ' + url); throw e; });
        };
      } catch(e){}

      // 记录全部 xhr
      try {
        var oo = XMLHttpRequest.prototype.open;
        XMLHttpRequest.prototype.open = function(method, url){
          var u = url;
          this.addEventListener('load', function(){ post('[xhr<-] ' + this.status + ' ' + method + ' ' + u); });
          this.addEventListener('error', function(){ post('[xhr-err] ' + method + ' ' + u); });
          return oo.apply(this, arguments);
        };
      } catch(e){}

      // DOM 探针
      var probeTimes = [3000, 8000, 15000];
      probeTimes.forEach(function(t){
        setTimeout(function(){
          try {
            var fv = document.querySelector('flutter-view');
            var r = fv ? fv.getBoundingClientRect() : null;
            var pane = document.querySelector('flt-glass-pane');
            var pr = pane ? pane.getBoundingClientRect() : null;
            post('[probe ' + t + '] fv=' + (r ? Math.round(r.width)+'x'+Math.round(r.height) : 'null')
               + ' pane=' + (pr ? Math.round(pr.width)+'x'+Math.round(pr.height) : 'null')
               + ' hash=' + location.hash
               + ' bodyLen=' + document.body.innerHTML.length);
          } catch(e){ post('[probe-err] ' + e.message); }
        }, t);
      });

      post('[boot] injected, ready=' + document.readyState);
    })();
    """

    /// documentStart 注入：干掉 serviceWorker，逼 Flutter 直接加载 main.dart.js（WKWebView 的 SW ready 不触发导致白屏）
    static let serviceWorkerKillScript = """
    (function(){
      try { Object.defineProperty(navigator, 'serviceWorker', { value: undefined, configurable: true }); } catch(e) {}
      try { Object.defineProperty(Navigator.prototype, 'serviceWorker', { get: function(){ return undefined; }, configurable: true }); } catch(e) {}
      try { Object.defineProperty(window, 'serviceWorker', { value: undefined, configurable: true }); } catch(e) {}
    })();
    """

    /// documentStart 注入：强制 Flutter 用 HTML 渲染器，绕开 CanvasKit 在 WKWebView 的白屏
    static let rendererForceScript = """
    (function(){
      var patched = false;
      function force(){
        if (patched) return;
        try {
          if (window._flutter && window._flutter.loader && window._flutter.loader.load) {
            var orig = window._flutter.loader.load;
            window._flutter.loader.load = function(opts){
              opts = opts || {};
              opts.config = opts.config || {};
              opts.config.renderer = 'html';
              return orig.call(window._flutter.loader, opts);
            };
            patched = true;
          }
        } catch(e){}
      }
      force();
      setInterval(force, 40);
    })();
    """

    /// documentStart 注入：伪装成 iOS PWA(WebClip) standalone 模式
    static let mimicScript = """
    (function(){
      try { Object.defineProperty(navigator, 'standalone', { get: function(){ return true; }, configurable: true }); } catch(e) {}
      try { Object.defineProperty(Navigator.prototype, 'standalone', { get: function(){ return true; }, configurable: true }); } catch(e) {}
      try {
        var mm = window.matchMedia;
        window.matchMedia = function(q){
          if (q && q.indexOf('display-mode: standalone') >= 0) {
            return { matches: true, media: q, addListener: function(){}, removeListener: function(){}, addEventListener: function(){}, removeEventListener: function(){} };
          }
          return mm.call(window, q);
        };
      } catch(e) {}
    })();
    """

    /// documentStart 注入：劫持 hls.js 的 loadSource，记录 m3u8 地址
    static let hookScript = """
    (function(){
      var timer = setInterval(function(){
        if (window.Hls && !Hls.prototype.__hooked) {
          Hls.prototype.__hooked = true;
          var orig = Hls.prototype.loadSource;
          Hls.prototype.loadSource = function(url){
            window.__capturedM3u8 = url;
            try { window.webkit.messageHandlers.video.postMessage(url); } catch(e){}
            return orig.apply(this, arguments);
          };
        }
        if (window.__capturedM3u8) { clearInterval(timer); }
      }, 300);
    })();
    """

    /// 点击悬浮窗时执行的提取脚本
    static let js = """
    (function(){
      var out = [];
      function push(s){
        if (s && typeof s === 'string' && s.indexOf('http') === 0 && out.indexOf(s) < 0) {
          out.push(s);
        }
      }
      if (window.__capturedM3u8) push(window.__capturedM3u8);
      if (window.hls && window.hls.url) push(window.hls.url);
      var vids = document.querySelectorAll('video');
      for (var i = 0; i < vids.length; i++) {
        var v = vids[i];
        push(v.currentSrc);
        push(v.src);
        var srcs = v.querySelectorAll('source');
        for (var j = 0; j < srcs.length; j++) push(srcs[j].src);
      }
      var all = document.querySelectorAll('*');
      for (var k = 0; k < all.length; k++) {
        var a = all[k].getAttribute('src') || all[k].getAttribute('data-src') || '';
        if (a.indexOf('m3u8') > 0) push(a);
      }
      return out.length ? out[0] : '';
    })();
    """
}
