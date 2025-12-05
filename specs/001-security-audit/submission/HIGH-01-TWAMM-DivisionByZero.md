# HIGH-01: Division by Zero in TWAMM Reward Rate Calculation

## Severity
**HIGH**

## Description
The TWAMM extension contains a critical division by zero vulnerability in the reward rate calculation logic within `_executeVirtualOrdersFromWithinLock()`. When virtual orders are executed with only one-sided liquidity (e.g., only token0→token1 orders exist), the reward calculation attempts to divide by zero, causing the transaction to revert and effectively bricking the TWAMM functionality for that pool.

## Vulnerable Code
**File**: `src/extensions/TWAMM.sol`  
**Lines**: 
- https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/TWAMM.sol#L517-L525

- https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/TWAMM.sol#L527-L535


```solidity
if (rewardDelta0 < 0) {
    if (rewardRate0Access == 0) {
        rewardRates.value0 = uint256(TWAMMStorageLayout.poolRewardRatesSlot(poolId).load());
    }
    rewardRate0Access = 2;
    rewardRates.value0 += FixedPointMathLib.rawDiv(
        uint256(-rewardDelta0) << 128, state.saleRateToken1()  // ❌ Division by zero!
    );
}

if (rewardDelta1 < 0) {
    if (rewardRate1Access == 0) {
        rewardRates.value1 = uint256(TWAMMStorageLayout.poolRewardRatesSlot(poolId).next().load());
    }
    rewardRate1Access = 2;
    rewardRates.value1 += FixedPointMathLib.rawDiv(
        uint256(-rewardDelta1) << 128, state.saleRateToken0()  // ❌ Division by zero!
    );
}
```

## Root Cause

The vulnerability occurs because the code assumes that if `rewardDelta0 < 0` (token0 was received from swap), then there must be active token1→token0 orders (`saleRateToken1() > 0`). However, this assumption is FALSE in the following scenario:

1. Pool has ONLY token0→token1 orders (saleRateToken1 = 0)
2. These orders swap token0 for token1 over time
3. During execution, the swap gives token0 to the pool (`rewardDelta0 < 0`)
4. Code attempts: `rawDiv(amount, 0)` → **DIVISION BY ZERO**

The logic error stems from confusing the direction of the swap delta with the direction of active orders.

## Attack Scenario

### Scenario 1: One-Sided Market Griefing
```
1. Pool initialized with TWAMM extension
2. User creates token0→token1 DCA order (saleRateToken0 > 0, saleRateToken1 = 0)
3. Time passes, virtual orders need execution
4. Anyone calls: beforeSwap() → lockAndExecuteVirtualOrders() → _executeVirtualOrdersFromWithinLock()
5. At line 517: rewardDelta0 < 0 (received token0 from swap)
6. At line 523: Division by saleRateToken1() = 0
7. Transaction REVERTS
8. Pool is BRICKED - no swaps, no position updates, no fee collection possible
```

### Scenario 2: Permanent Pool Lock
- All TWAMM hooks call `lockAndExecuteVirtualOrders()`:
  - `beforeSwap()` (line 647)
  - `beforeUpdatePosition()` (line 652)
  - `beforeCollectFees()` (line 660)
- Once division by zero occurs, ALL these operations are permanently blocked
- Liquidity providers CANNOT withdraw
- Active orders CANNOT be cancelled
- Fees CANNOT be collected

## Impact

### Critical Impacts:
1. **Pool Bricking**: Entire pool becomes unusable for all participants
2. **Fund Locking**: Liquidity providers cannot withdraw their positions
3. **Order Freeze**: Active DCA orders cannot be updated or cancelled
4. **Fee Loss**: Accumulated fees become inaccessible
5. **Protocol Reputation**: Users lose confidence in TWAMM functionality

### Financial Impact:
- **Direct**: All liquidity locked in affected pool (potentially millions of dollars)
- **Indirect**: Loss of trading volume, fees, and user trust
- **Severity Multiplier**: Affects ALL users in the pool, not just order creators

## Proof of Concept

See `test/POC_High_01_TWAMM_DivisionByZero.t.sol`

## Recommended Mitigation

Add zero-check before division:

```solidity
if (rewardDelta0 < 0) {
    if (rewardRate0Access == 0) {
        rewardRates.value0 = uint256(TWAMMStorageLayout.poolRewardRatesSlot(poolId).load());
    }
    rewardRate0Access = 2;
    
    // ✅ FIX: Check denominator is non-zero
    uint256 saleRate1 = state.saleRateToken1();
    if (saleRate1 > 0) {
        rewardRates.value0 += FixedPointMathLib.rawDiv(
            uint256(-rewardDelta0) << 128, saleRate1
        );
    }
}

if (rewardDelta1 < 0) {
    if (rewardRate1Access == 0) {
        rewardRates.value1 = uint256(TWAMMStorageLayout.poolRewardRatesSlot(poolId).next().load());
    }
    rewardRate1Access = 2;
    
    // ✅ FIX: Check denominator is non-zero
    uint256 saleRate0 = state.saleRateToken0();
    if (saleRate0 > 0) {
        rewardRates.value1 += FixedPointMathLib.rawDiv(
            uint256(-rewardDelta1) << 128, saleRate0
        );
    }
}
```

## References
- TWAMM Extension: https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/TWAMM.sol#L517-L535
- Virtual Order Execution: https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/TWAMM.sol#L386-L592
- Extension Hooks: https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/TWAMM.sol#L647-L665

## Tags
`division-by-zero` `twamm` `high-severity` `pool-bricking` `fund-locking`
