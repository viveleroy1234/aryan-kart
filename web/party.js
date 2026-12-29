// The server grants a single host-guest link per accepted invitation.
// Reliable lobby messages stay on the socket. Only replaceable race packets
// take the unordered, zero-retry path, with relay fallback during negotiation.
(() => {
  const links = new Map(), queue = [], latest = new Map();
  let ws, serial = 0, host = 0, me = 0, retry = 500;
  function command(op, target, value) {
    if (ws?.readyState === 1) ws.send(JSON.stringify([op, target, value]));
  }
  function close(id) {
    links.get(id)?.pc?.close();
    links.delete(id);
    latest.delete(id);
  }
  function clear() {
    for (const id of links.keys()) close(id);
    host = 0;
  }
  function packet(id, bytes, fast) {
    if (!links.has(id) || !bytes.length || bytes.length > (host ? 160000 : 18000)) return;
    if (fast && (bytes.length > 1600 || bytes[0] !== (host ? 2 : 1))) return;
    // Keep only the newest frame per render stall. Drive packets carry
    // redundant samples but preserve them for recovery by the host.
    if (fast && host) {
      if (bytes.length < 9) return;
      const seq = new DataView(bytes.buffer, bytes.byteOffset).getUint32(5,true);
      if ((latest.get(id)?.seq ?? -1) >= seq) return;
      latest.set(id,{seq,bytes});
    } else {
      if (queue.length >= 256) { ws.close(); return; }
      queue.push(["data", id === host ? 1 : id, encode(bytes)]);
    }
  }
  function encode(bytes) {
    let str = "";
    for (let i=0; i<bytes.length; i+=8192)
      str += String.fromCharCode(...bytes.subarray(i,i+8192));
    return btoa(str);
  }
  function link(id, offer) {
    close(id);
    const l = {pending: Promise.resolve()};
    links.set(id,l);
    if (!window.RTCPeerConnection) return;
    try {
      const pc = l.pc = new RTCPeerConnection({iceServers: []});
      const dc = l.dc = pc.createDataChannel("motion", {
        negotiated:true, id:0, ordered:false, maxRetransmits:0
      });
      dc.binaryType = "arraybuffer";
      dc.onmessage = e => {
        if (links.get(id) === l && e.data instanceof ArrayBuffer)
          packet(id,new Uint8Array(e.data),true);
      };
      pc.onicecandidate = e => {
        if (e.candidate && links.get(id) === l) command("signal",id,{ice:e.candidate});
      };
      if (offer) l.pending = pc.setLocalDescription().then(() =>
        command("signal",id,{description:pc.localDescription})).catch(()=>pc.close());
    } catch { l.pc?.close(); }
  }
  function signal(id, value) {
    const l = links.get(id);
    if (!l?.pc) return;
    l.pending = l.pending.then(async () => {
      if (value.description) {
        await l.pc.setRemoteDescription(value.description);
        if (value.description.type === "offer") {
          await l.pc.setLocalDescription();
          command("signal",id,{description:l.pc.localDescription});
        }
      } else if (value.ice) await l.pc.addIceCandidate(value.ice);
    }).catch(()=>l.pc.close());
  }
  function connect() {
    ws = new WebSocket((location.protocol === "https:" ? "wss://" : "ws://")+location.host+"/party");
    ws.binaryType = "arraybuffer";
    ws.onmessage = e => {
      if (typeof e.data !== "string") {
        const view = new DataView(e.data);
        packet(view.getUint32(0,true), new Uint8Array(e.data,5),view.getUint8(4));
        return;
      }
      const msg = JSON.parse(e.data), [op,id,value] = msg;
      if (op === "id") { me = id; retry = 500; }
      if (op === "signal") return signal(id,value);
      if (op === "link") return link(id,true);
      if (op === "joined") { host = id; link(id,false); }
      if (op === "left") { close(id); msg[1] = id === host ? 1 : id; }
      queue.push(msg);
    };
    ws.onclose = () => {
      clear(); me = 0; queue.length = 0;
      queue.push(["offline"]);
      setTimeout(connect,retry);
      retry = Math.min(12000,retry*2);
    };
  }
  window.Party = {
    connectServer: connect, command,
    hello(name,paint,busy) {
      if (me) ws.send(JSON.stringify(["hello",name,paint,busy]));
    },
    leave() { command("leave"); clear(); },
    drain() {
      if (!queue.length && !latest.size) return "";
      for (const [id,p] of latest) queue.push(["data",id===host?1:id,encode(p.bytes)]);
      latest.clear();
      return JSON.stringify(queue.splice(0));
    },
    fanout(b64,half) {
      const bytes = Uint8Array.from(atob(b64),c=>c.charCodeAt(0));
      for (const [id,l] of links) {
        if (!half || l.dc?.readyState === "open") this.transmit(id,bytes,true);
      }
    },
    send(peer,b64,fast) {
      const id = peer === 1 ? host : peer;
      this.transmit(id,Uint8Array.from(atob(b64),c=>c.charCodeAt(0)),fast);
    },
    transmit(id,bytes,fast) {
      if (!links.has(id) || ws.readyState !== 1) return;
      const dc = links.get(id).dc;
      if (fast && dc?.readyState === "open") {
        if (dc.bufferedAmount > 8192) return;
        try { dc.send(bytes); return; } catch { /* use relay */ }
      }
      if (fast && ws.bufferedAmount > 16384) return;
      const buf = new Uint8Array(5+bytes.length);
      new DataView(buf.buffer).setUint32(0,id,true);
      buf[4] = fast ? 1 : 0;
      buf.set(bytes,5);
      ws.send(buf);
    },
    get direct() { return [...links.values()].filter(l=>l.dc?.readyState==="open").length; },
    get id() { return me; }
  };
  const script = document.createElement('script');
  script.src = "touch.js";
  document.head.appendChild(script);
})();
