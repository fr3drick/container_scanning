# Multi-stage build: pip and the shell stay in the builder stage.
#
# Chainguard's free images only publish "latest", so both stages are pinned by
# digest. Bump the two digests together so their Python versions match:
#   docker buildx imagetools inspect cgr.dev/chainguard/python:latest-dev
#   docker buildx imagetools inspect cgr.dev/chainguard/python:latest
FROM cgr.dev/chainguard/python:latest-dev@sha256:5e91a3834913ff4e251b9ed79c1a9bb80e8bfb85c1a931a7f6955c49bdbb704b AS builder

USER root
WORKDIR /build
COPY hardened/requirements.txt .
RUN python -m pip install --no-cache-dir --no-deps --target /build/deps -r requirements.txt

# Minimal runtime: no shell, no package manager, non-root by default.
FROM cgr.dev/chainguard/python:latest@sha256:5e04c143c732c2d329d4602ecda2a8939ec5f4928109e55e4f468fb45ec3fa5b

WORKDIR /app
COPY --from=builder /build/deps /app/deps
COPY app.py /app/app.py

ENV APP_NAME=hardened-app \
    PYTHONPATH=/app/deps \
    PYTHONDONTWRITEBYTECODE=1

USER 65532:65532
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=3s \
  CMD ["python", "-c", "import urllib.request as u; u.urlopen('http://127.0.0.1:8080/healthz', timeout=2)"]

ENTRYPOINT ["python", "-m", "gunicorn"]
CMD ["--bind", "0.0.0.0:8080", "--worker-tmp-dir", "/dev/shm", "--no-control-socket", "app:app"]
