# Manual Static Analysis Guide for Ekubo Protocol

## Overview

Since automated tools (Slither, Aderyn) don't support the `clz` opcode (Osaka EVM version), this guide provides a structured approach for manual static analysis of the Ekubo Protocol.

## Project Specifications

- **Solidity Version**: 0.8.31-pre.1 (pre-release)
- **EVM Version**: Osaka
- **Special Features**: Uses `clz` (count leading zeros) opcode
- **Optimization**: Via IR with 9,999,999 optimizer runs
- **Total nSLOC**: 6,283 lines

## Key Areas of Focus

### 1. Assembly Block Usage (HIGH PRIORITY)

Per README: "We use a custom storage layout and also regularly use stack values without cleaning bits and make extensive use of assembly for optimization."

**Files with Heavy Assembly Usage:**
- `src/base/FlashAccountant.sol` (232 nSLOC)
- `src/Core.sol` (598 nSLOC)
- `src/extensions/TWAMM.sol` (464 nSLOC)
- `src/extensions/Oracle.sol` (271 nSLOC)
- `src/Router.sol` (256 nSLOC)
- All math libraries in `src/math/`
- All type libraries in `src/types/`

**What to Check:**
- [ ] Uncleaned bits in narrow types (e.g., uint96, uint128)
- [ ] Stack variable cleanliness before assembly blocks
- [ ] Proper masking operations
- [ ] Correct bit shifting operations
- [ ] Memory-safety annotations accuracy

### 2. Storage Layout Collisions (CRITICAL)

Custom storage layout increases collision risk.

**Check These Files:**
- `src/libraries/CoreStorageLayout.sol`
- `src/libraries/TWAMMStorageLayout.sol`
- `src/libraries/FlashAccountantLib.sol`
- `src/libraries/ExposedStorageLib.sol`

**What to Look For:**
- [ ] Storage slot calculations using `keccak256`
- [ ] Potential overlaps between different storage mappings
- [ ] Transient storage slot collisions
- [ ] Offset calculations in packed storage

**Known from Riley Holterhus Audit:**
- ✅ FIXED: `setExtraData()` arbitrary storage write (was Critical)
- ✅ FIXED: TWAMM order state collision with pool state (was Medium)

### 3. Math Operations & Overflow Protection

**Files to Review:**
```
src/math/
├── constants.sol (6)
├── delta.sol (85)
├── exp2.sol (200)
├── fee.sol (18)
├── liquidity.sol (76)
├── sqrtRatio.sol (69)
├── tickBitmap.sol (73)
├── ticks.sol (97) ← Uses clz opcode
├── time.sol (41)
├── timeBitmap.sol (50)
└── twamm.sol (83)
```

**Check For:**
- [ ] Integer overflow/underflow in unchecked blocks
- [ ] Division by zero
- [ ] Rounding errors (should favor protocol)
- [ ] Safe casting between types (int128 ↔ uint128, etc.)
- [ ] Proper bounds checking before casts

**Known Issues:**
- ✅ FIXED: `saleRateDelta` casting overflow (was Medium)
- ✅ FIXED: BasePositions int128 overflow (was Low)

### 4. Flash Loan & Reentrancy

**Files:**
- `src/base/FlashAccountant.sol`
- `src/base/BaseLocker.sol`
- `src/Core.sol`

**Check:**
- [ ] Reentrancy guards effectiveness
- [ ] Transient storage usage for accounting
- [ ] Debt tracking accuracy
- [ ] Lock/unlock mechanism integrity
- [ ] Cross-function reentrancy scenarios

**Known from Audit:**
- ✅ FIXED: `startPayments()` zero balance trick (was Critical)
- Hybrid ERC20/native tokens double-counting (acknowledged risk on Celo)

### 5. Extension Call Points (MEDIUM PRIORITY)

**File:** `src/libraries/ExtensionCallPointsLib.sol` (188 nSLOC)

**Extensions to Review:**
- `src/extensions/MEVCapture.sol` (189)
- `src/extensions/Oracle.sol` (271)
- `src/extensions/TWAMM.sol` (464)

**Check:**
- [ ] Extension initialization security
- [ ] Callback validation
- [ ] Extension freezing prevention
- [ ] Proper access control (`onlyCore` modifier)

**Known Issues:**
- ✅ FIXED: MEVCapture repeated initialization (was High)
- ✅ FIXED: MEVCapture wrong pool type check (was Low)

### 6. Token Wrapper & Payment Flow

