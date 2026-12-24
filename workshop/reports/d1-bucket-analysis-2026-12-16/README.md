# D1 bucket-analysis archive (2026-12-16)

- `buckets.py` — the analyzer (stdlib python3). Run:
  `CAPDIR=<repo>/reports/c4-importtime-captures-2026-12-13 python3 buckets.py`
- `d1-output.txt` — full raw output behind `workshop/reports/d1-import-cost-by-cause-2026-12-16.md`.

## Restoring the source trees REG detection needs

The v0.122 trees were pulled from smarty's buildroot dl cache into scratch (pruned after 24 h).
To re-run REG detection elsewhere:

```sh
scp smarty:'~/Build/Apps/buildroot/dl/sugar-toolkit-gtk3/v0.122.tar.gz' toolkit-v0.122.tar.gz
scp smarty:'~/Build/Apps/buildroot/dl/sugar-activity-calculate-v47-git4.tar.gz' .
scp smarty:'~/Build/Apps/buildroot/dl/sugar3/v0.122.tar.gz' sugar-jarabe-v0.122.tar.gz
mkdir tk && tar xzf toolkit-v0.122.tar.gz -C tk        # -> tk/sugar-toolkit-gtk3-0.122/src/sugar3
tar xzf sugar-activity-calculate-v47-git4.tar.gz       # -> sugar-activity-calculate-v47/
tar xzf sugar-jarabe-v0.122.tar.gz                     # -> sugar-0.122/src/jarabe  (jarabe shell)
```

Note: the `dl/sugar3/v0.122.tar.gz` tarball is the JARABE shell tree (`sugar-0.122/src/jarabe`),
not the sugar3 toolkit — the toolkit is `dl/sugar-toolkit-gtk3/v0.122.tar.gz`. (Verified Dec 16.)
