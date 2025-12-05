# MEDIUM-01: Oracle TWAP Manipulation via Same-Block Extrapolation

## Severity
**MEDIUM**

## Description
The Oracle extension's `extrapolateSnapshot` and `getExtrapolatedSnapshotsForSortedTimestamps` functions are vulnerable to same-block price manipulation when extrapolating from the most recent snapshot. The vulnerability allows an attacker to manipulate TWAP (Time-Weighted Average Price) calculations by executing a price-manipulating swap and querying the oracle within the same block.

## Vulnerable Code
**File**: `https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/Oracle.sol#L327-L337`  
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

See `test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol` for a complete, runnable demonstration of the vulnerability.

**Key Test:** `test_SameBlockTWAPManipulation()`

The PoC demonstrates:
1. Oracle pool setup with initial price at tick 100,000
2. Time advancement of 1 hour to simulate normal trading
3. Price manipulation to tick 500,000 via large swap
4. Query `oracle.extrapolateSnapshot(token, block.timestamp)` in the same block
5. Verification that the returned tick reflects the manipulated price rather than the time-weighted average

**Expected Output:**
```
Safe TWAP tick (from previous block): ~100000
Price manipulated to tick: 500000
Vulnerable TWAP tick (current block): ~500000 (reflects manipulation!)
```

**Key Evidence**: Line 330 in Oracle.sol explicitly fetches `CORE.poolState(poolId)` which reflects same-block state changes.

**Running the PoC:**
```bash
forge test --match-contract POC_Medium_01 -vv
```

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

- Oracle Extension Vulnerable Code: `https://github.com/code-423n4/2025-11-ekubo/blob/bbc87eb26d73700cf886f1b3f06f8a348d9c6aef/src/extensions/Oracle.sol#L327-L337`
- Proof of Concept: `test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol`
- Vulnerable Functions: `extrapolateSnapshot()`, `getExtrapolatedSnapshotsForSortedTimestamps()`
- Similar Vulnerabilities: Uniswap V2 TWAP manipulation (2020), Compound price oracle attacks (2020)

## Tags
`oracle` `twap-manipulation` `flashloan-attack` `price-manipulation` `medium-severity` `lending-protocol-risk`
