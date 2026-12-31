# Contributing

Contributions should contain an explanation of the problem, reproducible steps, expected/actual behavior and the macOS version and architecture.

A proposed change should preserve manual-only clipboard capture, keep notes and clipboard data local, and respect reduced-motion preferences. Do not include real notes, clipboard records, passwords, user IDs, videos of private screens or other personal data in issue reports. Use synthetic test cases.

After extracting a source archive, run `chmod +x scripts/*.sh`. Run the core tests and build on macOS before proposing code changes; if you touch clipboard behavior, run the isolated clipboard tests too. Test hover, pin, expand, collapse and each panel on a real display. Keep scope narrow and avoid adding external SDKs or accounts without discussion. Document what was not tested.
