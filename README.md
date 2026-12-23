# Golden Docker images

[![Build images](https://github.com/DevOpsDerek/golden-docker-images/actions/workflows/build-images.yml/badge.svg)](https://github.com/DevOpsDerek/golden-docker-images/actions/workflows/build-images.yml)
[![Lint](https://github.com/DevOpsDerek/golden-docker-images/actions/workflows/lint.yml/badge.svg)](https://github.com/DevOpsDerek/golden-docker-images/actions/workflows/lint.yml)

Small, patched base images that run as a normal user, for teams that want one trusted starting point. Every image is tested, scanned and signed, and the build fails if a version goes out of support.

## Images

| Image | Versions | Upstream base |
| --- | --- | --- |
| `alpine-golden` | 3.23, 3.24, 3.25 | Docker official |
| `ubuntu-golden` | 22.04, 24.04, 26.04 | Docker official |
| `debian-golden` | bookworm, trixie | Docker official (slim) |
| `rocky-golden` | 8, 9, 10 | Rocky Linux project |

[images.json](images.json) is the only place versions are listed, with the date each one's support ends. Windows Server Core images are built [on demand](windows-golden-images/README.md).

## Use one

Images are at `ghcr.io/devopsderek/<image>:<version>`. They run as user 10001 by default, so switch to root only to install packages:

```dockerfile
FROM ghcr.io/devopsderek/debian-golden:trixie
USER root
RUN apt-get update && apt-get install -y --no-install-recommends python3 && rm -rf /var/lib/apt/lists/*
USER 10001
COPY --chown=10001 . .
CMD ["python3", "app.py"]
```

Deploy by digest (`@sha256:...`), because a tag can point to a different image tomorrow.

## Check one before you trust it

```bash
image=ghcr.io/devopsderek/alpine-golden:3.25

# Did it pass the shared release workflow, for this repository, from main?
cosign verify "$image" \
  --certificate-identity-regexp '^https://github\.com/DevOpsDerek/workflows/\.github/workflows/container-release\.yml@' \
  --certificate-github-workflow-repository DevOpsDerek/golden-docker-images \
  --certificate-github-workflow-ref refs/heads/main \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com

# Which commit and workflow run built it?
gh attestation verify "oci://$image" --repo DevOpsDerek/golden-docker-images \
  --signer-workflow DevOpsDerek/workflows/.github/workflows/container-release.yml
```

## What happens on every build

1. **Support check:** fail if any version is past its end date, and warn 90 days before.
2. **Build:** from the newest patched base, recording exactly which base was used in a label.
3. **Test:** refuse an image that runs as root, then start it with no root, no Linux capabilities and a read-only file system, then make a trusted HTTPS request.
4. **Scan:** fail on any critical or high vulnerability that has a fix.
5. **Publish** (from `main` only): push, sign, check the signature, and attach the build record and contents list (SBOM).

Steps 2 to 5 run in a [shared workflow](https://github.com/DevOpsDerek/workflows/blob/main/docs/catalog.md#release-a-container-image), so my other repositories release images the same way.

Images are rebuilt on the first of each month to pick up security updates. Those builds also get a dated tag, such as `3.25-2027-01`.

## Work on it

You need Docker and `jq`.

```bash
make                                       # build and test everything
make image FAMILY=alpine VERSION=3.25      # just one
make lint                                  # needs pre-commit
```

To add or retire a version, edit `images.json`. Nothing else needs to change.

## Decisions

- [Deploy by digest, not tag](docs/adr/0001-immutable-image-identities.md)
- [Build Windows images on demand](docs/adr/0002-on-demand-windows-images.md)
- [One pipeline, signed images, non-root by default](docs/adr/0003-one-signed-pipeline.md)
- [Supply-chain guide](docs/supply-chain-golden-path.md): exceptions and what to do about a vulnerable base

## Licence

[MIT](LICENSE). The upstream distributions keep their own licences.
