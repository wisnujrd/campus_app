const assert = require('node:assert/strict');
const { execFileSync, spawn } = require('node:child_process');
const fs = require('node:fs');
const http = require('node:http');
const os = require('node:os');
const path = require('node:path');

const build = path.resolve('build/web_supabase_local');
const port = Number(process.env.KAMPUSONE_TEST_BROWSER_PORT || 3000);
const app = 'http://127.0.0.1:' + port;
const api = 'http://127.0.0.1:54321';
const chrome = process.env.KAMPUSONE_CHROME ||
  'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe';
const mime = { '.html':'text/html', '.js':'text/javascript', '.json':'application/json',
  '.wasm':'application/wasm', '.css':'text/css', '.png':'image/png' };

async function until(action, label) {
  let lastError;
  for (let i = 0; i < 100; i++) {
    try {
      const value = await action();
      if (value) return value;
    } catch (error) {
      lastError = error.message;
    }
    await new Promise((resolve) => setTimeout(resolve, 200));
  }
  throw new Error('Timed out: ' + label + (lastError ? ' (' + lastError + ')' : ''));
}

async function runBrowser(roleIndex = 0) {
  const account = JSON.parse(process.env.KAMPUSONE_TEST_ACCOUNTS)[roleIndex];
  const anon = process.env.KAMPUSONE_TEST_ANON;
  const auth = await fetch(api + '/auth/v1/token?grant_type=password',{
    method:'POST',headers:{apikey:anon,'Content-Type':'application/json'},
    body:JSON.stringify({email:account[0],password:account[1]}),
    signal:AbortSignal.timeout(10000),
  });
  assert.equal(auth.status,200,'Could not obtain a native test session');
  const session = JSON.stringify(await auth.json());
  assert.ok(fs.existsSync(path.join(build,'index.html')), 'Build Web local with bundled Web resources first');
  assert.ok(fs.existsSync(chrome), 'Chrome executable not found');
  const server = http.createServer((req,res) => {
    const url = new URL(req.url,app);
    if (url.pathname === '/probe') { res.setHeader('Content-Type','text/html'); res.end('<title>Stage 4 probe</title>'); return; }
    const file = path.resolve(build,'.' + (url.pathname === '/' ? '/index.html' : url.pathname));
    if (!file.startsWith(build + path.sep) || !fs.existsSync(file) || !fs.statSync(file).isFile()) {
      res.writeHead(404).end(); return;
    }
    res.setHeader('Content-Type',mime[path.extname(file)] ?? 'application/octet-stream');
    fs.createReadStream(file).pipe(res);
  });
  await new Promise((resolve,reject) => server.listen(port,'127.0.0.1',resolve).once('error',reject));
  const temp = fs.realpathSync(os.tmpdir());
  const profile = fs.mkdtempSync(path.join(temp,'kampusone-browser-'));
  const browser = spawn(chrome, [
    '--headless=new','--remote-debugging-port=0','--disable-extensions',
    '--no-proxy-server',
    '--no-first-run','--no-default-browser-check','--user-data-dir='+profile,app+'/probe',
  ], { windowsHide:true, stdio:'ignore' });
  let socket;
  let verified = false;
  try {
    const portFile = path.join(profile,'DevToolsActivePort');
    const port = await until(() => fs.existsSync(portFile) && fs.readFileSync(portFile,'utf8').split('\n')[0], 'Chrome debugger');
    const target = await until(async () => {
      const list = await (await fetch('http://127.0.0.1:' + port + '/json/list')).json();
      return list.find((page) => page.type === 'page' && page.url === app + '/probe');
    }, 'browser probe');
    socket = new WebSocket(target.webSocketDebuggerUrl);
    await new Promise((resolve,reject) => {
      socket.addEventListener('open',resolve,{once:true});
      socket.addEventListener('error',reject,{once:true});
    });
    const pending = new Map();
    const traffic = [];
    const blocked = [];
    const failures = [];
    let sequence = 0;
    socket.addEventListener('message', (event) => {
      const message = JSON.parse(event.data);
      if (message.method === 'Network.responseReceived') {
        const response = message.params.response;
        traffic.push({ path:new URL(response.url).pathname,status:response.status });
      }
      if (message.method === 'Network.loadingFailed' && message.params.blockedReason) {
        blocked.push(message.params.blockedReason);
      }
      if (message.method === 'Network.loadingFailed') {
        failures.push(message.params.corsErrorStatus?.corsError ?? message.params.errorText);
      }
      if (pending.has(message.id)) {
        pending.get(message.id)(message);
        pending.delete(message.id);
      }
    });
    function call(method,params={}) {
      const id = ++sequence;
      return new Promise((resolve,reject) => {
        const timer = setTimeout(() => { pending.delete(id); reject(new Error('Chrome command timeout')); },10000);
        pending.set(id, (reply) => {
          clearTimeout(timer);
          if (reply.error) reject(new Error('Chrome command failed: ' + method));
          else resolve(reply.result);
        });
        socket.send(JSON.stringify({id,method,params}));
      });
    }
    async function evaluate(expression, label = 'page state') {
      const result = await call('Runtime.evaluate',{expression,awaitPromise:true,returnByValue:true});
      if (result.exceptionDetails) {
        const kind = result.exceptionDetails.exception?.className ?? 'unknown error';
        throw new Error('Browser evaluation failed during ' + label + ' (' + kind + ')' +
          (failures.length ? ': ' + failures.slice(-3).join(', ') : ''));
      }
      return result.result.value;
    }
    await call('Network.enable');
    const navigation = await call('Page.navigate',{url:app + '/probe'});
    if (navigation.errorText) throw new Error('Chrome loopback navigation failed: ' + navigation.errorText);
    await until(async()=>await evaluate('document.readyState === "complete" && location.origin')===app,
      'initial loopback document');
    const seeded = await evaluate(
      `localStorage.setItem('sb-127-auth-token',${JSON.stringify(session)}); true`,
      'session fixture',
    );
    assert.equal(seeded,true,'Browser could not obtain a native session');
    await call('Page.navigate',{url:app + '/#/profile'});
    const profileRead = () => traffic.some(({path,status})=>path === '/rest/v1/profiles' && status===200);
    await until(profileRead,'Flutter restored the session and read the profile');
    await until(async()=>/^#\/(dashboard|profile)$/.test(await evaluate('location.hash')),'authenticated route');
    traffic.length=0;
    await call('Page.reload',{ignoreCache:true});
    await until(profileRead,'profile resolved after actual Chrome reload');
    await until(async()=>/^#\/(dashboard|profile)$/.test(await evaluate('location.hash')),'restored route');
    if (roleIndex === 0 && process.env.KAMPUSONE_TEST_TEAM_ROUTES === '1') {
      for (const [route, table] of [
        ['/notifications', 'notifications'],
        ['/administration', 'letter_requests'],
        ['/finance', 'bills'],
      ]) {
        traffic.length = 0;
        await evaluate('location.hash=' + JSON.stringify(route) + '; true', 'team route');
        await until(() => traffic.some(({path,status}) =>
          path === '/rest/v1/' + table && status === 200), route + ' native data');
      }
      console.log('PASS Chrome notifications, letters and tuition routes use local Supabase');
    }
    if (roleIndex === 0 && process.env.KAMPUSONE_TEST_ATTENDANCE === '1') {
      traffic.length = 0;
      await evaluate("location.hash='/attendance'; true", 'attendance route');
      await until(() => traffic.some(({path,status}) =>
        path === '/rest/v1/rpc/attendance_overview' && status === 200), 'native attendance overview');
      console.log('PASS Chrome student attendance route uses local Supabase');
    }
    if (roleIndex !== 0) {
      const route = roleIndex === 1 ? '/classes' : '/admin/master?section=assignments';
      traffic.length = 0;
      await evaluate('location.hash=' + JSON.stringify(route) + '; true', 'assignment route');
      await until(() => traffic.some(({path,status}) =>
        path === '/rest/v1/rpc/lecturer_assignment_overview' && status === 200), 'assignment overview for ' + account[2]);
      console.log('PASS Chrome assignment route for ' + account[2]);
      if (roleIndex === 2 && process.env.KAMPUSONE_TEST_CLASS_PLANNER === '1') {
        await until(() => traffic.some(({path,status}) =>
          path === '/rest/v1/course_classes' && status === 200), 'admin class directory');
        await call('Emulation.setDeviceMetricsOverride',{width:1366,height:900,deviceScaleFactor:1,mobile:false});
        await fs.promises.mkdir(path.resolve('build/stage4crc-screenshots'), {recursive:true});
        await new Promise(resolve => setTimeout(resolve,400));
        const directoryCapture = await call('Page.captureScreenshot',{format:'png'});
        fs.writeFileSync(path.resolve('build/stage4crc-screenshots/class-directory.png'), Buffer.from(directoryCapture.data,'base64'));
        const click = async (labels) => evaluate(`(() => {
          const all = root => [...root.querySelectorAll('*')].flatMap(
            node => node.shadowRoot ? [node,...all(node.shadowRoot)] : [node]);
          const tree = all(document);
          const placeholder = tree.find(node => node.localName === 'flt-semantics-placeholder');
          if (placeholder) placeholder.click();
          const target = tree.find(
            (node) => ${JSON.stringify(labels)}.includes(node.getAttribute('aria-label')));
          if (!target) return false;
          target.click();
          return true;
        })()`);
        if (process.env.KAMPUSONE_TEST_PLANNER_CLICK) {
          const [x,y] = process.env.KAMPUSONE_TEST_PLANNER_CLICK.split(',').map(Number);
          await call('Input.dispatchMouseEvent',{type:'mousePressed',x,y,button:'left',clickCount:1});
          await call('Input.dispatchMouseEvent',{type:'mouseReleased',x,y,button:'left',clickCount:1});
          await new Promise(resolve => setTimeout(resolve,500));
        } else if (process.env.KAMPUSONE_TEST_PLANNER_DIRECTORY_ONLY !== '1') {
          await until(() => click(['Buat kelas','Create class']), 'admin opens planner');
        }
        if (process.env.KAMPUSONE_TEST_PLANNER_DIRECTORY_ONLY !== '1') {
          for (const [name,width,height] of [['desktop',1366,900],['mobile',390,844]]) {
            await call('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false});
            await new Promise(resolve => setTimeout(resolve,350));
            const capture = await call('Page.captureScreenshot',{format:'png'});
            fs.writeFileSync(path.resolve('build/stage4crc-screenshots/planner-'+name+'.png'), Buffer.from(capture.data,'base64'));
          }
        }
        await call('Emulation.clearDeviceMetricsOverride');
        console.log('PASS Chrome captured admin class workflow layout');
      }
    }
    if (roleIndex !== 2 && process.env.KAMPUSONE_TEST_LEARNING === '1') {
      const route = '/elearning?class=' + encodeURIComponent(process.env.KAMPUSONE_TEST_CLASS);
      traffic.length = 0;
      await evaluate('location.hash=' + JSON.stringify(route) + '; true', 'learning class route');
      await until(() => traffic.some(({path,status}) =>
        path === '/rest/v1/rpc/learning_class_detail' && status === 200), 'native E-Learning class');
      await fs.promises.mkdir(path.resolve('build/stage4d-screenshots'), {recursive:true});
      await call('Emulation.setDeviceMetricsOverride',{width:roleIndex === 0 ? 390 : 1366,height:900,deviceScaleFactor:1,mobile:false});
      await new Promise(resolve=>setTimeout(resolve,500));
      const point = roleIndex === 0 ? {x:322,y:210} : {x:1305,y:245};
      await call('Input.dispatchMouseEvent',{type:'mousePressed',...point,button:'left',clickCount:1});
      await call('Input.dispatchMouseEvent',{type:'mouseReleased',...point,button:'left',clickCount:1});
      await new Promise(resolve=>setTimeout(resolve,400));
      const capture=await call('Page.captureScreenshot',{format:'png'});
      fs.writeFileSync(path.resolve('build/stage4d-screenshots/learning-'+account[2]+'.png'),Buffer.from(capture.data,'base64'));
      if (roleIndex === 1) {
        await call('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:false});
        await new Promise(resolve=>setTimeout(resolve,350));
        const mobile = await call('Page.captureScreenshot',{format:'png'});
        fs.writeFileSync(path.resolve('build/stage4d-screenshots/learning-lecturer-mobile.png'),Buffer.from(mobile.data,'base64'));
      }
      await call('Emulation.clearDeviceMetricsOverride');
      traffic.length = 0;
      await call('Page.reload',{ignoreCache:true});
      await until(profileRead,'learning session restored after reload');
      await until(async () => !['#/login',''].includes(await evaluate('location.hash')),'authenticated route after reload');
      const reloadLoadedDetail = traffic.some(({path,status}) =>
        path === '/rest/v1/rpc/learning_class_detail' && status===200);
      if (!reloadLoadedDetail) {
        await evaluate("location.hash='/profile'; true",'authenticated navigation after reload');
        await until(async () => await evaluate('location.hash') === '#/profile','profile after reload');
        await evaluate('location.hash=' + JSON.stringify(route) + '; true','restore class after reload');
        await until(() => traffic.some(({path,status}) =>
          path === '/rest/v1/rpc/learning_class_detail' && status===200),'native E-Learning detail after reload');
      }
      console.log('PASS Chrome E-Learning API for ' + account[2]);
    }
    const forbidden = roleIndex === 2 ? '/classes' : '/admin/users';
    await evaluate('location.hash=' + JSON.stringify(forbidden) + '; true','role guard navigation');
    await until(async()=>await evaluate('location.hash')==='#/unauthorized','Chrome role guard');
    assert.ok(!traffic.some(({path,status})=>path.includes('/canvaskit/') && status===404),
      'Bundled CanvasKit was not served');
    await call('Network.setBlockedURLs',{urls:[api + '/rest/v1/*']});
    await call('Page.reload',{ignoreCache:true});
    await until(()=>blocked.length>0,'blocked native API');
    await until(async()=>await evaluate('location.hash')==='#/login','backend unavailable closes private route');
    await call('Network.setBlockedURLs',{urls:[]});
    traffic.length=0;
    await call('Page.reload',{ignoreCache:true});
    await until(profileRead,'backend recovery reloads profile');
    verified = true;
    console.log('PASS Chrome Web runtime, native session reload, role guard, backend failure and recovery');
  } finally {
    if (socket?.readyState === WebSocket.OPEN) {
      socket.send(JSON.stringify({id:999999,method:'Browser.close'}));
    } else if (browser.exitCode === null) {
      browser.kill();
    }
    if (browser.exitCode === null) {
      await Promise.race([
        new Promise((resolve) => browser.once('close',resolve)),
        new Promise((resolve)=>setTimeout(resolve,5000)),
      ]);
    }
    if (browser.exitCode === null) browser.kill();
    socket?.close();
    server.close();
    const resolved = fs.realpathSync(profile);
    assert.ok(resolved.startsWith(path.join(temp,'kampusone-browser-')));
    try {
      fs.rmSync(resolved,{recursive:true,force:true,maxRetries:8,retryDelay:250});
    } catch (error) {
      if (process.platform === 'win32' && error.code === 'EPERM') {
        execFileSync('powershell.exe', ['-NoProfile', '-Command', [
          "$p=(Resolve-Path -LiteralPath $env:KAMPUSONE_BROWSER_PROFILE).Path",
          "$temp=(Resolve-Path -LiteralPath $env:TEMP).Path.TrimEnd([IO.Path]::DirectorySeparatorChar)",
          "if ((Split-Path -Parent $p) -ne $temp -or (Split-Path -Leaf $p) -notmatch '^kampusone-browser-[A-Za-z0-9]+$') { throw 'Unexpected browser fixture path' }",
          "Remove-Item -LiteralPath $p -Recurse -ErrorAction Stop",
        ].join('; ')], {
          env: { ...process.env, KAMPUSONE_BROWSER_PROFILE: resolved },
          stdio: ['ignore', 'ignore', 'pipe'],
        });
      } else {
        if (verified) throw error;
        console.error('Temporary Chrome profile could not be removed: ' + path.basename(profile));
      }
    }
  }
}

module.exports = { runBrowser };
