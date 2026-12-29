"""Check a real Chrome session through the Grid hub, without external sites."""
import json
import time
from urllib.error import URLError
from urllib.request import Request, urlopen


def request(path, body=None, method=None):
    data = None if body is None else json.dumps(body).encode()
    req = Request("http://127.0.0.1:4444" + path, data=data, method=method,
                  headers={"Content-Type": "application/json"})
    with urlopen(req, timeout=60) as response:
        return json.load(response)["value"]


for _ in range(60):
    try:
        if request("/status")["ready"]:
            break
    except URLError:
        pass
    time.sleep(2)
else:
    raise SystemExit("Grid did not register a ready browser node")

session = request("/session", {"capabilities": {"alwaysMatch": {
    "browserName": "chrome", "goog:chromeOptions": {"args": ["--headless=new"]}
}}})
path = "/session/" + session["sessionId"]
try:
    request(path + "/url", {"url": "data:text/html,<title>Grid%20OK</title>"})
    title = request(path + "/title")
    if title != "Grid OK":
        raise SystemExit(f"Unexpected browser title: {title!r}")
    print("Chrome loaded the test page through Selenium Grid")
finally:
    request(path, method="DELETE")
