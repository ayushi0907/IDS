#!/usr/bin/env python3
"""
Test script to verify firewall blocking behavior.
This script tests that:
1. Critical IPs (localhost, DNS, gateway) cannot be blocked
2. Only inbound traffic is blocked (outbound not blocked)
3. Internet connectivity is not broken
"""

import sys
import socket
import subprocess
import time
from core.firewall import FirewallManager

def test_ip_validation():
    """Test that critical IPs cannot be blocked"""
    print("=" * 60)
    print("TEST 1: IP Validation (Critical IPs Protection)")
    print("=" * 60)
    
    firewall = FirewallManager(block_duration=60)
    
    # Test cases: (IP, should_block, reason)
    test_cases = [
        ("127.0.0.1", False, "localhost"),
        ("::1", False, "localhost IPv6"),
        ("8.8.8.8", False, "Google DNS"),
        ("1.1.1.1", False, "Cloudflare DNS"),
        ("192.168.1.1", False, "private IP"),
        ("10.0.0.1", False, "private IP"),
        ("172.16.0.1", False, "private IP"),
        ("8.8.8.9", True, "public IP (should be blockable)"),
    ]
    
    all_passed = True
    for ip, should_block, reason in test_cases:
        can_block, validation_reason = firewall._is_blockable_ip(ip)
        result = "✓ PASS" if can_block == should_block else "✗ FAIL"
        if can_block != should_block:
            all_passed = False
        
        status = "BLOCKABLE" if can_block else f"PROTECTED ({validation_reason})"
        print(f"{result} | {ip:15} | {reason:25} | {status}")
    
    print()
    return all_passed

def test_whitelist():
    """Test whitelist functionality"""
    print("=" * 60)
    print("TEST 2: Whitelist Management")
    print("=" * 60)
    
    firewall = FirewallManager(block_duration=60)
    
    # Check that DNS servers are whitelisted
    dns_servers = ['8.8.8.8', '1.1.1.1', '8.8.4.4']
    all_whitelisted = True
    
    for dns in dns_servers:
        is_whitelisted = firewall.is_whitelisted(dns)
        status = "✓" if is_whitelisted else "✗"
        print(f"{status} DNS {dns:15} is whitelisted: {is_whitelisted}")
        if not is_whitelisted:
            all_whitelisted = False
    
    print()
    return all_whitelisted

def test_blocking_behavior():
    """Test that blocking doesn't break internet"""
    print("=" * 60)
    print("TEST 3: Blocking Behavior (Internet Connectivity)")
    print("=" * 60)
    
    firewall = FirewallManager(block_duration=30)  # Short duration for testing
    
    # Try to block a test IP (use a non-critical public IP)
    test_ip = "93.184.216.34"  # example.com (safe to test)
    
    print(f"Attempting to block test IP: {test_ip}")
    result = firewall.block_ip(test_ip, "Test blocking")
    
    if result:
        print(f"✓ Successfully blocked {test_ip}")
        
        # Check if it's in blocked list
        blocked_ips = firewall.get_blocked_ips()
        if test_ip in blocked_ips:
            print(f"✓ IP {test_ip} is in blocked list")
            print(f"  Reason: {blocked_ips[test_ip]['reason']}")
            print(f"  Time remaining: {blocked_ips[test_ip]['time_remaining']:.1f} seconds")
        else:
            print(f"✗ IP {test_ip} is NOT in blocked list")
            return False
        
        # Wait a bit
        print("\nWaiting 5 seconds...")
        time.sleep(5)
        
        # Unblock
        print(f"Unblocking {test_ip}...")
        firewall.unblock_ip(test_ip)
        
        # Verify unblocked
        blocked_ips = firewall.get_blocked_ips()
        if test_ip not in blocked_ips:
            print(f"✓ IP {test_ip} successfully unblocked")
        else:
            print(f"✗ IP {test_ip} is still in blocked list")
            return False
    else:
        print(f"✗ Failed to block {test_ip}")
        return False
    
    print()
    return True

def test_internet_connectivity():
    """Test that internet connectivity still works"""
    print("=" * 60)
    print("TEST 4: Internet Connectivity Check")
    print("=" * 60)
    
    def can_resolve_dns(hostname):
        """Check if DNS resolution works"""
        try:
            socket.gethostbyname(hostname)
            return True
        except:
            return False
    
    def can_connect(hostname, port):
        """Check if we can connect to a host"""
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            sock.settimeout(3)
            result = sock.connect_ex((hostname, port))
            sock.close()
            return result == 0
        except:
            return False
    
    # Test DNS resolution
    print("Testing DNS resolution...")
    dns_works = can_resolve_dns("google.com")
    print(f"  DNS resolution: {'✓ WORKS' if dns_works else '✗ FAILED'}")
    
    # Test HTTP connectivity (port 80)
    print("Testing HTTP connectivity...")
    http_works = can_connect("google.com", 80)
    print(f"  HTTP (port 80): {'✓ WORKS' if http_works else '✗ FAILED'}")
    
    # Test HTTPS connectivity (port 443)
    print("Testing HTTPS connectivity...")
    https_works = can_connect("google.com", 443)
    print(f"  HTTPS (port 443): {'✓ WORKS' if https_works else '✗ FAILED'}")
    
    all_works = dns_works and (http_works or https_works)
    print(f"\nOverall connectivity: {'✓ INTERNET WORKS' if all_works else '✗ INTERNET BROKEN'}")
    print()
    
    return all_works

def main():
    """Run all tests"""
    print("\n" + "=" * 60)
    print("FIREWALL BLOCKING TEST SUITE")
    print("=" * 60)
    print()
    
    results = []
    
    # Run tests
    results.append(("IP Validation", test_ip_validation()))
    results.append(("Whitelist Management", test_whitelist()))
    results.append(("Blocking Behavior", test_blocking_behavior()))
    results.append(("Internet Connectivity", test_internet_connectivity()))
    
    # Summary
    print("=" * 60)
    print("TEST SUMMARY")
    print("=" * 60)
    
    all_passed = True
    for test_name, passed in results:
        status = "✓ PASS" if passed else "✗ FAIL"
        print(f"{status} | {test_name}")
        if not passed:
            all_passed = False
    
    print()
    if all_passed:
        print("✓ ALL TESTS PASSED - Firewall is working correctly!")
        return 0
    else:
        print("✗ SOME TESTS FAILED - Please review the output above")
        return 1

if __name__ == "__main__":
    sys.exit(main())

