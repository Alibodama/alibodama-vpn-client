#!/usr/bin/env python3
"""Serves the finished Alam Windows executable as a browser download."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlparse

ROOT = Path(__file__).resolve().parent.parent / "release"
NAME = "Alam-2.0.0-Windows-x64.exe"
PAGE = """<!doctype html>
<html lang="fa" dir="rtl">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>دانلود آلام برای ویندوز</title>
  <style>
    *{box-sizing:border-box}body{margin:0;min-height:100vh;display:grid;place-items:center;padding:24px;
      font-family:Tahoma,Arial,sans-serif;background:radial-gradient(circle at 80% 0,#e9ddff,transparent 55%),#f5f2ed;color:#28242e}
    main{width:min(100%,500px);padding:34px 26px;background:#fffdfb;border:1px solid #e7e0d8;border-radius:30px;
      box-shadow:0 20px 60px #43304f18;text-align:center}h1{margin:0 0 8px;font-size:30px}p{color:#78707d;line-height:2}
    .icon{width:76px;height:76px;border-radius:24px;background:linear-gradient(135deg,#ffad66,#f27685 48%,#8668e8);
      margin:0 auto 20px;box-shadow:0 14px 32px #8668e83d}.button{display:block;margin:24px 0 14px;padding:18px 20px;
      border-radius:17px;background:#7157d9;color:#fff;text-decoration:none;font-weight:bold;font-size:19px}
    .button:hover{filter:brightness(1.07)}code{direction:ltr;display:block;color:#7157d9;word-break:break-all;margin-top:16px}
    small{display:block;color:#a39aa7;line-height:1.9;margin-top:16px}
  </style>
</head>
<body><main>
  <div class="icon" aria-hidden="true"></div>
  <h1>آلام برای ویندوز</h1>
  <p>رابط موبایل‌مانند، بدون هشدار به‌روزرسانی<br>نسخه ۲.۰.۰ · ویندوز ۱۰ و ۱۱ (x64)</p>
  <a class="button" href="/Alam-2.0.0-Windows-x64.exe" download>دانلود فایل EXE</a>
  <p>حجم فایل: ۲۲٫۴ مگابایت</p>
  <code>/Alam-2.0.0-Windows-x64.exe</code>
  <small>پس از دانلود، فایل را اجرا کنید. این نسخه portable است و به نصب نیازی ندارد؛
  اطلاعات شما در پوشه Alam در AppData ذخیره می‌شود.</small>
</main></body></html>""".encode("utf-8")


class Handler(BaseHTTPRequestHandler):
    server_version = "AlamDownload/2.0"

    def log_message(self, fmt, *args):
        print("%s - %s" % (self.address_string(), fmt % args), flush=True)

    def send_bytes(self, status, body, content_type, extra=None):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        if extra:
            for key, value in extra.items():
                self.send_header(key, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def do_HEAD(self):
        self.handle_request()

    def do_GET(self):
        self.handle_request()

    def handle_request(self):
        path = unquote(urlparse(self.path).path)
        if path in ("/", "/index.html"):
            self.send_bytes(200, PAGE, "text/html; charset=utf-8")
            return
        if path in ("/" + NAME, "/download", "/alam.exe"):
            exe = ROOT / NAME
            if not exe.is_file():
                self.send_bytes(404, b"EXE not found", "text/plain; charset=utf-8")
                return
            size = exe.stat().st_size
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", str(size))
            self.send_header("Content-Disposition", f'attachment; filename="{NAME}"')
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Accept-Ranges", "none")
            self.end_headers()
            if self.command != "HEAD":
                with exe.open("rb") as f:
                    while chunk := f.read(1024 * 1024):
                        self.wfile.write(chunk)
            return
        self.send_bytes(404, "Not found".encode(), "text/plain; charset=utf-8")


if __name__ == "__main__":
    server = ThreadingHTTPServer(("0.0.0.0", 8080), Handler)
    print(f"Alam download page: http://0.0.0.0:8080/ ({ROOT / NAME})", flush=True)
    server.serve_forever()