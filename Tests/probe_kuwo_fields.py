import re
import requests

UA = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X)"
r = requests.get("https://search.kuwo.cn/r.s", params={
    "all": "周杰伦", "ft": "music", "rformat": "json", "encoding": "utf8",
    "pn": 0, "rn": 2}, headers={"User-Agent": UA, "Referer": "http://www.kuwo.cn/"}, timeout=15)
b = r.text.split("{'AARTIST'")[1]
for k in ["SONGNAME", "ARTIST", "web_albumpic_short", "albumpic", "web_album_short", "ALBUM", "web_artistpic_short"]:
    m = re.search(r"'" + k + r"':'((?:\\.|[^'])*)'", b)
    print(k, "=>", (m.group(1)[:160] if m else None))
print(b[:800])
