# Known Issues Checklist

**Purpose**: Document all prior audit findings to establish "do not report" filter  
**Status**: Complete (17 findings documented)  
**Date**: December 2, 2025

---

## Constitution Principle III Compliance

Per spec.md and Constitution Principle III, this checklist MUST be completed BEFORE any vulnerability analysis (US2-US7) to avoid duplicate findings in Code4rena submission.

**Critical Rule**: Any finding similar to those listed below is a KNOWN ISSUE and must NOT be reported.

---

## Riley Holterhus Audit (November 18, 2025)

**Source**: `audits/Ekubo-Riley-Holterhus-Audit.md`  
**Commit Range**: `dca6d24` to `2c32cb9`  
**Total Findings**: 15 (2 Critical, 1 High, 4 Medium, 3 Low, 2 Informational, 3 Gas)

---

### Critical Severity (2 findings)

#### C-1: startPayments() balanceOf Failure Exploitation

**Severity**: Critical  
**Status**: ✅ FIXED (PR 299)

**Description**: The `startPayments()` function silently treats failed `balanceOf()` calls as zero balance, allowing attackers to exploit gas limit attacks (EIP-150 63/64 rule) to credit themselves with existing token balances without transferring anything.

**Affected Files**:
- `src/base/FlashAccountant.sol` (balanceOf implementation)

**Vulnerable Code**:
```solidity
let tokenBalance :=
    mul(
        mload(returnLocation),
        and(
            gt(returndatasize(), 0x1f),
            staticcall(gas(), token, 0x10, 0x24, returnLocation, 0x20)
        )
    )
// ❌ tokenBalance = 0 if call fails
```

**Fix Verification**: Now `startPayments()` becomes no-op if `balanceOf()` fails, preventing zero balance exploitation.

**DO NOT REPORT**: Any variant of balanceOf failure, gas limit attacks, or transient storage manipulation in flash accounting.

---

#### C-2: setExtraData() Arbitrary Storage Writes

**Severity**: Critical  
**Status**: ✅ FIXED (Commits `3695bc3`, `5e41a82`)

**Description**: The `setExtraData()` function allowed arbitrary storage slot writes by accepting unconstrained `poolId` and `positionId`, enabling attackers to drain the contract by writing to critical state.

**Affected Files**:
- `src/Core.sol` (setExtraData function)
- `src/libraries/CoreStorageLayout.sol` (poolPositionsSlot calculation)

**Vulnerable Pattern**:
```solidity
function poolPositionsSlot(PoolId poolId, address owner, PositionId positionId) {
    assembly {
        mstore(0, positionId)
        firstSlot := add(keccak256(0, 32), add(poolId, owner))
        // ❌ Can reach ANY slot with chosen poolId + positionId
    }
}
```

**Fix Verification**: Now uses `keccak256(keccak256(positionId ++ poolId ++ owner) ++ bytes32(1))` preventing collisions.

**DO NOT REPORT**: Any storage collision attack involving setExtraData, poolPositionsSlot, or arbitrary storage writes.

---

### High Severity (1 finding)

#### H-1: MEVCapture Repeated Initialization

**Severity**: High  
**Status**: ✅ FIXED (Commit `a4811d4`)

**Description**: The `beforeInitializePool()` function was missing `onlyCore` modifier, allowing attackers to repeatedly reset `_lastUpdateTime` and `_tickLast`, breaking internal accounting and enabling fee manipulation.

**Affected Files**:
- `src/extensions/MEVCapture.sol` (beforeInitializePool function)

**Impact**: Attackers could force extreme fee accumulation or manipulate tick ranges to capture fees unfairly.

**Fix Verification**: `onlyCore` modifier added to `beforeInitializePool()`.

**DO NOT REPORT**: MEVCapture initialization attacks, missing modifiers, or tick/time manipulation via repeated initialization.

---

### Medium Severity (4 findings)

#### M-1: updateDebt() Non-Standard Token Misuse

**Severity**: Medium  
**Status**: ✅ FIXED (PR 294)

**Description**: The `updateDebt()` function assumed only properly designed tokens would call it, but tokens like SAND with `approveAndCall()` could manipulate debt accounting by making arbitrary calls if first parameter equals `msg.sender`.

**Affected Files**:
- Source file with updateDebt() function

**Fix Verification**: Enforced non-standard calldata encoding (exactly 20 bytes: 4 selector + 16 delta) to prevent unintended token interactions.

**DO NOT REPORT**: Non-standard token interactions with updateDebt(), SAND-like tokens, or arbitrary external calls via token contracts.

---

#### M-2: TWAMM Unwithdrawable Orders (saleRateDelta Constraint)

