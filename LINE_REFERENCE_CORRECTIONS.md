# Line Reference Corrections for HIGH-01

**Date:** December 3, 2025  
**File:** `specs/001-security-audit/submission/HIGH-01-TWAMM-DivisionByZero.md`

---

## Issue Identified

The HIGH-01 report contained **incorrect line references** for the vulnerable code in `src/extensions/TWAMM.sol`.

**Root Cause:** The file has **666 lines** (667 with final newline), but the references pointed to lines 660-672, which exceed the file length.

---

## Corrections Applied

### 1. Vulnerable Code Section

**❌ INCORRECT (Old):**
```
Lines 519-523, 528-532
```

**✅ CORRECT (New):**
```
Lines 517-525, 527-535
```

**Actual Code Location:**
- First `if (rewardDelta0 < 0)` block: **Lines 517-525**
- Second `if (rewardDelta1 < 0)` block: **Lines 527-535**

---

### 2. Attack Scenario Section

**❌ INCORRECT (Old):**
```
5. At line 519: rewardDelta0 < 0 (received token0 from swap)
6. At line 523: Division by saleRateToken1() = 0
```

**✅ CORRECT (New):**
```
5. At line 517: rewardDelta0 < 0 (received token0 from swap)
6. At line 523: Division by saleRateToken1() = 0
```

---

### 3. Extension Hooks Section

**❌ INCORRECT (Old):**
```
- beforeSwap() (line 660)
- beforeUpdatePosition() (line 666)
- beforeCollectFees() (line 672)
```

**✅ CORRECT (New):**
```
- beforeSwap() (line 647)
- beforeUpdatePosition() (line 652)
- beforeCollectFees() (line 660)
```

**Actual Code Location:**
- `beforeSwap()` starts at **line 647**
- `beforeUpdatePosition()` starts at **line 652**
- `beforeCollectFees()` starts at **line 660**
- File ends at **line 666** (closing brace)

---

### 4. References Section

**❌ INCORRECT (Old):**
```
- TWAMM Extension: #L519-L532
- Virtual Order Execution: #L386-L595
- Extension Hooks: #L660-L672
```

**✅ CORRECT (New):**
```
- TWAMM Extension: #L517-L535
- Virtual Order Execution: #L386-L592
- Extension Hooks: #L647-L665
```

**Rationale:**
- Vulnerable code: Lines 517-535 (covers both if blocks)
- Virtual order execution function: Lines 386-592 (ends before `locked_6416899205`)
- Extension hooks: Lines 647-665 (all three hook functions)

---

## Verification

```bash
$ wc -l src/extensions/TWAMM.sol
     666 src/extensions/TWAMM.sol

$ grep -n "function beforeSwap" src/extensions/TWAMM.sol
647:    function beforeSwap(Locker, PoolKey memory poolKey, SwapParameters) external override(BaseExtension, IExtension) {

$ grep -n "function beforeUpdatePosition" src/extensions/TWAMM.sol
652:    function beforeUpdatePosition(Locker, PoolKey memory poolKey, PositionId, int128)

$ grep -n "function beforeCollectFees" src/extensions/TWAMM.sol
660:    function beforeCollectFees(Locker, PoolKey memory poolKey, PositionId)

$ grep -n "if (rewardDelta0 < 0)" src/extensions/TWAMM.sol
517:                    if (rewardDelta0 < 0) {

$ grep -n "if (rewardDelta1 < 0)" src/extensions/TWAMM.sol
527:                    if (rewardDelta1 < 0) {
```

---

## Impact on Submission

✅ **No Impact on Validity**

The line number corrections do NOT affect:
- The vulnerability description
- The root cause analysis
- The impact assessment
- The proof of concept
- The recommended fix

The corrections only ensure **accurate code references** for reviewers/judges.

---

## Files Updated

- ✅ `specs/001-security-audit/submission/HIGH-01-TWAMM-DivisionByZero.md`

---

**Correction Status:** ✅ COMPLETE  
**Verified By:** Line number verification against actual source code  
**Date:** December 3, 2025
