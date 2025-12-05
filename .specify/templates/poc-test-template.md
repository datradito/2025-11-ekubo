# Proof of Concept Test Template

**Finding ID**: [H/M/L/I/G-##]  
**Test File**: `test/audit/[TestSuiteName].t.sol`  
**Compilation**: [Must compile successfully]  
**Code4rena Requirement**: PoC MUST run in provided Foundry test suite

---

## Test Structure Template

```solidity
// SPDX-License-Identifier: MIT
pragma solidity 0.8.31;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";

// Import in-scope contracts (NO MOCKS ALLOWED)
import {Core} from "src/Core.sol";
import {Router} from "src/Router.sol";
// ... other necessary imports

/**
 * @title [FINDING_ID]_[Description]Test
 * @notice Proof of Concept for finding [FINDING_ID]: [Brief Description]
 * @dev This test demonstrates [vulnerability type] in [affected contract]
 * 
 * Constitution Compliance:
 * - Principle I: [Assembly-First Scrutiny - if applicable]
 * - Principle II: [CLZ Opcode Awareness - if applicable]
 * - Principle III: [Known Issue Check - verified not duplicate]
 * - Principle IV: [Flash Accounting - if applicable]
 * - Principle V: [Math Correctness - if applicable]
 */
contract [FindingID]Test is Test {
    // ============================================================================
    // STATE VARIABLES
    // ============================================================================
    
    // Core contracts
    [ContractType] public [contractName];
    
    // Test accounts
    address public attacker;
    address public victim;
    address public protocol;
    
    // Test tokens (if needed)
    [TokenType] public token0;
    [TokenType] public token1;
    
    // Constants
    uint256 constant INITIAL_BALANCE = 1000 ether;
    
    // ============================================================================
    // SETUP
    // ============================================================================
    
    function setUp() public {
        // Label accounts for better trace output
        attacker = makeAddr("attacker");
        victim = makeAddr("victim");
        protocol = makeAddr("protocol");
        
        vm.label(attacker, "Attacker");
        vm.label(victim, "Victim");
        vm.label(protocol, "Protocol");
        
        // Deploy contracts (MUST use actual implementations, NO MOCKS)
        [contractName] = new [ContractType]([constructor_args]);
        
        // Setup initial state
        vm.deal(attacker, INITIAL_BALANCE);
        vm.deal(victim, INITIAL_BALANCE);
        
        // Additional setup
        [SETUP_CODE]
    }
    
    // ============================================================================
    // POC TEST: [FINDING_ID]
    // ============================================================================
    
    /**
     * @notice Demonstrates [vulnerability description]
     * @dev Attack path:
     *      1. [Step 1]
     *      2. [Step 2]
     *      3. [Step 3]
     * 
     * Expected outcome: [What should happen to prove vulnerability]
     */
    function test_[FINDING_ID]_[VulnerabilityName]() public {
        // ========== ARRANGE ==========
        console.log("=== Setup Initial State ===");
        
        [ARRANGE_CODE]
        
        uint256 balanceBefore = [relevant_balance_check];
        console.log("Balance before attack:", balanceBefore);
        
        // ========== ACT ==========
        console.log("\n=== Execute Attack ===");
        
        vm.startPrank(attacker);
        {
            [ATTACK_CODE]
        }
        vm.stopPrank();
        
        // ========== ASSERT ==========
        console.log("\n=== Verify Impact ===");
        
        uint256 balanceAfter = [relevant_balance_check];
        console.log("Balance after attack:", balanceAfter);
        
        // Assertions proving the vulnerability
        [ASSERTIONS]
        
        console.log("\n✅ PoC Validated: [Brief impact summary]");
    }
    
    // ============================================================================
    // HELPER FUNCTIONS
    // ============================================================================
    
    /**
     * @notice [Helper function description]
     */
    function _helperFunction([params]) internal [modifiers] returns ([return_type]) {
        [IMPLEMENTATION]
    }
    
    // ============================================================================
    // VALIDATION TESTS (Optional - demonstrate fix works)
    // ============================================================================
    
    /**
     * @notice Demonstrates that recommended mitigation prevents the attack
     */
    function test_[FINDING_ID]_MitigationWorks() public {
        // TODO: Implement test showing fix prevents exploit
        vm.skip(true); // Remove when implementing
    }
}
```

---

## Code4rena Compliance Checklist

Before submitting, ensure:

- [ ] **Compiles Successfully**
  ```bash
  forge build
  # Must compile with no errors
  ```

- [ ] **Test Executes Successfully**
  ```bash
  forge test --match-test test_[FINDING_ID] -vvv
  # Must pass (even if it proves vulnerability exists)
  ```

- [ ] **Uses Provided Test Suite**
  - Test file in `test/` directory
  - Inherits from `Test` contract or existing base
  - Uses Foundry cheatcodes correctly

- [ ] **NO MOCKS Used**
  - All contract calls use actual in-scope implementations
  - No MockERC20 or similar (unless project provides mocks)
  - No function mocking via vm.mockCall unless absolutely necessary

- [ ] **NO MOCK CONTRACTS Used**
  - Cannot substitute in-scope contracts with simplified versions
  - Must test actual deployed contract logic

- [ ] **Demonstrates Clear Impact**
  - Console output shows state before/after
  - Assertions prove vulnerability
  - Comments explain attack path

- [ ] **Gas Reporter Compatible** (Optional)
  ```bash
  forge test --match-test test_[FINDING_ID] --gas-report
  ```

---

## Common PoC Patterns

### Pattern 1: Reentrancy Attack

```solidity
contract ReentrancyAttacker {
    TargetContract public target;
    uint256 public attackCount;
    
    function attack() external {
        target.vulnerableFunction();
    }
    
    // Malicious callback
    receive() external payable {
        if (attackCount < MAX_REENTRANCY) {
            attackCount++;
            target.vulnerableFunction();
        }
    }
}
```

### Pattern 2: Integer Overflow/Underflow

```solidity
function test_IntegerOverflow() public {
    uint256 maxValue = type(uint256).max;
    
    // Trigger overflow
    vm.expectRevert(); // Should revert if protected
    uint256 result = maxValue + 1;
}
```

### Pattern 3: Access Control Bypass

```solidity
function test_AccessControlBypass() public {
    vm.prank(attacker); // Not authorized
    
    vm.expectRevert(); // Should revert
    target.privilegedFunction();
}
```

### Pattern 4: Economic Exploit (Price Manipulation)

```solidity
function test_PriceManipulation() public {
    uint256 priceBefore = pool.getPrice();
    
    // Manipulate price
    vm.prank(attacker);
    pool.swap(LARGE_AMOUNT, ...);
    
    uint256 priceAfter = pool.getPrice();
    
    // Prove significant deviation
    assertGt(priceAfter, priceBefore * 2); // 2x price increase
}
```

### Pattern 5: Storage Collision (Assembly)

```solidity
function test_StorageCollision() public {
    // Set value via public interface
    target.setValue(123);
    
    // Verify collision overwrites other storage
    uint256 unrelatedValue = target.getUnrelatedValue();
    
    // If collision exists, unrelatedValue will be affected
    assertEq(unrelatedValue, 123); // Proves collision
}
```

---

## Console Output Best Practices

```solidity
// Use structured logging for clarity
console.log("=== Phase 1: Setup ===");
console.log("Attacker address:", attacker);
console.log("Initial balance:", initialBalance);

console.log("\n=== Phase 2: Attack ===");
console.log("Transaction 1: Deposit", depositAmount);
console.log("Transaction 2: Exploit", exploitAmount);

console.log("\n=== Phase 3: Verify ===");
console.log("Expected loss:", expectedLoss);
console.log("Actual loss:", actualLoss);
console.log("Exploit success:", actualLoss >= expectedLoss);
```

---

## Execution Commands

```bash
# Run single PoC test with maximum verbosity
forge test --match-test test_[FINDING_ID]_[Name] -vvvv

# Run all PoCs for a specific severity
forge test --match-path "test/audit/*" --match-test "test_H" -vv

# Generate gas report for PoC
forge test --match-test test_[FINDING_ID] --gas-report

# Run with specific fork (if needed)
forge test --match-test test_[FINDING_ID] --fork-url $RPC_URL

# Generate trace for debugging
forge test --match-test test_[FINDING_ID] -vvvv > trace.log
```

---

## Exception: High Signal Wardens

Per Code4rena rules, wardens with signal ≥ 0.68 may submit findings without PoC, though PoC is still recommended for clarity.

**If no PoC provided, include**:
- Detailed written attack path
- Specific function calls and parameters
- State transitions explained
- Impact quantification

---

## References

- Code4rena PoC Requirements: [Link]
- Foundry Test Documentation: https://book.getfoundry.sh/forge/tests
- Constitution Principle III: Known Issue Elimination
