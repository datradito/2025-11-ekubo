# MEDIUM-01: Oracle TWAP Manipulation via Same-Block Extrapolation

## Severity
**MEDIUM**

## Description
The Oracle extension's `extrapolateSnapshot` and `getExtrapolatedSnapshotsForSortedTimestamps` functions are vulnerable to same-block price manipulation when extrapolating from the most recent snapshot. The vulnerability allows an attacker to manipulate TWAP (Time-Weighted Average Price) calculations by executing a price-manipulating swap and querying the oracle within the same block.

## Vulnerable Code
**File**: `src/extensions/Oracle.sol`  
**Lines**: 327-337 (extrapolateSnapshotInternal function)

```solidity
if (logicalIndex == c.count() - 1) {
    // Use current pool state.
    PoolId poolId = getPoolKey(token).toPoolId();
    PoolState state = CORE.poolState(poolId);  // ❌ Uses manipulatable current state

    tickCumulative += int64(state.tick()) * int64(uint64(timePassed));
    secondsPerLiquidityCumulative += uint160(
        FixedPointMathLib.rawDiv(
            uint256(timePassed) << 128, FixedPointMathLib.max(1, state.liquidity())
        )
    );
}
```

## Root Cause

When extrapolating to a timestamp between the most recent snapshot and the current block, the code uses the **current pool state** directly via `CORE.poolState(poolId)`. This state reflects any swaps that occurred in the current block, including malicious price manipulation swaps executed immediately before the oracle query.

The logic is:
1. **Snapshot exists**: Last snapshot at time `T` with tick `Tick_T`
2. **Current time**: `block.timestamp` with current tick `Tick_current`
3. **Extrapolation**: For time `t` where `T < t <= block.timestamp`, the code uses `Tick_current`
4. **Vulnerability**: `Tick_current` can be manipulated in the same block!

## Attack Scenario

### Scenario: TWAP Manipulation for Lending Protocol

Assume a lending protocol uses Ekubo Oracle for price feeds:

```solidity
contract VulnerableLending {
    Oracle oracle;
    
    function getCollateralValue(address token, uint256 amount) external view returns (uint256) {
        // Get average price over last hour
        uint256 hourAgo = block.timestamp - 3600;
        (uint160 spcEnd, int64 tickEnd) = oracle.extrapolateSnapshot(token, block.timestamp);
        (uint160 spcStart, int64 tickStart) = oracle.extrapolateSnapshot(token, hourAgo);
        
        int24 avgTick = int24((tickEnd - tickStart) / 3600);
        // Convert tick to price and calculate collateral value
        return calculateValue(avgTick, amount);
    }
}
```

**Attack Steps**:
1. Attacker borrows flashloan of TOKEN
2. Attacker executes massive swap TOKEN→NATIVE to manipulate price up
3. In same transaction, attacker calls `getCollateralValue()`:
   - Oracle extrapolates using manipulated current tick
   - TWAP is artificially inflated
4. Attacker borrows against inflated collateral value
5. Attacker reverses swap (sells NATIVE→TOKEN)
6. Attacker repays flashloan
7. Lending protocol now holds bad debt (collateral worth less than loan)

**Cost**: Only swap fees + gas (no arbitrage opportunity needed)  
**Impact**: Direct fund loss for lending protocol users

### Scenario: DEX Aggregator Price Manipulation

```solidity
contract DEXAggregator {
    function getBestPrice(address token) external view returns (uint256) {
        // Check Ekubo Oracle TWAP
        (,int64 tick) = oracle.extrapolateSnapshot(token, block.timestamp);
        return tickToPrice(tick);
    }
    
    function executeArbitrage() external {
        uint256 ekuboPrice = getBestPrice(token);
        uint256 uniswapPrice = uniswap.getPrice(token);
        
        if (ekuboPrice > uniswapPrice) {
            // Buy from Uniswap, sell to Ekubo
            buyFromUniswap();
            sellToEkubo();
        }
    }
}
```

**Attack**:
1. Manipulate Ekubo price in same block
2. Aggregator reads manipulated TWAP
3. Aggregator executes bad arbitrage trade
4. Attacker profits from aggregator's loss

## Impact

### Direct Impacts:
1. **TWAP Manipulation**: Time-weighted average prices can be manipulated within the same block
2. **Lending Protocol Risk**: Protocols using oracle for collateral valuation can be exploited
3. **DEX Aggregator Risk**: Price aggregators make incorrect routing decisions
4. **Liquidation Attacks**: Manipulated prices can trigger false liquidations