**Files:**
- `src/TokenWrapper.sol` (109)
- `src/TokenWrapperFactory.sol` (17)
- `src/base/FlashAccountant.sol` (payment functions)

**Check:**
- [ ] `balanceOf()` call handling
- [ ] ERC20 transfer return value checks
- [ ] Native token (ETH) handling
- [ ] Wrapped token minting/burning
- [ ] Fee-on-transfer token compatibility

### 7. Access Control & Ownership

**Roles:**
- Positions Owner
- RevenueBuybacks Owner  
- BaseNonfungibleToken Owner

**Files:**
- `src/Positions.sol`
- `src/PositionsOwner.sol`
- `src/RevenueBuybacks.sol`
- `src/base/BaseNonfungibleToken.sol`

**Check:**
- [ ] Ownership transfer mechanisms
- [ ] Two-step ownership transfer
- [ ] Function access restrictions
- [ ] Emergency pause capabilities

### 8. Oracle & Price Manipulation

**Files:**
- `src/extensions/Oracle.sol`
- `src/lens/PriceFetcher.sol`

**Check:**
- [ ] TWAP manipulation resistance
- [ ] Observation array bounds
- [ ] Timestamp handling
- [ ] Price calculation accuracy

### 9. TWAMM (Time-Weighted AMM)

**Files:**
- `src/extensions/TWAMM.sol`
- `src/libraries/TWAMMLib.sol`
- `src/math/twamm.sol`

**Check:**
- [ ] Virtual order execution
- [ ] Sale rate delta constraints
- [ ] Order withdrawal blocking
- [ ] Time bitmap operations
- [ ] Rounding in favor of protocol

**Known Issues:**
- ⚠️ ACKNOWLEDGED: Unwithdrawable orders when sale rate delta at max (Medium)
- Users can get bad price in certain conditions (documented known risk)

### 10. Incentives & Merkle Distribution

**Files:**
- `src/Incentives.sol`
- `src/libraries/IncentivesLib.sol`

**Check:**
- [ ] Merkle proof validation
- [ ] Double claiming prevention
- [ ] Bitmap storage for claims
- [ ] Drop funding mechanics

## Checklist by Vulnerability Category

### A. Access Control
- [ ] Review all `onlyOwner` functions
- [ ] Check modifier implementations
- [ ] Verify role-based restrictions
- [ ] Test ownership transfer flows

### B. Arithmetic
- [ ] All division operations (div by zero)
- [ ] All casting operations (overflow)
- [ ] All unchecked blocks (justified?)
- [ ] Rounding directions (favor protocol?)

### C. Reentrancy
- [ ] External calls to untrusted contracts
- [ ] State changes after external calls
- [ ] Cross-function reentrancy
- [ ] Read-only reentrancy

### D. Logic Errors
- [ ] Boundary conditions
- [ ] Edge cases in conditionals
- [ ] Loop termination
- [ ] Fallback logic

### E. Gas Issues
- [ ] Unbounded loops
- [ ] Storage vs memory usage
- [ ] Inefficient operations
- [ ] DoS via gas limits

### F. Token Handling
- [ ] Transfer return values
- [ ] Approve/transfer patterns
- [ ] Balance tracking accuracy
- [ ] Non-standard token behavior

### G. Time Manipulation
- [ ] Block timestamp dependencies
- [ ] Time-based conditions
- [ ] Deadline checks
- [ ] Expiry handling

## Known Issues (Out of Scope)

From Riley Holterhus audit and README:

### Fixed Critical Issues ✅
1. `startPayments()` zero balance exploitation
2. `setExtraData()` arbitrary storage writes

### Fixed High Issues ✅
3. MEVCapture repeated initialization

### Fixed Medium Issues ✅
4. `updateDebt()` nonstandard token misuse
5. TWAMM order/pool state collision
6. `saleRateDelta` casting overflow

### Acknowledged Risks ⚠️
7. Unwithdrawable TWAMM orders at max sale rate
8. Hybrid ERC20/native double-counting (Celo)
9. Extension freezing power (third-party only)
10. TWAMM price not guaranteed
11. Compiler vulnerabilities (0.8.31-pre.1)
12. Non-standard EIP-20 tokens

### Informational
- Incorrect comments (all fixed)
- Gas optimizations (implemented)

## Analysis Tools & Techniques

