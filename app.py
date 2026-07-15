import os
from flask import Flask
import redis

app = Flask(__name__)

REDIS_HOST = os.environ.get("REDIS_HOST", "localhost")
REDIS_PORT = int(os.environ.get("REDIS_PORT", 6379))


def get_redis():
    return redis.Redis(
        host=REDIS_HOST,
        port=REDIS_PORT,
        db=0,
        socket_connect_timeout=2,
    )


@app.route("/")
def home():
    try:
        r = get_redis()
        count = r.incr("hits")
        status = "connected"
    except redis.exceptions.ConnectionError:
        count = "N/A"
        status = "NOT connected"

    return f"""
    <html>
      <head><title>CCS3308 Docker App</title></head>
      <body style="font-family: sans-serif; text-align:center; margin-top: 80px;">
        <h1>Hello from the Web Container!</h1>
        <p>This page has been visited <strong>{count}</strong> times.</p>
        <p>Redis connection status: <strong>{status}</strong></p>
      </body>
    </html>
    """


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
