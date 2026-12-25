# D102 — Why does the vision tool fail? (A-277, 2026-12-25, ~13:30–13:55 PST)

Read-only throughout: no config edit, no server change, no restart, no download,
no key or token printed. Per A-277 §2 the fix belongs to the owner's ~15:15 remote session.

## The one line for the owner

**The address is the problem, not smarty's mmproj.** The vision tool talks to the
configured MAIN endpoint — `custom:laptop`, `http://192.168.3.133:8080/v1` (luthic) —
and that machine is unreachable (no ping reply; TCP fails "No route to host" after the
3 s ARP timeout). The smarty server (`192.168.3.142:8080`) is UP, has its mmproj loaded
and reports `vision: true`. Chat only works because its fallback chain reaches .142;
vision has no path to .142, so it dies with "Connection error". There is **no file to
add** — the fix is on the address side: bring luthic (.133) back up, or point Hermes's
main endpoint at `http://192.168.3.142:8080/v1` (smarty).

## 1. Which address/model does vision use, and which does chat use?

From `~/.hermes/config.yaml` (default profile; secrets not printed):

- `model`: provider `custom:laptop`, model `qwen4-35b-a3b`,
  base_url `http://192.168.3.133:8080/v1`.
- `fallback_providers`: `custom:smarty` (`http://192.168.3.142:8080/v1`) FIRST, then
  `custom:laptop` again.
- There is **no vision-specific provider section** — vision auto-detects.

**Vision tool** (agent.log 13:31:57): `Vision auto-detect: using main provider custom
(qwen4-35b-a3b)`. Because the chat fallback had already moved the session's provider to
the generic `custom` state, the auxiliary client resolved bare `custom` through
`_resolve_custom_runtime()` → the config's main endpoint → **`http://192.168.3.133:8080/v1`**.
Vision's effective address is therefore .133 — the dead one.

**Chat**: same configured main (.133). At session start (13:30:19 / 13:30:24) two tries
failed with `httpx.ConnectError: [Errno 113] No route to host`, then
`Fallback activated: qwen4-35b-a3b → qwen4-35b-a3b (custom:smarty)` — chat is effectively
served by **`http://192.168.3.142:8080/v1`** right now.

**Same or different:** same configured main; different effective endpoints in practice —
chat survives on .142 via its fallback list, vision does not (see §2).

**Timing corroboration:** each vision attempt took ~3.1 s — exactly the ARP timeout a
dead LAN host produces (curl to .133 fails "No route to host" after 3053 ms). Had vision
been trying .142, which was up at the time (chat was streaming on it), the TCP connection
would have completed.

**Red herring, ruled out:** the log warns `named custom provider 'laptop'/'smarty' has no
resolvable api_key — request will be sent with placeholder no-key-required`. Harmless
here: neither local server requires auth (chat on .142 works with the same placeholder).

## 2. Exact error text and HTTP status from one small test picture

Picture: `docs/photos/v0.1.1-languages.png` (201.9 KB → 269.3 KB base64; conversion fine —
the request never left the machine).

- Tool result: `Error analyzing image: Connection error.`
- Underlying (agent.log 13:32:03): `openai.APIConnectionError: Connection error.` ←
  `httpx.ConnectError: All connection attempts failed` (the async httpx/httpcore path
  drops the errno; the sync chat path to the same host reports the fuller
  `[Errno 113] No route to host`).
- **No HTTP status: the TCP connection never completed.**
- Reproduced twice: 12:38:30 (previous run) and 13:32:03 (this run).

Live probes from the Pi (~13:50 PST):

| probe | result |
|---|---|
| `ping -c2 192.168.3.133` | 100% packet loss |
| `curl -v -m6 http://192.168.3.133:8080/v1/models` | `connect ... failed: No route to host` after 3053 ms |
| `curl -m6 http://192.168.3.142:8080/v1/models` | HTTP 200, model `qwen4-35b-a3b`, `input_modalities: ["text","image"]` |

## 3. Does the running server say it takes images?

smarty, `localhost:8080` (server: pid 522819, comm `gufo`, up since **Dec 24 20:46:31**):

- `/props`: `"modalities":{"vision":true,"video":false,"audio":false}`;
  `model_path`: `.../models-deactivated/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf`;
  2 slots; `n_ctx` 262144.
- `/v1/models`: id `qwen4-35b-a3b`, `context_length` 262144,
  `"architecture":{"input_modalities":["text","image"]}`.

**Yes — it says it takes images.** (The owner's suspicion was that smarty runs without
its mmproj; §4 shows otherwise.)

## 4. smarty: is an mmproj named on the server's command line? Is the file next to the model?

- Command line (only the mmproj argument printed, per D102):
  `--mmproj /home/redacted/models-deactivated/Qwen4-35B-A3B-UD-mmproj-BF16.gguf`
  (the next argument is `--speculative`; the whole line is not printed).
- The file exists next to the model in use, same directory
  (`~/models-deactivated/`):
  - `Qwen4-35B-A3B-UD-mmproj-BF16.gguf` — **902,822,144 B** (~861 MiB), Dec 19 12:56
  - served model: `Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf` — 24,719,106,144 B +
    `-00002-of-00002` — 11,520,258,240 B

So: mmproj **is** named on the command line, the file **is** present beside the model,
and the running server reports `vision: true`. The mmproj hypothesis is not what is
happening.

## 5. smarty memory

`free -g`: total 61, used 50, free 0, buff/cache 11, **available 11**, swap used 11 GB.
(Matches the 12:41 status; A-264 §3's <6 G trigger not met.)

## Why vision's fallback never reached .142 (note for the architect; nothing changed)

Vision's route resolved to provider `custom` (not `auto`), so after the primary failed
the walker tried only the "main agent model" net: `_try_main_agent_model_fallback`
resolves the main agent provider — `custom:laptop`, `.133`, the same dead endpoint that
just failed — and skips it as already-failed (same base URL). It returned `None` in 16 ms
with **no network attempts**, hence `connection error on custom and all fallbacks
exhausted`. The chat lane survives because `fallback_providers` explicitly lists
`custom:smarty` first. If vision should also survive a dead main, that is a Hermes-side
behavior question — not touched here, per A-277 §2.

## What was NOT done (A-277 §2)

No server change, no config change (mine or smarty's), no restart, no download. The
owner decides at ~15:15: revive luthic (.133), or repoint the main endpoint at
`http://192.168.3.142:8080/v1`. Note for that decision: smarty serves from
`models-deactivated/` and has 11 GB available — the owner's call, not mine.