#!/bin/bash

# Safe Static Analysis Runner for Ekubo Protocol
# Handles CLZ opcode incompatibility automatically

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR=".static-analysis-backup"

echo -e "${BLUE}╔═══════════════════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║  Ekubo Protocol - Safe Static Analysis Runner            ║${NC}"
echo -e "${BLUE}╚═══════════════════════════════════════════════════════════╝${NC}\n"

# Cleanup function
cleanup() {
    if [ -d "$BACKUP_DIR" ]; then
        echo -e "\n${YELLOW}Restoring original files...${NC}"
        bash "$SCRIPT_DIR/clz-workaround.sh" restore
    fi
}

# Set trap to restore files on exit
trap cleanup EXIT INT TERM

# Check dependencies
check_deps() {
    echo -e "${BLUE}[1/4] Checking dependencies...${NC}"
    
    local deps_ok=true
    
    if ! command -v aderyn &> /dev/null; then
        echo -e "${YELLOW}  ⚠ Aderyn not installed (install: cargo install aderyn-cli)${NC}"
        deps_ok=false
    else
        echo -e "${GREEN}  ✓ Aderyn installed${NC}"
    fi
    
    if ! command -v slither &> /dev/null; then
        echo -e "${YELLOW}  ⚠ Slither not installed (install: pip3 install slither-analyzer)${NC}"
        deps_ok=false
    else
        echo -e "${GREEN}  ✓ Slither installed${NC}"
    fi
    
    if [ "$deps_ok" = false ]; then
        echo -e "\n${RED}Please install missing dependencies${NC}"
        exit 1
    fi
    
    echo ""
}

# Disable CLZ
prepare_files() {
    echo -e "${BLUE}[2/4] Preparing files (temporarily disabling CLZ opcodes)...${NC}"
    echo -e "${YELLOW}      This is safe - files will be restored automatically${NC}"
    
    bash "$SCRIPT_DIR/clz-workaround.sh" disable
    
    echo ""
}

# Run static analysis
run_analysis() {
    local tool=$1
    
    echo -e "${BLUE}[3/4] Running static analysis with ${tool}...${NC}\n"
    
    case "$tool" in
        aderyn)
            if [ -f "aderyn-report.md" ]; then
                rm -f aderyn-report.md
            fi
            
            aderyn . --output aderyn-report.md
            
            if [ -f "aderyn-report.md" ]; then
                echo -e "\n${GREEN}✓ Aderyn completed${NC}"
                echo -e "  Report: ${BLUE}aderyn-report.md${NC}"
            fi
            ;;
            
        slither)
            if [ -f "slither-report.md" ]; then
                rm -f slither-report.md slither-report.json slither-output.txt
            fi
            
            slither . \
                --exclude-dependencies \
                --filter-paths "lib/" \
                --json slither-report.json \
                --markdown-root slither-report.md \
                2>&1 | tee slither-output.txt || true
            
            echo -e "\n${GREEN}✓ Slither completed${NC}"
            echo -e "  Reports: ${BLUE}slither-report.json, slither-report.md${NC}"
            ;;
            
        both)
            run_analysis aderyn
            echo ""
            run_analysis slither
            ;;
    esac
    
    echo ""
}

# Show results
show_results() {
    echo -e "${BLUE}[4/4] Analysis Results${NC}\n"
    
    echo -e "${GREEN}Generated Reports:${NC}"
    
    if [ -f "aderyn-report.md" ]; then
        local aderyn_issues=$(grep -c "^##" aderyn-report.md 2>/dev/null || echo "0")
        echo -e "  📄 aderyn-report.md (${aderyn_issues} sections)"
    fi
    
    if [ -f "slither-report.md" ]; then
        echo -e "  📄 slither-report.md"
    fi
    
    if [ -f "slither-report.json" ]; then
        echo -e "  📄 slither-report.json"
    fi
    
    echo ""
    echo -e "${YELLOW}Important Notes:${NC}"
    echo -e "  ⚠ CLZ files were analyzed with disabled opcodes"
    echo -e "  ⚠ Manual review still required for:"
    echo -e "     - src/types/bitmap.sol"
    echo -e "     - src/math/time.sol"
    echo -e "     - src/math/ticks.sol"
    echo ""
    echo -e "${GREEN}Next Steps:${NC}"
    echo -e "  1. Review generated reports"
    echo -e "  2. Manually analyze CLZ files (see MANUAL_ANALYSIS_GUIDE.md)"
    echo -e "  3. Cross-reference with previous audits"
    echo ""
}

# Main execution
main() {
    local tool="${1:-both}"
    
    case "$tool" in
        aderyn|slither|both)
            check_deps
            prepare_files
            run_analysis "$tool"
            show_results
            ;;
        help|--help|-h)
            cat << EOF
${GREEN}Safe Static Analysis Runner${NC}

Automatically handles CLZ opcode incompatibility by:
1. Temporarily disabling CLZ opcodes
2. Running static analysis
3. Restoring original files

Usage: bash scripts/safe-static-analysis.sh [tool]

Options:
  aderyn    - Run Aderyn only
  slither   - Run Slither only  
  both      - Run both tools (default)
  help      - Show this help

Example:
  bash scripts/safe-static-analysis.sh both

${YELLOW}Note:${NC} Original files are automatically restored after analysis.

EOF
            ;;
        *)
            echo -e "${RED}Unknown option: $tool${NC}"
            echo "Use 'help' for usage information"
            exit 1
            ;;
    esac
}

main "$@"
