#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
下载 Godot 引擎压缩包到 tools/godot/。

为什么不用 curl：
Windows 自带的 curl 使用 Schannel 作为 TLS 后端，经由本地 HTTP 代理
（http_proxy/https_proxy 环境变量）传输大文件时连接会被中途掐断，
报错 `schannel: server closed abruptly (missing close_notify)`。
Python 自带 OpenSSL 的 TLS 实现，不依赖 Schannel，可以稳定走通。

用法：
    python tools/fetch_godot.py            # 下载默认版本
    python tools/fetch_godot.py --mono     # 下载 .NET/C# 版本
"""

import argparse
import os
import sys
import time
import urllib.request

VERSION = "4.7.2"

VARIANTS = {
    "standard": {
        "asset": f"Godot_v{VERSION}-stable_win64.exe.zip",
        "tag": f"{VERSION}-stable",
    },
    "mono": {
        "asset": f"Godot_v{VERSION}-stable_mono_win64.zip",
        "tag": f"{VERSION}-stable",
    },
}

BASE = "https://github.com/godotengine/godot-builds/releases/download"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(HERE, "godot")


def build_opener():
    """构造一个会走环境变量代理的 opener。"""
    proxy = os.environ.get("https_proxy") or os.environ.get("HTTPS_PROXY")
    handlers = []
    if proxy:
        handlers.append(urllib.request.ProxyHandler({"http": proxy, "https": proxy}))
        print(f"  代理: {proxy}")
    else:
        print("  代理: 未设置，直连")
    opener = urllib.request.build_opener(*handlers)
    opener.addheaders = [("User-Agent", "Mozilla/5.0")]
    return opener


def download(opener, url, dst, attempts=5):
    for attempt in range(1, attempts + 1):
        try:
            if os.path.exists(dst):
                os.remove(dst)
            req = urllib.request.Request(url)
            with opener.open(req, timeout=120) as resp:
                total = int(resp.headers.get("Content-Length") or 0)
                done = 0
                t0 = time.time()
                with open(dst, "wb") as f:
                    while True:
                        chunk = resp.read(512 * 1024)
                        if not chunk:
                            break
                        f.write(chunk)
                        done += len(chunk)
                        if total:
                            pct = done * 100 // total
                            speed = done / max(time.time() - t0, 0.001) / 1048576
                            sys.stdout.write(
                                f"\r  {done/1048576:7.1f} / {total/1048576:.1f} MB"
                                f"  {pct:3d}%  {speed:5.1f} MB/s"
                            )
                            sys.stdout.flush()
            print()
            return True
        except Exception as exc:  # noqa: BLE001 - 网络异常类型多，统一重试
            print(f"\n  第 {attempt} 次失败: {type(exc).__name__}: {exc}")
            if attempt == attempts:
                return False
            time.sleep(3)
    return False


def main():
    parser = argparse.ArgumentParser(description="下载 Godot 引擎压缩包")
    parser.add_argument("--mono", action="store_true", help="下载 .NET/C# 版本")
    args = parser.parse_args()

    variant = VARIANTS["mono" if args.mono else "standard"]
    url = f"{BASE}/{variant['tag']}/{variant['asset']}"
    dst = os.path.join(OUT_DIR, variant["asset"])

    os.makedirs(OUT_DIR, exist_ok=True)

    print(f"版本: {VERSION} ({'mono/C#' if args.mono else 'standard/GDScript'})")
    print(f"目标: {dst}")
    opener = build_opener()

    if not download(opener, url, dst):
        print("\n下载失败。")
        sys.exit(1)

    size = os.path.getsize(dst) / 1048576
    print(f"\n完成，文件大小 {size:.1f} MB")


if __name__ == "__main__":
    main()
