"""Ten actual web transports, no GPU-heavy track rendering required.
Run with the included server listening on loopback and Playwright installed.
"""
import argparse
from playwright.sync_api import sync_playwright

parser = argparse.ArgumentParser()
parser.add_argument("--url", default="http://127.0.0.1:8080")
args = parser.parse_args()
with sync_playwright() as pw:
    browser = pw.chromium.launch(channel="chrome", headless=True)
    page = browser.new_page()
    page.on("console", lambda m: print(m.text[:180]))
    page.goto(args.url + "/touch.js")
    print(page.evaluate("""async () => {
        const wait = async check => {
            for(let i=0;i<500;i++){
                if(check()) return;
                await new Promise(resolve=>setTimeout(resolve,20));
            }
            console.log(sessions.map(s=>s.id).join(",")); throw new Error("Timed out: "+check);
        };
        const sessions = [];
        for(let i=0;i<11;i++){
            const frame = document.createElement('iframe');
            frame.src = '/touch.js';
            await new Promise(done=>{frame.onload=done; document.body.append(frame);});
            const w = frame.contentWindow;
            // Last guest uses relay only.
            if(i===9) w.RTCPeerConnection = undefined;
            const script = w.document.createElement('script');
            script.src = '/party.js';
            await new Promise(done=>{script.onload=done; w.document.head.append(script);});
            w.Party.connectServer();
            sessions.push(w.Party);
        }
        await wait(()=>sessions.every(s=>s.id));
        const host = sessions[0], guests = sessions.slice(1,10);
        sessions.forEach((s,i)=>s.hello("NAME "+i,i%8,false));
        const read = s=>JSON.parse(s.drain() || "[]");
        const key = "1234567890abcdef";
        for(const guest of guests){
            host.command("invite",guest.id,key);
            await wait(()=>read(guest).some(e=>e[0]==="invite" && e[1]===host.id));
            guest.command("accept",host.id,key);
            await wait(()=>read(guest).some(e=>e[0]==="joined"));
        }
        const extra=sessions[10];
        host.command("invite",extra.id,key);
        extra.command("accept",host.id,key);
        await wait(()=>read(extra).some(e=>e[0]==="rejected"));
        await wait(()=>host.direct===8);
        for(const s of sessions) read(s);
        const drive = btoa(String.fromCharCode(1)+"x".repeat(33));
        const frame = btoa(String.fromCharCode(2)+"y".repeat(915));
        const end = btoa(String.fromCharCode(3)+"z".repeat(915));
        for (const guest of guests) guest.send(1,drive,true);
        const ids = new Set();
        await wait(()=>{
            for(const e of read(host)) if(e[0]==="data" && e[2]===drive) ids.add(e[1]);
            return ids.size===9;
        });
        host.fanout(frame,false);
        for(const guest of guests){
            await wait(()=>read(guest).some(e=>e[0]==="data" && e[1]===1 && e[2]===frame));
            host.send(guest.id,end,false);
            await wait(()=>read(guest).some(e=>e[0]==="data" && e[2]===end));
        }
        guests[0].leave();
        await wait(()=>read(host).some(e=>e[0]==="left"));
        return "PASS: host + 9 guests, 8 direct, 1 relay, room cap, input, snapshot, finish and departure";
    }"""))
    browser.close()
