# 1. Scan images and compare scanners

```sh
make build scan
```

Numbers in this guide are from 29 December 2026. Yours will differ, because
vulnerability databases change daily.

| Image | Trivy | Grype | Found by both |
|---|---:|---:|---:|
| vulnerable | 493 | 552 | 471 |
| hardened | 0 | 5 | 0 |

The app code is identical, so the whole difference comes from the base image and
dependencies.

## Things to try

**Look at the secret.** Trivy reports a private key in `/app/deploy_key.pem`. Add
`RUN rm /app/deploy_key.pem` to the end of `apps/vulnerable/Dockerfile`, then
rebuild and rescan. The scan no longer reports it, but the key is still in the
earlier layer. Extract `.cache/images/vulnerable.tar` to find it.

**Find out why scanners disagree.** The "Only here" column counts IDs that no
other scanner reported. Look one up in `reports/*/trivy.json` or
`reports/*/grype.json`. Common reasons are different advisory sources, different
handling of CVEs the distribution has not rated, and different matching rules.

**Use the gate.** A pass/fail check needs a rule that people can act on. This one
fails on high or critical vulnerabilities that have a fix, and on secrets:

```sh
make gate APP=hardened
make gate APP=vulnerable
```

**Scan anything.** `make scan-any IMAGE=<image>` works on any image you can pull.
These three show why a total on its own is misleading:

| Image | Trivy | Grype | What it shows |
|---|---:|---:|---|
| `public.ecr.aws/docker/library/python:3.9-slim-buster` | 75 | 201 | Debian 10 is end-of-life, so newer CVEs are often not tracked for it. A low count can mean "no longer checked". |
| `gcr.io/distroless/python3-debian13:nonroot` | 140 | 137 | More findings than Debian 10, but none of the high or critical ones have a fix yet. |
| `public.ecr.aws/docker/library/python:3.9.17-slim-bookworm` | 12,329 | 515 | Almost all of Trivy's findings are kernel CVEs matched to the `linux-libc-dev` headers. Containers use the host's kernel, so they do not apply. |

The last one is the vulnerable app's base image. Its Dockerfile removes that
package, because the resulting report was too large for Kubernetes to store.

**Rescan without rebuilding.** Syft writes an inventory (SBOM) of each image. You
can check it for new CVEs later without needing the image:

```sh
docker run --rm -v "$PWD/reports:/reports:ro" \
  anchore/grype:v0.124.0 sbom:/reports/vulnerable/sbom.cdx.json
```
