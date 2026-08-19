---
name: internal-artifacts-publishing
description: >-
  Procedure for publishing and hosting internal HTML reports, review surfaces, and interactive artifacts on Converge's private internal distribution (https://internal-artifacts.helixbi.io).
  Use whenever the captain asks to publish, share, or host an internal artifact, report, or review page without third-party exposure.
user-invocable: true
metadata:
  internal: true
---

# Internal Artifacts Publishing

This skill owns the procedure for hosting and sharing internal review artifacts, HTML explainer pages, ERDs, and short-lived reports on Converge's private internal distribution.

## Target URL & Infrastructure

* **Host:** `https://internal-artifacts.helixbi.io/<path>`
* **S3 Bucket:** `s3://converge-internal-artifacts/<path>`
* **Security & Privacy Invariants:**
  * All responses automatically carry `X-Robots-Tag: noindex, nofollow, noarchive, nosnippet, noimageindex`.
  * CloudFront Function native `/robots.txt` disallows all web crawlers.
  * Zero public S3 website endpoints (Origin Access Control only).
  * No third-party SaaS hosting or external exposure.

## Publishing Commands

Use `bin/fm-publish-artifact.sh` from the Firstmate root:

```bash
# Basic publish
bin/fm-publish-artifact.sh <local-file-path> [destination-path]

# Examples:
bin/fm-publish-artifact.sh data/annex-zip-pricing-architecture/stakeholder-summary.html annex/zip-pricing-summary.html
bin/fm-publish-artifact.sh data/annex-zip-pricing-architecture/erd.html annex/zip-pricing-erd.html
```

## Supported File Types & MIME Mapping
* `.html`, `.htm`, `.aspx` &rarr; `text/html; charset=utf-8`
* `.pdf` &rarr; `application/pdf`
* `.png` &rarr; `image/png`
* `.svg` &rarr; `image/svg+xml`
* `.json` &rarr; `application/json; charset=utf-8`

## Output to the Captain
Always provide the complete `https://internal-artifacts.helixbi.io/...` URL on its own line when reporting the published artifact.
