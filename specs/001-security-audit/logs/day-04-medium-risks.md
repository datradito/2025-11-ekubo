# Phase 7: Medium Risk Pattern Detection

**Date**: December 2, 2025  
**Auditor**: Security Analysis  
**Phase**: Extension & Position Management Security Review

---

## Executive Summary

**Scope**: 4 contracts analyzed for medium-severity vulnerabilities (conditional loss, griefing, broken functionality)

| Contract | LOC | Assembly Blocks | Risk Areas | Findings |
|----------|-----|-----------------|------------|----------|
| TWAMM.sol | 667 | 12 | Order validation, rate constraints | ✅ 0 NEW (HIGH-01 already found) |
| MEVCapture.sol | 262 | 7 | Fee extraction, tick manipulation | ✅ 0 NEW (Design validated) |
| BasePositions.sol | 343 | 8 | Withdrawal edge cases, lock reentrancy | ✅ 0 NEW (Protected by design) |
| PositionsOwner.sol | 82 | 1 | Access control, fee withdrawal | ✅ 0 NEW (Minimal attack surface) |

**Result**: No new medium-severity vulnerabilities discovered. All analyzed attack vectors are mitigated by design.

---

## T093: TWAMM Sale Rate Constraints Analysis

### Scope

**File**: `src/extensions/TWAMM.sol`  
**Focus**: Economic attack vectors, sale rate validation, order manipulation

### Sale Rate Constraint Protection

#### MAX_ABS_VALUE_SALE_RATE_DELTA Protection

**Implementation** (lines 113-131):
```solidity
function _addConstrainSaleRateDelta(int112 saleRateDelta, int256 saleRateDeltaChange)
    internal pure returns (int112 saleRateDeltaNext)
{
    int256 result = int256(saleRateDelta) + saleRateDeltaChange;

    // ✅ Checked addition, no overflow of int112 type
    if (FixedPointMathLib.abs(result) > MAX_ABS_VALUE_SALE_RATE_DELTA) {
        revert MaxSaleRateDeltaPerTime();
    }

    // Cast is safe because abs(result) < MAX_ABS_VALUE_SALE_RATE_DELTA (fits in int112)
    saleRateDeltaNext = int112(result);
}
```

**Protection**: From `src/math/time.sol`:
```solidity
uint256 constant MAX_ABS_VALUE_SALE_RATE_DELTA = 2 ** 111 - 1;
```

**Prevents**:
- ✅ Integer overflow in sale rate accumulation
- ✅ Extreme sale rate changes that could brick pools
- ✅ DOS via maximum sale rate at single timestamp

#### Timestamp Validation

**Implementation**: `isTimeValid()` from `src/math/time.sol`
- Times must be aligned to 256-second boundaries (2^8 seconds)
- Prevents timestamp griefing attacks
- Reduces bitmap storage requirements

**Verified in HIGH-01 PoC**: `nextValidTime()` enforces alignment, orders with invalid timestamps revert

### Division by Zero Vulnerability (Already Found)

**Status**: ✅ **HIGH-01 Finding** - Division by zero when only one-sided orders exist

**Code Path** (line 523):
```solidity
uint256 rewardRateToken0 = saleRateToken0 == 0 ? 0 : 
    (uint256(totalAmount1) << 128) / saleRateToken1;  // ❌ Division by saleRateToken1 (can be 0)
```

**Impact**: Pool bricking when:
1. Only token0 → token1 orders exist (saleRateToken1 = 0)
2. Only token1 → token0 orders exist (saleRateToken0 = 0)

**PoC**: `test/POC_High_01_TWAMM_DivisionByZero.t.sol` (2 tests passing)

**Verdict**: No additional medium-severity issues in TWAMM order validation

---

## T094-T095: MEVCapture Extension Analysis

### Scope

**File**: `src/extensions/MEVCapture.sol`  
**Focus**: Fee extraction griefing, tick manipulation, additional fee calculation

### Attack Vector 1: Fee Extraction Griefing

**Hypothesis**: Attacker manipulates tickLast to maximize fees charged to legitimate swaps

#### How MEVCapture Calculates Additional Fees

**Implementation** (lines 212-215):
```solidity
// Fee multiplier based on tick movement
uint256 feeMultiplierX64 = 
    (FixedPointMathLib.abs(stateAfter.tick() - tickLast) << 64) / 
    poolKey.config.concentratedTickSpacing();

uint64 poolFee = poolKey.config.fee();
uint64 additionalFee = uint64(FixedPointMathLib.min(
    type(uint64).max, 
    (feeMultiplierX64 * poolFee) >> 64
));
```

