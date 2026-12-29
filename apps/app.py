"""Tiny web app shared by both images.

The code is identical in the vulnerable and hardened images. Only the base
image, dependencies and Dockerfile differ, so any difference in scan results
comes from packaging rather than application code.
"""

import os

from flask import Flask, jsonify

app = Flask(__name__)


@app.route("/")
def index():
    return jsonify(app=os.environ.get("APP_NAME", "scanlab"), uid=os.getuid())


@app.route("/healthz")
def healthz():
    return "ok"
