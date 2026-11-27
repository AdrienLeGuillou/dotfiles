---
name: Claude Auto-Resume
description: Create or remove a per-session automation that detects when the current OpenCode session is blocked by Claude's 5-hour usage limit (or any provider rate limit) and automatically resumes it once the provider answers again. Use when the user asks to "enable auto-resume", "turn on the auto-resume automation", "set up auto-resume for this session", or to disable/remove it, in any session on this machine.
---

## What this does

Creates an hourly automation, scoped to the session it's enabled in, that:

1. Reads that session's status (`GET /api/session/{id}`).
2. If `status.type !== "retry"` (not currently rate-limited), does nothing.
3. If it is `"retry"` (limited), pings the provider with the session's current model via `POST /api/experimental/generate/text`.
4. If the ping succeeds, posts a "continue" prompt to the session via `POST /api/session/{id}/prompt`, resuming it.
5. If the ping still fails, does nothing — the next hourly run checks again.

## Enable for the current session

1. Get the current session ID from the `OPENCODE_SESSION_ID` environment variable (shell tool).
2. Get the server URL and auth password:
   ```sh
   opencode service status
   cat ~/.local/state/opencode/service.json   # has "password" and "url"
   ```
3. Check for an existing automation for this session first (list automations, look for name `claude-auto-resume-<sessionID>`). If one exists, delete it before creating a new one (avoids duplicates when re-enabling).
4. Create the automation with `tools.automation.create` (trigger `{ type: "every", every: "1 hour" }` unless the user asks for a different interval), using this code template with `{{SERVER}}`, `{{PASSWORD}}`, and `{{SESSION_ID}}` substituted literally:

   ```js
   const SERVER = "{{SERVER}}";
   const PASSWORD = "{{PASSWORD}}";
   const SESSION_ID = "{{SESSION_ID}}";
   const headers = { Authorization: "Basic " + btoa("opencode:" + PASSWORD), "Content-Type": "application/json" };

   const sessionRes = await fetch(SERVER + "/api/session/" + SESSION_ID, { headers });
   if (!sessionRes.ok) {
     return { state: { lastCheck: now, error: "session fetch failed: " + sessionRes.status } };
   }
   const session = (await sessionRes.json()).data;
   const status = session.status;

   if (!status || status.type !== "retry") {
     return { state: { lastCheck: now, limited: false } };
   }

   const pingRes = await fetch(SERVER + "/api/experimental/generate/text", {
     method: "POST",
     headers,
     body: JSON.stringify({ prompt: "ping", model: session.model }),
   });

   if (!pingRes.ok) {
     return { state: { lastCheck: now, limited: true, providerUp: false } };
   }

   await fetch(SERVER + "/api/session/" + SESSION_ID + "/prompt", {
     method: "POST",
     headers,
     body: JSON.stringify({ text: "The usage window should have reset now. Continue the task you were working on before you were stopped." }),
   });

   return { state: { lastCheck: now, limited: true, providerUp: true, resumed: true } };
   ```

   Name the automation `claude-auto-resume-<sessionID>` so it's identifiable and so each session gets its own.

5. Confirm to the user with the automation ID and the chosen interval. Mention that it is tied to this server's current port and password — if the background service restarts on a different port, the automation needs to be recreated.

## Disable for the current session

1. Get the current session ID the same way.
2. List automations, find `claude-auto-resume-<sessionID>`, and delete it with `tools.automation.delete`.
3. Confirm removal to the user. If none is found, say so instead of silently doing nothing.

## Notes

- This embeds the local service's Basic-auth password into the automation's stored code, because the automation's sandboxed runtime has no filesystem access to read it at trigger time. This is the same password already stored in plaintext in the user's own `service.json`, so it is not a new exposure, but don't print it in chat beyond what's needed to build the call.
- Default resume interval is 1 hour; use a shorter one (e.g. `"15 minutes"`) only if the user asks for a tighter resume window.
</content>
