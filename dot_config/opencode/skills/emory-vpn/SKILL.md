---
name: emory-vpn
description: Connect to the Emory VPN (F5, via openconnect and vpn-slice) when the user provides a connection cookie. Use whenever the user says "connect to the vpn", "emory vpn", "vpn cookie", or pastes an F5 session cookie such as `MRHSession=...`, even if they don't explicitly ask to connect.
---

# Emory VPN connect

The user connects with `openconnect` and an F5 session cookie they obtain
themselves (in a browser). A passwordless `sudoers` rule already allows this
exact command, so no password is needed:

```
sudo openconnect --protocol=f5 --server=vpn.emory.edu --cookie-on-stdin -s 'vpn-slice 170.140.183.110'
```

Do not change any argument. The `sudoers` rule matches the command line
exactly, and any difference makes `sudo` ask for a password.

## Steps

1. If the user did not provide a cookie, ask for it and stop. Do not guess.
2. Check whether a tunnel is already up: `pgrep -x openconnect`. If one is
   running, tell the user and ask before starting another.
3. Start the connection **fully detached** from the harness with `setsid -f`.
   `openconnect` stays in the foreground for the whole session, and a process
   started with the shell tool's `background: true` stays tied to the harness
   and can be killed with it. `setsid -f` forks into a new session, so the VPN
   survives the shell being killed or OpenCode exiting. Do not use
   `openconnect --background`: the extra flag breaks the pinned `sudoers` rule.
   Run it as a normal foreground shell call (`setsid -f` returns immediately).
   Pass the cookie through a quoted heredoc so that special characters in the
   cookie cannot be interpreted by the shell. Use `sudo -n` so it fails
   immediately instead of hanging on a password prompt:

   ```sh
   setsid -f sudo -n /usr/sbin/openconnect --protocol=f5 --server=vpn.emory.edu --cookie-on-stdin -s 'vpn-slice 170.140.183.110' >/tmp/emory-vpn.log 2>&1 <<'COOKIE_EOF'
   <cookie here>
   COOKIE_EOF
   ```

4. Verify after a few seconds: `sleep 8; tail -n 20 /tmp/emory-vpn.log; pgrep -x openconnect`.
   Success looks like a "Connected as ..." or "Established DTLS/ESP" line
   plus a running process. Report success or the error lines plainly.

## Handling the cookie

The cookie is a live credential. Do not repeat it in your replies, write it
to any file, or include it in summaries. Only the log is written to disk, and
it does not contain the cookie.

## Common failures

- `sudo: a password is required`: the command no longer matches the
  `sudoers` rule (see `/etc/sudoers.d/openconnect`). Tell the user. Do not
  work around it.
- Authentication or cookie errors: the cookie is expired or was already used.
  Ask for a fresh one.
- `vpn-slice` not found: check `sudo -n which vpn-slice`.

## Disconnecting

Because the tunnel is detached, it keeps running until stopped explicitly. Use
`sudo -n /usr/bin/pkill -x openconnect`. If `sudo` asks for a password, the
`NOPASSWD` rule for that exact command is missing from
`/etc/sudoers.d/openconnect`. Tell the user to add it:
`adrien ALL=(root) NOPASSWD: /usr/bin/pkill -x openconnect`.