**Severity**: Medium  
**Status**: ⚠️ ACKNOWLEDGED (Won't fix - gas cost vs impact tradeoff)

**Description**: The `_addConstrainSaleRateDelta()` function constrains NET sale rate delta (not gross), allowing positions to become unwithdrawable if their negative delta is needed to keep net rate within bounds.

**Affected Files**:
- `src/extensions/TWAMM.sol` (_addConstrainSaleRateDelta function)

**Impact**: Users cannot cancel orders if their contribution keeps the net delta within `MAX_ABS_VALUE_SALE_RATE_DELTA`.

**Rationale**: Max sale rate (~13,284 tokens/sec for 18 decimals) requires large capital; griefing attacks are expensive post-PR 300 (minimum order duration increased); primarily affects low-value high-supply tokens.

**DO NOT REPORT**: TWAMM order withdrawal failures, saleRateDelta constraints, or griefing via sale rate limits.

---

#### M-3: TWAMM Storage Collision with Pool State

**Severity**: Medium  
**Status**: ✅ FIXED (Commit `e4cc13f`)

**Description**: TWAMM order state (`keccak256(owner ++ salt ++ orderId)`) could collide with pool state (`poolId = keccak256(poolKey)`) because both use 96-byte hash inputs. Attackers could overwrite order state by constructing `poolKey` such that `token0 = owner`, `token1 = salt`, `config = orderId`.

**Affected Files**:
- `src/libraries/TWAMMStorageLayout.sol` (orderStateSlot, twammPoolStateSlot)

**Fix Verification**: Order state slot now applies offset after hashing, preventing collisions.

**DO NOT REPORT**: TWAMM storage collisions, poolKey manipulation, or order state overwrites.

---

#### M-4: saleRateDelta Casting Overflow

**Severity**: Medium  
**Status**: ✅ FIXED (Commit `d0cabe3`)

**Description**: In Orders contract, `handleLockData()` decoded `saleRateDelta` as `int256` but cast to `int112` unsafely. Large values (e.g., `-type(uint112).max`) would overflow and flip intended action (decrease → increase).

**Affected Files**:
- `src/Orders.sol` (handleLockData function)

**Fix Verification**: Safe cast added to explicitly revert on overflow.

**DO NOT REPORT**: saleRateDelta overflow, int112 casting, or unintended sale rate direction flips.

---

### Low Severity (3 findings)

#### L-1: BasePositions int128 Overflow

**Severity**: Low  
**Status**: ✅ FIXED (Commit `973b99d`)

**Description**: `CALL_TYPE_WITHDRAW` allowed arbitrary `uint128 liquidity`, which when cast to `int128` and negated could overflow, causing `updatePosition()` to add liquidity instead of removing it.

**Affected Files**:
- `src/base/BasePositions.sol` (CALL_TYPE_WITHDRAW case)

**Fix Verification**: Explicit check added that `liquidity <= type(int128).max`.

**DO NOT REPORT**: BasePositions liquidity overflow, int128 casting, or unintended liquidity additions.

---

#### L-2: toDropState() No Masking

**Severity**: Low  
**Status**: ✅ FIXED (Commit `eef6437`)

**Description**: The `toDropState()` function didn't mask `_claimed` before packing, allowing dirty upper bits to affect result. Function was unused.

**Fix Verification**: Function removed entirely.

**DO NOT REPORT**: toDropState() masking issues (function no longer exists).

---

#### L-3: MEVCapture Wrong Pool Type Check

**Severity**: Low  
**Status**: ✅ FIXED (Commit `a4811d4`)

**Description**: `beforeInitializePool()` reverted on `isFullRange()` instead of `isStableswap()`, incorrectly allowing other non-concentrated pool types.

**Affected Files**:
- `src/extensions/MEVCapture.sol` (beforeInitializePool function)

**Fix Verification**: Now reverts if `isStableswap()` is true (correct check).

**DO NOT REPORT**: MEVCapture pool type validation, isFullRange vs isStableswap checks.

---

### Informational (2 findings)

#### I-1: Incorrect Comments in RevenueBuybacksLib

**Severity**: Informational  
**Status**: ✅ FIXED (Commit `038cb39`)

**Description**: Comments incorrectly referred to RevenueBuybacksLib as "Oracle Library".

**Fix Verification**: Comments updated, OracleLib references removed.

**DO NOT REPORT**: Documentation errors in RevenueBuybacksLib.

---

#### I-2: Incorrect MEVCapturePoolState Comment

**Severity**: Informational  
**Status**: ✅ FIXED (Commit `8d3726a`)

**Description**: Comment in `createMEVCapturePoolState()` stated `tickLast << 192` but code did `and(_tickLast, 0xffffffff)`.

**Fix Verification**: Comment corrected to `s = (lastUpdateTime << 224) | tickLast`.

**DO NOT REPORT**: Documentation errors in MEVCapturePoolState.

---

### Gas Optimizations (3 findings)

#### G-1: createTwammPoolState() Bit Shifting

**Severity**: Gas  
**Status**: ✅ FIXED (Commit `f731e7b`)

**Description**: Unnecessary third shift in bit packing logic.

**Fix Verification**: Simplified to `shr(112, shl(144, _saleRateToken0))` and `shl(144, _saleRateToken1)`.

**DO NOT REPORT**: Bit shifting gas optimizations in createTwammPoolState().

---

#### G-2: PoolKey Memory Allocated Twice

**Severity**: Gas  
**Status**: ✅ FIXED (Commits `28ddd70`, `cd7fc65`)

**Description**: Manual memory allocation for `poolKey` in `locked_6416899205()` was redundant (Solidity already allocates).

**Fix Verification**: Manual allocation removed.

**DO NOT REPORT**: PoolKey memory allocation optimizations.

---

#### G-3: accumulatePoolFees() No-Op Lock Calls

**Severity**: Gas  
**Status**: ✅ FIXED (Commit `2598de4`)

**Description**: `accumulatePoolFees()` called `lock()` even when `lastUpdateTime == currentTime` (no-op case).

**Fix Verification**: Early check added to skip `lock()` when no action needed.

**DO NOT REPORT**: Gas optimizations for avoiding no-op lock calls.

---

## V12 Audit (2025-11-ekubo)

**Source**: `2025-11-ekubo_V12.md`  
**Total Findings**: 2 Low (noted in Riley Holterhus audit as upcoming Code4rena contest findings)

---

### Low Severity (2 findings)

#### V12-L1: TokenWrapper Self-Transfer Invariant Violation

**Severity**: Low  
**Status**: ❌ NOT FIXED (verified Dec 2, 2025)

**Description**: The `transfer()` function allows self-transfers without guard. For non-CORE addresses, it subtracts and re-adds `amount`, resulting in zero net change while emitting `Transfer` event. Breaks invariant that recipient balance should increase by amount.

**Affected Files**:
- `src/TokenWrapper.sol` (transfer function, lines 96-117)

**Impact**: Downstream accounting systems may record transfers that didn't change balances.

**Verification**: ❌ No `to == msg.sender` guard exists in current code (lines 96-117)

**DO NOT REPORT**: ❌ This is a VALID LOW finding (NOT fixed) - CAN be reported to Code4rena

---

#### V12-L2: Uncollected Fee Loss on Full Liquidity Removal

**Severity**: Low  
**Status**: ❌ NOT FIXED (verified Dec 2, 2025)

**Description**: When removing all liquidity (`liquidityNext == 0`), `updatePosition()` zeros out `feesPerLiquidityInsideLast` without calculating/transferring outstanding fees, causing fee loss.

**Affected Files**:
- `src/Core.sol` (updatePosition function, lines 430-433)

**Root Cause**: Full-removal code path resets fee checkpoint to (0,0) without invoking fee computation.

**Impact**: LPs forfeit uncollected fees when exiting positions.

**Verification**: ❌ Code still zeros checkpoint without fee computation:
```solidity
if (liquidityNext == 0) {
    position.liquidity = 0;
    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0); // ❌ No fee calc
}
```

**DO NOT REPORT**: ❌ This is a VALID LOW finding (NOT fixed) - CAN be reported to Code4rena

---

## Publicly Known Issues (from README.md)

**Source**: Project documentation  
**Status**: OUT OF SCOPE (per Code4rena rules)

### Known Issue Categories:

1. **Non-Standard Tokens**:
   - Fee-on-transfer tokens
   - Rebasing tokens
   - Tokens with blacklists
   - Tokens with pausable transfers
   - **DO NOT REPORT**: Any issues specific to non-standard ERC20 behavior

2. **Extension Risks**:
   - Third-party extensions can be malicious
   - Hook bypass vulnerabilities in extensions
   - **DO NOT REPORT**: Extension-specific vulnerabilities (unless in Core/official extensions)

3. **TWAMM Limitations**:
   - Full-range liquidity only
   - Known sale rate constraints (documented in M-2)
   - **DO NOT REPORT**: TWAMM design limitations already documented

4. **Compiler Version**:
   - Solidity 0.8.31-pre.1 (pre-release)
   - Not recommended for production
   - **DO NOT REPORT**: Pre-release compiler risks

---

## Additional Known Risks (Riley Holterhus Appendix 4.1)

### Acknowledged Behaviors:

1. **BaseNonfungibleToken Re-Minting**:
   - Burned NFTs can be re-minted by original minter
   - **DO NOT REPORT**: NFT re-minting behavior

2. **Hybrid ERC20/Native Tokens**:
   - Celo, Polygon, zkSync Era issues with native/ERC20 mirrors
   - Celo: Exploitable (contracts cannot deploy as-is)
   - Polygon/zkSync: Mitigated (users should use `address(0)` native token)
   - **DO NOT REPORT**: Hybrid token issues (acknowledged risk)

3. **FlashAccountant Transient Storage**:
   - Theoretical slot collisions impossible (id is small, incremented)
   - Upper 96 bits of hash roots don't collide
   - **DO NOT REPORT**: Transient storage collisions in FlashAccountant

4. **Incentives Bitmap Collision**:
   - Merkle tree collision attacks prevented by circular logic (dropId depends on root)
   - **DO NOT REPORT**: Incentives bitmap collisions

5. **_getPoolFeesPerLiquidityInside() Interpretation**:
   - Return value not absolute quantity, only relative growth matters
   - Initialized ticks set to 1 wei regardless of current tick
   - **DO NOT REPORT**: Fee per liquidity interpretation issues

6. **TokenWrapper coreBalance Increment**:
   - `coreBalance` never decremented (overflow not feasible, no clear exploit)
   - **DO NOT REPORT**: coreBalance increment behavior

7. **TWAMM Pool Stuck Scenarios**:
   - No concrete way found to make `_executeVirtualOrdersFromWithinLock()` revert
   - Boundary conditions tested (MIN_TICK - 1, max sqrtRatio)
   - **DO NOT REPORT**: TWAMM pool stuck scenarios without concrete PoC

8. **RevenueBuybacks Storage Collision**:
   - Ownable owner slot collision impossible (tokens are 20 bytes)
   - Handover slot collision computationally infeasible
   - **DO NOT REPORT**: RevenueBuybacks storage collisions

9. **TWAMM Rounding Behavior**:
   - `remainingSellAmount` rounded up (favors user, not protocol)
   - All other rounding favors protocol
   - **DO NOT REPORT**: TWAMM rounding direction (acknowledged behavior)

10. **memory-safe Annotation Violations**:
    - Some assembly blocks violate memory-safe (e.g., `returndatacopy` in revert)
    - Unlikely to cause issues since they immediately revert
    - **DO NOT REPORT**: memory-safe annotation violations

---

## Verification Tasks (US1 - T008 to T019)

### Checklist Status:

- [X] T008: Template created
- [X] T009: Riley Holterhus C-1 documented (balanceOf failure)
- [X] T010: Riley Holterhus C-2 documented (setExtraData arbitrary writes)
- [X] T011: Riley Holterhus H-1 documented (MEVCapture initialization)
- [X] T012: Riley Holterhus M-1 to M-4 documented (4 Medium findings)
- [X] T013: Riley Holterhus L-1 to L-3 documented (3 Low findings)
- [X] T014: Riley Holterhus I-1 to I-2 documented (2 Informational findings)
- [X] T015: Riley Holterhus G-1 to G-3 documented (3 Gas findings)
- [X] T016: V12 L-1 documented (self-transfer invariant)
- [X] T017: V12 L-2 documented (uncollected fee loss)
- [X] T018: Publicly known issues from README.md documented (4 categories)
- [X] T019: "Do not report" filter rules established

---

## "Do Not Report" Filter Rules

### Rule 1: Exact Duplicates
Any finding that matches a Riley Holterhus or V12 finding description is an EXACT DUPLICATE.

### Rule 2: Variant Duplicates
Any finding exploiting the same ROOT CAUSE as a known issue is a DUPLICATE, even if the attack vector differs.

### Rule 3: Fixed Issues
All Riley Holterhus findings with ✅ FIXED status are DUPLICATES (fixes verified by auditor).

### Rule 4: Acknowledged Issues
Riley Holterhus M-2 (TWAMM saleRateDelta) is ACKNOWLEDGED but still a DUPLICATE if reported.

### Rule 5: Publicly Known Issues
Any issue in README.md "known risks" is OUT OF SCOPE per Code4rena rules.

### Rule 6: Appendix Behaviors
All behaviors in Riley Holterhus Appendix 4.1 are KNOWN and OUT OF SCOPE.

### Rule 7: V12 Verified Issues
V12-L1 and V12-L2 verified as NOT FIXED (Dec 2, 2025):
- ❌ V12-L1 (TokenWrapper self-transfer): VALID LOW - CAN report
- ❌ V12-L2 (Uncollected fee loss): VALID LOW - CAN report
- Both findings are potential submissions but should be enhanced with PoCs

---

## Checkpoint: Known Issues Filter Ready ✅

**Status**: US1 Complete  
**Next Steps**: Proceed to US2 (Critical Vulnerability Detection)  
**Critical Rule**: Cross-check ALL findings against this checklist before documenting
