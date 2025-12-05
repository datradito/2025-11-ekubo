#!/bin/bash

# Workaround for running static analysis with Osaka EVM incompatibility
# This script temporarily creates cancun-compatible versions of CLZ files

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

BACKUP_DIR=".static-analysis-backup"

echo -e "${YELLOW}=== CLZ Opcode Workaround for Static Analysis ===${NC}\n"

# Function to create backup
create_backup() {
    echo "Creating backups of CLZ files..."
    mkdir -p "$BACKUP_DIR"
    
    cp src/types/bitmap.sol "$BACKUP_DIR/bitmap.sol.bak"
    cp src/math/time.sol "$BACKUP_DIR/time.sol.bak"
    cp src/math/ticks.sol "$BACKUP_DIR/ticks.sol.bak"
    
    echo -e "${GREEN}✓ Backups created${NC}\n"
}

# Function to restore backup
restore_backup() {
    echo "Restoring original files..."
    
    if [ -d "$BACKUP_DIR" ]; then
        cp "$BACKUP_DIR/bitmap.sol.bak" src/types/bitmap.sol
        cp "$BACKUP_DIR/time.sol.bak" src/math/time.sol
        cp "$BACKUP_DIR/ticks.sol.bak" src/math/ticks.sol
        
        rm -rf "$BACKUP_DIR"
        echo -e "${GREEN}✓ Files restored${NC}\n"
    else
        echo -e "${YELLOW}⚠ No backups found${NC}\n"
    fi
}

# Function to comment out CLZ usage
disable_clz() {
    echo "Temporarily disabling CLZ opcodes..."
    
    # Backup first
    create_backup
    
    # Comment out CLZ in bitmap.sol
    sed -i.tmp 's/v := sub(256, clz(masked))/v := 0 \/\/ DISABLED FOR STATIC ANALYSIS: sub(256, clz(masked))/' src/types/bitmap.sol
    sed -i.tmp 's/v := sub(256, clz(and(masked, sub(0, masked))))/v := 0 \/\/ DISABLED FOR STATIC ANALYSIS: sub(256, clz(...))/' src/types/bitmap.sol
    
    # Comment out CLZ in time.sol
    sed -i.tmp 's/let msb := sub(255, clz(diff))/let msb := 0 \/\/ DISABLED FOR STATIC ANALYSIS: sub(255, clz(diff))/' src/math/time.sol
    
    # Comment out CLZ in ticks.sol  
    sed -i.tmp 's/msbHigh := sub(255, clz(hi))/msbHigh := 0 \/\/ DISABLED FOR STATIC ANALYSIS: sub(255, clz(hi))/' src/math/ticks.sol
    
    # Remove .tmp files
    rm -f src/types/bitmap.sol.tmp src/math/time.sol.tmp src/math/ticks.sol.tmp
    
    echo -e "${GREEN}✓ CLZ opcodes disabled${NC}"
    echo -e "${YELLOW}⚠ WARNING: These files are now incorrect for execution!${NC}"
    echo -e "${YELLOW}⚠ Only use for static analysis, then restore immediately!${NC}\n"
}

# Show help
show_help() {
    cat << EOF
${GREEN}=== CLZ Workaround Script ===${NC}

This script helps run static analysis on a codebase using CLZ opcodes
by temporarily disabling them.

Commands:
  disable   - Backup and disable CLZ opcodes (for static analysis)
  restore   - Restore original files with CLZ opcodes
  help      - Show this help message

${YELLOW}IMPORTANT:${NC}
1. Run 'disable' before static analysis
2. Run static analysis tools (Aderyn/Slither)
3. Run 'restore' immediately after

${RED}DO NOT commit disabled files!${NC}

Example workflow:
  bash scripts/clz-workaround.sh disable
  bash scripts/run-static-analysis.sh both
  bash scripts/clz-workaround.sh restore

EOF
}

# Main
case "${1:-help}" in
    disable)
        disable_clz
        ;;
    restore)
        restore_backup
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo -e "${RED}Unknown command: $1${NC}\n"
        show_help
        exit 1
        ;;
esac
