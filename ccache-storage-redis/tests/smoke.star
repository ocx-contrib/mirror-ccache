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
EXE = "ccache-storage-redis.exe" if ocx.target_platform.os == ocx.os.Windows else "ccache-storage-redis"

# Unix socket path on POSIX (short, in scratch — sun_path is limited to ~104
# bytes); a bare pipe name on Windows (the helper prefixes `\\.\pipe\` itself).
ENDPOINT = "ocx-smoke-ccache-storage-redis" if ocx.target_platform.os == ocx.os.Windows else ocx.scratch_root + "/h.sock"

ATTRS = {}

# 1. Required environment missing -> exit 1 (usage goes to stderr; not asserted).
r_noenv = ocx.run(EXE)
expect.eq(r_noenv.exit_code, 1)

# 2. Full lifecycle: bind, idle, clean shutdown.
env = {
    "CRSH_IPC_ENDPOINT": ENDPOINT,
    "CRSH_URL": "redis://127.0.0.1:1",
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
