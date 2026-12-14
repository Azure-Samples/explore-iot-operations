---
title: Add SSE-triggered HTTP POST management action sample
description: Proposed pull request for the standalone Azure IoT Operations SSE and HTTP sample.
---

## Purpose

<!-- Describe the intention of the changes being proposed. What problem does it solve or functionality does it add? -->

Add a standalone sample that uses an SSE clock and built-in Filter/Map graph to
trigger a native HTTP POST every ten seconds with 210 synthetic field identifiers.

* Provide self-contained Kubernetes resources for the clock, local echo endpoint,
  MQTT-only relay, and correlated-response verifier.
* Provision native HTTP/SSE devices, assets, management action, dedicated dataflow
  profile, and graph through Bicep without changing shared connector templates.
* Document deployment, broker permissions, verification, limitations, and scoped
  cleanup, and link the sample from the repository README.
* Add seven local tests that exercise the Python embedded in the manifest.

## Does this introduce a breaking change?

<!-- Mark one with an "x". -->

```text
[ ] Yes
[x] No
```

## Pull Request Type

What kind of change does this Pull Request introduce?

<!-- Please check the one that applies to this PR using "x". -->

```text
[ ] Bugfix
[x] Feature
[ ] Code style update (formatting, local variables)
[ ] Refactoring (no functional changes, no api changes)
[ ] Documentation content changes
[ ] Other... Please describe:
```

## How to Test

* Get the code

```bash
git clone https://github.com/Azure-Samples/explore-iot-operations.git
cd explore-iot-operations
gh pr checkout samples/sse-http-post
cd samples/sse-http-post
uv sync
```

* Test the code

<!-- Add steps to run the tests suite and/or manually test -->

```bash
uv run pytest -q
uv run ruff check test_sample.py
az bicep build --file main.bicep --stdout > /dev/null
```

Local Bicep compilation and staged whitespace checks passed. Optional local
Pytest and Ruff checks remain unverified: the local environment lacks the
development dependencies, and installation failed because package downloads
could not connect.

For live verification, follow the sample README against a disposable AIO instance
with compatible native HTTP/SSE connector templates. The embedded verifier must
observe three distinct correlated successful replies. No Azure deployment,
Kubernetes deployment, or live end-to-end verification was performed for this PR.

## What to Check

Verify that the following are valid

* [ ] The native HTTP connector, not the MQTT relay, performs the POST.
* [ ] The verifier accepts three distinct replies with the expected field IDs,
  event-time boundary, echoed body, content type, and byte hash.
* [ ] Deployment and cleanup affect only sample-owned resources.

## Other Information

<!-- Add any other helpful information that may be needed here. -->

The sample uses synthetic data and an in-cluster echo endpoint. It requires broker
TLS/SAT permissions and native HTTP management-action support; it does not install
or upgrade shared connector templates. The relay permits one outstanding request
and pauses after a reply timeout. Delivery is not exactly-once.

Hosted security analysis and human review have not run. Broad repository checks
were not run, and no existing sample implementation was changed.
