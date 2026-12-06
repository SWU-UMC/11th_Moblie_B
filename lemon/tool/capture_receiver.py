"""9주차 캡처 시나리오(integration_test/week9_capture_test.dart)의 수신 서버입니다.

웹에서 실행한 Flutter 앱은 파일을 직접 쓸 수 없으므로, 캡처한 PNG·프레임·로그를
이 서버로 보내 PC에 저장합니다. Python 표준 라이브러리만 씁니다.

    python tool/capture_receiver.py [저장 폴더]   # 기본: build/week9_capture

- GET  /                               → 200 (시나리오 시작 전 연결 확인)
- POST /shot?name=NAME                 → NAME.png
- POST /frame?clip=CLIP&file=FILE      → frames/CLIP/FILE
- POST /log                            → api_log.txt

브라우저(Chrome)에서 보내는 application/octet-stream 요청이므로 OPTIONS preflight에
CORS Header를 돌려줍니다. 127.0.0.1에서만 받습니다.
"""

import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

HOST, PORT = "127.0.0.1", 8765
OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else "build/week9_capture")


def _safe(name: str) -> str:
    """경로 구분자·상위 폴더 이동을 막은 파일 이름입니다."""
    name = os.path.basename(name.replace("\\", "/"))
    if not name or name in (".", ".."):
        raise ValueError("잘못된 이름")
    return name


class Handler(BaseHTTPRequestHandler):
    def _cors(self) -> None:
        self.send_header("Access-Control-Allow-Origin", self.headers.get("Origin") or "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def _reply(self, code: int, text: str = "ok") -> None:
        body = text.encode("utf-8")
        self.send_response(code)
        self._cors()
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        self._cors()
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        self._reply(200)

    def do_POST(self) -> None:  # noqa: N802
        url = urlparse(self.path)
        query = {k: v[0] for k, v in parse_qs(url.query).items()}
        data = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        try:
            if url.path == "/shot":
                path = os.path.join(OUT, _safe(query["name"]) + ".png")
            elif url.path == "/frame":
                path = os.path.join(
                    OUT, "frames", _safe(query["clip"]), _safe(query["file"])
                )
            elif url.path == "/log":
                path = os.path.join(OUT, "api_log.txt")
            else:
                self._reply(404, "unknown path")
                return
        except (KeyError, ValueError) as error:
            self._reply(400, f"bad query: {error}")
            return
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as file:
            file.write(data)
        self._reply(200)

    def log_message(self, format: str, *args) -> None:  # noqa: A002
        # 프레임마다 로그가 쌓이지 않게 저장 경로만 간단히 남깁니다.
        if self.command == "POST":
            sys.stderr.write(f"{self.command} {self.path}\n")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    print(f"캡처 수신 서버: http://{HOST}:{PORT} → {OUT}")
    ThreadingHTTPServer((HOST, PORT), Handler).serve_forever()
