"""Serve a single-threaded Godot Web preview on loopback only."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import mimetypes
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from threading import Thread
import time
from urllib.parse import urlsplit

from editor_mcp import ROOT, binary

RELOAD = b"""<script>
setInterval(async () => {
    try {
        const response = await fetch('/revision', {cache: 'no-store'});
        if (response.ok && await response.text() !== 'REVISION') location.reload();
    } catch {}
}, 1500);
</script>"""


def snapshot():
    paths = [ROOT / 'project.godot', ROOT / 'export_presets.cfg']
    for folder in ('main', 'game', 'simulation', 'persistence'):
        paths.extend((ROOT / folder).rglob('*'))
    return sorted((str(p), p.stat().st_mtime_ns) for p in paths if p.is_file())


def export():
    with TemporaryDirectory() as folder:
        target = Path(folder) / 'index.html'
        subprocess.run([binary('godot'), '--headless', '--path', str(ROOT),
                        '--export-release', 'Web', str(target)], check=True)
        files = {'/' + p.name: p.read_bytes() for p in target.parent.glob('index.*')}
    revision = str(time.time_ns()).encode()
    files['/revision'] = revision
    files['/index.html'] = files['/index.html'].replace(
        b'</body>', RELOAD.replace(b'REVISION', revision) + b'</body>')
    return files


class Preview(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlsplit(self.path).path
        data = self.server.files.get('/index.html' if path == '/' else path)
        if data is None:
            self.send_error(404)
            return
        mime = mimetypes.guess_type(path)[0] or 'text/plain'
        if path == '/':
            mime = 'text/html'
        elif path.endswith('.wasm'):
            mime = 'application/wasm'
        self.send_response(200)
        self.send_header('Content-Type', mime)
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        if self.command != 'HEAD':
            self.wfile.write(data)

    do_HEAD = do_GET

    def log_request(self, *args):
        if self.path != '/revision':
            super().log_request(*args)


def main():
    with ThreadingHTTPServer(('127.0.0.1', 8080), Preview) as server:
        previous = snapshot()
        server.files = export()
        Thread(target=server.serve_forever, daemon=True).start()
        print('Little Genesis · http://localhost:8080/ · Ctrl+C para salir', flush=True)
        try:
            while True:
                time.sleep(1)
                try:
                    current = snapshot()
                    if current != previous:
                        previous = current
                        server.files = export()
                        print('Vista actualizada', flush=True)
                except (OSError, subprocess.CalledProcessError) as error:
                    print('Se conserva la versión anterior:', error, flush=True)
        except KeyboardInterrupt:
            server.shutdown()


if __name__ == '__main__':
    main()
