"""Serve the export and broker invite-only browser rooms on one origin."""
import argparse
import errno
import socket
import asyncio
import itertools
import json
import re
import struct
import time
from pathlib import Path
from aiohttp import web, WSMsgType

ROOT = Path(__file__).resolve().parent
clients = {}
ids = itertools.count(2)
guests = {}  # guest ID -> host ID
invites = {}
ROOM = 10


class Player:
    def __init__(self, socket):
        self.socket = socket
        self.id = next(ids)
        self.name = ""
        self.paint = 0
        self.busy = False
        self.queue = asyncio.Queue(96)
        self.pending = 0

    def send(self, data, fast=False):
        if not isinstance(data, bytes):
            data = json.dumps(data, separators=(",", ":"))
        if fast and (self.pending > 8192 or self.queue.qsize() > 20):
            return
        if self.queue.full() or self.pending > 600000:
            if not self.socket.closed:
                asyncio.create_task(self.socket.close(code=1013))
            return
        self.queue.put_nowait(data)
        self.pending += len(data)

    async def writer(self):
        try:
            while True:
                data = await self.queue.get()
                if isinstance(data, bytes):
                    await self.socket.send_bytes(data)
                else:
                    await self.socket.send_str(data)
                self.pending -= len(data)
        except (ConnectionError, RuntimeError):
            await self.socket.close()


def directory():
    rows = [[p.id, p.name, p.paint, not p.busy and p.id not in guests]
            for p in clients.values() if p.name]
    for p in clients.values():
        if p.name and p.id not in guests:
            p.send(["peers", rows])


def leave(pid):
    for pair in list(invites):
        if pid in pair:
            del invites[pair]
    for guest, host in list(guests.items()):
        if pid in (guest, host):
            del guests[guest]
            other = guest if pid == host else host
            if other in clients:
                clients[other].send(["left", pid])


def linked(a, b):
    return guests.get(a) == b or guests.get(b) == a


def control(p, msg):
    if not isinstance(msg, list) or not msg:
        return
    op, pid = msg[0], p.id
    if op == "hello" and len(msg) == 4:
        p.name = re.sub("[^A-Z0-9 .'-]", "", str(msg[1]).upper())[:17] or "DRIVER"
        p.paint = msg[2] if type(msg[2]) is int and 0 <= msg[2] < 8 else 0
        p.busy = bool(msg[3])
        directory()
    elif op == "lock":
        for pair in list(invites):
            if pair[0] == pid:
                del invites[pair]
    elif op == "leave":
        leave(pid)
        p.busy = False
        directory()
    elif len(msg) == 3 and type(msg[1]) is int and msg[1] in clients and msg[1] != pid:
        target, payload = msg[1:]
        other = clients[target]
        now = time.monotonic()
        if op == "signal" and linked(pid, target):
            other.send(["signal", pid, payload])
        elif op == "invite" and pid not in guests and target not in guests and not other.busy:
            if not isinstance(payload, str) or len(payload) != 16:
                return
            invites[pid, target] = (payload, now + 25)
            p.busy = True
            other.send(["invite", pid, payload])
            directory()
        elif op == "decline" and invites.pop((target, pid), None):
            other.send(["decline", pid])
        elif op == "accept":
            key, until = invites.pop((target, pid), (None, 0))
            if (not key or key != payload or now > until or pid in guests or
                    target in guests or pid in guests.values() or
                    list(guests.values()).count(target) >= ROOM - 1):
                p.send(["rejected"])
                return
            guests[pid] = target
            other.send(["link", pid])
            p.send(["joined", target])
            directory()


