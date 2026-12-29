# Changelog

All notable changes to NixOS Security Center are documented here.

## [v0.2.0] — 2026-12-29

### Added
- **Full product documentation**
  - USAGE.md: Installation, configuration, troubleshooting, examples
  - ARCHITECTURE.md: Design, components, extending, testing
  - TROUBLESHOOTING.md: Common issues and solutions
  - GETTING-STARTED.md: 30-second overview and first steps
- **Enhanced module**
  - Custom options: SSH port, automatic updates
  - Expanded hardening sysctls (25+ parameters)
  - Improved SSH settings (disable forwarding, compression, set timeouts)
  - Comprehensive profile defaults
- **Agent enhancements**
  - custom_status() function for SSH port and auto-updates
  - Comprehensive status collection across all six areas
  - Better error handling and validation
- **UI improvements**
  - New "Custom" panel for custom settings
  - Light/dark mode support (prefers-color-scheme media query)
  - Responsive design improvements (mobile-friendly)
  - Better panel styling and transitions
  - Tab navigation enhancements
- **Development and testing**
  - devShell with Python, testing tools, formatters
  - test_agent.py with unit tests
  - Three additional nixosTest checks (baseline, balanced, hardened profiles)
  - Comprehensive examples: desktop.nix, server.nix, flake.nix, configuration.nix
- **Build improvements**
  - All-systems flake checking (x86_64-linux, aarch64-linux)
  - Format via nix develop
  - Better demo VM (fastfetch instead of neofetch)

### Fixed
- Removed unsupported AIDE option (security.aide not standard in nixpkgs)
- Fixed demo VM package incompatibility
- All checks now pass on both architectures

### Changed
- README now links to full documentation
- PRODUCT.md expanded with feature table and success criteria

## [v0.1.0] — 2026-12-29

### Initial Release
- **NixOS Module**
  - Three profiles: baseline, balanced, hardened
  - Options for firewall, hardening, SSH, updates, identity, visibility
  - Profile-based configuration with per-option overrides
- **Local Agent**
  - Python HTTP server on 127.0.0.1:9270
  - Six security area status endpoints
  - Localhost-only binding (no network exposure)
  - Input validation and secret field rejection
- **Dashboard UI**
  - Five security area panels (Network, Updates, Hardening, Identity, Visibility)
  - Traffic light indicators (ok/warn/bad)
  - Real-time refresh every 15 seconds
  - Desired state editor
- **Documentation**
  - README with quick start
  - PRODUCT.md with vision and scope
  - Examples and use cases
- **Testing**
  - Integration test via nixosTest
  - Demo VM for smoke testing
  - Flake checks for evaluation
- **Quality**
  - All formatters integrated
  - Both x86_64-linux and aarch64-linux support
