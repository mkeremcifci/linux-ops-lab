from http.server import BaseHTTPRequestHandler, HTTPServer
SERVICE_NAME = "new-user-portal"
SERVICE_VERSİON = "1.0.0"
class AppHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.send_header("Content-type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"status": "ok"}')
        elif self.path == "/":
            self.send_response(200)
            self.send_header("Content-type", "text/plain")
            self.end_headers()
            self.wfile.write(b"Hello from myapp!")
        elif self.path == "/info":
            self.send_response(200)
            self.send_header("Content-type", "application/json")
            self.end_headers()
            self.wfile.write(b'{"service_name": "new-user-portal", "service_version": "1.0.0"}')
        else:
            self.send_response(404)
            self.end_headers()
            self.wfile.write(b"Not Found")

if __name__ == "__main__":
    server = HTTPServer(("127.0.0.1", 8000), AppHandler)
    print("Starting app on 127.0.0.1:8000")
    server.serve_forever()
