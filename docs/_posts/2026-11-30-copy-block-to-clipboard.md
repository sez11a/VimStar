---
layout: single
title: Copy a Block to the Clipboard
date: 2026-11-30
excerpt: "Send a marked block straight to the system clipboard with Space-kw."
sidebar:
  nav: "main"
---

VimStar's blocks have always been great for moving text around inside a document: mark a block, jump somewhere else, and `Space-kc` drops a copy right at your cursor. But sometimes you want that block somewhere VimStar can't reach---a browser, a chat window, another editor, or a totally different machine over SSH.

Now you can. Mark your block the usual way (`Space-kb` to begin, `Space-kk` to end), then press `Space-kw`. The block goes straight to your system clipboard, ready to paste with `Ctrl-V` wherever you need it.

It works in both charwise and column mode (`Space-kn`), so rectangular selections copy as proper block text too. And because the block stays marked, you can copy it, keep editing, and copy it again later without re-marking.

See the [Reference](/reference/) for the full Block and Save keymap list. Keep on writing!