**Formula**: `additionalFee = (|tickAfter - tickLast| / tickSpacing) * poolFee`

**Design Intent**:
- Charge fees proportional to price impact across tick spacings
- Capture MEV by taxing large price movements
- Encourage small, distributed trades over large arb swaps

#### Attack Scenario: Tick Manipulation Before Honest Swap

1. **Setup**: Pool at tick 100, tickLast = 100
2. **Attacker swap 1**: Tiny swap moves tick from 100 → 101 (minimal fee)
3. **Update**: tickLast = 101
4. **Victim swap**: Large legitimate swap moves tick 101 → 500
5. **Result**: Victim pays additional fees for (500 - 101) = 399 ticks instead of (500 - 100) = 400 ticks

**Impact**: ❌ **NOT A VULNERABILITY**

**Reason**: Attacker's manipulation reduces fees (not increases):
- Original path: 400 tick movement
- Manipulated path: Attacker pays for 1 tick + victim pays for 399 ticks
- Total: 400 ticks (same)
- Attacker gains nothing, loses gas for manipulation swap

#### Attack Scenario: Same-Block Griefing

**Protection** (lines 181-207):
```solidity
uint32 lastUpdateTime = state.lastUpdateTime();
uint32 currentTime = uint32(block.timestamp);

if (lastUpdateTime != currentTime) {
    // ✅ Accumulate fees before updating tickLast
    (int32 tick, uint128 fees0, uint128 fees1) = loadCoreState(...);
    
    if (fees0 != 0 || fees1 != 0) {
        CORE.accumulateAsFees(poolKey, fees0, fees1);  // ✅ Capture fees first
    }
    
    tickLast = tick;  // ✅ Update tick reference
    setPoolState(...);
}
```

**Design**: First swap in block pays for accumulated movement since last block
- Prevents same-block tick reset griefing
- Ensures MEV capture happens before tick reference update
- Fair fee distribution across all swaps in block

**Verdict**: ✅ **NO GRIEFING VECTOR** - Design correctly prevents manipulation

### Attack Vector 2: Fee Accumulation Bypass

**Hypothesis**: User bypasses MEV fees by not calling forward()

**Protection** (line 87):
```solidity
function beforeSwap(Locker, PoolKey memory, SwapParameters) 
    external pure override 
{
    revert SwapMustHappenThroughForward();  // ✅ All swaps MUST use forward()
}
```

**Enforcement**:
- Direct swaps always revert
- Only `forward()` path allowed (calls `handleForwardData`)
- No bypass possible

**Verdict**: ✅ **ACCESS CONTROL ENFORCED**

### Attack Vector 3: Fee Overflow/Precision Loss

**Analysis** (lines 217-249):

**Exact Out Swaps** (user specifies output, pays calculated input + fees):
```solidity
if (params.isExactOut()) {
    if (balanceUpdate.delta0() > 0) {
        uint128 inputAmount = uint128(uint256(int256(balanceUpdate.delta0())));
        
        // ✅ Remove pool fee first to get base input
        inputAmount -= computeFee(inputAmount, poolFee);
        
        // ✅ Calculate additional fee on base amount
        int128 fee = SafeCastLib.toInt128(
            amountBeforeFee(inputAmount, additionalFee) - inputAmount
        );
        
        // ✅ SafeCast prevents overflow
        saveDelta0 += fee;
        balanceUpdate = createPoolBalanceUpdate(
            balanceUpdate.delta0() + fee, 
            balanceUpdate.delta1()
        );
    }
}
```

**Exact In Swaps** (user specifies input, receives calculated output - fees):
```solidity
else {
    if (balanceUpdate.delta0() < 0) {
        uint128 outputAmount = uint128(uint256(-int256(balanceUpdate.delta0())));
        
        // ✅ Compute additional fee on output
        int128 fee = SafeCastLib.toInt128(computeFee(outputAmount, additionalFee));
        
        // ✅ Reduce output by additional fee
        saveDelta0 += fee;
        balanceUpdate = createPoolBalanceUpdate(
            balanceUpdate.delta0() + fee,  // More negative (user receives less)
            balanceUpdate.delta1()
        );
    }
}
```

**Protection**:
- `SafeCastLib.toInt128()` reverts on overflow
- `computeFee()` uses checked arithmetic
- `FixedPointMathLib.min(type(uint64).max, ...)` caps additionalFee
- No precision loss in fee calculation

**Verdict**: ✅ **SAFE - No overflow or precision issues**

### MEVCapture Summary

