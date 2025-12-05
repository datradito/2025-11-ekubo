#!/bin/bash

# Manual Static Analysis Helper Scripts for Ekubo Protocol
# Run from project root: bash scripts/analysis-helpers.sh [function_name]

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function: Count assembly blocks
count_assembly() {
    echo -e "${BLUE}=== Assembly Block Analysis ===${NC}\n"
    echo "Files with assembly blocks:"
    find src -name "*.sol" -exec sh -c 'count=$(grep -c "assembly" "$1" 2>/dev/null); if [ "$count" -gt 0 ]; then echo "$1: $count"; fi' _ {} \; | sort -t: -k2 -nr
    echo -e "\nTotal assembly blocks: $(grep -r "assembly" src/ --include="*.sol" | wc -l)"
}

# Function: Find unsafe casts
find_unsafe_casts() {
    echo -e "${YELLOW}=== Potential Unsafe Casts ===${NC}\n"
    grep -rn "int128\|uint128\|int256\|uint256" src/ --include="*.sol" | grep -E "int[0-9]+\(|uint[0-9]+\(" | head -50
    echo -e "\n... (showing first 50 results)"
}

# Function: Find external calls
find_external_calls() {
    echo -e "${RED}=== External Calls (Reentrancy Risk) ===${NC}\n"
    grep -rn "\.call\|\.delegatecall\|\.staticcall" src/ --include="*.sol"
}

# Function: Find unchecked blocks
find_unchecked() {
    echo -e "${YELLOW}=== Unchecked Blocks ===${NC}\n"
    grep -rn "unchecked" src/ --include="*.sol"
}

# Function: Find clz usage
find_clz_usage() {
    echo -e "${BLUE}=== CLZ Opcode Usage ===${NC}\n"
    grep -rn "clz" src/ --include="*.sol"
}

# Function: Storage slot calculations
find_storage_slots() {
    echo -e "${GREEN}=== Storage Slot Calculations ===${NC}\n"
    grep -rn "keccak256\|.slot" src/ --include="*.sol" | grep -i storage
}

# Function: Time dependencies
find_time_deps() {
    echo -e "${YELLOW}=== Time Dependencies ===${NC}\n"
    grep -rn "block.timestamp\|block.number" src/ --include="*.sol"
}

# Function: Find TODOs and FIXMEs
find_todos() {
    echo -e "${RED}=== TODO/FIXME/XXX/HACK Comments ===${NC}\n"
    grep -rn "TODO\|FIXME\|XXX\|HACK" src/ --include="*.sol"
}

# Function: Complex math operations
find_complex_math() {
    echo -e "${BLUE}=== Complex Math Operations ===${NC}\n"
    echo "Files in src/math/:"
    ls -lh src/math/
    echo -e "\nDivision operations:"
    grep -rn " / " src/math/ --include="*.sol" | wc -l
    echo "Multiplication operations:"
    grep -rn " \* " src/math/ --include="*.sol" | wc -l
}

# Function: Access control
find_access_control() {
    echo -e "${GREEN}=== Access Control Modifiers ===${NC}\n"
    grep -rn "onlyOwner\|onlyCore\|modifier" src/ --include="*.sol" | grep modifier
}

# Function: Events and errors
find_events_errors() {
    echo -e "${BLUE}=== Events and Custom Errors ===${NC}\n"
    echo "Events:"
    grep -r "event " src/ --include="*.sol" | wc -l
    echo "Custom Errors:"
    grep -r "error " src/ --include="*.sol" | wc -l
}

# Function: Generate complexity report
generate_complexity_report() {
    echo -e "${GREEN}=== File Complexity Report ===${NC}\n"
    echo "Top 20 files by line count:"
    find src -name "*.sol" -exec wc -l {} \; | sort -nr | head -20
    
    echo -e "\n${YELLOW}Assembly density (assembly blocks per 100 LOC):${NC}"
    for file in $(find src -name "*.sol"); do
        loc=$(wc -l < "$file")
        asm_count=$(grep -c "assembly" "$file" 2>/dev/null || echo "0")
        if [ "$loc" -gt 0 ]; then
            density=$(awk "BEGIN {printf \"%.2f\", ($asm_count / $loc) * 100}")
            if (( $(echo "$density > 5" | bc -l) )); then
                echo "$file: $density% ($asm_count blocks / $loc LOC)"
            fi
        fi
    done | sort -t: -k2 -nr
}

# Function: Find libraries and imports
find_dependencies() {
    echo -e "${BLUE}=== Dependencies and Imports ===${NC}\n"
    grep -rh "^import" src/ --include="*.sol" | sort | uniq -c | sort -nr
}

# Function: Find potential reentrancy
find_reentrancy_patterns() {
    echo -e "${RED}=== Potential Reentrancy Patterns ===${NC}\n"
    echo "External calls followed by state changes (check manually):"
    grep -rn "\.call\|\.transfer\|\.send" src/ --include="*.sol" -A 5 | grep -E "=|storage"
}

# Function: Analyze specific file
analyze_file() {
    if [ -z "$1" ]; then
        echo "Usage: analyze_file <filepath>"
        return
    fi
    
    echo -e "${GREEN}=== Analysis of $1 ===${NC}\n"
    echo "Lines of code: $(wc -l < "$1")"
    echo "Assembly blocks: $(grep -c "assembly" "$1" 2>/dev/null || echo "0")"
    echo "External calls: $(grep -c "\.call\|\.delegatecall\|\.staticcall" "$1" 2>/dev/null || echo "0")"
    echo "Unchecked blocks: $(grep -c "unchecked" "$1" 2>/dev/null || echo "0")"
    echo "Functions: $(grep -c "function " "$1" 2>/dev/null || echo "0")"
    echo "Modifiers: $(grep -c "modifier " "$1" 2>/dev/null || echo "0")"
    echo -e "\n${YELLOW}Function signatures:${NC}"
    grep "function " "$1" | head -20
}

