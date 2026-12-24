# COLLABORATION — activity sharing between XOs (design, D85 / A-190)

**Status:** design proposal for v0.2 (v0.1 shipped the sharing stack with sharing untested between two real XOs). Written 2026-12-23 by Hermes (cron-0330 run), from what the tree and the machines actually carry — every claim below cites its evidence (report path, source file, or measurement). Open decisions are marked `[?]` and collected in §8.

**Scope:** the v0.2 headline ("I would love to get activity sharing built. It's a selling point." — owner, via A-190). v0.1 ships the stack but no sharing story (SPEC §10: "Chat without sharing", "No app sharing / collaboration"); this document is the design that lands sharing in a release, answering SPEC §12 (Collaboration)'s four questions, and it ends with the K30 test list as the row requires.

**Evidence base:** N46 two-VM proof (`workshop/reports/n46-two-vm-sharing-2026-12-22.md`, all four proofs GREEN, zero image/source changes in the whole arc), N47 multicast pricing + rerun (`workshop/reports/n47-ip-multicast-2026-12-22.md`), D75 ad-hoc lesson (`workshop/reports/d75-keydialog-chain-2026-12-21.md` harness lesson 4), B6 stack build (`workshop/reports/b6-chat-stack-green-2026-12-13.md`), D86 syslog (`workshop/reports/d86-syslogd-fail-2026-12-22.md`), and a source survey of every shipped activity bundle at its exact version (smarty `output/xo1-v02chate16/build/`, run 2026-12-23; versions match A-225's scan).

---

## 0. Answers in brief

| Question | Answer (short form) |
|---|---|
| **Transport** | Revive Telepathy/Salut **as-is** for v0.2. It is already in the image, it is already proven end-to-end between two XOs (N46), and it needs no server. Gabble stays dormant (auto-created, offline) until a real Jabber server is deployed — and then needs the hardening in §4.4 first. Replacement with something "smaller" is rejected for v0.2 (cost/risk; §2.3). |
| **Discovery** | mDNS via Avahi on one shared Wi-Fi/AP: every XO sees every other on that L2 segment; separate hotspots stay private by construction. Keep the upstream ad-hoc code but do **not** run sharing over IBSS (D75: IBSS association starves infrastructure scans). |
| **Security** | First network-facing code on the XO, as SPEC says. No auth, no encryption on the link-local path; the threats and the smallest v0.2 mitigation set are in §4 — the set is deployment constraints + observability + what already ships (default-private), with sandboxing and Gabble hardening deferred to v0.3 `[?]`. |
| **Which activities share** | 8 of the 9 v0.1 activities carry sharing code (Chat, Write, Calculate, Read, Maze, TurtleBlocks, Memorize — plus Paint and Terminal correctly excluded); mechanisms differ (TEXT channel vs DBusTube vs stream tube). Only Chat is **proven** end to end; Write joins but doesn't yet share its text (N58); the rest are K30 candidates. Pippy (v0.3 wave) shares; Speak has partial code. Full table: §5. |

---

## 1. What the image runs today (the facts Q1 asks for)

### 1.1 The stack, packaged since B6

In the v0.1 image (the `v02chat` flavour; fragments verified in-tree 2026-12-23):

| Component | Version | Where wired |
|---|---|---|
| telepathy-glib | 0.24.2 | `board/common/sugar-modern.fragment:35-36` (switches from 0.18.2 when `BR2_PACKAGE_SUGAR3` is on) |
| mission-control (MC5) | 5.12.3 | `BR2_PACKAGE_TELEPATHY_MISSION_CONTROL=y` in every `sugar-v01*`/modern fragment |
| telepathy-salut | 0.8.1 | `BR2_PACKAGE_TELEPATHY_SALUT=y`, same fragments |
| telepathy-gabble | 0.16.7 (+ bundled wocky, in-tree) | `BR2_PACKAGE_TELEPATHY_GABBLE=y` in `sugar-v02chat.fragment:70` (B6) |
| Avahi | 0.8 | `BR2_PACKAGE_AVAHI=y` + `BR2_PACKAGE_AVAHI_DAEMON=y` in `board/common/packages.fragment:61-62` |

Rootfs cost of the chat stack over v02: **+1,556,480 B (+1.48 MiB)** (B6 report, measured). Kernel cost of the multicast fix (N47, merged at `2ac6ac7`, A-201): **+8,192 B bzImage (+0.145% ship-shape)**, resident delta at the harness noise floor (arm-mean +42 kB, MemTotal −8 kB static), `CONFIG_IP_MULTICAST=y` in `board/xo1/linux-6.18.config:760` — so the v0.1-line kernels already carry it. In-guest discriminator: `/proc/net/igmp` present iff the multicast kernel (N47 §4).

Modern Sugar reaches Telepathy through GObject introspection (`gi.repository.TelepathyGLib 0.12` — every sharing activity imports exactly this, §5). The classic 0.96 yardstick track (`package/sugar`, python2-telepathy) is frozen and is **not** a sharing target for v0.2.

### 1.2 Boot chain (verified in the build tree, `output/xo1-v02chate16/target/etc/init.d/`)

1. `S05avahi-setup.sh` — creates the avahi-autoipd state dir (buildroot's avahi package script).
2. `S30dbus-daemon` — the system bus.
3. `S50avahi-daemon` — starts `avahi-daemon` at boot (`-c`, else `-D`). Config `/etc/avahi/avahi-daemon.conf`: IPv4+IPv6 on, rate-limited (1000/s), `publish-hinfo=no`, `publish-workstation=no`, **`enable-wide-area=yes`** (see §4.3). There is no D-Bus activation file for Avahi in the image — the daemon is started by init, full stop.
4. `S90xweetx-session` → `/usr/bin/xweetx-session` (overlay) → waits for a real X client probe (D76), then runs the session as `olpc`: `dbus-launch --exit-with-session sugar` — the jarabe 0.122 shell.

### 1.3 Session start: the MC accounts (jarabe source, `sugar3-0.122/src/jarabe/model/neighborhood.py`)

At shell startup the Neighborhood model queries Mission Control for accounts and ensures both exist (`__got_accounts_cb`, ~line 781):

- **Salut account** (`_ensure_link_local_account`, line 829): created if absent — `CreateAccount('salut', 'local-xmpp', …)` with `ConnectAutomatically: True`, nickname from `org.sugarlabs.user`, JID `<sha1(pubkey)[:8]>@<jabber-server>`, published-name `<sha1(pubkey)[:8]>` (8-char cap for Avahi's 64-char service-name budget: room name + published name + hostname). **This is the account that makes the Neighborhood work; it auto-connects.**
- **Gabble account** (`_ensure_server_account`, line 863): also auto-created, `ConnectAutomatically: True`, server from `org.sugarlabs.collaboration/jabber-server` whose **default is `''`** (`data/org.sugarlabs.gschema.xml:179-183`) → the JID is `<hash>@` with no server → the connection can never establish → **the Gabble account sits offline by design** (exactly the state N46 recorded for both guests). Params if a server is ever set: `password = privkey_hash`, `register: True`, `port 5223`, `old-ssl: True`, `require-encryption: True`, **`ignore-ssl-errors: True`** — see §4.4.

So out of the box, with no configuration at all: Avahi up, MC up, one Salut account connecting automatically, one Gabble account dormant. That is the whole "session start" story — nothing else is needed for two XOs on one Wi-Fi to see each other.

### 1.4 How to see it working (commands proven during N46/N47)

In-guest, as the session user (`olpc`; the session bus rejects root probes — N46 finding):

- `avahi-browse -r _presence._tcp` — every XO's presence service (N46 proof (a): both guests resolved both JIDs, IPv4+IPv6).
- `avahi-browse -art | grep clique` — shared-room announcements. **Record-type note:** the announcement type in salut 0.8.1 is `_clique._udp`, not the `_salut-room._udp` A-193 §1 guessed (N46 lead-1 record note).
- UI: Home → Neighborhood view — the other XO's icon; hover shows the nickname palette + "Make friend" (icons carry no AT-SPI names — identify via the hover palette or the per-XO colour coding; N46 proof (b)).
- Channel truth (the K30 pass evidence): D-Bus walk of `/org/freedesktop/Telepathy/Connection/salut/local_xmpp/<jid>` → `ListChannels` → per-room `Group.GetMembers` — a federated room reads `['1','2']` with both pending lists `[]` on **both** sides (N46 (c)/(d), N47 rerun). MC5 quirks: `Channels` property is NotImplemented (use `ListChannels`); `GetMembers` via `Properties.Get` returned NotImplemented on the N46-era build while `n47-members.py`'s `Group.GetMembers` call worked — prefer the call.
- Debug tracing when something is wrong: `SALUT_DEBUG=all` / `MC_DEBUG=all` (A-193 §3). Note D86: syslog itself works (`/var/lib/xo-log/messages`; the boot log's second "Starting syslogd: FAIL" line is a cosmetic duplicate-script artifact), but SALUT/MC debug output goes to **stderr only** — capture the session, don't expect it in the log file.

---

## 2. Q1 — Transport

### 2.1 The SPEC question

"Revive that [Telepathy: Salut local, Gabble with a Jabber server] as-is, or replace it with something smaller that speaks the same activity interface (WP-12)?"

### 2.2 Recommendation: revive Salut as-is for v0.2

The evidence now answers the empirical part of this question, which did not exist when SPEC §12 was written ("untested between two XOs" → tested, green, twice):

- **N46 proved the full stock path between two guests of the rehearsal image, with zero image or source changes.** Chat: share via the stock RadioPalette → join via the stock sugar3 path → messages both ways, membership `['1','2']` on both sides, identity colours and the "Alpha is here" banner rendering correctly (aid `n46_cca2_…`, report §A-193 lead 1). Write: same mechanism, proven **twice** on two independent aids (`wr1` generation + clean `wr2` reproduction; members `['1','2']` both sides, one DBusTube pair, suffix `_1_1698900688` identical on both connections).
- **Every blocker hit in the N46 arc was harness-side** (room-multicast routing in the QEMU slirp topology, a double-click on a toggle widget, a wrong `SUGAR_ACTIVITY_ROOT`) — sugar3/jarabe/telepathy behaved per source at every step. The software path needs no fixes to work; it needs the hardware environment right (N47's kernel multicast, merged; §3's discovery rules).
- **Cost of running it: already paid.** +1.48 MiB rootfs (B6) and +8 KB kernel (N47) are in v0.1 already. An active shared Chat session costs **+430 kB resident** over idle (0.17% of MemTotal; N47 §3 bonus datapoint) — fine on a 256 MB machine for a classroom session.
- **No server, no accounts, no configuration** (§1.3): the classroom deployment is "both XOs on one Wi-Fi", which is also the owner's O22 plan.

### 2.3 Why not "something smaller"

A replacement would have to reimplement, and re-prove: room discovery, membership admission, tube transport, and the activity-side protocol every sharing activity already speaks (`sugar3.presence` + `ActivityProperties` + Muc + tubes — the WP-12-compatible surface). N46 shows the existing stack works unmodified; a replacement is new code on the project's first network-facing path, for zero functional gain at v0.2 scale (a classroom of XOs on one AP is exactly Salut's design point — link-local, serverless, multicast). **Reject replacement for v0.2.** If a future scale requirement appears (many rooms, routed networks, internet reach), Gabble-when-configured (§4.4) is the existing extension path, not a rewrite.

### 2.4 Gabble later

The account auto-creates and stays offline until someone sets `jabber-server`. When the project (or a school) actually runs a Jabber server, enabling it is a settings change — but see §4.4 first: the upstream params (`register=True`, `old-ssl`, `ignore-ssl-errors`, private-key-hash-as-password) need a security pass before a real server is pointed at. Not a v0.2 blocker; v0.2 sharing is link-local only.

### 2.5 The one hardware-environment dependency

Salut rooms ride **reliable IP multicast** to `239.255.71.x` clique groups (N46 pcap: `.106/.220/.73` observed) plus mDNS on `224.0.0.251`. A Wi-Fi AP doing IGMP snooping drops room traffic unless XOs send IGMP reports — hence N47's `CONFIG_IP_MULTICAST=y`, merged for v0.1 (A-201), with the N46(c) share/join/messages rerun green on that kernel. K30 verifies it on real APs; if a join fails there, the failure playbook in §7 covers the two known suspects (route, then snooping).

---

## 3. Q2 — Discovery

### 3.1 Same Wi-Fi/AP via mDNS — the classroom-Pi question

SPEC asks: "Does every XO see every other on a classroom Pi, while each robot hotspot stays private?"

mDNS/Avahi and Salut's clique multicast are **link-local, L2-scoped** protocols (no routing, no reflectors in our config):

- All XOs associated to **one AP/SSID on one L2 segment** see every other: each answers `xo.local` and publishes `_presence._tcp`; each shared room announces `_clique._udp`; room traffic stays in the clique multicast groups on that segment. Proven between two guests on one virtual LAN (N46 (a)/(b)); hardware confirmation is K30.
- **Separate hotspots stay private by construction**: an XO on the robot's AP cannot see XOs on the classroom Pi's AP (different L2 segments; mDNS does not cross without a reflector, and none runs). The classroom-Pi topology the owner imagines works if — and only if — the XOs that should share are on the **same** AP. Two classrooms on two APs are two private islands; that is a feature for privacy and a constraint for planning.
- Avahi's `enable-wide-area=yes` (our conf) lets the daemon consider other interfaces for wide-area queries; on a one-interface XO it changes little, but it is worth knowing it is on (§4.3).

### 3.2 The Sugar ad-hoc networks — keep the code, keep sharing off IBSS

The image's jarabe creates "Sugar Ad-hoc Network N" profiles (`jarabe/desktop/meshbox.py add_adhoc_networks`, lines 317/357/550) and autoconnects to one **once per boot** (`jarabe/model/adhoc.py:54 _AUTOCONNECT_TIMEOUT = 60`; D75 verified the one-shot behaviour in the field: the timeout is consumed at boot and the sole caller is `meshbox.add_adhoc_networks` — it will not yank the device mid-test).

**D75's lesson (harness lesson 4, measured on .152):** while associated to an IBSS network, NetworkManager's infrastructure AP cache decayed 15→1 entries in ~2 minutes — icons vanished; bringing the ad-hoc connection down stabilized it (15 and growing). **IBSS association starves infrastructure scans.** Consequences:

- An XO that associates to a stray ad-hoc network at boot can spend that boot with a degraded view of real APs — and sharing needs the real AP's mDNS/multicast path.
- Sharing **over** IBSS was never proven and is not recommended: no N46/N47 evidence covers it, and the scan-starvation interaction with a mixed ad-hoc/infra environment is unmeasured.

**Recommendation:** keep the upstream ad-hoc code (it is jarabe stock, harmless when no ad-hoc peer exists — the one-shot autoconnect simply finds nothing), but make the v0.2/classroom rule explicit: **sharing runs on infrastructure Wi-Fi only**; never join an IBSS network on an XO that is meant to share. Whether to additionally disable the boot-time ad-hoc autoconnect outright (an image change — architect's call per rule 12) is `[?]` in §8.

### 3.3 What discovery is made of (for the record)

| Layer | Mechanism | Evidence |
|---|---|---|
| Presence | Avahi mDNS: `_presence._tcp` per buddy JID; XO answers `xo.local` | N46 (a); `packages.fragment:60-62` comment |
| Room announcement | `_clique._udp` per shared activity (aid = room TargetID) | N46 lead-1 (`avahi-browse -art` on eth0) |
| Room transport | reliable multicast, clique groups `239.255.71.x` | N46 pcap stats (A 1017 frames/959 mc; B 1025/967 post-fix) |
| Activity-ID propagation | Salut buddy-info/contact-list publish channels → jarabe `_update_buddy_activities` | N46 (c) §2 |
| Identity | nickname (user setting) + `<sha1(pubkey)[:8]>` JID; colour from the profile | N46 identities |

---

## 4. Q3 — Security: the threat review SPEC §Security asks for

SPEC: "this is the first network-facing code on the XO … It needs a threat review and probably a sandboxed helper process before it ships", and the security table commits: "collaboration (v0.2) gets a security review before it ships, since it would be the first." This section is that review's input. Verdict shape at the end; the decisions are the architect's `[?]`.

### 4.1 What is on the network once Salut is up (evidence-based inventory)

- **mDNS (Avahi):** UDP 5353 on `224.0.0.251` (+ IPv6 `ff02::fb`), answering and querying; publishes the hostname (`xo.local`) and the `_presence._tcp`/`_clique._udp` services. `publish-hinfo`/`publish-workstation` are off (less info leakage). No authentication — mDNS has none by design.
- **Salut rooms:** joins reliable-multicast clique groups (`239.255.71.x`); link-local XMPP to peers over `169.254.x.x` TCP. **No SASL authentication, no encryption** (SPEC's own words: "link-local XMPP has none"). Room admission is not gated by the friends list: N46's join worked with no friend relationship established, and `Group.AddMembers` client calls changed nothing — admission is governed at the XMPP/salut level and is effectively open to anything that can see the room.
- **Room visibility:** the `_clique._udp` announcement puts every shared room's aid on the wire in the clear — any device on the L2 can enumerate what the class is sharing, and join.
- **Tubes (activity payloads):** ride the MUC's TUBES channel. Write offers a DBusTube (`com.abisource.abiword.abicollab`); Read **accepts a stream tube and downloads the document over it** (`readactivity.py:896-915`: `AcceptStreamTube`, `SocketAddressType.IPV4`, `SocketAccessControl.LOCALHOST`, then `_download_document` with a progress alert) — i.e. Read is a document-distribution endpoint; whatever it shares lands on a TCP socket. The LOCALHOST access-control semantics under Salut need field verification (K30) — under Salut all peers are link-local, and whether that restricts acceptance to the same host or admits the link-local segment is not determinable from the source alone `[?]`.
- **Identity:** nickname is self-chosen; the JID carries a hash of the user's public key, but nothing on the wire proves possession of the key — nickname and JID are spoofable by any stack that emits the same bytes.
- **Gabble (only if a server is configured):** see §4.4.

### 4.2 Threats in a classroom

| # | Threat | Path | Severity (classroom) |
|---|---|---|---|
| T1 | Eavesdropping on shared content (chat messages, Write edits, Read documents) | unencrypted link-local XMPP + multicast; any device on the L2 | High if untrusted devices share the L2 |
| T2 | Room hijack / uninvited join | no admission control; aid broadcast via `_clique._udp` | Medium — content exposure = T1; disruption = griefing |
| T3 | Impersonation (nick/JID spoofing) | no wire authentication | Medium — social, and the colour/nickname UI gives kids no way to verify |
| T4 | DoS: multicast flooding, fake mDNS records polluting the Neighborhood, room spam | link-local; Avahi's 1000 pkt/s rate limit damps only its own queries | Low-Medium — recoverable by reboot/rejoin; noisy |
| T5 | Document exfiltration via Read's stream tube | the accepted tube's TCP endpoint | Unverified — K30 leg (`[?]` §8.5) |
| T6 | Credential leakage / MITM on the Gabble path | §4.4 params | **Only if a Jabber server is enabled — keep it disabled for v0.2** |

### 4.3 What already mitigates (shipped, no work needed)

- **Default-private:** every activity starts Private; sharing is an explicit kid action (frame button → ShareButton → "My Neighborhood"). Nothing is shared by accident — the strongest single property we have.
- **L2 scoping:** the threat surface is one classroom's Wi-Fi segment, not the internet. Physical/logical boundary = the AP.
- **Avahi config:** hinfo/workstation publication off; query rate-limited.
- **No inbound services beyond the above:** the image runs no other listeners that Salut touches (the stack is MC + salut + avahi + gabble-dormant; xo-image-check verifies the user/group wiring).
- **`enable-wide-area=yes` note:** wide-area mDNS lets Avahi consider other interfaces; with one radio this is near-inert, but if multi-interface XOs ever appear, review it then. Flagged, not acted on.

### 4.4 Gabble params that need hardening before any server is enabled

From `_ensure_server_account` (neighborhood.py:863-900), upstream defaults: `password` = the user's **private-key hash**, `register: True` (auto-register on connect), `port 5223` with `old-ssl: True`, `require-encryption: True` but **`ignore-ssl-errors: True`**. Read together: credentials and registration cross a channel whose certificate errors are ignored — a MITM on the way to the server can harvest the key-hash-as-password. Until a security pass reworks these (modern TLS, no auto-register, or drop Gabble), **the Jabber server setting stays empty** — which is the shipped default, so v0.2 is unaffected. Recorded as a v0.3 prerequisite if Gabble is ever revived.

### 4.5 Smallest mitigation set for v0.2 (proposal, `[?]` §8.3)

1. **Keep default-private + explicit share** (shipped — the property that matters most).
2. **Deployment rule, not code:** sharing XOs live on a dedicated SSID/VLAN of trusted class devices; untrusted guest devices never join it. (AP client isolation is the *wrong* tool — it would break XO↔XO visibility, which sharing needs.) This belongs in the K30 report and the v0.2 release notes.
3. **N47 multicast is merged** — delivery robustness on snooping APs (done, in v0.1).
4. **Observability for the field:** syslog works (D86); SALUT/MC debug goes to stderr — the K30 runbook captures the session log with `SALUT_DEBUG=all MC_DEBUG=all` (A-193 §3), giving a per-room join/leave record for every test.
5. **K30 verifies the unverified legs** (Read tube semantics T5; real-AP IGMP behaviour) and logs every failure.

**Deferred to v0.3 (with a full security review, per SPEC's own gate):** a sandboxed helper process for the Telepathy parsing path (SPEC's "probably"), room-level access control (friends-gated join or room passwords — Salut has no client-side knob for this today), Gabble hardening (§4.4), and a decision on whether mDNS/multicast exposure needs any reduction. The honest position for v0.2: **the residual risk is bounded by the classroom's L2 trust boundary, and the failure mode is content exposure/griefing within one room — not system compromise.** The XO parses remote XMPP/mDNS bytes in telepathy C libraries and Python activity code for the first time; that is the real reason SPEC wanted a review, and this section is it — the recommendation is *ship with the boundary constraints stated*, not *block v0.2 on sandboxing*.

---

## 5. Q4 — Which activities share, and how (source survey)

Surveyed 2026-12-23 from the extracted build tree at each bundle's exact shipped version (versions match A-225's scan). Mechanism = what the source actually does with the shared activity's channels; "proven" = demonstrated between two XOs (N46/N47), not merely present.

| Activity | Ver | max_part | Mechanism (source evidence) | Proven? |
|---|---|---|---|---|
| **Chat** | v86 | 20 | TEXT channel (MucChannel) chat — `activity.py` drives `TelepathyGLib` channel/aliasing interfaces directly | **YES** — N46 (c): share→join→messages both ways |
| **Write** (AbiWord) | v101 | 6 | Collaborative editing over **DBusTube**: `OfferDBusTube('com.abisource.abiword.abicollab')` on the TUBES channel (`AbiWordActivity.py:269-272`) | **Joining: yes** (N46 (d), N48). **Shared text: no.** Both sides joined, but typed text does not cross (N48, 2026-12-24): our AbiWord is built without its `collab` plugin, which owns the `abicollab.olpc.*` commands Write calls. N58 adds it |
| **Calculate** | v47 | 10 | **DBusTube service object**: `shareable_activity.py` — `SugarTubeConnection` + `org.laptop.ShareableActivity` D-Bus interface (`SendMessage`/`SendMessageTo` signals) over tubes | No — K30 candidate |
| **Read** | v124 | 10 | **Stream-tube document distribution**: accepts a stream tube (`AcceptStreamTube` IPV4/LOCALHOST) and downloads the document over it (`readactivity.py:896-915`) — the sharer pushes the book to joiners | No — K30 candidate + T5 verification |
| **Maze** | v32 | 6 | **Text-channel game sync**: `TextChannelWrapper` on the shared text channel; joiner broadcasts `req_maze`, owner's maze data flows, buddy join/leave drive setup/teardown (`activity.py:200-225`) | No — K30 candidate |
| **TurtleBlocks** | v220 | *(absent → 0)* | **Text-channel collaboration, wired**: `TurtleArtActivity.py:76` imports `tacollaboration.Collaboration` → `CollabWrapper` (`tacollaboration.py:66`) over the text channel (`textchannelwrapper.py`: `telepathy_text_chan`, `get_joined_buddies`, file-transfer channel types included). 0.96-era code path, still connected in v220 | No — **K30 row explicitly adds "TurtleArt shared"**; first-ever field test |
| **Memorize** | v59 | 2 | `collabwrapper.py` (same wrapper family as Maze/TB) | No — was N46's fallback; (d) passed on Write so unneeded there |
| **Paint** | v72 | 1 | **None.** `max_participants = 1` → ShareButton disabled by sugar3's `== 1` path (`sugar3/activity/widgets.py:151`) | Not shareable, by design |
| **Terminal** | v47 | *(absent)* | **None** — no sharing code; a shell is not shareable | Correctly excluded |
| *Pippy* (v0.3 wave, not in v0.1) | v76 | 4 | `collabwrapper.py` wired into `pippy_app.py:82/158` | No — v0.3 |
| *Speak* (v0.3 wave, not in v0.1; A-221) | v59 | *(absent → 0)* | Telepathy imports + channel constants in `activity.py` (38-46, 124-128) + `shared_activity`/`joined` handling (315-320, 1093, 1127) — partial code, purpose unclear | No — v0.3 |

Notes that matter for the design:

1. **`max_participants` defaults to 0, not 1** (`sugar3/bundle/activitybundle.py:116`), and the ShareButton disables only at `== 1` (`widgets.py:151`). So an activity that declares nothing (TurtleBlocks, Speak) still shows an **enabled** ShareButton — the mechanism decides, not the metadata. Paint is the only v0.1 activity correctly excluded by its metadata. Hygiene question for the architect `[?]` §8.4: should TB/Speak declare explicitly?
2. **Two tube families, one proof each way:** TEXT-channel sync (Chat proven; Maze/TB/Memorize/Pippy use the same wrapper lineage) and DBusTube payloads (Write's tube opens, but no payload has crossed yet; Calculate's service object and Read's stream tube are the same family, different endpoints). A K30 pass over one of each family exercises the transport's two modes.
3. **The sharing UI is uniform** (frame button → ActivityToolbar → ShareButton → RadioPalette: Private / My Neighborhood — N46's click map), because it is sugar3's, not the activity's. Every activity with a non-1 `max_participants` gets the same stock affordance; what differs is only what happens after the join.
4. **Invite path untested:** the buddy-palette "Invite to Chat" needs the activity registered with the shell Launcher (`jarabe/view/buddymenu.py _update_invite_menu` requires `get_active_activity()`); direct-launched activities never register (N46 finding). From the Frame's normal launch path it should work — untested, note for K30 (optional leg).

---

## 6. Cost summary (for the release decision)

| Item | Cost | Status |
|---|---|---|
| Telepathy stack in rootfs | +1.48 MiB (B6) | In v0.1 already |
| Multicast kernel option | +8 KB bzImage (+0.145%); resident at noise floor (N47) | Merged (`2ac6ac7`, A-201), in v0.1 |
| One active shared session (Chat measured) | +430 kB resident over idle (0.17% of MemTotal; N47) | Runtime only |
| New code for v0.2 sharing | **zero** (N46 arc changed no image/source) | — |
| Remaining work | K30 on hardware (owner-gated via O22); §4.5 deployment rule; optional §8 decisions | — |

---

## 7. K30 — the test list (ends the row, as required)

K30 (TASKS): two real XO-1s — .152 and .93, our image on both, same Wi-Fi — repeat N46's (a)-(d), **plus TurtleArt shared**, time share→seen, screenshots from both, every failure with logs. Prerequisites: **O22 done by the owner** (.93 on our image with agent's key, joined to .152's Wi-Fi, both idle at Home); N46 done ✅; identity gate per A-165 on both; **.152 taken fresh with `xo-lock`**; .93 reached only on its Wi-Fi address, **never .118**.

**Pre-flight (both XOs):**
- [ ] Identity gate (A-165) + `xo-lock` on .152; record both images' sha8.
- [ ] Multicast kernel present: `/proc/net/igmp` exists in-guest (N47 discriminator). If absent, stop — the card is pre-N47 and snooping-AP results would be invalid.
- [ ] `ip route`: default route on the Wi-Fi interface (N46 harness note: if a join fails, check this **first**; the VM route fix was a slirp artefact and must not be needed on hardware).
- [ ] Both at Home, load ~0; distinct nick + colour per XO (N46 identity discipline).

**Legs (pass criterion mirrors N46: `GetMembers=['1','2']` + both pending lists `[]` on both sides; messages/render visible on both screens):**
- [ ] (a) Avahi sees both: `avahi-browse -r _presence._tcp` on each XO; record `_clique._udp` after sharing (§1.4 commands, run as `olpc`).
- [ ] (b) Neighborhood shows the other XO — screenshot both (hover palette for identity; icons carry no AT-SPI names).
- [ ] (c) Chat: A shares via stock UI (three single clicks: frame button → ShareButton → My Neighborhood; **single clicks — a second click closes the toggle palette**, N46 (d) finding) → B joins with the same aid → one message each way (send via the **send button**, not Return — N47 harness lesson) → channel probes both sides → screenshots both.
- [ ] (d) Write (or Memorize) shared and joined — same evidence shape; relaunch B with the **per-aid** `SUGAR_ACTIVITY_ROOT=/tmp/<aid>` if a same-aid relaunch is needed (N46 (d) fix).
- [ ] (e) **TurtleArt shared** (the new leg) — first-ever exercise of TB's collaboration code; if the ShareButton/palette misbehaves, that is a finding (TB declares no `max_participants`; §5 note 1), not a harness excuse — record widget states via AT-SPI as N46 (d) did.
- [ ] **Timing:** from A's share click to B's Neighborhood/room showing the activity (the row's "time from share to the other XO seeing it") — three measurements, stated spread.
- [ ] Optional (if the invite UI is reachable from the Frame's normal launch): buddy-palette Invite → Join/Decline palette (N46 left this untested).

**Failure playbook (record every failure exactly):**
1. `ip route` check (pre-flight) → 2. IGMP/AP snooping: compare `/proc/net/igmp`, try a second AP or the robot hotspot as control → 3. MC/Salut state via the §1.4 D-Bus probes (session bus, as `olpc`) → 4. Re-run with `SALUT_DEBUG=all MC_DEBUG=all`, capturing the session's **stderr** (D86: debug output never reaches syslog) → 5. shell.log + dmesg; the second "Starting syslogd: FAIL" boot line is cosmetic (D86) — do not report it as a fault.

**Harness rules carried from N46/N47:** single clicks on toggles; per-aid activity roots; send via button; no destructive commands against live state (the QEMU-`quit` incident lesson generalizes: never kill what a leg still needs); stage tools **after** any reboot (card `/tmp` is tmpfs); screenshots from both XOs for every proof.

**Report:** `workshop/reports/k30-two-xo-sharing-<date>.md` — table of legs × pass/fail × evidence paths, the timing numbers, every failure with its logs, and the §4.5 deployment-rule confirmation (dedicated L2, trusted devices). Then TASKS K30 flip + R1/O14-adjacent release notes get the sharing claim only if K30 passes.

---

## 8. Questions for the architect (`[?]`)

1. **Transport verdict (§2):** confirm revive-Salut-as-is for v0.2 (evidence-based recommendation) — this decides "before the release that carries it branches" (SPEC §12).
2. **Ad-hoc (§3.2):** keep the boot-time ad-hoc autoconnect with the "infra-only for sharing" rule, or disable the autoconnect in the image? (Image change = your call; my recommendation: keep + rule, it is stock behaviour and the starvation only bites while IBSS-associated.)
3. **Security posture (§4.5):** accept the v0.2 set (default-private + dedicated-L2 deployment rule + N47 + K30 verification + stderr-captured debug runs) and defer sandboxing/Gabble-hardening/room-auth to v0.3 with the full review SPEC requires? Or does v0.2 need more before it ships?
4. **`max_participants` hygiene (§5 note 1):** should TurtleBlocks (and Speak when it returns) declare the field explicitly, given 0 keeps their ShareButton enabled on unproven code paths? (Bundle-metadata change = your call.)
5. **Read's stream-tube semantics (§4.1/T5):** `SocketAccessControl.LOCALHOST` under Salut — restrict to same-host or admit the link-local segment? Not determinable from source; K30 leg (d)/(e) era verification proposed, or a source dig into salut's tube acceptance first.

---

## Evidence index

| Source | What it establishes here |
|---|---|
| `workshop/reports/n46-two-vm-sharing-2026-12-22.md` | All four proofs; the join-wall fix (multicast route); `_clique._udp` label; channel signatures; harness lessons (single-click, per-aid root, no-quit); invite-path gap |
| `workshop/reports/n47-ip-multicast-2026-12-22.md` | `CONFIG_IP_MULTICAST` price (+8 KB bz, noise-floor resident); N46(c) rerun green on the mcast kernel; +430 kB shared-session resident; `/proc/net/igmp` discriminator; send-button lesson |
| `workshop/reports/d75-keydialog-chain-2026-12-21.md` | IBSS starves infra scans (15→1 AP cache in ~2 min); one-shot ad-hoc autoconnect verified in the field |
| `workshop/reports/b6-chat-stack-green-2026-12-13.md` | Stack versions, gabble build shape, +1.48 MiB rootfs cost |
| `workshop/reports/d86-syslogd-fail-2026-12-22.md` | syslogd FAIL cosmetic; logging works; SALUT/MC debug → stderr only |
| `sugar3-0.122/src/jarabe/model/neighborhood.py` (build tree) | MC account bootstrap (§1.3), Gabble params (§4.4) |
| `sugar3-0.122/src/jarabe/model/adhoc.py`, `desktop/meshbox.py` | Ad-hoc profile creation + one-shot autoconnect (§3.2) |
| `sugar3-0.122/data/org.sugarlabs.gschema.xml:179` | `jabber-server` default `''` (§1.3) |
| `sugar3-0.122/src/sugar3/activity/widgets.py:151`, `bundle/activitybundle.py:116` | ShareButton gating; max_participants default 0 (§5) |
| Activity build trees (`output/xo1-v02chate16/build/`, `xo1-v03a/build/`) | §5 table, per-activity mechanism lines |
| `board/common/rootfs-overlay/` (S90xweetx-session, xweetx-session, xo-sugar-chroot) + target init.d | Boot chain (§1.2); the chroot path's own avahi handling (dev-card only) |
| A-190, A-193, A-194, A-201 (`workshop/HERMES-NEXT.md`) | The row order, the multicast ruling, the K30 prerequisites |