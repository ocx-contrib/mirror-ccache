# Stable smoke test — asserts the helper's startup contract (exit codes), never
# help/usage text. ccache starts a storage helper by exec'ing
# `ccache-storage-<scheme>` with its parameters in CRSH_* environment variables
# (https://github.com/ccache/ccache/blob/master/doc/remote_storage_helper_spec.md,
# "Storage helper startup"). The helper is a long-lived server on a Unix socket
# / Windows named pipe; Starlark has no socket client, so the IPC protocol
# itself cannot be driven from here. What CAN be driven headless and offline,
# and what this file asserts, is the whole startup-to-shutdown lifecycle:
#
#   1. Missing CRSH_IPC_ENDPOINT / CRSH_URL  → documented failure, exit 1.
#   2. Valid parameters + CRSH_IDLE_TIMEOUT=1 → the helper parses its
#      configuration, builds its storage client, binds the endpoint, arms the
#      idle timer, waits it out and exits 0. Exit 0 AFTER >= ~1 s proves it
#      really served (idled) rather than bailing out early; no network is
#      touched because the storage client connects lazily.
#   3. (POSIX) An endpoint that cannot be bound → non-zero: the spec requires
#      "exit immediately with an error code on failure" to listen, which also
#      shows the exit 0 in (2) depends on a successful bind.
EXE = "ccache-storage-oci-os.exe" if ocx.target_platform.os == ocx.os.Windows else "ccache-storage-oci-os"

# Unix socket path on POSIX (short, in scratch — sun_path is limited to ~104
# bytes); a bare pipe name on Windows (the helper prefixes `\\.\pipe\` itself).
ENDPOINT = "ocx-smoke-ccache-storage-oci-os" if ocx.target_platform.os == ocx.os.Windows else ocx.scratch_root + "/h.sock"

# oci-os insists on a usable OCI SDK configuration before it will bind anything:
# `newStorageClient` reads the api_key config file AND parses its private key
# eagerly (measured: a missing key file exits 1 with "can not read PrivateKey").
# Credentials are never used — nothing talks to the network until a cache
# request arrives, which this test never sends. The key below is a throwaway
# 1024-bit RSA key generated for this test only; it is NOT a secret and
# protects nothing (see the allowlist entry in /.gitleaks.toml).
OCI_KEY = """-----BEGIN RSA PRIVATE KEY-----
MIICWwIBAAKBgQDDCpxgcahp5NxjXCqUv1A5CMaBYFoiE0hX7vzxUIdYCaUuoXwj
4bH9jpVCt19XTJFA/eHZyCKarcZdXW2GJl0XGqaRcuC65MZTCkCbRdPNRnwD9jpk
svmQ4fFfAUsOUnVtSDQclKkxeF+q+aPKYtq7XJe1cT9ElV0uvaRwxkzt7wIDAQAB
AoGAGPgUyOwECXp5FGdKNDzBwmtzLkDtiQs66bb4vtP2X7jsYqndwKI2LSXByga7
t+tfdRiLf1v1wiOZD37UdKYYqJD7/Uqcu90qKV3T1fPYx7VCcrAi6sYJQGaNaF+W
rvJm1kdmrAV36hX6N8hfdb/5YCzAa7dGiztqEmy0Gggb/pECQQD5YDvCIiNEENrP
fNjCO9OKCYyM8Gy9lvruYzY4yfE4ZoEGFi4I+7+qqPmzAu1jrXYCwk/msdSRQ+tO
ZNnCuZibAkEAyDjmm0NOpRoVbiwO7VPimz6oZYR2vU1lkIR9NiJTUecdIc5AMVzI
dmCnjgz+8aftOhUXrrt+9+o30O70EhlDPQJAQTBy7rDV3zk4ufy8/Sl+hxsv7rf6
9SS+vAqbZgUEVeYV3G1340lMNWSuwakGPYRe0SHSmU/rbX3/ySJ7+ndh+QJAKJlp
IWiXhODyIYHrkPImjAY7jUI79YzBIHnNDfIN5RixDo7M83V17JMSxroZ5BSCBPoL
8FFyoICsyr/5W8YlnQJAMk5WeYR+Wctg9rXfx4Km7KUIdQB4b+XKolEWZO+Hik41
HWKWFPTjZ3ITH4JZD0L95o6UdHprTS1q6k3ZnxN7uQ==
-----END RSA PRIVATE KEY-----
"""
ocx.write_file("oci.key", OCI_KEY)
ocx.write_file(
    "oci.cfg",
    "[DEFAULT]\n" +
    "user=ocid1.user.oc1..smoke\n" +
    "fingerprint=00:11:22:33:44:55:66:77:88:99:aa:bb:cc:dd:ee:ff\n" +
    "tenancy=ocid1.tenancy.oc1..smoke\n" +
    "region=eu-frankfurt-1\n" +
    "key_file=" + ocx.scratch_root + "/oci.key\n",
)
ATTRS = {
    "CRSH_NUM_ATTR": "2",
    "CRSH_ATTR_KEY_0": "namespace",
    "CRSH_ATTR_VALUE_0": "smoke",
    "CRSH_ATTR_KEY_1": "config-file",
    "CRSH_ATTR_VALUE_1": ocx.scratch_root + "/oci.cfg",
}

# 1. Required environment missing -> exit 1 (usage goes to stderr; not asserted).
r_noenv = ocx.run(EXE)
expect.eq(r_noenv.exit_code, 1)

# 2. Full lifecycle: bind, idle, clean shutdown.
env = {
    "CRSH_IPC_ENDPOINT": ENDPOINT,
    "CRSH_URL": "oci-os://bucket",
    "CRSH_IDLE_TIMEOUT": "1",
}
env.update(ATTRS)
r_idle = ocx.run(EXE, env=env)
expect.ok(r_idle)
# The idle timer cannot fire before its 1 s deadline, so a faster exit means the
# helper never entered its serve loop.
expect.true(r_idle.duration_ms >= 900, msg="helper exited before its idle timeout")

# 3. Unbindable endpoint -> non-zero exit (POSIX only: the equivalent invalid
# Windows pipe name is not something this file can promise).
def check_bind_failure():
    if ocx.target_platform.os == ocx.os.Windows:
        return
    bad = dict(env)
    bad["CRSH_IPC_ENDPOINT"] = ocx.scratch_root + "/no-such-dir/h.sock"
    r_bad = ocx.run(EXE, env=bad)
    expect.ne(r_bad.exit_code, 0)

check_bind_failure()
