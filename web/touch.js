// The canvas remains a 16:9 render target. Controls use CSS pixels, separate
// pointer capture per finger, and safe areas independent of the render scale.
(() => {
  const ui = window.Party;
  const touch = navigator.maxTouchPoints > 0 || matchMedia("(pointer:coarse)").matches;
  const down = new Map(), taps = new Set(), keys = [];
  let state = "", steer = 0, stick, root, auto = true, anchor = 0;
  let nickname = "";
  try { nickname = sessionStorage.kartName || ""; } catch {}
  const css = document.createElement("style");
  css.textContent = `
    body {overscroll-behavior:none;touch-action:none}
    #pad{position:fixed;z-index:10;inset:env(safe-area-inset-top,0) env(safe-area-inset-right,0) env(safe-area-inset-bottom,0) env(safe-area-inset-left,0);pointer-events:none;user-select:none;-webkit-user-select:none;--b:clamp(48px,14vmin,82px);font:800 13px system-ui}
    #pad section{position:absolute;display:flex;gap:6px;align-items:center}
    #pad button,#pad .rail{pointer-events:auto;touch-action:none;-webkit-touch-callout:none;box-sizing:border-box;color:#fff;background:#101d39ce;border:2px solid #d4ecffb0;border-radius:20px;min-width:var(--b);height:var(--b);font:bold clamp(11px,3vmin,18px) system-ui;box-shadow:0 3px #0006;outline:none}
    #pad button.on,#pad button:active{background:#ffcb33;color:#101838;transform:translateY(2px)}
    #pad .primary{background:#c23121da}
    #pad .rail{position:absolute;bottom:15%;left:3%;width:30%;height:27%;border-radius:50px;background:#10203a66;display:grid;place-items:center}
    #pad .rail:before{content:'◀　　　　 ▶';position:absolute;color:#fff9}
    #pad .stick{border-radius:50%;background:#ffe366cc;border:2px solid white;width:var(--b);height:var(--b)}
    #pad .rotate{display:none}
    @media (orientation:portrait) {#pad .rotate {display:block;text-align:center;padding:1em;background:#101d39;color:white}}
    @media (max-height:430px) {#pad{--b:48px}}
  `;
  document.head.append(css);
  function release(e) {
    const button = down.get(e.pointerId);
    if (!button) return;
    down.delete(e.pointerId);
    button.classList.remove("on");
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
  function section(style,items) {
    const group = document.createElement("section");
    group.style.cssText = style;
    root.append(group);
    for (const [label,key,primary] of items) {
      const b = document.createElement("button");
      b.textContent = label;
      if (primary) b.className = "primary";
      b.dataset.key = key;
      group.append(b);
      b.addEventListener("pointerdown",e=>{
        e.preventDefault();
        b.setPointerCapture(e.pointerId);
        down.set(e.pointerId,b); b.classList.add("on");
        if (key==="kpause" && online && !confirm("Exit this race? If you host, everyone returns to the lobby.")) return;
        if (key==="name") {
          const value = prompt("Player name (up to 12 letters or numbers)",nickname);
          if (value) {
            nickname = value.toUpperCase().replace(/[^A-Z0-9 .'-]/g,"").trim().slice(0,12);
            try {sessionStorage.kartName = nickname;} catch {}
          }
        } else if (key==="auto") {
          auto = !auto;
          layout(mode,online);
        } else if (key==="screen") {
          if (!document.fullscreenElement) document.documentElement.requestFullscreen?.().then(()=>screen.orientation?.lock?.("landscape")).catch(()=>{});
          else document.exitFullscreen();
        } else if (key.startsWith("k")) keys.push(key.slice(1));
        else taps.add(key);
      });
      b.onlostpointercapture = b.onpointerup = b.onpointercancel = release;
    }
  }
  function layout(mode,online) {
    reset();
    if (!root) {
      root = document.createElement("div"); root.id = "pad";
      document.body.append(root);
      root.oncontextmenu = e => e.preventDefault();
    }
    root.replaceChildren();
    if (mode==="home") section("right:2%;top:3%",[["Player name","name"],["⛶","screen"]]);
    if (!touch) return;
    const hint = document.createElement("div");
    hint.className = "rotate"; hint.textContent = "Rotate for landscape play";
    root.append(hint);
    if (mode!=="race") {
      section(mode==="lan" ? "top:18%;right:2%" : "bottom:2%;right:2%",[["Back","kback"],["◀","kleft"],["▲","kup"],["▼","kdown"],["▶","kright"],["OK","kaccept",true]]);
      return;
    }
    section("right:2%;top:2%",[[online?"Exit":"Ⅱ","kpause"],["Rear","look"],["Reset","reset"]]);
    section("right:2%;bottom:3%",[["Brake","brake"],["Drift","drift",true],["Item","fire"]]);
    section("right:2%;bottom:calc(3% + var(--b) + 8px)",[[auto?"AUTO":"Manual","auto"],["Jump","jump"]]);
    if (!auto) section("right:calc(2% + 2 * var(--b) + 22px);bottom:calc(3% + var(--b) + 8px)",[["Gas","gas",true]]);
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
      steer = Math.sign(v)*Math.pow(Math.max(0,(Math.abs(v)-.08)/.92),1.25);
      stick.firstChild.style.transform = "translateX("+(v*travel)+"px)";
    };
    stick.onlostpointercapture = stick.onpointerup = stick.onpointercancel = release;
  }
  ui.controls = (mode,online)=>{
    if (state!==mode) { state=mode; layout(mode,online); }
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
