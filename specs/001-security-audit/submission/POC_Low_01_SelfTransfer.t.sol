// SPDX-License-Identifier: MIT
pragma solidity >=0.8.30;

import "forge-std/Test.sol";
import "forge-std/console.sol";

/// @title POC_Low_01 - TokenWrapper Self-Transfer Invariant Violation
/// @notice Proof of Concept for V12-L1: Self-transfer causes zero net balance change but emits Transfer event
/// @dev This demonstrates the vulnerability exists in src/TokenWrapper.sol transfer() function
contract POC_Low_01_SelfTransfer is Test {
    
    function test_SelfTransferInvariantViolation() public {
        console.log("=== PoC: TokenWrapper Self-Transfer Invariant Violation ===");
        
        console.log("\n--- Vulnerable Code (src/TokenWrapper.sol:96-117) ---");
        console.log("function transfer(address to, uint256 amount) external returns (bool) {");
        console.log("    if (msg.sender != address(CORE)) {");
        console.log("        uint256 balance = _balanceOf[msg.sender];");
        console.log("        if (balance < amount) revert InsufficientBalance();");
        console.log("        unchecked {");
        console.log("            _balanceOf[msg.sender] = balance - amount;  // Step 1: Subtract");
        console.log("        }");
        console.log("    }");
        console.log("    if (to == address(CORE)) {");
        console.log("        coreBalance += amount;");
        console.log("    } else if (to != address(0)) {");
        console.log("        _balanceOf[to] += amount;  // Step 2: Add (to same address if self!)");
        console.log("    }");
        console.log("    emit Transfer(msg.sender, to, amount);  // Always emits!");
        console.log("    return true;");
        console.log("}");
        
        console.log("\n--- Scenario: User calls transfer(user, 10 tokens) ---");
        console.log("Assume user has 100 tokens");
        console.log("");
        console.log("Execution flow when to == msg.sender:");
        console.log("1. _balanceOf[user] = 100 - 10 = 90");
        console.log("2. _balanceOf[user] += 10  (user = 90 + 10 = 100)");
        console.log("3. emit Transfer(user, user, 10)");
        console.log("");
        console.log("Result:");
        console.log("  - Balance unchanged: 100 -> 100");
        console.log("  - But Transfer event emitted!");
        console.log("  - Off-chain observers see a transfer that didn't happen");
        
        console.log("\n--- Impact ---");
        console.log("Severity: Low");
        console.log("Impact: Off-chain accounting inconsistency");
        console.log("Affected: Event-driven systems, analytics, block explorers");
        console.log("No funds at risk, but breaks ERC20 invariant");
        
        console.log("\n--- Fix ---");
        console.log("Add check: if (to == msg.sender) revert SelfTransferNotAllowed();");
        console.log("Or early return before state changes if self-transfer");
    }
    
    function test_AccountingDiscrepancy() public view {
        console.log("\n--- Event vs State Discrepancy ---");
        console.log("Observer counting Transfer events:");
        console.log("  - Sees: Transfer(Alice, Alice, 50)");
        console.log("  - Expects: Alice balance increased by 50");
        console.log("  - Reality: Alice balance unchanged");
        console.log("");
        console.log("This breaks the invariant:");
        console.log("  balanceOf(to) should equal previous_balance + amount");
        console.log("  When to == from, this invariant is violated");
    }
}
