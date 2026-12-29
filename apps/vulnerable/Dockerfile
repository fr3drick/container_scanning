# DELIBERATELY VULNERABLE. For the scanning lab only; never expose it publicly.
#
# Planted problems:
#   - stale base image from 2023: Debian 12 without any later patches, and
#     Python 3.9, which is end-of-life
#   - outdated Python packages with known CVEs
#   - a private key left in an image layer
#   - runs as root, no HEALTHCHECK
FROM public.ecr.aws/docker/library/python:3.9.17-slim-bookworm@sha256:42a5da33675ec5a692e8cdbb09ffa4e39588c10dd9a96235e543c498484ee18e

# Kernel headers match almost 12,000 kernel CVEs that cannot affect a container
# (it uses the host's kernel). They drown out the real findings and make
# the in-cluster report too big for Kubernetes to store. See experiment 1.
RUN apt-get purge -y linux-libc-dev

WORKDIR /app

COPY vulnerable/requirements.txt .
RUN pip install -r requirements.txt

# Throwaway key generated at build time, so no key is ever committed to git.
# Deleting it in a later layer would not remove it from the image.
RUN openssl genrsa -out /app/deploy_key.pem 2048

COPY app.py .

ENV APP_NAME=vulnerable-app
EXPOSE 8080
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--worker-tmp-dir", "/dev/shm", "app:app"]
