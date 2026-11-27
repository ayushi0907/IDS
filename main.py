# ids_project/main.py
#!/usr/bin/env python3
"""
FortressX — CLI entry point.
For the web dashboard, use: python api/server.py
"""
import argparse
import signal
import sys
from pathlib import Path
from core.ids_core import FortressXCore


def load_config(config_file='config.json'):
    """Load configuration from JSON file."""
    import json
    config_path = Path(config_file)
    if config_path.exists():
        try:
            with open(config_path, 'r') as f:
                return json.load(f)
        except Exception as e:
            print(f"Error loading config file: {e}")
    return {}


def main():
    parser = argparse.ArgumentParser(description="FortressX - Intrusion Detection & Prevention System")
    parser.add_argument('--interface', '-i', help="Network interface to monitor")
    parser.add_argument('--log-file', '-l', default='ids.log', help="Log file path")
    parser.add_argument('--db-file', '-d', default='ids.db', help="Database file path")
    parser.add_argument('--block-duration', '-b', type=int, default=600, 
                       help="Block duration in seconds (default: 600)")
    
    args = parser.parse_args()
    
    # Merge CLI args with config file
    config = load_config()
    if args.interface:
        config['interface'] = args.interface
    config['log_file'] = args.log_file
    config['db_file'] = args.db_file
    config['block_duration'] = args.block_duration
    
    # Create IDS instance (uses IDSCore which integrates all modules)
    ids = FortressXCore(config=config)
    
    # Setup signal handlers for graceful shutdown
    def signal_handler(sig, frame):
        print("\nReceived shutdown signal")
        ids.stop()
        sys.exit(0)
    
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)
    
    # Start the IDS
    ids.start()

if __name__ == "__main__":
    main()