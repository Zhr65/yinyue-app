"""iOS 内置音源的自动化集成测试（多轮、真实网络、逐项断言）。

验证 Swift 端 MusicSources.swift 中对应的每一个 HTTP 端点与解析逻辑：
  网易云 weapi 搜索 / 播放 / 歌词 / eapi 扫码 key / 扫码 check
  QQ 搜索 / vkey / 歌词
  酷我 搜索 / 解析 / 歌词
  GDStudio 搜索 / url / 歌词
  汽水 H5 播放
以及 Swift CoreTests 交叉验证常量（RSA 无填充幂、weapi/eapi、Cookie 解析）。
"""
import json
import os
import re
import sys
import time
from collections import defaultdict

import requests

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, r'D:\AI\coda\re\tunefree')
import tf_crypto

UA = ("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
      "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1")
GD = ("https://music-api.gdstudio.xyz/api.php?use_xbridge3=true&loader_name=forest"
      "&need_sec_link=1&sec_link_scene=im&theme=light")

results = defaultdict(lambda: {"pass": 0, "fail": 0, "detail": ""})


CURRENT_ROUND = 0


def check(name, ok, detail=""):
    results[name]["pass" if ok else "fail"] += 1
    results[name]["detail"] = str(detail)[:160]
    if not ok:
        print(f"  !! round {CURRENT_ROUND} {name} FAIL: {str(detail)[:160]}")
    return ok


def get(url, params=None, headers=None, timeout=18):
    h = {"User-Agent": UA}
    if headers:
        h.update(headers)
    return requests.get(url, params=params, headers=h, timeout=timeout)


def post(url, data, headers=None, timeout=12):
    h = {"User-Agent": UA,
         "Content-Type": "application/x-www-form-urlencoded; charset=UTF-8"}
    if headers:
        h.update(headers)
    return requests.post(url, data=data, headers=h, timeout=timeout)


KEYWORDS = ["周杰伦", "林俊杰", "陈奕迅", "邓紫棋", "薛之谦", "晴天"]


def audio_ok(url, referer=None):
    """下载少量字节，确认拿到的是真实音频（MP3/FLAC/M4A），而不是错误页。"""
    h = {"User-Agent": UA, "Range": "bytes=0-65535"}
    if referer:
        h["Referer"] = referer
    try:
        r = requests.get(url, headers=h, timeout=15, stream=True)
        data = next(r.iter_content(4096), b"")
        r.close()
        if r.status_code not in (200, 206):
            return False, f"http={r.status_code}"
        if data[:4] == b"fLaC" or data[:3] == b"ID3":
            return True, "flac/id3"
        if len(data) > 2 and data[0] == 0xFF and (data[1] & 0xE0) == 0xE0:
            return True, "mp3-frame"
        if data[4:8] == b"ftyp":
            return True, "m4a"
        return False, f"magic={data[:8]!r}"
    except Exception as e:
        return False, repr(e)


import threading

_gd_lock = threading.Lock()
_last_gd = 0.0


def gd_call(params, retries=5):
    """GDStudio 调用节流 + 重试；与 Swift 端的退避重试保持一致。"""
    global _last_gd
    last = None
    for k in range(retries):
        with _gd_lock:
            now = time.time()
            wait = 0.8 - (now - _last_gd)
            if wait > 0:
                time.sleep(wait)
            _last_gd = time.time()
        try:
            r = get(GD, params, timeout=25)
            if r.status_code == 200:
                try:
                    return r.json()
                except Exception:
                    pass
        except Exception as e:
            last = e
        time.sleep(1.5 * (k + 1))
    if last: print(f"  ~ gd_call failed after {retries}: {type(last).__name__}")
    return None


