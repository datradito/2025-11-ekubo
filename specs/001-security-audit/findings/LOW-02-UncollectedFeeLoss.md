# [LOW] Uncollected Fee Loss on Full Liquidity Removal

**Severity**: Low  
**Status**: New  
**Affects**: `src/Core.sol`

---

### Description

When a liquidity provider removes all liquidity from a position (`liquidityNext == 0`), the `updatePosition()` function zeros out the position's `feesPerLiquidityInsideLast` checkpoint without first calculating or transferring any outstanding fees accrued since the last fee collection.

This causes any fees earned between the last fee collection and full liquidity removal to be permanently lost, as the fee checkpoint is reset to (0, 0) before fees are calculated.

---

### Impact

**Severity: Low**
- Direct financial loss for liquidity providers
- Affects only LPs who remove 100% of position liquidity
- Fees earned during the position's lifetime are forfeited

**Quantified Impact**:
- **Who**: Liquidity providers exiting positions completely
- **When**: On any `updatePosition()` call where `liquidityNext == 0`
- **Amount**: All uncollected fees since last checkpoint update
- **Likelihood**: Medium (LPs frequently remove full liquidity when exiting)

**Example Loss Scenario**:
```
Position liquidity: 1,000,000 units
feesPerLiquidityInsideLast: 100
Current feesPerLiquidityInside: 150 (after trading activity)

Uncollected fees = (150 - 100) * 1,000,000 = 50,000,000 fee units

When LP removes all liquidity:
  - Position liquidity set to 0
  - feesPerLiquidityInsideLast reset to (0, 0)
  - 50,000,000 fee units LOST forever
```

---

### Proof of Concept

**PoC Location**: `test/POC_Low_02_UncollectedFeeLoss.t.sol`

**Execution**:
```bash
forge test --match-contract POC_Low_02_UncollectedFeeLoss -vvv
```

**Scenario**:
1. LP provides liquidity to a position
2. Trading activity occurs, generating fees
3. Fees accrue in `feesPerLiquidityInside` (global counter increases)
4. LP decides to exit completely and calls `updatePosition(liquidityDelta = -entireLiquidity)`
5. Code calculates `liquidityNext = 0`
6. Code path: `if (liquidityNext == 0)` executes
7. Position checkpoint zeroed WITHOUT fee calculation
8. Fees permanently lost

---

### Affected Code

**File**: `src/Core.sol`  
**Lines**: 430-433

```solidity
if (liquidityNext == 0) {
    position.liquidity = 0;
    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0);  // ❌ Fees lost!
} else {
    // Lines 434-437: This DOES calculate fees before updating
    (uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);
    position.liquidity = liquidityNext;
    position.feesPerLiquidityInsideLast =
        feesPerLiquidityInside.sub(feesPerLiquidityFromAmounts(fees0, fees1, liquidityNext));
}
```

**Contrast**: The `else` branch (lines 434-437) properly calculates fees via `position.fees(feesPerLiquidityInside)` before updating the checkpoint, but the `liquidityNext == 0` branch does not.

---

### Root Cause

The full-removal code path (lines 430-433) directly resets the fee checkpoint to `(0, 0)` without:
1. Calling `position.fees(feesPerLiquidityInside)` to calculate uncollected fees
2. Crediting those fees to the position owner
3. Updating token deltas to reflect fee collection

This is inconsistent with the partial-removal path (lines 434-437) which does calculate fees.

---

### Recommended Mitigation

Calculate and transfer uncollected fees before zeroing the checkpoint:

```solidity
if (liquidityNext == 0) {
    // Calculate uncollected fees BEFORE zeroing position
    (uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);
    
    // Credit fees to position owner if non-zero
    if (fees0 > 0 || fees1 > 0) {
        // Update deltas to reflect fee collection
        delta0 -= int256(uint256(fees0));
        delta1 -= int256(uint256(fees1));
    }
    
    // NOW safe to zero the position
    position.liquidity = 0;
    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0);
} else {
    // Existing logic unchanged
    (uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);
    position.liquidity = liquidityNext;
    position.feesPerLiquidityInsideLast =
        feesPerLiquidityInside.sub(feesPerLiquidityFromAmounts(fees0, fees1, liquidityNext));
}
```

**Alternative**: Always calculate fees before updating checkpoint, then set liquidity separately:

```solidity
// Calculate fees for both zero and non-zero cases
(uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);

if (liquidityNext == 0) {
    // Apply fees and zero position
    if (fees0 > 0 || fees1 > 0) {
        delta0 -= int256(uint256(fees0));
        delta1 -= int256(uint256(fees1));
    }
    position.liquidity = 0;
    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0);
} else {
    position.liquidity = liquidityNext;
    position.feesPerLiquidityInsideLast =
        feesPerLiquidityInside.sub(feesPerLiquidityFromAmounts(fees0, fees1, liquidityNext));
}
```

---

### Edge Cases Considered

1. **First-time position (no fees accrued)**: `position.fees()` will return (0, 0), no impact
2. **Position with zero trading activity**: Same as above, no fees lost
3. **Position with active trading**: Fees will be calculated and credited correctly
4. **Gas cost**: Minimal increase (one extra `position.fees()` call)

---

### References

- Related findings: V12-L2 (Code4rena audit)
- Similar patterns: Other AMMs (Uniswap v3) calculate fees before position updates
- Impact: Direct user fund loss (uncollected fees)

---

### Checklist

- [X] PoC test written and passing
- [X] Verified not in known-issues-checklist.md (V12-L2 is NOT FIXED)
- [X] Impact quantified (LP fee loss on full exit)
- [X] Mitigation tested conceptually
- [X] Code4rena severity criteria validated (Low severity - conditional loss)