async def websocket(request):
    if request.headers.get("Origin") not in {"http://" + request.host, "https://" + request.host}:
        raise web.HTTPForbidden()
    if len(clients) >= 64:
        raise web.HTTPServiceUnavailable()
    ws = web.WebSocketResponse(heartbeat=20, max_msg_size=160010, compress=False)
    await ws.prepare(request)
    p = Player(ws)
    clients[p.id] = p
    writer = asyncio.create_task(p.writer())
    p.send(["id", p.id])
    budget, stamp = 80, time.monotonic()
    try:
        async for message in ws:
            if message.type == WSMsgType.TEXT:
                now = time.monotonic()
                budget = min(80, budget + 12 * (now-stamp)) - 1
                stamp = now
                if len(message.data) > 16384 or budget < 0:
                    break
                control(p, json.loads(message.data))
            elif message.type == WSMsgType.BINARY and len(message.data) >= 6:
                target, fast = struct.unpack_from("<IB", message.data)
                if target not in clients or not linked(p.id, target):
                    continue
                if (fast and len(message.data) > 1600) or (p.id in guests and len(message.data) > 60000):
                    continue
                clients[target].send(struct.pack("<I", p.id) + message.data[4:], fast)
    except (ValueError, RecursionError, ConnectionError):
        pass
    finally:
        clients.pop(p.id, None)
        leave(p.id)
        directory()
        writer.cancel()
        await asyncio.gather(writer, return_exceptions=True)
        await ws.close()
    return ws


def app(folder):
    site = web.Application()
    site.router.add_get("/party", websocket)
    async def asset(request):
        name = request.match_info.get("file") or "index.html"
        if name not in ("party.js", "touch.js") and not re.fullmatch(r"index(?:\.[a-z-]+)*\.(html|js|wasm|pck|png)", name):
            raise web.HTTPNotFound()
        path = (ROOT if name in ("party.js", "touch.js") else folder) / name
        if not path.is_file():
            raise web.HTTPNotFound()
        return web.FileResponse(path, headers={"Cache-Control": "no-cache"})
    site.router.add_get("/", asset)
    site.router.add_get("/{file}", asset)
    return site


def bind_party(hosts, port):
    # Reserve the same port on every interface before starting the lobby.
    # A probe followed by a second bind would race concurrent launches.
    for candidate in range(port, min(port + 20, 65536)):
        sockets = []
        try:
            for host in hosts:
                sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
                sockets.append(sock)
                if hasattr(socket, "SO_EXCLUSIVEADDRUSE"):
                    sock.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
                sock.bind((host, candidate))
                sock.setblocking(False)
            return sockets
        except OSError as exc:
            for sock in sockets:
                sock.close()
            if exc.errno not in (errno.EADDRINUSE, 10048):
                raise
            print(f"Port {candidate} is busy. Trying the next port.", flush=True)
    raise OSError("No available party port. Close an unused server or choose another --port.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--bind", default="127.0.0.1", help="Local IP address or wifi for private IPv4 addresses")
    parser.add_argument("--port", type=int, default=8080)
    parser.add_argument("--root", type=Path, default=ROOT.parent / "build" / "web")
    args = parser.parse_args()
    if not (args.root / "index.html").is_file():
        parser.error("Web export missing. Build the Web preset or specify --root.")
    hosts = [args.bind]
    if args.bind == "wifi":
        import ipaddress
        networks = [ipaddress.ip_network(n) for n in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16")]
        hosts = ["127.0.0.1"] + sorted({
            ip for ip in socket.gethostbyname_ex(socket.gethostname())[2]
            if any(ipaddress.ip_address(ip) in subnet for subnet in networks)
        })
        if not 1 <= args.port <= 65535:
            parser.error("Choose a port between 1 and 65535.")
        try:
            sockets = bind_party(hosts, args.port)
        except OSError as exc:
            parser.error(str(exc))
        for sock in sockets:
            ip, port = sock.getsockname()
            label = "PC only" if ip == "127.0.0.1" else "Share on this network"
            print(f"{label}  http://{ip}:{port}/", flush=True)
        web.run_app(app(args.root), sock=sockets, print=None)
    else:
        web.run_app(app(args.root), host=hosts, port=args.port)
