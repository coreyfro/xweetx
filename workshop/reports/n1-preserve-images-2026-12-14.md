# N1 — preserve the images under test (Instruction 44, 2026-12-14 ~19:34 PST)

Instruction 44 lifted A-58's timing rule: preserve the images under test first, then build.
This is that preserve step, done on smarty before the N2/N3 builds touch the source dirs.

## Actions (smarty, 2026-12-14 19:34 PST / 03:34 UTC)

```
cd ~/Build/Apps/buildroot/output
cp -a sdimage-v02chat  sdimage-v02chat-43701aae
cp -a sdimage-xo4v02   sdimage-xo4v02-06491f01
cd sdimage-v02chat-43701aae && sha256sum -c SHA256SUMS   # -> beetx-v02chat-xo1.img: OK
cd ../sdimage-xo4v02-06491f01 && sha256sum -c SHA256SUMS # -> beetx-v02-xo4.img: OK
```

Independent re-hash of the full files in the preserved copies (not just SHA256SUMS):

```
43701aae311d0b7a2f321a91248ff133f1da57004e18dc06b080cef84d523087  sdimage-v02chat-43701aae/beetx-v02chat-xo1.img
06491f015dca0ddb3c468c6a41247a7123b3d02f3fc110c46df0c3b157f3d4f1  sdimage-xo4v02-06491f01/beetx-v02-xo4.img
```

Both match the shas the owner is told to write (status "For the owner", 2026-12-14).

## Owner lines repointed (same run)

- `workshop/reports/HERMES-STATUS.md` "For the owner": XO-1 line now names
  `~/Build/Apps/buildroot/output/sdimage-v02chat-43701aae/`; XO-4 second-card line now names
  `~/Build/Apps/buildroot/output/sdimage-xo4v02-06491f01/`. Both carry "write from the preserved
  dir even after the candidate build overwrites the original".
- `workshop/XO4-BOOT-CHECKLIST.md`: the second-card (Sugar image) location now names the preserved dir.
- The B12a first-boot image `sdimage-xo4/` (`40355d84…`) is never touched by any build (I-44 N3)
  and its lines are unchanged.

## State notes

- Originals `sdimage-v02chat/` and `sdimage-xo4v02/` untouched by this step; N2/N3 will overwrite
  them (that is why the copies exist).
- smarty /home: 72 GB free after the copies (~1.5 GB used by them).
- Card .152 at the same time: bootid `4d5dc54e…` (unchanged, up ~18 h), xo-lock free, chroot idle —
  the owner has not written `43701aae…` yet. Per I-44 the card lane works the CURRENT card
  (c89aaf11, v02chat); K10 (resume side) stays owner-blocked on O1.

Report: Hermes (cron-1930), Instruction 44 acked as I-44.