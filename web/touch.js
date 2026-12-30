// The canvas remains a 16:9 render target. Controls use CSS pixels, separate
// pointer capture per finger, and safe areas independent of the render scale.
(() => {
  const ui = window.Party;
  const touch = navigator.maxTouchPoints > 0 || matchMedia("(pointer:coarse)").matches;
  const down = new Map(), taps = new Set(), keys = [];
  let state = "", online = false, steer = 0, stick, root, auto = true, anchor = 0;
  let nickname = "";
  try { nickname = sessionStorage.kartName || ""; } catch {}
  const css = document.createElement("style");
  css.textContent = `
    body{overscroll-behavior:none;touch-action:none}
    #pad{position:fixed;z-index:10;inset:env(safe-area-inset-top,0) env(safe-area-inset-right,0) env(safe-area-inset-bottom,0) env(safe-area-inset-left,0);pointer-events:none;user-select:none;-webkit-user-select:none;--b:clamp(48px,13.8vmin,76px);--gap:clamp(8px,2vmin,13px);--edge:clamp(12px,3vmin,28px);--navy:#0a1039;--gold:#ffdf36;font:900 13px Arial,sans-serif}
    #pad section{position:absolute;display:flex;gap:var(--gap);align-items:center}
    #pad button,#pad .rail{pointer-events:auto;touch-action:none;-webkit-touch-callout:none;box-sizing:border-box;-webkit-tap-highlight-color:transparent}
    #pad button,#pad .stick{
      --light:#469dff;--base:#2449b5;--deep:#122067;
      color:white;background:var(--base);
      border:3px solid var(--navy);box-shadow:inset 3px 3px var(--light),inset -3px -3px var(--deep),0 3px #070822;
      border-radius:0;min-width:var(--b);height:var(--b);padding:0 10px;
      display:grid;place-content:center;justify-items:center;gap:2px;
      font:italic 1000 clamp(12px,3vmin,17px)/1 Arial,sans-serif;
      text-transform:uppercase;text-shadow:1px 2px #090e39,-1px -1px #141446;
      cursor:pointer;appearance:none
    }
    #pad button:focus-visible{outline:3px solid white;outline-offset:3px}
    #pad svg{shape-rendering:crispEdges;display:block;width:calc(var(--b)*.43);height:calc(var(--b)*.43);fill:currentColor;filter:drop-shadow(1px 2px 0 #070922);pointer-events:none}
    #pad [data-key=kback],#pad [data-key=brake]{--light:#ff947a;--base:#e72d27;--deep:#9d1230}
    #pad [data-key=kaccept],#pad [data-key=gas],#pad [aria-pressed=true]{--light:#9cfe62;--base:#12af55;--deep:#03684a}
    #pad [data-key=fire]{--light:#f18aff;--base:#ac38cf;--deep:#511da1}
    #pad [data-key=drift]{--light:#fff286;--base:#ffad04;--deep:#e4540c}
    #pad .utility{top:var(--edge);right:var(--edge)}
    #pad .utility button{height:clamp(48px,10vmin,58px);min-width:48px}
    #pad .utility svg{width:23px;height:23px}
    #pad [data-key=name]{grid-auto-flow:column;align-items:center;gap:8px;padding:0 14px}
    #pad .dpad,#pad .actions{bottom:calc(var(--edge) + 4px)}
    #pad .dpad{right:calc(var(--edge) + var(--b)*2.65);display:grid;grid:repeat(3,var(--b))/repeat(3,var(--b));gap:0;isolation:isolate}
    #pad .dpad:before{content:"";position:absolute;inset:-5px;background:#0b0c2dec;clip-path:polygon(33% 0,67% 0,67% 33%,100% 33%,100% 67%,67% 67%,67% 100%,33% 100%,33% 67%,0 67%,0 33%,33% 33%);z-index:-1}
    #pad .dpad:after{content:"";grid-area:2/2;place-self:center;width:52%;height:52%;background:repeating-conic-gradient(#fff 0 25%,#101630 0 50%) 0 0/50% 50%;border:2px solid #7887af}
    #pad .dpad button{padding:0;border-radius:0;color:var(--gold);border-width:2px}
    #pad .dpad svg{width:calc(var(--b)*.62);height:calc(var(--b)*.62)}
    #pad [data-key=kup]{grid-area:1/2}
    #pad [data-key=kleft]{grid-area:2/1}
    #pad [data-key=kright]{grid-area:2/3}
    #pad [data-key=kdown]{grid-area:3/2}
    #pad .actions{right:var(--edge);display:grid;justify-items:end}
    #pad .actions button{width:calc(var(--b)*1.35);height:calc(var(--b)*1.23);padding:0}
    #pad .actions [data-key=kback]{margin-right:calc(var(--b)*.85)}
    #pad .actions [data-key=kaccept]{width:calc(var(--b)*1.4);height:calc(var(--b)*1.4);font-size:clamp(16px,4.4vmin,26px)}
    #pad[data-mode=lan] :is(.dpad,.actions),#pad[data-mode=setup] :is(.dpad,.actions){top:9%;bottom:auto}
    #pad[data-mode=results] :is(.dpad,.actions){bottom:19%}
    #pad[data-mode=select] :is(.dpad,.actions){bottom:22%}
    #pad .drive{bottom:calc(var(--edge) + 4px);right:var(--edge);display:grid;grid-template-columns:repeat(3,calc(var(--b)*1.14))}
    #pad .drive button{height:calc(var(--b)*1.1);padding:0;font-size:clamp(11px,2.7vmin,15px)}
    #pad .drive [data-key=auto]{grid-column:2}
    #pad .drive [hidden]{display:none}
    #pad button.on,#pad button:active{color:#fff;background:#ff890d;border-color:#fff6a2;box-shadow:inset 0 4px #c34a12,0 0 0 3px #191435;transform:translateY(3px)}
    #pad .rail{position:absolute;bottom:12%;left:3%;width:32%;height:25%;display:grid;place-items:center;border:3px solid #101438;border-radius:6px;background:#102153a8;box-shadow:inset 0 2px #afddffb0,0 2px #fafaff99}
    #pad .rail:before,#pad .rail:after{content:"";position:absolute;width:18%;height:35%;background:var(--gold);clip-path:polygon(0 50%,50% 0,78% 0,30% 50%,78% 100%,50% 100%)}
    #pad .rail:before{left:6%}
    #pad .rail:after{right:6%;transform:scaleX(-1)}
    #pad .stick{z-index:1;box-sizing:border-box;padding:0;width:var(--b);background:#ffcf24;box-shadow:inset 4px 4px #fff697,inset -4px -4px #b6600f;clip-path:polygon(0 20%,20% 20%,20% 0,80% 0,80% 20%,100% 20%,100% 80%,80% 80%,80% 100%,20% 100%,20% 80%,0 80%)}
    #pad .stick:before{content:"";width:12px;height:12px;background:#864318}
    #pad canvas{image-rendering:pixelated;max-width:100%;pointer-events:none;filter:drop-shadow(1px 2px #0e1130)}
    #pad .actions button{clip-path:polygon(0 14%,14% 14%,14% 0,86% 0,86% 14%,100% 14%,100% 86%,86% 86%,86% 100%,14% 100%,14% 86%,0 86%)}
    #pad .rotate{display:none}
    @media (orientation:portrait){
      #pad{--b:clamp(48px,15vw,72px)}
      #pad .rotate{display:block;position:absolute;top:15%;width:100%;text-align:center;padding:8px 0;background:#101d39;color:white}
      #pad[data-mode] .dpad,#pad[data-mode] .actions{top:auto;bottom:calc(var(--edge) + 4px)}
      #pad[data-mode] .dpad{left:var(--edge);right:auto}
      #pad .rail{height:12%;width:31%;left:2%;bottom:5%}
    }
  `;
  document.head.append(css);
  // Five by seven lettering from the game's pixel_font.gd, packed by row.
  const letters = {
    A:[14,17,17,31,17,17,17],
    B:[30,17,17,30,17,17,30],
    C:[15,16,16,16,16,16,15],
    D:[30,17,17,17,17,17,30],
    E:[31,16,16,30,16,16,31],
    F:[31,16,16,30,16,16,16],
    G:[15,16,16,23,17,17,15],
    H:[17,17,17,31,17,17,17],
    I:[31,4,4,4,4,4,31],
    J:[7,2,2,2,18,18,12],
    K:[17,18,20,24,20,18,17],
    L:[16,16,16,16,16,16,31],
    M:[17,27,21,21,17,17,17],
    N:[17,25,21,19,17,17,17],
    O:[14,17,17,17,17,17,14],
    P:[30,17,17,30,16,16,16],
    Q:[14,17,17,17,21,18,13],
    R:[30,17,17,30,20,18,17],
    S:[15,16,16,14,1,1,30],
    T:[31,4,4,4,4,4,4],
    U:[17,17,17,17,17,17,14],
    V:[17,17,17,17,17,10,4],
    W:[17,17,17,21,21,21,10],
    X:[17,17,10,4,10,17,17],
    Y:[17,17,10,4,4,4,4],
    Z:[31,1,2,4,8,16,31],
  };
  function caption(button,label) {
    const bitmap = document.createElement("canvas");
    bitmap.width = label.length*6-1;
    bitmap.height = 7;
    const ctx = bitmap.getContext("2d");
    ctx.fillStyle = "white";
    [...label.toUpperCase()].forEach((ch,i)=>{
      letters[ch]?.forEach((row,y)=>{
        for(let x=0;x<5;x++) if(row & (16>>x)) ctx.fillRect(i*6+x,y,1,1);
      });
    });
    const scale = label==="OK" ? 3 : 2;
    bitmap.style.width = button.parentElement.className==="drive" ? "min("+bitmap.width*scale+"px,calc(var(--b) - 6px))" : bitmap.width*scale+"px";
    bitmap.style.height = scale*7+"px";
    button.replaceChildren(bitmap);
  }
  const icons = {
    arrow:"M10 2H14V5H17V8H20V11H23V14H16V22H8V14H1V11H4V8H7V5H10Z",
    screen:"M2 2H10V5H5V10H2ZM14 2H22V10H19V5H14ZM2 14H5V19H10V22H2ZM19 14H22V22H14V19H19Z"
  };
  const directions = {kup:0,kright:90,kdown:180,kleft:270};
  function icon(key) {
    const path = icons[key] || (key in directions && icons.arrow);
    if (!path) return "";
    return `<svg aria-hidden="true" viewBox="0 0 24 24"><path fill-rule="evenodd" transform="rotate(${directions[key] || 0} 12 12)" d="${path}"/></svg>`;
  }
  function release(e) {
    const button = down.get(e.pointerId);
    if (!button) return;
    down.delete(e.pointerId);
    if (![...down.values()].includes(button)) button.classList.remove("on");
    if (button === stick) {
      steer = 0;
      stick.firstChild.style.transform = "";
    }
  }
  function reset() {
    for (const pointerId of down.keys()) release({pointerId});
    keys.length = 0; taps.clear(); steer = 0;
  }
  window.addEventListener("blur",reset);
  document.addEventListener("visibilitychange", reset);
  function section(name,items) {
    const group = document.createElement("section");
    group.className = name;
    root.append(group);
    for (const [label,key] of items) {
      const b = document.createElement("button");
      b.type = "button";
      b.addEventListener("keydown",e=>{if (e.key==="Enter" || e.key===" ") e.stopPropagation();});
      b.setAttribute("aria-label",key==="auto" ? "Auto accelerate" : label);

      if (key==="auto") b.setAttribute("aria-pressed",String(auto));
      if (key==="gas") b.hidden = auto;
      b.dataset.key = key;
      group.append(b);
      if (key in directions || key==="screen") b.innerHTML = icon(key);
      else caption(b,label);
      b.addEventListener("pointerdown",e=>{
        e.preventDefault();
        b.setPointerCapture(e.pointerId);
        down.set(e.pointerId,b); b.classList.add("on");
        activate();
      });
      // Assistive technology and keyboard clicks have no pointerdown.
      b.addEventListener("click",e=>{ if (e.detail===0) activate(); });
      function activate() {
        if (key==="kpause" && online && !confirm("Exit this race? If you host, everyone returns to the lobby.")) return;
        if (key==="name") {
          const value = prompt("Player name (up to 12 letters or numbers)",nickname);
          if (value) {
            nickname = value.toUpperCase().replace(/[^A-Z0-9 .'-]/g,"").trim().slice(0,12);
            try {sessionStorage.kartName = nickname;} catch {}
          }
        } else if (key==="auto") {
          auto = !auto;
          caption(b,auto ? "Auto" : "Manual");
          b.setAttribute("aria-pressed",String(auto));
          group.querySelector('[data-key="gas"]').hidden = auto;
        } else if (key==="screen") {
          if (!document.fullscreenElement) document.documentElement.requestFullscreen?.().then(()=>screen.orientation?.lock?.("landscape")).catch(()=>{});
          else document.exitFullscreen();
        } else if (key.startsWith("k")) keys.push(key.slice(1));
        else taps.add(key);
      }
      b.onlostpointercapture = b.onpointerup = b.onpointercancel = release;
    }
  }
  function layout(mode) {
    reset();
    if (!root) {
      root = document.createElement("div"); root.id = "pad";
      document.body.append(root);
      root.oncontextmenu = e => e.preventDefault();
    }
    root.replaceChildren();
    root.dataset.mode = mode;
    if (mode==="home") section("utility",[["Player name","name"],["Fullscreen","screen"]]);
    if (!touch) return;
    const hint = document.createElement("div");
    hint.className = "rotate"; hint.textContent = "Rotate for landscape play";
    root.append(hint);
    if (mode==="guide" || mode==="paused_guide") {
      section("utility",[["Back","kback"]]);
      return;
    }
    if (mode!=="race") {
      section("dpad",[["Up","kup"],["Left","kleft"],["Right","kright"],["Down","kdown"]]);
      section("actions",[["OK","kaccept"],["Back","kback"]]);
      return;
    }
    section("utility",[[online?"Exit":"Pause","kpause"],["Rear","look"],["Reset","reset"]]);
    section("drive",[["Gas","gas"],[auto?"Auto":"Manual","auto"],["Jump","jump"],
      ["Brake","brake"],["Drift","drift"],["Item","fire"]]);
    stick = document.createElement("div");
    stick.className = "rail";
    stick.innerHTML = '<div class="stick"></div>';
    root.append(stick);
    stick.onpointerdown = e=>{
      if ([...down.values()].includes(stick)) return;
      e.preventDefault(); stick.setPointerCapture(e.pointerId);
      down.set(e.pointerId,stick);
      const box = stick.getBoundingClientRect();
      anchor = Math.max(box.left+box.width*.34,Math.min(box.left+box.width*.66,e.clientX));
      stick.onpointermove(e);
    };
    stick.onpointermove = e=>{
      if (down.get(e.pointerId)!==stick) return;
      const travel = Math.max(34,stick.clientWidth*.34);
      const v = Math.max(-1,Math.min(1,(e.clientX-anchor)/travel));
      steer = Math.sign(v)*Math.pow(Math.max(0,(Math.abs(v)-.06)/.94),1.10);
      stick.firstChild.style.transform = "translateX("+(v*travel)+"px)";
    };
    stick.onlostpointercapture = stick.onpointerup = stick.onpointercancel = release;
  }
  ui.controls = (mode,networked)=>{
    if (state!==mode || online!==networked) { state=mode; online=networked; layout(mode); }
    ui.mode = mode;
    if (!touch && !nickname) return "";
    const held = new Set(taps);
    for (const el of down.values()) if (el!==stick) held.add(el.dataset.key);
    taps.clear();
    const active = touch && mode==="race" && !document.hidden;
    return JSON.stringify([nickname, keys.shift() || "",active ? steer : 0,
      active && (auto || held.has("gas")) && !held.has("brake"),
      ...["brake","drift","fire","jump","look","reset"].map(k=>active && held.has(k)),touch]);
  };
})();