# Function: Show high-risk patterns
find_high_risk_patterns() {
    echo -e "${RED}=== High-Risk Pattern Detection ===${NC}\n"
    
    echo -e "${YELLOW}1. Unchecked array access:${NC}"
    grep -rn "\[" src/ --include="*.sol" | grep -v "memory\|storage" | head -10
    
    echo -e "\n${YELLOW}2. Low-level calls without return check:${NC}"
    grep -rn "\.call\|\.delegatecall" src/ --include="*.sol" -A 1 | grep -v "require\|if\|assert" | head -10
    
    echo -e "\n${YELLOW}3. Direct ether transfers:${NC}"
    grep -rn "\.transfer\|\.send" src/ --include="*.sol"
    
    echo -e "\n${YELLOW}4. Selfdestruct usage:${NC}"
    grep -rn "selfdestruct\|suicide" src/ --include="*.sol"
    
    echo -e "\n${YELLOW}5. Delegatecall usage:${NC}"
    grep -rn "delegatecall" src/ --include="*.sol"
}

# Function: List all public/external functions
list_external_functions() {
    echo -e "${BLUE}=== Public/External Functions ===${NC}\n"
    grep -rh "function.*\(public\|external\)" src/ --include="*.sol" | \
        sed 's/^[[:space:]]*//' | \
        sort | \
        head -50
    echo -e "\n... (showing first 50)"
}

# Function: Generate analysis checklist
generate_checklist() {
    echo -e "${GREEN}=== Manual Analysis Checklist ===${NC}\n"
    
    cat << EOF
Files to Review (Priority Order):

CRITICAL PRIORITY:
[ ] src/Core.sol (598 lines)
[ ] src/base/FlashAccountant.sol (232 lines)
[ ] src/extensions/TWAMM.sol (464 lines)
[ ] src/libraries/CoreStorageLayout.sol (65 lines)

HIGH PRIORITY:
[ ] src/Router.sol (256 lines)
[ ] src/extensions/Oracle.sol (271 lines)
[ ] src/math/exp2.sol (200 lines)
[ ] src/base/BasePositions.sol (184 lines)

MEDIUM PRIORITY:
[ ] src/math/ticks.sol (97 lines) - uses clz
[ ] src/libraries/FlashAccountantLib.sol (152 lines)
[ ] src/libraries/ExtensionCallPointsLib.sol (188 lines)
[ ] src/extensions/MEVCapture.sol (189 lines)

VULNERABILITY CATEGORIES:
[ ] Access Control
[ ] Arithmetic (overflow/underflow)
[ ] Reentrancy
[ ] Storage Collisions
[ ] Gas Limit DoS
[ ] Price Manipulation
[ ] Logic Errors
[ ] Token Handling

EOF
}

# Main menu
show_menu() {
    cat << EOF
${GREEN}=== Ekubo Manual Analysis Helper ===${NC}

Available commands:
  1)  count_assembly          - Count assembly blocks per file
  2)  find_unsafe_casts       - Find potential unsafe type casts
  3)  find_external_calls     - Find external calls (reentrancy risk)
  4)  find_unchecked          - Find unchecked arithmetic blocks
  5)  find_clz_usage          - Find CLZ opcode usage
  6)  find_storage_slots      - Find storage slot calculations
  7)  find_time_deps          - Find time-dependent code
  8)  find_todos              - Find TODO/FIXME comments
  9)  find_complex_math       - Analyze math operations
  10) find_access_control     - Find access control modifiers
  11) find_events_errors      - Count events and errors
  12) generate_complexity_report - Generate file complexity report
  13) find_dependencies       - Show import dependencies
  14) find_reentrancy_patterns - Find potential reentrancy
  15) find_high_risk_patterns - Detect high-risk patterns
  16) list_external_functions - List public/external functions
  17) generate_checklist      - Generate analysis checklist
  18) analyze_file <path>     - Analyze specific file
  all) Run all checks

Usage: bash scripts/analysis-helpers.sh [command] [args]

EOF
}

# Main execution
if [ $# -eq 0 ]; then
    show_menu
    exit 0
fi

case "$1" in
    1|count_assembly) count_assembly ;;
    2|find_unsafe_casts) find_unsafe_casts ;;
    3|find_external_calls) find_external_calls ;;
    4|find_unchecked) find_unchecked ;;
    5|find_clz_usage) find_clz_usage ;;
    6|find_storage_slots) find_storage_slots ;;
    7|find_time_deps) find_time_deps ;;
    8|find_todos) find_todos ;;
    9|find_complex_math) find_complex_math ;;
    10|find_access_control) find_access_control ;;
    11|find_events_errors) find_events_errors ;;
    12|generate_complexity_report) generate_complexity_report ;;
    13|find_dependencies) find_dependencies ;;
    14|find_reentrancy_patterns) find_reentrancy_patterns ;;
    15|find_high_risk_patterns) find_high_risk_patterns ;;
    16|list_external_functions) list_external_functions ;;
    17|generate_checklist) generate_checklist ;;
    18|analyze_file) analyze_file "$2" ;;
    all)
        count_assembly
        echo -e "\n---\n"
        find_clz_usage
        echo -e "\n---\n"
        find_high_risk_patterns
        echo -e "\n---\n"
        generate_complexity_report
        echo -e "\n---\n"
        generate_checklist
        ;;
    *)
        echo "Unknown command: $1"
        show_menu
        exit 1
        ;;
esac
