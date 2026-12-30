import asyncio
import json
import os
import random
import time

import requests
import websockets


def varint(n):
    out = bytearray()
    while True:
        b = n & 127
        n >>= 7
        out.append(b | 128 if n else b)
        if not n:
            return bytes(out)


def utf8(s):
    b = s.encode()
    return len(b).to_bytes(2, "big") + b


def props(values):
    return b"".join(b"\x26" + utf8(k) + utf8(v) for k, v in values)


def packet(header, body):
    return bytes([header]) + varint(len(body)) + body


def connect_packet(qr_id):
    values = [("tmeAppID", "qqmusic"), ("business", "management"), ("hashTag", qr_id),
              ("clientTag", "management.user"), ("userID", qr_id)]
    p = b"\x15" + utf8("pass") + props(values)
    client_id = f"{int(time.time()*1000)}{random.randint(1000,9999)}"
    return packet(0x10, utf8("MQTT") + bytes([5, 2, 0, 45]) + varint(len(p)) + p + utf8(client_id))


def subscribe_packet(qr_id):
    p = props([("authorization", "tmelogin"), ("pubsub", "unicast")])
    return packet(0x82, b"\x00\x01" + varint(len(p)) + p + utf8("management.qrcode_login/" + qr_id) + b"\x00")


async def main():
    body = {
        "comm": {"ct": 23, "cv": 0, "v": 14090008, "tmeAppID": "qqmusic"},
        "req_0": {"module": "music.login.LoginServer", "method": "CreateQRCode",
                  "param": {"tmeAppID": "qqmusic", "ct": 11, "cv": 14090008}},
    }
    r = requests.post("https://u.y.qq.com/cgi-bin/musicu.fcg", json=body,
                      headers={"User-Agent": "QQMusic 14090008(android 10)"}, timeout=15)
    data = r.json()["req_0"]["data"]
    qr_id = data["qrcodeID"]
    print("qr id", qr_id[:10], "expires", data.get("expiresIn"))
    async with websockets.connect("wss://mu.y.qq.com/ws/handshake",
                                  subprotocols=["mqtt"], open_timeout=15) as ws:
        await ws.send(connect_packet(qr_id))
        ack = await asyncio.wait_for(ws.recv(), timeout=15)
        print("connack", ack[:8].hex(), "len", len(ack))
        await ws.send(subscribe_packet(qr_id))
        for _ in range(3):
            msg = await asyncio.wait_for(ws.recv(), timeout=15)
            print("recv", bytes(msg[:8]).hex(), "len", len(msg))
            if msg and (msg[0] >> 4) == 9:
                print("SUBACK OK")
                return
        print("NO SUBACK")


asyncio.run(main())
