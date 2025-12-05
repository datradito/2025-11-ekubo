# Assembly Security Checklist

**Purpose**: Systematic verification of all 294 assembly blocks in Ekubo Protocol v2  
**Methodology**: 4-layer analysis (Bit Cleaning, Storage, Arithmetic, External Calls)

---

## Layer 1: Bit Cleaning (Narrow Types)

### Pattern

Functions accepting narrow types (`uint96`, `uint160`, `uint128`) MUST clean upper bits before assembly.

### Vulnerable Example

```solidity
function vulnerable(uint96 amount) external {
    assembly {
        // ❌ Assumes upper 160 bits are zero
        let result := add(amount, 1000)
    }
}
```

### Safe Example

```solidity
function safe(uint96 amount) external {
    // ✅ Solidity cleans bits before assembly
    uint256 cleanAmount = amount;
    assembly {
        let result := add(cleanAmount, 1000)
    }
}
```

### Detection Script

```bash
# Find narrow type parameters in assembly functions
grep -B 5 "assembly {" src/**/*.sol | grep -E "uint(8|16|32|64|96|128|160)"
```

### Per-File Checklist

| File | Assembly Blocks | Narrow Types Found | Status |
|------|-----------------|-------------------|---------|
| FlashAccountant.sol | 10 | [ ] None / [ ] Found | [ ] SAFE / [ ] VULN |
| FlashAccountantLib.sol | 13 | [ ] None / [ ] Found | [ ] SAFE / [ ] VULN |
| Core.sol | 24 | [ ] None / [ ] Found | [ ] SAFE / [ ] VULN |
| ... | ... | ... | ... |

---

## Layer 2: Storage Collision

### Pattern

Custom storage slots MUST NOT collide with:
- Standard Solidity storage (sequential from slot 0)
- OpenZeppelin proxy slots (EIP-1967)
- Other custom layouts

### Vulnerable Example

```solidity
assembly {
    // ❌ Slot 0 collides with first storage variable
    sstore(0, value)
}
```

### Safe Example

```solidity
bytes32 constant CUSTOM_SLOT = keccak256("ekubo.storage.Custom");

assembly {
    // ✅ Hash-based slot prevents collisions
    sstore(CUSTOM_SLOT, value)
}
```

### OpenZeppelin Proxy Slots (FORBIDDEN)

```text
Implementation: keccak256("eip1967.proxy.implementation") - 1
Admin: keccak256("eip1967.proxy.admin") - 1
Beacon: keccak256("eip1967.proxy.beacon") - 1
```

### Detection Script

```bash
# Find all sstore/sload operations
grep -r "sstore\|sload" src/ | grep assembly

# Check storage layout definitions
cat src/libraries/CoreStorageLayout.sol
cat src/libraries/TWAMMStorageLayout.sol
```

### Per-File Checklist

| File | sstore/sload Count | Storage Slots Used | Collisions | Status |
|------|-------------------|-------------------|------------|---------|
| CoreStorageLayout.sol | - | [ ] List slots | [ ] Yes / [ ] No | [ ] SAFE / [ ] VULN |
| TWAMMStorageLayout.sol | - | [ ] List slots | [ ] Yes / [ ] No | [ ] SAFE / [ ] VULN |
| ... | ... | ... | ... | ... |

---

## Layer 3: Unchecked Arithmetic

### Pattern

Assembly bypasses Solidity 0.8+ overflow checks. Manual validation required.

### Vulnerable Example

```solidity
assembly {
    // ❌ No overflow check
    let result := mul(a, b)
}
```

### Safe Example

```solidity
// ✅ Option 1: Use Solidity (preferred)
uint256 result = a * b; // Auto-checked

// ✅ Option 2: Manual check in assembly
assembly {
    let result := mul(a, b)
    if lt(result, a) { revert(0, 0) } // Overflow detection
}
```

### Detection Script

```bash
# Find arithmetic operations in assembly
grep -A 2 "assembly {" src/**/*.sol | grep -E "add\(|sub\(|mul\(|div\("
```

### Per-File Checklist

| File | Assembly Blocks | add/sub/mul/div Found | Overflow Checks | Status |
|------|-----------------|----------------------|-----------------|---------|
| Core.sol | 24 | [ ] Count | [ ] Yes / [ ] No | [ ] SAFE / [ ] VULN |
| ... | ... | ... | ... | ... |

---

## Layer 4: External Call Failure Handling

### Pattern

External calls (`call`, `staticcall`, `delegatecall`) MUST check return value.

### Vulnerable Example (Riley Holterhus Critical 3.1.1)

```solidity
assembly {
    // ❌ balanceOf can return false, but we don't check
    let success := call(gas(), token, 0, ptr, 0x24, ptr, 0x20)
    let balance := mload(ptr) // Assumes success = true
}
```

