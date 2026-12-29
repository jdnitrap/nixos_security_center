# NixOS Security Center — Future Roadmap

## Vision

NixOS Security Center v1 is a complete, self-contained security dashboard. Future versions may optionally add an **optional local AI advisor** that:
- Explains security findings in human terms
- Suggests configuration improvements based on your setup
- Recommends profile adjustments for your use case
- Answers questions about security posture

**Important:** The AI advisor will be:
- **Optional** — Core product works fine without it
- **Entirely local** — No cloud calls, no external APIs
- **Non-authoritative** — Advisory only; human judgment always required
- **Private** — Never sends data outside your machine

## Potential v1.1+ features

### Local AI advisor (optional addon)

```nix
securityCenter.advisor.enable = false;  # Default: disabled
```

When enabled, adds an `/api/advisor` endpoint that:
- Takes a question about your security posture
- Runs a small local LLM (bundled or downloaded once)
- Returns explanations and suggestions
- Shows in the UI as an "Ask" button

**Example interactions:**
- "Why should I enable auditd?"
- "Is this SSH configuration safe?"
- "What profile should I use for a home server?"

### How it differs from v1

v1 (current):
- Dashboard shows facts (config, state, services)
- UI links to documentation
- Human reads and decides

v1.1+ (with optional advisor):
- Dashboard shows facts (unchanged)
- Optional "Ask" panel explains facts
- Advisor suggests next steps
- Human still decides

### Model strategy

- **Model**: Use Ollama or local LLM (e.g., Mistral-7B)
- **Bundling**: Optional add-on; not in core flake
- **Safety**: Only advisor has LLM; core is deterministic
- **Cost**: Zero; runs locally, no subscriptions

### Why local?

- Security settings are sensitive (not sent to cloud)
- Many users in restricted networks (no internet access)
- Deterministic core + optional LLM sidekick = best of both
- No startup, latency, or rate-limit dependency

## Other potential v2+ features

- Multi-host fleet dashboard (optional remote)
- Compliance reporting (CIS, FIPS, etc.)
- Integration with Vault / Consul / NixOS Fleet
- Performance metrics and trend tracking
- Alert integrations (email, Slack, webhooks)
- Policy templates (dev, staging, production)
- Audit log archival and analysis
- Supply-chain security checks

## Non-goals (never in this project)

- Become a full SIEM or compliance tool
- Manage non-NixOS machines
- Do remote access or administration
- Depend on external services
- Store secrets or private keys
- Replace professional security review
- Compete with professional tools

## Development priorities

1. **v1.0 complete** — All features working, all docs, demo, examples ✅
2. **v1.1** — Optional local AI advisor (if demand exists)
3. **v1.2** — Performance dashboard and trend tracking
4. **v2.0** — Optional fleet console (opt-in, fully local or private)

## Contributing

Ideas for future features? File an issue or discussion on GitHub. Focus on:
- Keeping core simple and self-contained
- Making features optional and opt-in
- Preserving privacy and locality
- Staying general-purpose (no personal dependencies)

## For users: v1 is complete

You have everything you need today:
- Full security configuration via options
- Real-time dashboard
- All documentation
- Demo and examples
- Localhost-only, no secrets exposed

Future features are nice-to-have; core is production-ready now.