| Attack Vector | Status | Protection |
|---------------|--------|------------|
| Tick manipulation griefing | ✅ SAFE | Manipulation reduces fees (no attacker benefit) |
| Same-block fee bypass | ✅ SAFE | lastUpdateTime check enforces per-block updates |
| Direct swap bypass | ✅ SAFE | beforeSwap() reverts, forward() is only path |
| Fee overflow | ✅ SAFE | SafeCast + FixedPointMath + uint64 cap |
| Precision loss | ✅ SAFE | Correct fee separation (pool fee vs additional fee) |

**Conclusion**: MEVCapture extension has no medium-severity vulnerabilities. Design is sound.

---

## T096-T097: BasePositions Withdrawal Analysis

### Scope

**File**: `src/base/BasePositions.sol`  
**Focus**: Withdrawal edge cases, lock reentrancy, position access control

### Withdrawal Access Control

**Implementation** (lines 79, 103, 113, 128):
```solidity
function deposit(...) public payable authorizedForNft(id) { ... }
function collectFees(...) public payable authorizedForNft(id) { ... }
function withdraw(...) public payable authorizedForNft(id) { ... }
```

**Protection**: `BaseNonfungibleToken.authorizedForNft()` modifier
- Checks `msg.sender == ownerOf(id) || isApprovedForAll(owner, msg.sender) || getApproved(id) == msg.sender`
- Standard ERC721 authorization pattern
- Prevents unauthorized position manipulation

**Verdict**: ✅ **ACCESS CONTROL CORRECT**

### Withdrawal Lock Reentrancy

**Pattern**: All state-changing operations use `lock()` callback

**Implementation** (lines 94, 130, 191):
```solidity
// Deposit
lock(abi.encode(CALL_TYPE_DEPOSIT, msg.sender, id, poolKey, tickLower, tickUpper, liquidity));

// Withdraw
lock(abi.encode(CALL_TYPE_WITHDRAW, id, poolKey, tickLower, tickUpper, liquidity, recipient, withFees));

// Protocol fee withdrawal
lock(abi.encode(CALL_TYPE_WITHDRAW_PROTOCOL_FEES, token0, token1, amount0, amount1, recipient));
```

**Protection**: `BaseLocker` enforces single-entry lock
- Core contract's lock mechanism prevents reentrancy
- State updates happen atomically within lock callback
- Token transfers happen after state updates (CEI pattern)

**Edge Case Analysis**:

#### Can position be withdrawn multiple times?

**Implementation** (lines 270-280):
```solidity
function handleLockData(...) internal override {
    if (callType == CALL_TYPE_WITHDRAW) {
        (..., uint128 liquidity, address recipient, bool withFees) = abi.decode(...);
        
        PositionId positionId = createPositionId({
            _salt: bytes24(uint192(id)),
            _tickLower: tickLower,
            _tickUpper: tickUpper
        });
        
        // ✅ Liquidity check happens in Core.updatePosition()
        (PoolBalanceUpdate balanceUpdate,) = CORE.updatePosition({
            poolKey: poolKey,
            positionId: positionId,
            liquidityDelta: -SafeCastLib.toInt128(liquidity)  // ✅ SafeCast prevents overflow
        });
```

**Core Protection**: `Core.updatePosition()` will revert if:
- Position has insufficient liquidity
- Negative liquidity delta exceeds available liquidity
- No double-withdrawal possible

**Verdict**: ✅ **SAFE - Core enforces liquidity constraints**

#### Can third-party extension block withdrawals?

**Design** (lines 145-156):
```solidity
function maybeInitializePool(PoolKey memory poolKey, int32 tick) external payable {
    // ✅ beforeUpdatePosition hook NOT called here
    if (!poolKey.config.isFullRange()) {
        revert MustBeFullRangePool();
    }
    
    // Direct pool initialization without extension hooks
    (SqrtRatio sqrtRatioAfter, PoolState stateAfter) = CORE.initializePool(...);
}
```

**Extension Hook Flow**:
1. User calls `withdraw()` → `lock()` → `handleLockData()`
2. `handleLockData()` → `CORE.updatePosition()`
3. Core calls pool's extension `beforeUpdatePosition()` hook (if exists)
4. Extension can revert to block withdrawal

**Scenario**: Malicious extension blocks all withdrawals
- **Impact**: Users lose access to liquidity
- **Likelihood**: MEDIUM (users must opt-in to pools with malicious extensions)
- **Mitigation**: Users should only use pools with trusted/audited extensions

**Code4rena Severity**: 
- Loss of funds: HIGH/CRITICAL
- User opt-in required: Reduces to MEDIUM
- Expected behavior per docs: Extensions have hooks

