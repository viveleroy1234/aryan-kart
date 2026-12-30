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
      color:white;background:linear-gradient(165deg,var(--light),var(--base) 47%,var(--deep) 48%,var(--base));
      border:3px solid var(--navy);box-shadow:inset 2px 3px #ffffff80,inset -2px -3px #08093377,0 3px 0 #070822,0 4px 0 #ffffff80;
      border-radius:12px;min-width:var(--b);height:var(--b);padding:0 10px;
      display:grid;place-content:center;justify-items:center;gap:2px;
      font:italic 1000 clamp(12px,3vmin,17px)/1 Arial,sans-serif;
      text-transform:uppercase;text-shadow:1px 2px #090e39,-1px -1px #141446;
      cursor:pointer;appearance:none
    }
    #pad button:focus-visible{outline:3px solid white;outline-offset:3px}
    #pad svg{display:block;width:calc(var(--b)*.43);height:calc(var(--b)*.43);fill:currentColor;filter:drop-shadow(1px 2px 0 #070922);pointer-events:none}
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
    #pad .dpad:after{content:"";grid-area:2/2;place-self:center;width:52%;height:52%;background:repeating-conic-gradient(#fff 0 25%,#101630 0 50%) 0 0/50% 50%;transform:rotate(-9deg);border:2px solid #7887af}
    #pad .dpad button{padding:0;border-radius:9px;color:var(--gold);border-width:2px}
    #pad .dpad svg{width:calc(var(--b)*.62);height:calc(var(--b)*.62)}
    #pad [data-key=kup]{grid-area:1/2}
    #pad [data-key=kleft]{grid-area:2/1}
    #pad [data-key=kright]{grid-area:2/3}
    #pad [data-key=kdown]{grid-area:3/2}
    #pad .actions{right:var(--edge);display:grid;justify-items:end}
    #pad .actions button{border-radius:50%;width:calc(var(--b)*1.23);height:calc(var(--b)*1.23);padding:0}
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
    #pad .rail{position:absolute;bottom:12%;left:3%;width:32%;height:25%;display:grid;place-items:center;border:3px solid #101438;border-radius:99px;background:linear-gradient(#0b1647a6,#29388790);box-shadow:inset 0 2px #afddffb0,0 2px #fafaff99}
    #pad .rail:before,#pad .rail:after{content:"";position:absolute;width:18%;height:35%;background:var(--gold);clip-path:polygon(0 50%,50% 0,78% 0,30% 50%,78% 100%,50% 100%)}
    #pad .rail:before{left:6%}
    #pad .rail:after{right:6%;transform:scaleX(-1)}
    #pad .stick{z-index:1;box-sizing:border-box;padding:0;border-radius:50%;width:var(--b);background:radial-gradient(circle at 38% 24%,#fffac0,#ffda16 39%,#fa8600 72%,#a63d11)}
    #pad .stick svg{color:#10183b;filter:none;width:calc(var(--b)*.61);height:calc(var(--b)*.61)}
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
  // Chunky silhouettes on a 24-unit grid stay legible on a small screen.
  const icons = {
    arrow:"M12 2 23 14H17V21H7V14H1Z",
    kaccept:"M1 12 5 8 10 13 19 3 23 7 10 21Z",
    kback:"M1 10 11 1V7H16Q23 7 23 14V21H18V15Q18 12 15 12H11V18Z",
    name:"M8 2H16V11H8ZM3 22V16L8 13H16L21 16V22Z",
    screen:"M2 2H10V5H5V10H2ZM14 2H22V10H19V5H14ZM2 14H5V19H10V22H2ZM19 14H22V22H14V19H19Z",
    jump:"M1 18 12 8 23 18V23L12 14 1 23ZM1 10 12 0 23 10V15L12 5 1 15Z",
    brake:"M3 2H9V22H3ZM15 2H21V22H15Z",
    drift:"M3 23Q12 17 6 13T8 1H13Q5 7 11 11T8 23ZM12 23Q21 17 15 13T17 1H22Q14 7 20 11T17 23Z",
    fire:"M12 0 15 8 24 9 17 15 19 24 12 19 5 24 7 15 0 9 9 8Z",
    auto:"M1 3 11 12 1 21V15L5 12 1 9ZM11 3 23 12 11 21V15L16 12 11 9Z",
    gas:"M2 3 12 12 2 21ZM12 3 22 12 12 21Z",
    wheel:"M12 0A12 12 0 1 0 12 24A12 12 0 1 0 12 0M3 10Q5 2 12 3Q19 2 21 10ZM3 13 9 15 11 21Q5 20 3 13M21 13 15 15 13 21Q19 20 21 13"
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
      b.innerHTML = icon(key);
      if (!(key in directions) && key!=="screen") b.append(label);
      if (key==="auto") b.setAttribute("aria-pressed",String(auto));
      if (key==="gas") b.hidden = auto;
      b.dataset.key = key;
      group.append(b);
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
          b.lastChild.textContent = auto ? "Auto" : "Manual";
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
    stick.innerHTML = '<div class="stick">'+icon('wheel')+'</div>';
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
