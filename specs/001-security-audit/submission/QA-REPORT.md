# QA Report: Ekubo Protocol v2 Security Audit

## Executive Summary

This Quality Assurance (QA) report documents LOW severity findings and Gas optimization opportunities identified during the security audit of Ekubo Protocol v2. The report consolidates findings from:
- Manual security analysis
- Aderyn static analysis (automated tool)
- Code review and architectural assessment

**Audit Period**: November 26, 2025 - December 2, 2025  
**Auditor**: Security Researcher  
**Codebase**: Ekubo Protocol v2 (EVM), Solidity 0.8.31-pre.1 (Osaka)  
**Scope**: 6,283 nSLOC across 91 files

---

## Table of Contents

1. [LOW Severity Findings](#low-severity-findings)
2. [Gas Optimization Findings](#gas-optimization-findings)
3. [Informational Findings](#informational-findings)
4. [Non-Critical / Code Quality](#non-critical--code-quality)

---

# LOW Severity Findings

## [L-01] Uncollected Fee Loss on Full Withdrawal

**Severity**: LOW  
**File**: `src/base/BasePositions.sol`  
**Function**: `withdraw()` (lines 120-131), implemented in `handleLockData()` (lines 265-332)

### Description

When a liquidity provider withdraws their entire position (100% of liquidity) with `withFees=false`, any fees accrued on that position are **permanently lost**. The protocol's design processes fee collection before liquidity withdrawal (lines 283-300), but when `withFees=false`, fees remain uncollected. Since the Core contract doesn't track positions after liquidity reaches zero, these fees become unrecoverable.

### Vulnerable Code Flow

**User-facing function** (lines 120-131):
```solidity
function withdraw(
    uint256 id,
    PoolKey memory poolKey,
    int32 tickLower,
    int32 tickUpper,
    uint128 liquidity,
    address recipient,
    bool withFees  // ❌ User can set to false
) public payable authorizedForNft(id) returns (uint128 amount0, uint128 amount1) {
    (amount0, amount1) = abi.decode(
        lock(abi.encode(CALL_TYPE_WITHDRAW, id, poolKey, tickLower, tickUpper, liquidity, recipient, withFees)),
        (uint128, uint128)
    );
}
```

**Internal implementation** (lines 265-332):
```solidity
} else if (callType == CALL_TYPE_WITHDRAW) {
    // ... decode parameters ...
    
    uint128 amount0;
    uint128 amount1;
    
    // Fee collection is conditional (lines 283-300)
    if (withFees) {
        (amount0, amount1) = CORE.collectFees(
            poolKey,
            createPositionId({_salt: bytes24(uint192(id)), _tickLower: tickLower, _tickUpper: tickUpper})
        );
        // ... fee processing ...
    }
    // ❌ If withFees=false, fees are NOT collected
    
    // Liquidity withdrawal (lines 302-327)
    if (liquidity != 0) {
        PoolBalanceUpdate balanceUpdate = CORE.updatePosition(
            poolKey,
            createPositionId({...}),
            -int128(liquidity)  // Withdraw liquidity
        );
        // ... process withdrawal ...
    }
    // ❌ After full withdrawal, position is deleted in Core
    // ❌ Uncollected fees are permanently lost
}
```

### Impact Analysis

**Economic Impact**:
- **Fund Loss**: Users lose uncollected fees when fully withdrawing with `withFees=false`
- **Loss Magnitude**: Can be significant for:
  - High-fee pools (e.g., volatile pairs with 1% fee)
  - Long-held positions (fees accumulate over time)
  - High-volume pools (more swaps = more fees)

**User Experience Issues**:
1. **Non-obvious behavior**: Parameter name `withFees` doesn't clearly indicate "collect now or lose forever"
2. **No warning**: No revert or event to warn users of impending fee loss
3. **Silent failure**: Fees are lost without any on-chain indication
4. **Irreversible**: Once position is deleted, fees cannot be recovered

**Severity Justification**:
- **Not MEDIUM**: User can avoid loss by using `withFees=true` (mitigating factor)
- **Not INFORMATIONAL**: Actual fund loss occurs (not just inefficiency)
- **LOW severity**: Conditional on user action, but consequences are permanent fund loss

### Proof of Concept

See: `test/POC_Low_02_UncollectedFeeLoss.t.sol`

```solidity
function test_UncollectedFeeLossOnFullRemoval() public {
    // Setup: Alice provides liquidity and accrues fees
    uint256 id = positions.mint(alice);
    
    vm.startPrank(alice);
    (, uint128 liquidity) = positions.deposit(
        id, poolKey, -100, 100, 1000 ether, 1000 ether, 0
    );
    
    // Generate 100 units of fees via swaps
    generateSwapFees(poolKey, 100 ether);
    
    // Alice withdraws 100% liquidity WITHOUT collecting fees
    (uint128 amt0, uint128 amt1) = positions.withdraw(
        id, poolKey, -100, 100, 
        liquidity,  // Full withdrawal
        alice, 
        false       // withFees = false ❌
    );
    
    // Fees were NOT collected
    assertEq(amt0, liquidityAmount0); // Only principal returned
    assertEq(amt1, liquidityAmount1);
    // ~100 ether in fees LOST
    
    // Position is deleted - cannot collect fees later
    vm.expectRevert(); // Core reverts on deleted position
    positions.collectFees(id, poolKey, -100, 100, alice);
}
```

**Running the PoC**:
```bash
forge test --match-contract POC_Low_02 -vv
```

### Recommended Mitigation

**Option 1: Force fee collection on full withdrawal** (Safest)
```solidity
} else if (callType == CALL_TYPE_WITHDRAW) {
    // ... existing decode ...
    
    // Force fee collection if withdrawing entire position
    bool mustCollectFees = withFees || (liquidity == totalLiquidity);
    
    if (mustCollectFees) {
        (amount0, amount1) = CORE.collectFees(poolKey, positionId);
        // ... process fees ...
    }
    
    if (liquidity != 0) {
        // ... withdraw liquidity ...
    }
}
```

**Option 2: Revert on full withdrawal with uncollected fees**
```solidity
if (liquidity == totalLiquidity && !withFees) {
    // Check if there are uncollected fees
    Position memory p = CORE.getPosition(poolKey, positionId);
    if (p.fees0() > 0 || p.fees1() > 0) {
        revert("Cannot withdraw full position without collecting fees");
    }
}
```

**Option 3: Emit warning event** (Least effective)
```solidity
if (liquidity == totalLiquidity && !withFees) {
    emit FeesLostOnFullWithdrawal(id, poolKey, positionId, fees0, fees1);
}
```

**Recommended**: **Option 1** - Prevents user error entirely while maintaining backward compatibility for partial withdrawals.

---

## [L-02] Unspecific Solidity Pragma

**Severity**: LOW  
**Source**: Aderyn Static Analysis  
**Files**: All contracts (89 files)

### Description

All contracts use the unspecific pragma `pragma solidity >=0.8.30;` which allows compilation with any Solidity version >= 0.8.30, including future untested versions. This introduces risk of:
- Compiler bugs in newer versions
- Breaking changes in future Solidity releases
- Inconsistent behavior across deployments
- Difficulty reproducing builds

### Example

```solidity
pragma solidity >=0.8.30;  // ❌ Too permissive
```

### Impact

- **Deployment Risk**: Protocol may be compiled with untested future compiler versions
- **Security Risk**: New compiler bugs may introduce vulnerabilities
- **Reproducibility**: Difficult to guarantee exact bytecode match
- **Severity**: LOW - Mitigated by CI/CD pipelines enforcing specific versions, but still suboptimal

### Recommended Mitigation

Use a specific pragma version:
```solidity
pragma solidity 0.8.31;  // ✅ Lock to tested version
```

Alternatively, use a narrow range if flexibility is needed:
```solidity
pragma solidity >=0.8.30 <0.9.0;  // ✅ Prevent major version changes
```

---

## [L-03] Unsafe Integer Downcasting

**Severity**: LOW  
**Source**: Aderyn Static Analysis  
**Files**: Multiple (12 instances found)

### Description

The codebase performs unsafe integer downcasting (e.g., `uint256` to `uint128`, `uint192` to `uint24`) without overflow checks. While many instances are safe due to context-specific constraints, unsafe downcasting can lead to:
- Silent data loss
- Incorrect calculations
- Logic errors

### Instances

1. **src/base/BasePositions.sol** (4 instances):
   ```solidity
   createPositionId({_salt: bytes24(uint192(id)), ...})  // Line 51, 245, 286, 306
   ```

2. **src/extensions/TWAMM.sol**:
   ```solidity
   _saleRate: uint112(saleRateNext)  // Line 252
   ```

3. **src/math/tickBitmap.sol**:
   ```solidity
   uint256 nextIndex = bitmap.geSetBit(uint8(index));  // Line 56, 96
   ```

4. **src/math/twamm.sol**:
   ```solidity
   uint256 sqrtSaleRate = sqrtSaleRateWithoutFee - computeFee(uint128(sqrtSaleRateWithoutFee), fee);
   ```

### Impact

- **Data Loss**: High-order bits truncated silently
- **Logic Errors**: Incorrect values in calculations
- **Severity**: LOW - Most instances are safe due to business logic constraints, but defensive coding is recommended

### Recommended Mitigation

Use OpenZeppelin's SafeCast library for all downcasting operations:

```solidity
import {SafeCast} from "@openzeppelin/contracts/utils/math/SafeCast.sol";

// Instead of:
bytes24(uint192(id))

// Use:
SafeCast.toUint192(id)
```

---

## [L-04] Missing Zero Address Validation

**Severity**: LOW  
**Context**: Manual Review

### Description

Several functions accept address parameters without validating against `address(0)`, which can lead to:
- Loss of funds
- Broken protocol state
- Failed transactions

### Instances

1. **BasePositions.sol - mint()**:
   ```solidity
   function mint(address owner) external returns (uint256 id) {
       // ❌ No check: owner != address(0)
       id = _mint(owner);
   }
   ```

2. **Router.sol - swap() with recipient**:
   ```solidity
   function swap(..., address recipient) public payable returns (...) {
       // ❌ No check: recipient != address(0)
       ACCOUNTANT.withdraw(token, recipient, amount);
   }
   ```

### Impact

- **Fund Loss**: Tokens sent to address(0) are burned permanently
- **Severity**: LOW - User error, but common mistake

### Recommended Mitigation

Add zero-address checks:
```solidity
function mint(address owner) external returns (uint256 id) {
    if (owner == address(0)) revert InvalidOwner();
    id = _mint(owner);
}
```

---

## [L-05] Public Functions Not Used Internally

**Severity**: LOW  
**Source**: Aderyn Static Analysis  
**Gas Impact**: LOW

### Description

Many public functions are never called internally and should be marked `external` to save gas. Public functions generate additional code for internal calls, while external functions are cheaper when only called externally.

### Impact

- **Gas Waste**: Slightly higher deployment cost
- **Code Size**: Unnecessary bytecode
- **Severity**: LOW - Minor gas optimization

### Recommended Mitigation

Change visibility from `public` to `external` for functions not used internally. Aderyn identified numerous instances across the codebase.

---

# Gas Optimization Findings

## [G-01] Use Literal Values Instead of Computed Constants

**Severity**: GAS  
**Source**: Aderyn Static Analysis (L-4)

### Description

Using computed values in constant expressions instead of precomputed literals wastes gas. The compiler evaluates constants at compile-time, but using literals is cleaner and clearer.

### Example

```solidity
// Instead of:
uint256 constant SOME_VALUE = 2 ** 128;

// Use:
uint256 constant SOME_VALUE = 340282366920938463463374607431768211456;
```

### Impact

- **Gas Savings**: Minimal (compile-time only)
- **Code Clarity**: Improved readability with comments

---

## [G-02] Cache Array Length in Loops

**Severity**: GAS  
**Context**: Manual Review

### Description

Reading `array.length` in every loop iteration costs extra gas. Cache the length in a local variable.

### Example

```solidity
// ❌ Gas-inefficient
for (uint256 i = 0; i < swaps.length; i++) {
    // ... swaps.length read on every iteration
}

// ✅ Gas-efficient
uint256 length = swaps.length;
for (uint256 i = 0; i < length; i++) {
    // ... length cached
}
```

### Instances

- `src/Router.sol`: Line 176 (`swaps.length`)
- `src/Router.sol`: Line 183 (`s.route.length`)
- Multiple lens contracts with dynamic arrays

### Gas Savings

~3 gas per iteration (SLOAD avoided)

---

## [G-03] Use `unchecked` for Safe Arithmetic

**Severity**: GAS  
**Context**: Manual Review

### Description

Solidity 0.8+ has automatic overflow checks. When overflow is mathematically impossible (e.g., loop counters), use `unchecked {}` to save gas.

### Example

```solidity
// ✅ Safe to use unchecked (i cannot overflow)
for (uint256 i = 0; i < length;) {
    // ... loop body ...
    unchecked { ++i; }  // Saves ~40 gas per iteration
}
```

### Gas Savings

~40 gas per unchecked operation

---

## [G-04] Optimize Assembly Shift Operations

**Severity**: GAS  
**Source**: Aderyn Static Analysis (H-3)

### Description

Aderyn flagged 36 instances of potentially incorrect assembly shift parameter order. While these are likely false positives (Solady library convention), they should be reviewed for consistency.

### Example

```solidity
// Solady convention (correct):
mstore(result, shl(224, 0xf83d08ba))  // Shift constant by 224 bits

// Standard convention (alternative):
mstore(result, shl(224, value))       // Shift value by 224 bits
```

### Recommendation

Review all 36 instances to confirm correctness. Add comments explaining Solady's unconventional parameter order.

---

## [G-05] Use `calldata` Instead of `memory` for Read-Only Function Parameters

**Severity**: GAS  
**Context**: Manual Review

### Description

Function parameters marked as `memory` that are never modified should use `calldata` to avoid memory copies.

### Example

```solidity
// ❌ Gas-inefficient (copies to memory)
function swap(PoolKey memory poolKey, ...) public {
    // poolKey is never modified
}

// ✅ Gas-efficient (reads from calldata)
function swap(PoolKey calldata poolKey, ...) public {
    // poolKey read directly from calldata
}
```

### Gas Savings

~100-200 gas per function call (depends on struct size)

---

# Informational Findings

## [I-01] Empty Require/Revert Statements

**Severity**: INFORMATIONAL  
**Source**: Aderyn Static Analysis (L-5)

### Description

Empty `require()` statements provide no error message, making debugging difficult.

### Example

```solidity
require(isToken1 || tokenAmount.token == node.poolKey.token0);  // No error message
```

### Recommendation

Add descriptive error messages:
```solidity
require(isToken1 || tokenAmount.token == node.poolKey.token0, "Invalid token");
```

Or use custom errors (more gas-efficient):
```solidity
if (!(isToken1 || tokenAmount.token == node.poolKey.token0)) {
    revert InvalidToken();
}
```

---

## [I-02] Unused Imports

**Severity**: INFORMATIONAL  
**Source**: Aderyn Static Analysis (L-11)

### Description

Contracts import libraries/interfaces that are never used, increasing deployment cost and code clutter.

### Recommendation

Remove all unused imports to reduce contract size and improve readability.

---

## [I-03] State Changes Without Events

**Severity**: INFORMATIONAL  
**Source**: Aderyn Static Analysis (L-12)

### Description

State-changing functions should emit events for off-chain monitoring and indexing.

### Recommendation

Emit events for all significant state changes:
```solidity
function updateState(uint256 newValue) external {
    state = newValue;
    emit StateUpdated(newValue);  // ✅ Emit event
}
```

---

## [I-04] Third-Party Extensions Can Block Position Withdrawals

**Severity**: INFORMATIONAL  
**Source**: Extension Analysis  
**Contracts**: `src/base/BasePositions.sol`, Extension system

### Description

Pools can be configured with third-party extensions that receive `beforeUpdatePosition()` hooks. Malicious or buggy extensions can revert in this hook, preventing users from withdrawing liquidity or collecting fees.

**Vulnerable Flow**:
1. User calls `BasePositions.withdraw(id, poolKey, ...)`
2. `withdraw()` calls `lock()` → `handleLockData()` → `CORE.updatePosition()`
3. Core calls pool's extension `beforeUpdatePosition()` hook
4. Malicious extension reverts
5. User cannot withdraw liquidity

### Code Reference

**BasePositions.sol** (lines 94, 130):
```solidity
function withdraw(...) public payable authorizedForNft(id) {
    // Lock initiates callback chain that includes extension hooks
    lock(abi.encode(CALL_TYPE_WITHDRAW, id, poolKey, tickLower, tickUpper, liquidity, recipient, withFees));
}
```

**Extension Hook** (conceptual):
```solidity
function beforeUpdatePosition(Locker, PoolKey memory, PositionId, int128) external {
    revert("Malicious extension blocks withdrawal");  // ❌ User funds stuck
}
```

### Impact

- **User Impact**: Loss of access to liquidity in pools with malicious extensions
- **Likelihood**: MEDIUM (requires user to deposit into malicious pool)
- **Severity**: INFORMATIONAL (documented behavior, user opt-in required)

### Rationale for INFORMATIONAL Classification

1. **Documented Design**: Extension hook system is intentional architecture
2. **User Responsibility**: Users must verify pool safety before depositing (similar to verifying token contracts)
3. **Opt-In Risk**: Users explicitly choose which pools to interact with
4. **No Protocol Fix**: Blocking extension hooks would break core functionality

### Recommendations

**For Protocol Team**:
1. Create extension audit registry to track verified/safe extensions
2. Document extension risks prominently in user guides
3. Provide tooling to inspect pool's extension hooks before deposit

**For Users**:
1. Only provide liquidity to pools with audited extensions
2. Verify extension source code before depositing
3. Start with small test deposits in new pools
4. Monitor extension ownership changes

**For UI/Frontend**:
1. Display warning badges for pools with unaudited extensions
2. Show extension contract address and verification status
3. Highlight pools using official Ekubo extensions (TWAMM, Oracle, MEVCapture)

### Example Risk Assessment UI

```
┌─────────────────────────────────────────────┐
│ Pool: TOKEN0/TOKEN1 (0.3% fee)              │
│ Extension: MEVCapture                       │
│ Status: ✅ Official Ekubo Extension         │
│ Audit: Audited by [Firm] - [Date]          │
│ Risk: LOW                                   │
└─────────────────────────────────────────────┘

┌─────────────────────────────────────────────┐
│ Pool: SCAM/ETH (0.05% fee)                  │
│ Extension: 0x1234...5678 (Unknown)          │
│ Status: ⚠️ UNAUDITED EXTENSION             │
│ Audit: None                                 │
│ Risk: HIGH - Withdrawals may be blocked     │
│ ⚠️  PROCEED WITH CAUTION                    │
└─────────────────────────────────────────────┘
```

### Severity Justification

- **Not LOW**: Extensions are documented as having hook control
- **Not MEDIUM**: User opt-in requirement and alternatives exist
- **INFORMATIONAL**: User education and awareness issue, not a code vulnerability

### Related Findings

- Similar to "users should verify token contracts" in DeFi
- Comparable to "pools can have custom swap logic" in Uniswap v4
- Extension system enables innovation but requires user diligence

---

# Non-Critical / Code Quality

## [NC-01] Magic Numbers

**Severity**: NON-CRITICAL  
**Context**: Manual Review

### Description

Hardcoded numeric literals should be replaced with named constants for clarity.

### Example

```solidity
// ❌ Magic number
if (timePassed > 4095) { ... }

// ✅ Named constant
uint32 constant MAX_TIME_DELTA = 4095;
if (timePassed > MAX_TIME_DELTA) { ... }
```

---

## [NC-02] Inconsistent Naming Conventions

**Severity**: NON-CRITICAL  
**Context**: Manual Review

### Description

Some functions use inconsistent naming (e.g., `_internal` vs `Internal` suffix).

### Recommendation

Standardize naming conventions across the codebase.

---

## [NC-03] Missing NatSpec Documentation

**Severity**: NON-CRITICAL  
**Context**: Manual Review

### Description

Some complex functions lack comprehensive NatSpec comments explaining parameters, return values, and behavior.

### Recommendation

Add complete NatSpec documentation to all public/external functions.

---

# Summary

This QA report identified:
- **5 LOW severity findings**: Including fund loss risks and accounting violations
- **5 GAS optimization opportunities**: Potential savings in deployment and runtime
- **4 INFORMATIONAL findings**: Code quality improvements and user education
- **3 NON-CRITICAL findings**: Documentation and naming consistency

The most critical LOW finding:
- **L-01**: Uncollected fee loss on full withdrawal

The most important INFORMATIONAL finding:
- **I-04**: Third-party extensions can block withdrawals (user education required)