### Manual Code Review
```bash
# Search for specific patterns
grep -r "assembly" src/ --include="*.sol"
grep -r "unchecked" src/ --include="*.sol"
grep -r "delegatecall\|call\|staticcall" src/ --include="*.sol"
grep -r "clz" src/ --include="*.sol"
```

### Find Assembly Blocks
```bash
# Count assembly blocks per file
find src -name "*.sol" -exec sh -c 'echo -n "{}: "; grep -c "assembly" {}' \;
```

### Find Unsafe Operations
```bash
# Find potential unsafe casts
grep -r "int128\|uint128\|int256\|uint256" src/ --include="*.sol" | grep -E "int[0-9]+\(|uint[0-9]+\("

# Find external calls
grep -r "\.call\|\.delegatecall\|\.staticcall" src/ --include="*.sol"
```

### Type Definitions
```bash
# Review all custom types
ls src/types/*.sol
```

## Testing Strategy

### Run Existing Tests
```bash
forge test
forge test -vvv  # Verbose
forge test --match-test "test_invariant"
```

### Snapshot Testing
```bash
forge snapshot
forge snapshot --diff
```

### Fuzz Testing
```bash
# Run with more iterations
forge test --fuzz-runs 10000
```

### Invariant Testing
```bash
forge test --match-contract "Invariant"
```

## Documentation Review

Essential documents:
- ✅ README.md - Competition details
- ✅ audits/Ekubo-Riley-Holterhus-Audit.md - Previous audit
- ✅ 2025-11-ekubo_V12.md - AI audit findings (out of scope)
- [ ] https://docs.ekubo.org/ - Official docs

## Analysis Workflow

1. **Phase 1: Reconnaissance** (Days 1-2)
   - Read all documentation
   - Understand system architecture
   - Map contract interactions
   - Review previous audits

2. **Phase 2: High-Risk Areas** (Days 3-7)
   - Assembly blocks deep dive
   - Storage layout analysis
   - Math operations review
   - Extension security

3. **Phase 3: Edge Cases** (Days 8-12)
   - Boundary conditions
   - Reentrancy scenarios
   - Gas limit attacks
   - Token edge cases

4. **Phase 4: Integration** (Days 13-18)
   - Cross-contract flows
   - System-level invariants
   - Economic attacks
   - MEV considerations

5. **Phase 5: PoC Development** (Days 19-21)
   - Write runnable PoCs
   - Verify exploits
   - Document findings

## Priority Files (Sorted by Risk × Complexity)

### Critical Priority
1. `src/Core.sol` (598 nSLOC) - Core AMM logic
2. `src/base/FlashAccountant.sol` (232 nSLOC) - Flash loan accounting
3. `src/extensions/TWAMM.sol` (464 nSLOC) - Complex time-based swaps
4. `src/libraries/CoreStorageLayout.sol` (65 nSLOC) - Storage collisions

### High Priority
5. `src/Router.sol` (256 nSLOC) - User entry point
6. `src/extensions/Oracle.sol` (271 nSLOC) - Price manipulation
7. `src/math/exp2.sol` (200 nSLOC) - Complex math
8. `src/base/BasePositions.sol` (184 nSLOC) - Position management

### Medium Priority
9. All other `src/math/*.sol` files
10. All `src/types/*.sol` files
11. Remaining extensions
12. Lens contracts

## Notes Template

For each finding, document:

```markdown
### [SEVERITY] Title

**File**: `src/path/to/file.sol`
**Lines**: X-Y

**Description**:
[Clear description of the issue]

**Impact**:
[What can go wrong]

**PoC**:
```solidity
// Runnable test in test/ folder
```

**Recommendation**:
[How to fix]

**References**:
- Similar issue: [link to previous audit]
- Related code: [other files affected]
```

## Useful Commands

```bash
# Line count per file
find src -name "*.sol" -exec wc -l {} \; | sort -nr

# Find TODO/FIXME comments
grep -r "TODO\|FIXME\|XXX\|HACK" src/

# Check Solidity version
grep -r "pragma solidity" src/

# Find all events
grep -r "event " src/

# Find all errors
grep -r "error " src/
```

## Final Checklist Before Submission

- [ ] All findings have severity classification
- [ ] All High/Medium have runnable PoCs
- [ ] PoCs use provided test suite
- [ ] No mocked contracts in PoCs
- [ ] Impact clearly described
- [ ] Fix recommendations provided
- [ ] Not duplicating V12/Riley audit findings
- [ ] Not reporting acknowledged risks
- [ ] Followed C4 submission guidelines