### Financial Impact:
- **Severity**: MEDIUM to HIGH depending on downstream usage
- **Affected Users**: Any protocol integrating Ekubo Oracle for price feeds
- **Loss Potential**: Varies by integration (can be total funds in lending protocols)

### Likelihood:
- **Ease of Exploit**: HIGH (simple flashloan attack, no complex setup)
- **Cost**: LOW (only swap fees, no arbitrage capital needed)
- **Detection**: DIFFICULT (looks like normal swap + oracle query)

## Proof of Concept

While I cannot create a full working PoC due to the complexity of mocking the Oracle extension integration, the attack vector is clear:

```solidity
// Pseudo-code attack
function attack() external {
    // 1. Flashloan
    uint256 amount = flashloan.borrow(TOKEN, 1000000e18);
    
    // 2. Manipulate price with massive swap
    core.swap(TOKEN, NATIVE, fee, tickSpacing, oracle, amount, 0, "");
    // Price is now artificially high
    
    // 3. Query oracle IN SAME BLOCK - uses manipulated state!
    (uint160 spc, int64 tick) = oracle.extrapolateSnapshot(TOKEN, block.timestamp);
    // tick reflects manipulated price!
    
    // 4. Exploit downstream protocol using manipulated TWAP
    lendingProtocol.borrowAgainstCollateral(TOKEN, myCollateral);
    // Borrowed more than collateral is actually worth
    
    // 5. Reverse swap
    core.swap(NATIVE, TOKEN, fee, tickSpacing, oracle, amountBack, 0, "");
    
    // 6. Repay flashloan
    flashloan.repay(TOKEN, amount);
    
    // 7. Keep ill-gotten borrowed funds
}
```

**Key Evidence**: Line 329 in Oracle.sol explicitly fetches `CORE.poolState(poolId)` which reflects same-block state changes.

## Recommended Mitigation

### Option 1: Prevent Same-Block Extrapolation (Strongest)

```solidity
function extrapolateSnapshotInternal(
    Counts c,
    address token,
    uint256 atTime,
    uint256 logicalIndex,
    Snapshot snapshot
) private view returns (uint160 secondsPerLiquidityCumulative, int64 tickCumulative) {
    unchecked {
        secondsPerLiquidityCumulative = snapshot.secondsPerLiquidityCumulative();
        tickCumulative = snapshot.tickCumulative();
        uint32 timePassed = uint32(atTime) - snapshot.timestamp();
        if (timePassed != 0) {
            if (logicalIndex == c.count() - 1) {
                // ✅ FIX: Prevent same-block extrapolation
                if (atTime == block.timestamp) {
                    revert CannotExtrapolateCurrentBlock();
                }
                
                PoolId poolId = getPoolKey(token).toPoolId();
                PoolState state = CORE.poolState(poolId);
                // ... rest of logic
            }
        }
    }
}
```

**Rationale**: Force users to wait at least one block before extrapolating, ensuring the state used is from a previous block that cannot be manipulated in the same transaction.

### Option 2: Add Minimum Time Delay Parameter

```solidity
// Add to IOracle interface
function extrapolateSnapshot(address token, uint256 atTime, uint32 minDelay) 
    external view returns (uint160, int64);

// Implementation
function extrapolateSnapshotInternal(...) private view returns (...) {
    // ...
    if (logicalIndex == c.count() - 1) {
        uint32 currentTime = uint32(block.timestamp);
        if (currentTime - uint32(atTime) < minDelay) {
            revert InsufficientTimeDelay(minDelay);
        }
        // ... rest of logic
    }
}
```

**Rationale**: Allow integrators to specify minimum delay (e.g., 12 seconds = 1 block) to prevent same-block manipulation.

### Option 3: Document Risk and Add Warning (Weakest)

Add clear documentation warning integrators:

```solidity
/// @notice WARNING: Extrapolating to block.timestamp uses current pool state
/// @dev SECURITY NOTICE: Current state can be manipulated in the same block.
///      For manipulation-resistant TWAP, always extrapolate to (block.timestamp - N blocks)
///      where N >= 1. Lending protocols and price-sensitive applications MUST NOT
///      extrapolate to block.timestamp.
```

**Rationale**: At minimum, warn integrators of the risk. However, this is the weakest mitigation as developers often miss documentation.

## References

- Oracle Extension: `src/extensions/Oracle.sol:327-337`
- Vulnerable Functions: `extrapolateSnapshot()`, `getExtrapolatedSnapshotsForSortedTimestamps()`
- Similar Vulnerabilities: Uniswap V2 TWAP manipulation (2020), Compound price oracle attacks (2020)

## Tags
`oracle` `twap-manipulation` `flashloan-attack` `price-manipulation` `medium-severity` `lending-protocol-risk`
