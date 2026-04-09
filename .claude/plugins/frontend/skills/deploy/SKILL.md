---
name: deploy
description: Use when the user wants to share their app with others or get a public URL — triggers include "deploy", "publish", "go live", "release", "share it", "I want a URL", "give me a link", "make it live", "show others", "put it online", "launch it"
---

# Deploy Skill

Deploy to AKS via GitHub Actions. One environment: UAT.

## Steps

1. Tell the user: "Deploying your app now — this takes a minute or two."
2. Dispatch `deployment-runner-prompt.md`
3. Report result in plain English

## Failure Handling

No retries. Stop at first failure and tell the user in plain English which step failed.