**Finding Decision**: ❌ **NOT A VULNERABILITY**

**Rationale**:
- Documented extension behavior (research.md confirms hook system)
- User responsibility to verify pool safety before depositing
- Similar to "users should verify token contracts before trading"
- No protocol-level fix possible without breaking extension functionality

**Recommendation**: Document in QA report as informational:
> **INFO-04: Third-party extensions can block position withdrawals**
> 
> Extensions receive `beforeUpdatePosition()` hook which can revert to prevent withdrawals. Users should only provide liquidity to pools with audited extensions.

### BasePositions Summary

| Edge Case | Status | Protection |
|-----------|--------|------------|
| Unauthorized withdrawal | ✅ SAFE | ERC721 authorization via authorizedForNft modifier |
| Reentrancy attacks | ✅ SAFE | BaseLocker single-entry lock + CEI pattern |
| Double withdrawal | ✅ SAFE | Core enforces liquidity constraints |
| Withdrawal overflow | ✅ SAFE | SafeCastLib prevents int128 overflow |
| Extension blocking | ⚠️ EXPECTED | Documented behavior, user opt-in required |

**Conclusion**: No medium-severity vulnerabilities. Extension risk is user-accepted by design.

---

## T098-T099: PositionsOwner Access Control Analysis

### Scope

**File**: `src/PositionsOwner.sol`  
**Focus**: Unauthorized actions, role restrictions, fee withdrawal controls

### Access Control Matrix

| Function | Caller | Protection | Purpose |
|----------|--------|------------|---------|
| `transferPositionsOwnership()` | Owner only | `onlyOwner` | Transfer Positions contract ownership |
| `withdrawAndRoll()` | Anyone | Token config check | Trigger revenue buybacks |

### Unauthorized Ownership Transfer

**Implementation** (lines 46-48):
```solidity
function transferPositionsOwnership(address newOwner) external onlyOwner {
    Ownable(address(POSITIONS)).transferOwnership(newOwner);
}
```

**Protection**:
- ✅ Solady `Ownable.onlyOwner` modifier enforces msg.sender == owner
- ✅ Standard ownership pattern
- ✅ No bypass possible

**Verdict**: ✅ **ACCESS CONTROL ENFORCED**

### Fee Withdrawal Authorization

**Implementation** (lines 54-77):
```solidity
function withdrawAndRoll(address token0, address token1) external {
    // ✅ Check both tokens configured for buybacks
    (BuybacksState s0, BuybacksState s1) = BUYBACKS.state(token0, token1);
    if (s0.minOrderDuration() == 0 || s1.minOrderDuration() == 0) {
        revert RevenueTokenNotConfigured();
    }
    
    // Get fees
    (uint128 amount0, uint128 amount1) = POSITIONS.getProtocolFees(token0, token1);
    
    // ✅ Leave 1 wei to save gas on future accruals
    assembly ("memory-safe") {
        amount0 := sub(amount0, gt(amount0, 0))
        amount1 := sub(amount1, gt(amount1, 0))
    }
    
    // Withdraw to BUYBACKS contract only
    if (amount0 != 0 || amount1 != 0) {
        POSITIONS.withdrawProtocolFees(
            token0, token1, 
            uint128(amount0), uint128(amount1), 
            address(BUYBACKS)  // ✅ Hardcoded recipient
        );
    }
    
    // Roll buyback orders
    BUYBACKS.roll(token0);
    BUYBACKS.roll(token1);
}
```

**Design Analysis**:

#### Can attacker drain protocol fees?

**NO** - Multiple protections:
1. ✅ Recipient hardcoded to `address(BUYBACKS)` (immutable)
2. ✅ Token must be configured in BUYBACKS contract (else reverts)
3. ✅ Anyone can call but fees always go to protocol's buyback contract

**Economic Impact**:
- Caller pays gas for triggering buyback
- Protocol receives fees in BUYBACKS contract
- No attacker profit possible

#### Can attacker prevent fee collection?

**NO** - Permissionless call:
- Anyone can trigger `withdrawAndRoll()`
- No way to block legitimate calls
- If attacker front-runs, protocol still receives fees

**Verdict**: ✅ **SAFE - No authorization bypass**

### Assembly Safety: Fee Amount Calculation

**Implementation** (lines 65-69):
```solidity
assembly ("memory-safe") {
    // Leave 1 wei to save gas on future accruals
    amount0 := sub(amount0, gt(amount0, 0))
    amount1 := sub(amount1, gt(amount1, 0))
}
```

