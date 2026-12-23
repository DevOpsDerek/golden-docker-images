# ADR 0003: One pipeline, signed images, non-root by default

- Status: Accepted
- Date: 2026-12-22

## Context

- Each Linux family had its own copy of the same pipeline, scripts and tests, and each version its own near-identical Dockerfile. The version list was repeated in at least five places.
- Nothing noticed when a version went out of support. All four published Alpine versions, and Ubuntu 18.04 and 20.04, had passed the end of their standard support.
- Images ran as root unless the consumer changed it.
- Nothing proved that an image came from this repository.

## Decision

1. Keep versions and support dates in `images.json`, and fail the build when a date has passed.
2. Use one pipeline and one script for every Linux family.
3. Run as user 10001 by default.
4. Sign published images with cosign, using the pipeline's own short-lived identity, so there is no signing key to store or leak. Attach a build record and an SBOM.
5. Record the exact base image in a label rather than pinning it in Git. The monthly rebuild must pick up a patched base, and a pin would hold it back until someone updated it.

## Consequences

- **Breaking change:** a Dockerfile that installs packages must add `USER root` first.
- Old tags for retired versions remain in the registries, but they are no longer rebuilt or patched.
- Two builds of the same commit can differ, because the base may have moved. The base digest label shows how.
- An expired version blocks every publish until it is removed. That is intentional.

## Update, 2026-12-23

The build, test, scan and signing steps moved into a [shared release workflow](https://github.com/DevOpsDerek/workflows/blob/main/docs/catalog.md#release-a-container-image), because a second repository needed them. The decisions above still hold. Signatures now name that workflow, so anyone checking one must use the new command in the README.
