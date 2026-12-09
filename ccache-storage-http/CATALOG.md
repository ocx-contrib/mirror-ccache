---
title: ccache-storage-http
description: ccache remote storage helper for HTTP and HTTPS cache servers
keywords: ccache,compiler-cache,remote-storage,storage-helper,http,https,go
---

# ccache-storage-http

A [ccache remote storage helper](https://ccache.dev/storage-helpers.html) that
lets ccache use an HTTP or HTTPS server as a shared remote cache. It is the Go implementation maintained by
the ccache project and speaks ccache's helper IPC protocol on one side and
HTTP(S) to the cache server on the other.

## What's included

- **ccache-storage-http** — the helper executable, used by ccache and not meant to be run by hand.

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

Configure it through ccache's `remote_storage` option:

```
remote_storage = http://cache.example.com
```

or as an environment variable, `CCACHE_REMOTE_STORAGE="http://cache.example.com"`.

### HTTPS

The helper is installed as `ccache-storage-http`, and ccache derives the helper
name from the URL scheme, so a bare `https://` URL makes ccache look for
`ccache-storage-https`. Upstream's instruction is to copy or symlink the
executable under that name next to it. ccache's `helper` property is an
alternative that needs no second file: ccache uses the named helper whatever
the URL scheme is (`ccache-storage-<scheme>` is only the default when `helper`
is unset; ccache `src/ccache/storage/storage.cpp`, present since 4.13):

```
remote_storage = https://cache.example.com helper=ccache-storage-http
```

### Attributes

Custom attributes follow the URL as `@key=value`. The helper recognises
`@bearer-token`, `@bearer-token-env`, `@bearer-token-file`, `@password-env`,
`@password-file`, `@use-netrc`, `@netrc-file`, `@header`, `@layout`
(`subdirs` (default), `flat` or `bazel`) and `@connection-pool-size`. Credentials
in the URL (`https://user@host`) combine with `@password-env` / `@password-file`.
Unknown attributes only produce a warning. See upstream's README for details.

## Links

- [ccache storage helpers](https://ccache.dev/storage-helpers.html)
- [ccache manual: remote storage backends](https://ccache.dev/manual/latest.html#_remote_storage_backends)
- [ccache-storage-http-go on GitHub](https://github.com/ccache/ccache-storage-http-go)

## License & source

The helper redistributed here is licensed **MIT** (Copyright (c) 2026 Joel
Rosdahl). The Go dependencies compiled into it carry their own licenses, listed
in the `THIRD_PARTY_LICENSES.txt` that ships next to the executable. Source for
version `X.Y.Z` is the upstream tag
<https://github.com/ccache/ccache-storage-http-go/releases/tag/vX.Y.Z>. The OCX
mirror pipeline files are Apache-2.0. See `NOTICE.md` for details.
