#!/bin/bash

# Run Static Analysis on Ekubo Protocol
# Excludes files with CLZ opcode (Osaka EVM - not supported)
#
# Excluded files:
# - src/types/bitmap.sol (2 CLZ uses)
# - src/math/time.sol (1 CLZ use)
# - src/math/ticks.sol (1 CLZ use)

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Ekubo Protocol Static Analysis ===${NC}\n"
echo "Excluding CLZ opcode files (Osaka EVM not supported by tools):"
echo "  - src/types/bitmap.sol"
echo "  - src/math/time.sol"
echo "  - src/math/ticks.sol"
echo ""

# Function to run Aderyn
run_aderyn() {
    echo -e "${GREEN}=== Running Aderyn ===${NC}\n"
    
    if ! command -v aderyn &> /dev/null; then
        echo -e "${RED}Error: Aderyn not found${NC}"
        echo "Install with: cargo install aderyn-cli"
        return 1
    fi
    
    echo "Running Aderyn analysis..."
    aderyn . --output aderyn-report.md
    
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Aderyn completed successfully${NC}"
        echo "Report saved to: aderyn-report.md"
    else
        echo -e "${RED}✗ Aderyn failed${NC}"
        return 1
    fi
    echo ""
}

# Function to run Slither
run_slither() {
    echo -e "${GREEN}=== Running Slither ===${NC}\n"
    
    if ! command -v slither &> /dev/null; then
        echo -e "${RED}Error: Slither not found${NC}"
        echo "Install with: pip3 install slither-analyzer"
        return 1
    fi
    
    echo "Running Slither analysis..."
    
    # Run Slither with config file if it exists
    if [ -f "slither.config.json" ]; then
        slither . --config-file slither.config.json \
            --exclude-dependencies \
            --json slither-report.json \
            --markdown-root slither-report.md \
            2>&1 | tee slither-output.txt
    else
        # Fallback: run with filter-paths
        slither . \
            --filter-paths "lib/|src/types/bitmap.sol|src/math/time.sol|src/math/ticks.sol" \
            --exclude-dependencies \
            --json slither-report.json \
            --markdown-root slither-report.md \
            2>&1 | tee slither-output.txt
    fi
    
    if [ $? -eq 0 ] || [ $? -eq 255 ]; then
        # Exit code 255 means findings were found (not an error)
        echo -e "${GREEN}✓ Slither completed${NC}"
        echo "Reports saved to:"
        echo "  - slither-report.json"
        echo "  - slither-report.md"
        echo "  - slither-output.txt"
    else
        echo -e "${YELLOW}⚠ Slither completed with warnings${NC}"
    fi
    echo ""
}

# Function to run both
run_both() {
    run_aderyn
    aderyn_status=$?
    
    run_slither
    slither_status=$?
    
    echo -e "${BLUE}=== Summary ===${NC}\n"
    
    if [ $aderyn_status -eq 0 ]; then
        echo -e "Aderyn: ${GREEN}✓ Success${NC}"
    else
        echo -e "Aderyn: ${RED}✗ Failed${NC}"
    fi
    
    if [ $slither_status -eq 0 ] || [ $slither_status -eq 255 ]; then
        echo -e "Slither: ${GREEN}✓ Success${NC}"
    else
        echo -e "Slither: ${YELLOW}⚠ Warning${NC}"
    fi
    
    echo ""
    echo "Note: Files with CLZ opcode were excluded from analysis."
    echo "Manual review required for:"
    echo "  - src/types/bitmap.sol"
    echo "  - src/math/time.sol"
    echo "  - src/math/ticks.sol"
}

# Function to show excluded files
show_excluded() {
    echo -e "${YELLOW}=== Files Excluded from Static Analysis ===${NC}\n"
    echo "These files use the CLZ opcode (Osaka EVM) and cannot be analyzed:"
    echo ""
    echo "1. src/types/bitmap.sol"
    echo "   - Line 55: v := sub(256, clz(masked))"
    echo "   - Line 71: v := sub(256, clz(and(masked, sub(0, masked))))"
    echo ""
    echo "2. src/math/time.sol"
    echo "   - Line 23: let msb := sub(255, clz(diff))"
    echo ""
    echo "3. src/math/ticks.sol"
    echo "   - Line 118: msbHigh := sub(255, clz(hi))"
    echo ""
    echo "These files require manual static analysis."
    echo "See MANUAL_ANALYSIS_GUIDE.md for detailed review checklist."
}

# Function to check dependencies
check_dependencies() {
    echo -e "${BLUE}=== Checking Dependencies ===${NC}\n"
    
    deps_ok=true
    
    if command -v aderyn &> /dev/null; then
        echo -e "Aderyn: ${GREEN}✓ Installed${NC} ($(aderyn --version))"
    else
        echo -e "Aderyn: ${RED}✗ Not installed${NC}"
        echo "  Install: cargo install aderyn-cli"
        deps_ok=false
    fi
    
    if command -v slither &> /dev/null; then
        echo -e "Slither: ${GREEN}✓ Installed${NC} ($(slither --version))"
    else
        echo -e "Slither: ${RED}✗ Not installed${NC}"
        echo "  Install: pip3 install slither-analyzer"
        deps_ok=false
    fi
    
    if command -v forge &> /dev/null; then
        echo -e "Forge: ${GREEN}✓ Installed${NC} ($(forge --version | head -1))"
    else
        echo -e "Forge: ${RED}✗ Not installed${NC}"
        deps_ok=false
    fi
    
    echo ""
    
    if [ "$deps_ok" = false ]; then
        echo -e "${RED}Some dependencies are missing${NC}"
        return 1
    else
        echo -e "${GREEN}All dependencies installed${NC}"
        return 0
    fi
}

# Main menu
show_menu() {
    cat << EOF
${GREEN}=== Ekubo Static Analysis Runner ===${NC}

Available commands:
  aderyn      - Run Aderyn only
  slither     - Run Slither only
  both        - Run both Aderyn and Slither (default)
  excluded    - Show files excluded from analysis
  deps        - Check installed dependencies
  help        - Show this menu

Usage: bash scripts/run-static-analysis.sh [command]

EOF
}

# Parse arguments
case "${1:-both}" in
    aderyn)
        run_aderyn
        ;;
    slither)
        run_slither
        ;;
    both)
        run_both
        ;;
    excluded)
        show_excluded
        ;;
    deps|dependencies)
        check_dependencies
        ;;
    help|--help|-h)
        show_menu
        ;;
    *)
        echo -e "${RED}Unknown command: $1${NC}\n"
        show_menu
        exit 1
        ;;
esac
