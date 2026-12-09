---
title: ccache-storage-oci-os
description: ccache remote storage helper for Oracle Cloud (OCI) Object Storage
keywords: ccache,compiler-cache,remote-storage,storage-helper,oci,oracle-cloud,object-storage,go
---

# ccache-storage-oci-os

A [ccache remote storage helper](https://ccache.dev/storage-helpers.html) that
lets ccache keep its cache in an Oracle Cloud Infrastructure (OCI) Object
Storage bucket. It is written in Go on top of the official OCI Go SDK and
maintained by the ccache project.

## What's included

- **ccache-storage-oci-os** — the helper executable, used by ccache and not meant to be run by hand.

## Using it with ccache

Storage helpers need **ccache 4.13 or newer** (4.13, released 2026-03-05, is
the release that added remote storage helpers — ccache's `doc/news.adoc`).

ccache starts the helper on demand, as a long-lived local process shared by
every ccache invocation using the same storage settings, and stops it again
after a period of inactivity (`idle-timeout`, default 10 minutes). For a URL
with scheme `<scheme>` ccache looks for a program called
`ccache-storage-<scheme>` in these places, in priority order (ccache manual,
"Storage helper process"):

1. the location given by the `helper` property of the `remote_storage` entry,
2. a ccache `libexec_dirs` directory,
3. next to the ccache executable,
4. in `$PATH`.

If no helper is running and none can be found, the storage backend is marked as
failed and ccache carries on without it.

The URL has the form `oci-os://<bucket>[/<prefix>]` and the `@namespace`
attribute (your tenancy's Object Storage namespace) is required:

```
remote_storage = oci-os://my-bucket/ccache @namespace=axaz1abcdefg
```

or as an environment variable,
`CCACHE_REMOTE_STORAGE="oci-os://my-bucket/ccache @namespace=axaz1abcdefg"`.

### Attributes

- `@namespace` (required): Object Storage namespace of the tenancy that owns the
  bucket.
- `@region`: OCI region identifier, e.g. `eu-frankfurt-1`. Defaults to the one
  implied by the authentication mechanism.
- `@auth-type`: `api_key` (default), `instance_principal`, `resource_principal`
  or `oke_workload_identity`.
- `@config-file`: OCI config file, only for `api_key`. Defaults to
  `$OCI_CONFIG_FILE`, else `~/.oci/config`.
- `@profile`: profile in that config file, only for `api_key`. Defaults to
  `DEFAULT`.

With `api_key` the helper reads and parses the config file and its private key
when it starts, so a missing or malformed one makes the helper exit immediately
and ccache marks the backend as failed.

## Links

- [ccache storage helpers](https://ccache.dev/storage-helpers.html)
- [ccache manual: remote storage backends](https://ccache.dev/manual/latest.html#_remote_storage_backends)
- [ccache-storage-oci-os on GitHub](https://github.com/ccache/ccache-storage-oci-os)

## License & source

The helper redistributed here is licensed **MIT** (Copyright (c) 2026 Gregor
Jasny). The Go dependencies compiled into it (including the OCI Go SDK) carry
their own licenses, listed in the `THIRD_PARTY_LICENSES.txt` that ships next to
the executable. Source for version `X.Y.Z` is the upstream tag
<https://github.com/ccache/ccache-storage-oci-os/releases/tag/vX.Y.Z>. The OCX
mirror pipeline files are Apache-2.0. See `NOTICE.md` for details.
