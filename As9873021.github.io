<!doctype html>
<html lang="zh-Hant">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>DG 真人百家樂牌路分析 (Web)</title>
  <style>
    :root{--bg:#0f1724;--card:#0b1220;--accent:#06b6d4;--muted:#94a3b8}
    html,body{height:100%;margin:0;font-family:system-ui,-apple-system,Segoe UI,Roboto,'Noto Sans TC',"PingFang TC",Helvetica,Arial;background:linear-gradient(180deg,#071022 0%,#071827 60%);color:#e6eef6}
    .wrap{max-width:980px;margin:18px auto;padding:16px}
    header{display:flex;align-items:center;gap:12px}
    h1{font-size:18px;margin:0}
    p.lead{margin:6px 0 12px;color:var(--muted);font-size:13px}
    .card{background:rgba(255,255,255,0.03);border-radius:12px;padding:12px}
    .controls{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px}
    input[type=file]{display:none}
    .btn{background:var(--accent);color:#021223;padding:8px 12px;border-radius:8px;border:none;font-weight:600}
    .btn.secondary{background:transparent;border:1px solid rgba(255,255,255,0.06);color:var(--muted)}
    canvas{max-width:100%;border-radius:8px;display:block}
    .row{display:flex;gap:12px;margin-top:12px}
    .col{flex:1}
    pre{background:rgba(0,0,0,0.25);padding:10px;border-radius:8px;white-space:pre-wrap}
    label.small{font-size:12px;color:var(--muted)}
    .result{margin-top:12px;padding:12px;border-radius:10px;background:linear-gradient(180deg,rgba(255,255,255,0.02),transparent)}
    .output{display:flex;gap:12px;align-items:center}
    .pill{background:rgba(255,255,255,0.04);padding:8px;border-radius:8px;min-width:110px;text-align:center}
    footer{margin-top:18px;color:var(--muted);font-size:12px}
    @media (max-width:600px){header{flex-direction:column;align-items:flex-start} .row{flex-direction:column}}
  </style>
</head>
<body>
  <div class="wrap">
    <header>
      <h1>DG 真人百家樂牌路分析（Web）</h1>
      <div style="margin-left:auto;color:var(--muted);font-size:12px">可在手機與電腦使用</div>
    </header>
    <p class="lead">上傳你截圖的遊戲畫面（含大路），系統會嘗試自動辨識大路紅/藍點，並輸出莊/閒勝率與建議（依你指定的 DG 6 層 + 5 強化層邏輯簡化實作）。</p>

    <div class="card">
      <div class="controls">
        <label class="btn" for="fileInp">上傳圖片</label>
        <input id="fileInp" type="file" accept="image/*" />
        <button id="autoDetect" class="btn secondary">自動偵測下方格區域</button>
        <button id="runAnalyze" class="btn">執行分析</button>
        <button id="download" class="btn secondary">下載 HTML</button>
      </div>

      <div style="display:flex;gap:12px;flex-wrap:wrap">
        <div style="flex-basis:48%">
          <label class="small">原始圖片</label>
          <canvas id="srcCanvas" width="800" height="450"></canvas>
        </div>
        <div style="flex-basis:48%">
          <label class="small">裁切 / 偵測區（預設為圖片下方 35%）</label>
          <canvas id="cropCanvas" width="800" height="300"></canvas>
        </div>
      </div>

      <div class="row">
        <div class="col">
          <div class="card">
            <label class="small">辨識結果 (序列)</label>
            <pre id="sequence">尚未偵測</pre>
          </div>
        </div>
        <div class="col">
          <div class="card">
            <label class="small">分析結果</label>
            <div id="analysis" class="result">
              <div class="output">
                <div class="pill">莊勝率：<span id="probBank">-- %</span></div>
                <div class="pill">閒勝率：<span id="probPlay">-- %</span></div>
                <div class="pill">建議：<strong id="advice">--</strong></div>
              </div>
              <div style="margin-top:8px;color:var(--muted);font-size:13px" id="explain">等待輸入圖片並執行偵測。</div>
            </div>
          </div>
        </div>
      </div>

      <div style="margin-top:12px;font-size:12px;color:var(--muted)">提示：如果偵測不正確，可調整裁切區（目前為自動下方 35%），或上傳更清晰含大路的截圖。</div>
    </div>

    <footer>版本 1.0 — 本工具僅做技術/學習用途，請負責任使用。</footer>
  </div>

<script>
(function(){
  const fileInp = document.getElementById('fileInp');
  const srcCanvas = document.getElementById('srcCanvas');
  const cropCanvas = document.getElementById('cropCanvas');
  const seqPre = document.getElementById('sequence');
  const probBank = document.getElementById('probBank');
  const probPlay = document.getElementById('probPlay');
  const adviceEl = document.getElementById('advice');
  const explain = document.getElementById('explain');
  const autoDetect = document.getElementById('autoDetect');
  const runAnalyze = document.getElementById('runAnalyze');
  const downloadBtn = document.getElementById('download');

  const sctx = srcCanvas.getContext('2d');
  const cctx = cropCanvas.getContext('2d');
  let img = new Image();
  let currentImageLoaded = false;

  fileInp.addEventListener('change', e=>{
    const f = e.target.files[0];
    if(!f) return;
    const url = URL.createObjectURL(f);
    img = new Image();
    img.onload = ()=>{
      drawToSrc();
      currentImageLoaded = true;
      explain.textContent = '圖片已載入，請按「自動偵測下方格區域」或直接按「執行分析」。';
      URL.revokeObjectURL(url);
    }
    img.src = url;
  });

  function drawToSrc(){
    const W = srcCanvas.width = Math.min(1200, img.width);
    const ratio = img.height / img.width;
    srcCanvas.height = Math.floor(W * ratio);
    sctx.clearRect(0,0,srcCanvas.width,srcCanvas.height);
    sctx.drawImage(img,0,0,srcCanvas.width,srcCanvas.height);

    // default crop bottom region
    autoCrop();
  }

  function autoCrop(){
    if(!currentImageLoaded) return;
    // crop bottom 35% area where the big road usually sits
    const cw = cropCanvas.width = srcCanvas.width;
    const ch = cropCanvas.height = Math.floor(srcCanvas.height * 0.35);
    cctx.clearRect(0,0,cw,ch);
    cctx.drawImage(srcCanvas,0,srcCanvas.height - ch, srcCanvas.width, ch, 0,0,cw,ch);
  }

  autoDetect.addEventListener('click', ()=>{
    if(!currentImageLoaded){ explain.textContent='請先上傳圖片。'; return; }
    autoCrop();
    explain.textContent='已自動裁切圖片下方 35% 作為偵測區。若偵測不準請使用更清晰截圖。';
  });

  runAnalyze.addEventListener('click', ()=>{
    if(!currentImageLoaded){ explain.textContent='請先上傳圖片。'; return; }
    // perform detection on cropCanvas
    const seq = detectRoad(cropCanvas);
    seqPre.textContent = seq.length? seq.join(' ') : '未偵測到任何點 (請嘗試調整截圖或使用更清晰圖片)';
    const analysis = analyzeSequence(seq);
    probBank.textContent = (analysis.bankProb*100).toFixed(0) + ' %';
    probPlay.textContent = (analysis.playProb*100).toFixed(0) + ' %';
    adviceEl.textContent = analysis.advice;
    explain.textContent = analysis.explain;
  });

  // download current page as HTML file
  downloadBtn.addEventListener('click', ()=>{
    const blob = new Blob([document.documentElement.outerHTML],{type:'text/html'});
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url; a.download = 'DG_Baccarat_Analyzer.html';
    a.click();
    URL.revokeObjectURL(url);
  });

  function detectRoad(canvas){
    // naive color-based detection for red/blue circles typical in 大路
    const ctx = canvas.getContext('2d');
    const {width:w, height:h} = canvas;
    const imgd = ctx.getImageData(0,0,w,h);
    const data = imgd.data;

    // create binary maps for red and blue
    const redMap = new Uint8Array(w*h);
    const blueMap = new Uint8Array(w*h);
    for(let y=0;y<h;y++){
      for(let x=0;x<w;x++){
        const i = (y*w + x)*4;
        const r = data[i], g = data[i+1], b = data[i+2];
        // detect strong red-ish pixels
        if(r>120 && r>g+30 && r>b+30 && (r>100)) redMap[y*w + x] = 1;
        // detect strong blue-ish pixels
        if(b>110 && b>g+20 && b>r+20 && (b>100)) blueMap[y*w + x] = 1;
      }
    }

    // cluster into connected components to find circle centers
    const redCenters = findCenters(redMap,w,h);
    const blueCenters = findCenters(blueMap,w,h);

    // draw markers on cropCanvas for debug
    // clear overlay
    ctx.putImageData(imgd,0,0);
    ctx.strokeStyle='rgba(255,255,255,0.6)';
    redCenters.forEach(c=>{ctx.beginPath();ctx.arc(c.x,c.y,8,0,Math.PI*2);ctx.stroke();});
    blueCenters.forEach(c=>{ctx.beginPath();ctx.arc(c.x,c.y,8,0,Math.PI*2);ctx.stroke();});

    // combine centers and sort left-to-right then top-to-bottom into grid columns
    const all = [];
    redCenters.forEach(c=>all.push({...c,type:'莊'}));
    blueCenters.forEach(c=>all.push({...c,type:'閒'}));
    if(all.length===0) return [];

    // cluster into columns by x position: bucket width ~ 15 pixels
    all.sort((a,b)=>a.x - b.x || a.y - b.y);
    const cols = [];
    const bucket = (pos,arr)=>{
      for(const col of arr){ if(Math.abs(col.x - pos.x) < 20) return col; }
      return null;
    };
    all.forEach(pt=>{
      let col = null;
      for(const c of cols){ if(Math.abs(c.x - pt.x) < 20) { col = c; break; } }
      if(col){ col.items.push(pt); col.x = (col.x * (col.items.length-1) + pt.x)/col.items.length; }
      else cols.push({x:pt.x, items:[pt]});
    });

    // sort columns left to right
    cols.sort((a,b)=>a.x - b.x);
    // within each column, sort top->down and map to sequence as a column major reading (大路-reading)
    const sequence = [];
    cols.forEach(col=>{
      col.items.sort((p,q)=>p.y - q.y);
      // top item is first in that column
      // map column into vertical stack order: we output one symbol per visible stack from top to bottom
      col.items.forEach(item=> sequence.push(item.type));
    });

    // Heuristic: If too many items (noise), compress by taking the top-most in each column
    if(sequence.length > cols.length*2){
      const compressed = cols.map(col => col.items[0].type);
      return compressed;
    }

    return sequence;
  }

  function findCenters(map,w,h){
    // simple connected component grouping by flood fill bounding boxes
    const visited = new Uint8Array(w*h);
    const centers = [];
    const idx = (x,y)=> y*w + x;
    for(let y=0;y<h;y++){
      for(let x=0;x<w;x++){
        const i = idx(x,y);
        if(map[i] && !visited[i]){
          // flood fill small region
          const stack = [[x,y]];
          visited[i]=1;
          let sumx=0,sumy=0,count=0,minx=x,miny=y,maxx=x,maxy=y;
          while(stack.length){
            const [cx,cy] = stack.pop();
            const ci = idx(cx,cy);
            if(!map[ci] || visited[ci]) continue;
            visited[ci]=1;
            sumx += cx; sumy += cy; count++; 
            minx = Math.min(minx,cx); miny = Math.min(miny,cy); maxx = Math.max(maxx,cx); maxy = Math.max(maxy,cy);
            // neighbors
            for(let ny = Math.max(0,cy-1); ny<=Math.min(h-1,cy+1); ny++){
              for(let nx = Math.max(0,cx-1); nx<=Math.min(w-1,cx+1); nx++){
                const ni = idx(nx,ny);
                if(map[ni] && !visited[ni]) stack.push([nx,ny]);
              }
            }
          }
          if(count>8 && (maxx-minx)>2){
            centers.push({x: Math.round(sumx/count), y: Math.round(sumy/count), w:maxx-minx, h:maxy-miny});
          }
        }
      }
    }
    return centers;
  }

  // Analysis implementing simplified DG 6-layer rules
  function analyzeSequence(seq){
    // seq is array like ['莊','閒','閒','莊'] from left->right reading
    const n = seq.length;
    if(n===0) return {bankProb:0.5, playProb:0.5, advice:'不下', explain:'無可用資料'};

    // counts
    const bankCount = seq.filter(s=>s==='莊').length;
    const playCount = seq.filter(s=>s==='閒').length;

    // basic probs from frequency
    let bankProb = bankCount / n;
    let playProb = playCount / n;

    // structure detection: single-jump, short-run, small-break
    const runs = getRuns(seq);
    const lastRun = runs[runs.length-1] || {val:seq[seq.length-1],len:1};

    // rule: 小斷頭後反轉機率 +30%
    // detect pattern: a short break (single opposite) followed by return
    let flipBoost = 0;
    if(runs.length>=3){
      const r2 = runs[runs.length-2];
      if(r2 && r2.len===1){ // single jump exists
        flipBoost += 0.15; // moderate boost
      }
    }

    // rule: single-jump long >4 => bias to 反閒 (if many single jumps)
    const singleJumps = runs.filter(r=>r.len===1).length;
    if(singleJumps >=4) { playProb += 0.12; bankProb -= 0.12; }

    // frequency layer: if last run is single and previous different -> increase chance of flip
    if(lastRun.len===1) { flipBoost += 0.12; }

    // energy layer: if recent three results show decreasing margin -> fake energy => reverse
    // We'll approximate: if last 3 exist and are alternating => reverse
    if(n>=3){
      const tail = seq.slice(-3);
      if(isAlternating(tail)) flipBoost += 0.08;
    }

    // EV layer: approximate EV from last 10
    const last10 = seq.slice(-10);
    const b10 = last10.filter(s=>s==='莊').length; const p10 = last10.filter(s=>s==='閒').length;
    let EV = (b10 - p10)/10; // rough
    // mapping EV to weight
    if(EV > 0.2) { bankProb += 0.12; }
    if(EV < -0.15) { playProb += 0.12; }

    // time bias: no data about hour here; skip

    // apply flipBoost: if flipBoost positive, it increases probability of opposite of last outcome
    const last = seq[seq.length-1];
    if(flipBoost>0){
      if(last === '莊'){ // increase playProb
        playProb += flipBoost; bankProb -= flipBoost;
      } else { bankProb += flipBoost; playProb -= flipBoost; }
    }

    // clamp
    bankProb = clamp01(bankProb);
    playProb = clamp01(playProb);
    // normalize
    const ssum = bankProb + playProb;
    if(ssum>0){ bankProb/=ssum; playProb/=ssum; }

    // make decision
    let advice = '保守';
    // simple decision rules
    if(bankProb - playProb > 0.18) advice = '加注';
    else if(playProb - bankProb > 0.18) advice = '加注';
    else if(Math.abs(bankProb - playProb) < 0.06) advice = '不下';
    else advice = '保守';

    // if EV strongly negative, suggest 反壓 or 不下
    if(EV < -0.15) advice = '不下';

    // if many single jumps (trap) -> 反壓
    if(singleJumps >=4) { advice = '反壓'; }

    const explain = `資料長度 ${n}；莊 ${bankCount}，閒 ${playCount}；最後走勢: ${lastRun.val} 連 ${lastRun.len} 局。flipBoost=${(flipBoost).toFixed(2)}；EV=${EV.toFixed(2)}。`;

    return {bankProb, playProb, advice, explain};
  }

  function getRuns(seq){
    const runs=[]; if(seq.length===0) return runs;
    let cur=seq[0], len=1;
    for(let i=1;i<seq.length;i++){
      if(seq[i]===cur) len++; else { runs.push({val:cur,len}); cur=seq[i]; len=1; }
    }
    runs.push({val:cur,len}); return runs;
  }

  function isAlternating(arr){
    for(let i=1;i<arr.length;i++){ if(arr[i]===arr[i-1]) return false; } return true;
  }

  function clamp01(x){ return Math.max(0, Math.min(1, x)); }

})();
</script>
</body>
</html>
