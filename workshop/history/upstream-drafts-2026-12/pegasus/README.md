# Upstream submissions (the owner sends; agents never post)

## 0001: net: usb: pegasus: fix rx frame length on ADM8513

`0001-net-usb-pegasus-fix-rx-frame-length-on-ADM8513.patch`, against the `net` tree (`netdev/net.git`), where it
applies unchanged (checked 2026-12-06). It is the same one-line fix we carry as
`patches/linux-xo1/0001-...`, verified on the XO-1 (`workshop/reports/kernel-ab-xo1-20261206T0112Z.md`).

**Before sending, you:**

1. Read the patch and its message, and make sure you're comfortable defending it: the kernel's rules for
   AI-assisted contributions (`Documentation/process/generated-content.rst` and `coding-assistants.rst`) require
   the human submitter to understand it and answer review questions. The short version: the ADM8513 counts its
   2-byte header in the frame length; the new upstream check adds those 2 bytes again and drops every frame; the
   fix subtracts them first. The message discloses the AI assistance, as those rules ask.
2. Replace both `YOUR NAME <YOUR EMAIL>` (the `From:` and the `Signed-off-by:` lines) with your real name and
   address. **Only you can add the Signed-off-by**: it certifies the Developer Certificate of Origin.
3. Optional: in any kernel git checkout, `scripts/checkpatch.pl --strict` on the file. On 2026-12-06 the only
   findings were the two placeholders (errors) and "unknown commit id" (because no git tree was present).

**Recipients** (from MAINTAINERS: USB PEGASUS DRIVER and NETWORKING DRIVERS, plus the author and reviewer of the
commit being fixed):

```
To: Petko Manolov <petkan@nucleusys.com>
Cc: netdev@vger.kernel.org, linux-usb@vger.kernel.org,
    Andrew Lunn <andrew+netdev@lunn.ch>, "David S. Miller" <davem@davemloft.net>,
    Eric Dumazet <edumazet@kernel.org>, Jakub Kicinski <kuba@kernel.org>, Paolo Abeni <pabeni@redhat.com>,
    Wei Jie Law <law.wei.jie@gt.tech.gov.sg>, Simon Horman <horms@kernel.org>
```

**Sending:** plain text only (kernel lists reject HTML and attachments). With `git send-email` configured for your
mail server:

```sh
git send-email --to="Petko Manolov <petkan@nucleusys.com>" --cc=netdev@vger.kernel.org --cc=linux-usb@vger.kernel.org --cc="Andrew Lunn <andrew+netdev@lunn.ch>" --cc="David S. Miller <davem@davemloft.net>" --cc="Eric Dumazet <edumazet@kernel.org>" --cc="Jakub Kicinski <kuba@kernel.org>" --cc="Paolo Abeni <pabeni@redhat.com>" --cc="Wei Jie Law <law.wei.jie@gt.tech.gov.sg>" --cc="Simon Horman <horms@kernel.org>" 0001-net-usb-pegasus-fix-rx-frame-length-on-ADM8513.patch
```

Without your own mail server, `b4 send` (kernel.org's tool) has a web endpoint that needs only a one-time email
verification; the architect can walk you through it.

**After sending:** netdev posts automated (including AI) reviews on patchwork after about 24 h; reply on the list
to any review, and don't post a v2 within 24 h of v1. Tell the architect about any review comments: a v2 gets the
same testing on the XO-1 before you send it.
