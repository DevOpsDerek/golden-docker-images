# Supply-chain guide

How these images are kept trustworthy, and what to do when something goes wrong.

## Who owns what

This is a personal project, maintained by [Derek Campbell](https://github.com/DevOpsDerek). He decides which versions are supported and approves exceptions.

## Versions

[images.json](../images.json) lists every supported Linux version and when its support ends. For Debian, that is the end of Long Term Support. For Ubuntu, it is the end of standard support, not paid support.

The build warns 90 days before a version expires and fails once it has.

## Exceptions

To keep an expired version, or publish with a known vulnerability, open an issue that records:

- which image, and why it is needed
- what reduces the risk in the meantime
- when the exception ends

## What is published

| Evidence | How to check it |
| --- | --- |
| Signature | `cosign verify`, as shown in the [README](../README.md#check-one-before-you-trust-it) |
| Build record: commit, workflow and run | `gh attestation verify`, also in the README |
| Contents list (SBOM, in SPDX format) | Attached to the image, and kept with each workflow run |
| The base image used | The `org.opencontainers.image.base.digest` label |

Signatures name the shared release workflow, so a valid one also means the image was tested and scanned. Images published before 23 December 2026 name this repository's own workflow instead.

Docker Hub copies are signed. The build record and SBOM are attached to the GitHub Container Registry copies only. Windows images are scanned, but not signed.

## Promotion

Promote and deploy the digest that passed your checks. Tags such as `trixie` or `3.25-2027-01` help people find an image, but they can be moved.

## When a base image is vulnerable

1. Run the **Build images** workflow. It pulls the newest base and applies updates.
2. If the scan passes, deploy the new digest.
3. If there is no fix yet, record an exception and check again when one ships.

The scan ignores vulnerabilities with no fix available, because a rebuild cannot remove them. Review those separately before using an image for something sensitive.
