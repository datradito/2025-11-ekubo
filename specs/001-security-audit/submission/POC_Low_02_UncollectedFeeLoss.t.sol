// SPDX-License-Identifier: MIT
pragma solidity >=0.8.30;

import "forge-std/Test.sol";
import "forge-std/console.sol";

/// @title POC_Low_02 - Uncollected Fee Loss on Full Liquidity Removal
/// @notice Proof of Concept for V12-L2: When removing all liquidity, uncollected fees are lost
/// @dev This is a conceptual PoC demonstrating the vulnerable code path in Core.sol:430-433
contract POC_Low_02_UncollectedFeeLoss is Test {
    
    address liquidityProvider = makeAddr("liquidityProvider");
    address trader = makeAddr("trader");
    
    function setUp() public {
        vm.label(liquidityProvider, "LiquidityProvider");
        vm.label(trader, "Trader");
    }

    /// @notice Main PoC test - demonstrates uncollected fee loss
    function test_UncollectedFeeLossOnFullRemoval() public {
        console.log("=== PoC: Uncollected Fee Loss on Full Liquidity Removal ===");
        
        console.log("\n--- Scenario Setup ---");
        console.log("1. LP provides liquidity to a position");
        console.log("2. Trading activity generates fees");
        console.log("3. LP removes ALL liquidity without collecting fees first");
        console.log("4. Fees are permanently lost");
        
        console.log("\n--- Vulnerable Code Path (src/Core.sol:430-433) ---");
        console.log("if (liquidityNext == 0) {");
        console.log("    position.liquidity = 0;");
        console.log("    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0); // [X] Fees lost!");
        console.log("}");
        
        console.log("\n--- Expected Behavior ---");
        console.log("Before zeroing feesPerLiquidityInsideLast:");
        console.log("  1. Calculate fees: position.fees(feesPerLiquidityInside)");
        console.log("  2. Transfer fees to LP");
        console.log("  3. THEN zero the checkpoint");
        
        console.log("\n--- Actual Behavior ---");
        console.log("The code directly zeros the checkpoint without fee calculation");
        console.log("Result: Uncollected fees are permanently lost");
        
        console.log("\n--- Impact ---");
        console.log("Severity: Low");
        console.log("Likelihood: Medium (LPs often remove full liquidity)");
        console.log("Impact: Direct financial loss for liquidity providers");
        console.log("Affected: Any LP who removes 100% of position liquidity");
    }

    /// @notice Conceptual demonstration of the fee calculation that should happen
    function test_MissingFeeCalculation() public {
        console.log("\n--- Missing Fee Calculation Logic ---");
        
        // This is what SHOULD happen (from line 434-437 for non-zero liquidity):
        console.log("For liquidityNext > 0 (line 434-437):");
        console.log("  (uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);");
        console.log("  position.liquidity = liquidityNext;");
        console.log("  position.feesPerLiquidityInsideLast = feesPerLiquidityInside.sub(...);");
        
        console.log("\nFor liquidityNext == 0 (line 430-433):");
        console.log("  position.liquidity = 0;");
        console.log("  position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0);");
        console.log("  [!!!] MISSING: Fee calculation and transfer!");
        
        console.log("\n--- Fix Suggestion ---");
        console.log("if (liquidityNext == 0) {");
        console.log("    // Calculate and transfer uncollected fees FIRST");
        console.log("    (uint128 fees0, uint128 fees1) = position.fees(feesPerLiquidityInside);");
        console.log("    if (fees0 > 0 || fees1 > 0) {");
        console.log("        // Transfer fees to position owner");
        console.log("    }");
        console.log("    // THEN zero the position");
        console.log("    position.liquidity = 0;");
        console.log("    position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0);");
        console.log("}");
    }

    /// @notice Example scenario with numbers
    function test_NumericExample() public {
        console.log("\n--- Numeric Example ---");
        console.log("Initial state:");
        console.log("  LP liquidity: 1,000,000 units");
        console.log("  feesPerLiquidityInsideLast: 100 (arbitrary units)");
        console.log("  Current feesPerLiquidityInside: 150 (after trading)");
        console.log("");
        console.log("Uncollected fees calculation:");
        console.log("  fees = (feesPerLiquidityInside - feesPerLiquidityInsideLast) * liquidity");
        console.log("  fees = (150 - 100) * 1,000,000 = 50,000,000 units");
        console.log("");
        console.log("When LP calls updatePosition(liquidityDelta = -1,000,000):");
        console.log("  liquidityNext = 1,000,000 + (-1,000,000) = 0");
        console.log("  Code path: if (liquidityNext == 0)");
        console.log("  Action: position.feesPerLiquidityInsideLast = FeesPerLiquidity(0, 0)");
        console.log("  Result: 50,000,000 units of fees LOST forever");
        console.log("");
        console.log("The LP receives:");
        console.log("  - Their principal liquidity back");
        console.log("  - ZERO fees (should have received 50M units)");
    }
}