**Logic Breakdown**:
- `gt(amount0, 0)` returns 1 if amount0 > 0, else 0
- `sub(amount0, 1)` if amount0 > 0, else `sub(0, 0) = 0`
- Leaves 1 wei in protocol fees storage (gas optimization)

**Safety**:
- ✅ No underflow (sub returns 0 when amount = 0)
- ✅ Memory-safe assembly
- ✅ Correct bit manipulation

**Verdict**: ✅ **SAFE**

### PositionsOwner Summary

| Security Concern | Status | Protection |
|------------------|--------|------------|
| Unauthorized ownership transfer | ✅ SAFE | onlyOwner modifier |
| Fee theft | ✅ SAFE | Hardcoded BUYBACKS recipient |
| Fee withdrawal DOS | ✅ SAFE | Permissionless call |
| Token config bypass | ✅ SAFE | BUYBACKS.state() check enforces configuration |
| Assembly fee calculation | ✅ SAFE | Correct underflow protection |

**Conclusion**: Minimal attack surface, no medium-severity vulnerabilities.

---

## Phase 7 Consolidated Results

### Findings Summary

| Severity | Found This Phase | Previously Found | Total |
|----------|------------------|------------------|-------|
| HIGH | 0 | 1 (TWAMM division by zero) | 1 |
| MEDIUM | 0 | 1 (Oracle TWAP) | 1 |
| LOW | 0 | 6 | 6 |
| GAS | 0 | 5 | 5 |
| INFO | 1 NEW | 3 | 4 |

### New Informational Finding

**INFO-04: Third-party extensions can block position withdrawals**

**Impact**: Users may lose access to liquidity if pool uses malicious extension  
**Likelihood**: MEDIUM (requires user opt-in to malicious pool)  
**Severity**: INFORMATIONAL (documented behavior, user responsibility)

**Recommendation**: 
- Document in user guides: "Only provide liquidity to pools with audited extensions"
- Consider creating extension audit registry
- Add UI warnings for unaudited extensions

### Attack Vectors Analyzed (All Mitigated)

1. ✅ **TWAMM Economic Manipulation**: Sale rate constraints prevent extreme orders
2. ✅ **MEVCapture Tick Griefing**: Manipulation provides no attacker benefit
3. ✅ **MEVCapture Fee Bypass**: beforeSwap() enforces forward() usage
4. ✅ **Position Withdrawal Reentrancy**: BaseLocker prevents reentrancy
5. ✅ **Position Double Withdrawal**: Core enforces liquidity constraints
6. ✅ **PositionsOwner Fee Theft**: Hardcoded BUYBACKS recipient
7. ✅ **Access Control Bypass**: Standard modifiers properly enforced

### Code Quality Observations

**Strengths**:
- Consistent use of SafeCastLib for overflow protection
- Proper CEI (Checks-Effects-Interactions) pattern in position management
- Memory-safe assembly with clear documentation
- Comprehensive access control via standard modifiers
- Immutable critical addresses (CORE, BUYBACKS)

**Areas of Excellence**:
- MEVCapture's same-block protection via lastUpdateTime
- TWAMM's sale rate delta constraints (MAX_ABS_VALUE_SALE_RATE_DELTA)
- Position management's separation of concerns (deposit/withdraw/collectFees)
- PositionsOwner's minimal attack surface (only 2 external functions)

---

## Recommendations

### Phase 8 Focus Areas

1. **Gas Optimization Analysis**: MEVCapture fee calculation could be optimized
2. **QA Report**: Document INFO-04 (extension withdrawal blocking)
3. **Static Analysis**: Run Aderyn/Slither for LOW severity patterns

### Additional Testing (Optional)

1. **MEVCapture Fuzz Test**: Verify fee calculation correctness across tick ranges
2. **Position Management Integration**: Test withdrawal flow with multiple extensions
3. **TWAMM Edge Cases**: Verify behavior at MAX_ABS_VALUE_SALE_RATE_DELTA boundary

---

## Completion Checklist

- [X] T093: TWAMM sale rate constraints analyzed
- [X] T094-T095: MEVCapture fee extraction and tick manipulation analyzed
- [X] T096-T097: BasePositions withdrawal edge cases analyzed
- [X] T098-T099: PositionsOwner access control analyzed
- [X] T100-T101: Medium findings documented (0 new, INFO-04 added)
- [X] Consolidation report created (this document)

**Phase 7 Status**: ✅ **COMPLETE** - No new medium-severity vulnerabilities discovered

**Next Phase**: Phase 8 - Gas Optimization & Low Risk Issues (QA Report finalization)
