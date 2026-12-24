# Notes for Claude in this repo

## The owner's three computers (the same in all their projects)

| Name | What it is | Role |
|---|---|---|
| **agent** | Raspberry Pi 5 | Where the agent (Hermes) runs: its chat, its git checkouts, the bench (serial to the XOs, SSH to the XOs). The agent acts *through* smarty: it starts builds there over SSH. |
| **smarty** | Strix Halo workstation | Builds (`workshop/SMARTY.md`); serves a model when the owner says so. The owner also works here. |
| **luthic** | The owner's laptop | The owner's own machine; serves a model when the owner moves inference there. Agents never touch it. |

So anything the agent must log in to (an XO, a card's `sshkeys.pub`) needs **agent's** key, not smarty's.

Other rules: `workshop/HERMES-START.md` (the agent's briefing) and `workshop/WORKPACKAGES.md` (rules of engagement).
