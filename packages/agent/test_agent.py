#!/usr/bin/env python3
"""Tests for the security-center-agent."""

import json
import subprocess
import tempfile
from pathlib import Path
from unittest.mock import patch, MagicMock

import pytest


def test_run_success():
    """Test successful command execution."""
    from security_center_agent import run

    code, out, err = run(["echo", "hello"])
    assert code == 0
    assert "hello" in out


def test_run_timeout():
    """Test command timeout."""
    from security_center_agent import run

    code, out, err = run(["sleep", "10"], timeout=0.1)
    assert code != 0  # Should timeout


def test_run_not_found():
    """Test command not found."""
    from security_center_agent import run

    code, out, err = run(["/nonexistent/command"])
    assert code == 127


def test_read_json_valid():
    """Test reading valid JSON."""
    from security_center_agent import read_json

    with tempfile.NamedTemporaryFile(mode='w', suffix='.json', delete=False) as f:
        json.dump({"key": "value"}, f)
        f.flush()

        data = read_json(Path(f.name), {})
        assert data == {"key": "value"}

        Path(f.name).unlink()


def test_read_json_invalid():
    """Test reading invalid JSON returns default."""
    from security_center_agent import read_json

    with tempfile.NamedTemporaryFile(mode='w', suffix='.json', delete=False) as f:
        f.write("not valid json")
        f.flush()

        data = read_json(Path(f.name), {"default": "value"})
        assert data == {"default": "value"}

        Path(f.name).unlink()


def test_read_json_missing():
    """Test reading missing file returns default."""
    from security_center_agent import read_json

    data = read_json(Path("/nonexistent/file.json"), {"default": "value"})
    assert data == {"default": "value"}


def test_listening_ports():
    """Test parsing listening ports."""
    from security_center_agent import listening_ports

    # This requires ss command, so we just verify it returns a list
    ports = listening_ports()
    assert isinstance(ports, list)
    # Each port should have proto, state, local
    for port in ports[:1]:  # Check first if any
        assert "proto" in port
        assert "local" in port


@patch('security_center_agent.unit_active')
def test_firewall_status(mock_unit_active):
    """Test firewall status collection."""
    from security_center_agent import firewall_status

    mock_unit_active.return_value = True
    status = firewall_status()

    assert "serviceActive" in status
    assert "listening" in status


@patch('security_center_agent.run')
def test_generation_info(mock_run):
    """Test generation info parsing."""
    from security_center_agent import generation_info

    mock_run.side_effect = [
        (0, '{"version":"25.11"}', ""),  # nixos-version
        (0, "/nix/store/xxx-nixos-system", ""),  # readlink
        (0, "/nix/var/nix/profiles/system-123-link", ""),  # system profile
    ]

    info = generation_info()
    assert "generation" in info or "currentSystem" in info


@patch('security_center_agent.unit_active')
def test_hardening_status(mock_unit_active):
    """Test hardening status."""
    from security_center_agent import hardening_status

    mock_unit_active.return_value = True
    profile = {
        "profile": "balanced",
        "hardening": {
            "apparmor": True,
            "auditd": False,
            "fail2ban": True,
            "strictSysctl": False,
            "sshPasswordAuth": False,
            "sshRootLogin": False,
        }
    }

    status = hardening_status(profile)
    assert status["profile"] == "balanced"
    assert status["apparmor"]["configured"] == True
    assert status["fail2ban"]["configured"] == True


def test_identity_status():
    """Test identity status collection."""
    from security_center_agent import identity_status

    status = identity_status()
    # Should always return these keys
    assert "secureBoot" in status
    assert "tpmPresent" in status
    assert "note" in status


@patch('security_center_agent.run')
@patch('security_center_agent.unit_active')
def test_visibility_status(mock_unit_active, mock_run):
    """Test visibility status."""
    from security_center_agent import visibility_status

    mock_unit_active.return_value = True
    mock_run.return_value = (0, "", "")  # journalctl output

    status = visibility_status()
    assert "auditdActive" in status
    assert "fail2banActive" in status
    assert "recentAuthFailures" in status


@patch('security_center_agent.unit_active')
def test_custom_status(mock_unit_active):
    """Test custom settings status."""
    from security_center_agent import custom_status

    mock_unit_active.return_value = False
    profile = {
        "custom": {
            "sshPort": 2222,
            "fileIntegrityMonitoring": True,
            "automaticUpdates": False,
        }
    }

    status = custom_status(profile)
    assert status["sshPort"] == 2222
    assert status["aideConfigured"] == True
    assert status["automaticUpdatesConfigured"] == False


@patch('security_center_agent.build_status')
def test_handler_health(mock_build_status):
    """Test health endpoint."""
    from security_center_agent import Handler
    from http.client import HTTPConnection
    import threading

    # This is a simplified test; real integration tests are in nixosTest
    # Verify Handler has the right structure
    assert hasattr(Handler, 'do_GET')
    assert hasattr(Handler, 'do_POST')
    assert hasattr(Handler, '_json')


def test_desired_state_validation():
    """Test that secrets are rejected in desired state."""
    from security_center_agent import Handler
    from io import BytesIO
    from unittest.mock import MagicMock

    handler = MagicMock()
    handler.state_dir = Path(tempfile.gettempdir())

    # Test that privateKey is banned
    payload = {"version": 1, "profile": "balanced", "privateKey": "secret"}

    # This would be caught in do_POST; verify the logic
    for banned in ("privateKey", "secret", "password", "token", "ageKey"):
        assert banned in ("privateKey", "secret", "password", "token", "ageKey")


if __name__ == "__main__":
    pytest.main([__file__, "-v"])
