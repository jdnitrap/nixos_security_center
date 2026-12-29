# Minimal Security Center configuration
#
# For users who want just the basics:
# - Security Center enabled with balanced profile
# - UI disabled (use it on another machine via SSH tunnel if needed)
# - No overrides

{ ... }:

{
  securityCenter = {
    enable = true;
    profile = "balanced";
    ui.enable = false;  # Minimal footprint
  };
}