### Safe Example

```solidity
assembly {
    // ✅ Check call success
    let success := call(gas(), token, 0, ptr, 0x24, ptr, 0x20)
    if iszero(success) { revert(0, 0) }
    
    // ✅ Check return data size
    if lt(returndatasize(), 0x20) { revert(0, 0) }
    
    let balance := mload(ptr)
}
```

### Detection Script

```bash
# Find external calls in assembly
grep -A 5 "assembly {" src/**/*.sol | grep -E "call\(|staticcall\(|delegatecall\("
```

### Per-File Checklist

| File | call/staticcall/delegatecall Found | Success Checked | Returndata Validated | Status |
|------|------------------------------------|-----------------|---------------------|---------|
| FlashAccountant.sol | [ ] Count | [ ] Yes / [ ] No | [ ] Yes / [ ] No | [ ] SAFE / [ ] VULN |
| ... | ... | ... | ... | ... |

---

## High-Priority Files (294 Assembly Blocks)

### Priority 1: Flash Accounting (23 blocks)

- [ ] FlashAccountant.sol (10 blocks)
- [ ] FlashAccountantLib.sol (13 blocks)

**Focus**: Transient storage, reentrancy, external calls

### Priority 2: Core AMM (24 blocks)

- [ ] Core.sol (24 blocks)

**Focus**: Swap logic, solvency, mathematical operations

### Priority 3: Math Libraries (13+ blocks)

- [ ] sqrtRatio.sol (6 blocks)
- [ ] delta.sol (7 blocks)
- [ ] Other math files

**Focus**: Overflow, precision, rounding direction

### Priority 4: Extensions (18+ blocks)

- [ ] Oracle.sol (18 blocks)
- [ ] Other extensions

**Focus**: TWAP manipulation, hook bypass

---

## Assembly Block Inventory

### By File

| File | Total Blocks | Layer 1 | Layer 2 | Layer 3 | Layer 4 | Status |
|------|-------------|---------|---------|---------|---------|---------|
| FlashAccountant.sol | 10 | [ ] | [ ] | [ ] | [ ] | [ ] |
| FlashAccountantLib.sol | 13 | [ ] | [ ] | [ ] | [ ] | [ ] |
| Core.sol | 24 | [ ] | [ ] | [ ] | [ ] | [ ] |
| sqrtRatio.sol | 6 | [ ] | [ ] | [ ] | [ ] | [ ] |
| delta.sol | 7 | [ ] | [ ] | [ ] | [ ] | [ ] |
| Oracle.sol | 18 | [ ] | [ ] | [ ] | [ ] | [ ] |
| ... | ... | ... | ... | ... | ... | ... |
| **TOTAL** | **294** | - | - | - | - | - |

---

## Verification Workflow

### For Each File:

1. **Identify**: Count assembly blocks
2. **Layer 1**: Scan for narrow type parameters
3. **Layer 2**: Scan for sstore/sload operations
4. **Layer 3**: Scan for arithmetic operations
5. **Layer 4**: Scan for external calls
6. **Document**: Record findings in checklist
7. **Test**: Create PoC if vulnerability found

### Automation

Use `scripts/analysis-helpers.sh` for pattern detection:

```bash
# Check narrow types
check_narrow_types_in_assembly "src/base/FlashAccountant.sol"

# Check external calls
check_external_call_handling "src/base/FlashAccountant.sol"

# Check arithmetic
check_unchecked_arithmetic "src/Core.sol"
```

---

## Finding Documentation

### If Vulnerability Found:

1. Create finding report using `contracts/finding-report-template.md`
2. Write PoC test using `contracts/poc-test-template.sol`
3. Cross-check against `known-issues-checklist.md` (US1)
4. Mark task complete in `tasks.md`

### Severity Criteria (Code4rena):

- **Critical/High**: Direct loss of funds, unauthorized access
- **Medium**: Conditional loss, broken functionality
- **Low**: Minor issues, informational

---

## Notes

- **Riley Holterhus Finding 3.1.1**: balanceOf failure (Layer 4) - verify fix still present
- **Riley Holterhus Finding 3.1.2**: setExtraData arbitrary writes (Layer 2) - verify fix
- **ABDK Guidance**: Bit cleaning is HIGH PRIORITY for narrow types
- **Static Analysis**: Aderyn/Slither can detect some patterns, but manual review required

---

## References

- Riley Holterhus Audit: `audits/Ekubo-Riley-Holterhus-Audit.md`
- ABDK Assembly Guidelines: (external reference)
- Trail of Bits Assembly Security: (external reference)
- Analysis Scripts: `scripts/analysis-helpers.sh`