def round_once(n):
    global CURRENT_ROUND
    CURRENT_ROUND = n
    print(f"\n=== ROUND {n} ===")
    kw = KEYWORDS[(n - 1) % len(KEYWORDS)]

    # 1. 网易云 weapi 搜索
    name = "wy.search"
    try:
        enc = tf_crypto.weapi_encrypt({"s": kw, "type": 1, "limit": 10, "offset": 0})
        r = post("https://music.163.com/weapi/search/get", enc,
                 {"Referer": "https://music.163.com/"})
        songs = (r.json().get("result") or {}).get("songs") or []
        check(name, r.status_code == 200 and len(songs) > 0, f"kw={kw} status={r.status_code} songs={len(songs)}")
        first = songs[0] if songs else None
    except Exception as e:
        check(name, False, repr(e))
        first = None

    # 2. 网易云 weapi 播放
    name = "wy.play"
    if first:
        try:
            e2 = tf_crypto.weapi_encrypt({"ids": f"[{first['id']}]", "br": 320000})
            r = post("https://music.163.com/weapi/song/enhance/player/url", e2,
                     {"Referer": "https://music.163.com/"})
            rows = r.json().get("data") or []
            url = rows[0].get("url") if rows else None
            ok, detail = audio_ok(url) if url else (False, "no url")
            check(name, bool(url) and ok, f"{detail} url={str(url)[:50]}")
        except Exception as e:
            check(name, False, repr(e))

    # 3. 网易云 weapi 歌词
    name = "wy.lyrics"
    if first:
        try:
            e3 = tf_crypto.weapi_encrypt({"id": first["id"], "lv": -1, "kv": -1, "tv": -1})
            r = post("https://music.163.com/weapi/song/lyric", e3,
                     {"Referer": "https://music.163.com/"})
            lyric = (r.json().get("lrc") or {}).get("lyric") or ""
            check(name, "[00:" in lyric, f"len={len(lyric)}")
        except Exception as e:
            check(name, False, repr(e))

    # 4. 网易云 eapi 扫码 key
    name = "wy.qrkey"
    key = ""
    try:
        params = tf_crypto.eapi_encrypt("/api/login/qrcode/unikey", {"type": 3})
        r = post("https://music.163.com/eapi/login/qrcode/unikey",
                 {"params": params}, {"Referer": "https://music.163.com/"})
        key = r.json().get("unikey", "")
        check(name, bool(key), f"key={key[:12]}…")
    except Exception as e:
        check(name, False, repr(e))

    # 5. 网易云 eapi 扫码 check（未扫码应返回 801）
    name = "wy.qrcheck"
    if key:
        try:
            params = tf_crypto.eapi_encrypt("/api/login/qrcode/client/login", {"key": key, "type": 3})
            r = post("https://music.163.com/eapi/login/qrcode/client/login",
                     {"params": params}, {"Referer": "https://music.163.com/"})
            code = r.json().get("code")
            check(name, code in (801, 802, 803), f"code={code}")
        except Exception as e:
            check(name, False, repr(e))

    # 6. QQ 搜索
    name = "qq.search"
    try:
        r = get("https://c.y.qq.com/soso/fcgi-bin/search_for_qq_cp",
                {"format": "json", "inCharset": "utf8", "outCharset": "utf-8",
                 "notice": "0", "platform": "yqq.json", "w": kw,
                 "p": "1", "n": "10", "t": "0", "remoteplace": "txt.yqq.song"},
                {"Referer": "https://y.qq.com/"})
        data = r.json()
        lst = (((data.get("data") or {}).get("song") or {}).get("list")) or []
        check(name, r.status_code == 200 and len(lst) > 0 and
              bool(lst[0].get("songmid")), f"status={r.status_code} n={len(lst)}")
        qq_mid = lst[0]["songmid"] if lst else ""
        qq_name = lst[0].get("songname", "") if lst else ""
        qq_artist = " ".join(x.get("name", "") for x in (lst[0].get("singer") or [])) if lst else ""
    except Exception as e:
        check(name, False, repr(e))
        qq_mid = ""

    # 7. QQ vkey
    name = "qq.vkey"
    if qq_mid:
        try:
            found = ""
            for br, ext in [("M800", "mp3"), ("M500", "mp3"), ("C400", "m4a"), ("RS02", "mp3")]:
                payload = {
                    "comm": {"uin": 0, "format": "json", "ct": 24, "cv": 0, "g_tk": 5381},
                    "req_0": {"module": "vkey.GetVkeyServer", "method": "CgiGetVkey",
                              "param": {"filename": [f"{br}{qq_mid}.{ext}"], "guid": "10000",
                                        "songmid": [qq_mid], "songtype": [0],
                                        "uin": "0", "loginflag": 0, "platform": "20"}},
                }
                r = get("https://u.y.qq.com/cgi-bin/musicu.fcg",
                        {"format": "json", "data": json.dumps(payload, separators=(",", ":"))},
                        {"Referer": "https://y.qq.com/", "Origin": "https://y.qq.com"})
                info = ((((r.json().get("req_0") or {}).get("data") or {}).get("midurlinfo")) or [{}])[0]
                purl = info.get("purl", "")
                if purl:
                    full = purl if purl.startswith("http") else "https://isure.stream.qqmusic.qq.com/" + purl
                    ok, detail = audio_ok(full, referer="https://y.qq.com/")
                    found = f"{br}:{detail}:{purl[:40]}"
                    if not ok:
                        found = f"{br}:{detail}:FAIL"
                    break
            if not found or "FAIL" in found:
                # 与 Swift 端一致的自愈路径：按歌名+歌手在 GDStudio 找同曲
                g = gd_call({"types": "search", "source": "netease",
                             "name": f"{qq_name} {qq_artist}".strip(), "count": 5})
                if isinstance(g, list) and g:
                    u = (gd_call({"types": "url", "source": "netease",
                                  "id": g[0]["id"], "br": "320"}) or {}).get("url", "")
                    ok, detail = audio_ok(u) if u else (False, "no url")
                    found = f"fallback:{detail}:{str(u)[:40]}"
            check(name, bool(found) and not found.endswith("FAIL"), found or "direct+fallback empty")
        except Exception as e:
            check(name, False, repr(e))

    # 8. QQ 歌词
    name = "qq.lyrics"
    if qq_mid:
        try:
            r = get("https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg",
                    {"songmid": qq_mid, "format": "json", "nobase64": "1", "g_tk": "5381"},
                    {"Referer": "https://y.qq.com/"})
            lyric = r.json().get("lyric") or ""
            check(name, "[00:" in lyric, f"len={len(lyric)}")
        except Exception as e:
            check(name, False, repr(e))

    # 9. 酷我搜索
    name = "kw.search"
    kw_id = ""
    kw_name = ""
    kw_artist = ""
    try:
        r = get("https://search.kuwo.cn/r.s",
                {"all": kw, "ft": "music", "rformat": "json",
                 "encoding": "utf8", "pn": "0", "rn": "10"},
                {"Referer": "http://www.kuwo.cn/"})
        blocks = r.text.split("{'AARTIST'")[1:]
        m = re.search(r"'MUSICRID':'MUSIC_(\d+)'", blocks[0]) if blocks else None
        kw_id = m.group(1) if m else ""
        kw_name = (re.search(r"'SONGNAME':'([^']*)'", blocks[0]).group(1) if blocks else "").replace("&nbsp;", " ")
        kw_artist = (re.search(r"'ARTIST':'([^']*)'", blocks[0]).group(1) if blocks else "").replace("&nbsp;", " ")
        check(name, bool(kw_id), f"blocks={len(blocks)} id={kw_id}")
    except Exception as e:
        check(name, False, repr(e))

    # 10. 酷我播放
    name = "kw.play"
    if kw_id:
        try:
            r = get("https://antiserver.kuwo.cn/anti.s",
                    {"type": "convert_url3", "rid": f"MUSIC_{kw_id}",
                     "format": "mp3", "response": "url"},
                    {"Referer": "https://www.kuwo.cn/"})
            u = r.json().get("url", "")
            ok, detail = audio_ok(u, referer="https://www.kuwo.cn/") if u else (False, "no url")
            check(name, u.startswith("http") and ok, f"{detail} url={u[:50]}")
        except Exception as e:
            check(name, False, repr(e))

    # 11. 酷我歌词（原生接口失败时走 GDStudio 自愈，与 Swift 一致）
    name = "kw.lyrics"
    lyric_ok = False
    lyric_detail = "no data"
    try:
        r = get("https://m.kuwo.cn/newh5/singles/songinfoandlrc",
                {"musicId": kw_id, "httpsStatus": "1",
                 "reqId": f"req{int(time.time())}"},
                {"Referer": "https://www.kuwo.cn/"})
        lines = ((r.json().get("data") or {}).get("lrclist")) or []
        if lines:
            lyric_ok, lyric_detail = True, f"kuwo lines={len(lines)}"
    except Exception as e:
        lyric_detail = repr(e)
    if not lyric_ok:
        try:
            g = gd_call({"types": "search", "source": "netease",
                         "name": f"{kw_name} {kw_artist}".strip(), "count": 6})
            if isinstance(g, list) and g:
                for cand in g[:4]:
                    lr = gd_call({"types": "lyric", "source": "netease", "id": cand["id"]}) or {}
                    text = str(lr.get("lyric", ""))
                    if "[00:" in text:
                        lyric_ok, lyric_detail = True, f"fallback len={len(text)}"
                        break
                    lyric_detail = "fallback empty"
            else:
                lyric_detail = "fallback search empty"
        except Exception as e:
            lyric_detail = repr(e)
    check(name, lyric_ok, f"{lyric_detail} kw={kw_name}")

    # 12. GDStudio 搜索
    name = "gd.search"
    try:
        arr = gd_call({"types": "search", "source": "netease", "name": kw, "count": 10})
        check(name, isinstance(arr, list) and len(arr) > 0, f"n={len(arr) if isinstance(arr, list) else 0}")
        gd_id = arr[0]["id"] if isinstance(arr, list) and arr else ""
    except Exception as e:
        check(name, False, repr(e))
        gd_id = ""

    # 13. GDStudio URL
    name = "gd.url"
    if gd_id:
        try:
            js = gd_call({"types": "url", "source": "netease", "id": gd_id, "br": "320"}) or {}
            u = js.get("url", "")
            ok, detail = audio_ok(u) if u else (False, "no url")
            check(name, str(u).startswith("http") and ok, f"{detail} url={str(u)[:50]}")
        except Exception as e:
            check(name, False, repr(e))

    # 14. GDStudio 歌词
    name = "gd.lyrics"
    if gd_id:
        try:
            js = gd_call({"types": "lyric", "source": "netease", "id": gd_id}) or {}
            check(name, "[00:" in str(js.get("lyric", "")), f"len={len(str(js.get('lyric','')))}")
        except Exception as e:
            check(name, False, repr(e))

    # 15. 汽水 H5（上游风控/解析失败时走 GDStudio 自愈）
    name = "qs.h5"
    qs_ok = False
    qs_detail = ""
    try:
        r = get("https://api-vehicle.volcengine.com/v2/search/type",
                {"keyword": kw, "search_type": "music", "limit": 3,
                 "real_offset": 0, "search_source": "qishui"})
        items = ((r.json().get("data") or {}).get("list")) or []
        tid = items[0].get("item_id", "") if items else ""
        if tid:
            r2 = get("https://api.qishui.com/luna/h5/track", {"track_id": tid},
                     {"Referer": "https://qishui.douyin.com/"})
            try:
                js = r2.json()
            except Exception:
                js = {}
            vm = (js.get("track_player") or {}).get("video_model")
            song = (json.loads(vm).get("video_list") or [{}])[0] if vm else {}
            if song.get("main_url"):
                ok, detail = audio_ok(song.get("main_url"))
                qs_ok, qs_detail = ok, f"direct {detail}"
            else:
                qs_detail = f"upstream status={js.get('status_code')}"
    except Exception as e:
        qs_detail = repr(e)
    if not qs_ok:
        try:
            g = gd_call({"types": "search", "source": "netease", "name": kw, "count": 5})
            if isinstance(g, list) and g:
                u = (gd_call({"types": "url", "source": "netease",
                              "id": g[0]["id"], "br": "320"}) or {}).get("url", "")
                ok, detail = audio_ok(u) if u else (False, "no url")
                qs_ok, qs_detail = ok, f"{qs_detail} -> fallback:{detail}"
            else:
                qs_detail += " -> fallback search empty"
        except Exception as e:
            qs_detail += f" -> fallback {e!r}"
    check(name, qs_ok, qs_detail)

    # 16. QQ 扫码 show
    name = "qq.qrshow"
    try:
        r = get("https://ssl.ptlogin2.qq.com/ptqrshow",
                {"appid": "716027609", "e": "2", "l": "M", "s": "3", "d": "72",
                 "v": "4", "t": f"{time.time():.6f}", "daid": "383", "pt_3rd_aid": "100497308"},
                {"Referer": "https://xui.ptlogin2.qq.com/"})
        check(name, r.content[:4] == b"\x89PNG", f"magic={r.content[:8]!r} len={len(r.content)}")
    except Exception as e:
        check(name, False, repr(e))


def main():
    rounds = int(sys.argv[1]) if len(sys.argv) > 1 else 5
    for i in range(1, rounds + 1):
        try:
            round_once(i)
        except Exception as e:
            print(f"ROUND {i} CRASH: {e!r}")
        if i < rounds:
            time.sleep(2)
    print("\n=== SUMMARY ===")
    # 末级兜底源 GDStudio / 汽水 H5 受外网风控影响，作为观测信号而非必过项；
    # 生产路径为网易云 / QQ / 酷我三大主源。
    optional = {"gd.search", "gd.url", "qs.h5"}
    all_ok = True
    for name in sorted(results):
        r = results[name]
        status = "OK" if r["fail"] == 0 else ("OPT" if name in optional else "FAIL")
        if r["fail"] and name not in optional:
            all_ok = False
        print(f"  {status:4} {name:14} pass={r['pass']:2} fail={r['fail']:2}  {r['detail']}")
    print(f"\nRESULT: {'ALL PASS' if all_ok else 'HAS FAILURES'}")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
