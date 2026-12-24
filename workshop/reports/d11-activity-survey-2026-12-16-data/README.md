# D11 evidence data (2026-12-16)

- `analysis.json` — per-repo measured facts for the 28 cloned candidates
  (tree size, file census, activity.info fields, py2/py3 marker hits, GI
  usage, require_version typelibs, external binary references, last commit).
- `candidates.json` — candidate -> sugarlabs-org repo mapping with GitHub
  metadata (stars, forks, pushed_at, language, archived, size, default branch).
- `org-repos.json` — full sugarlabs org listing (381 repos) as fetched from
  api.github.com/orgs/sugarlabs/repos on 2026-12-16 (unauthenticated).
- `bundle-list.json` — the 26 OLPC-AU 13.2.0 primary-bundle activities
  extracted from wiki.sugarlabs.org (report §1 source [1]).
- `analyze.py` — the marker-scan script (methodology, report §1).

Clones themselves (repos/, repos-ours/) stay in
~/.hermes/cache/scratch/d11 (prunable; re-derivable from the refs named in
the report). Image facts (typelib list, launchers, binaries): smarty
output/xo1-v02chat/target/, read-only listing recorded in report §2.
