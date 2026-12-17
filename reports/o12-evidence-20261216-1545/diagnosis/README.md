# Run 8/9 framebuffer diagnostics (converted from card /root/o12-ev *.raw; raws not committed per .gitignore)

- run8-k14a-after-close-stop-tooltip.png: cursor ON the toolbar Stop button, tooltip visible, Terminal still open 24 s after the click -> single XTEST click on Stop is a no-op (fixed: --dclick, 1a3957f).
- run9-k14a-after-command-terminal-focused-no-text.png: Terminal is the current activity (toolbar icon highlighted) yet shows an empty prompt -> typed keys went nowhere; X input focus sat elsewhere and xfocus.py got BadMatch. Fix queued: click-to-focus inside the window + type/retry.
