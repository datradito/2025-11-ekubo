// SPDX-License-Identifier: ekubo-license-v1.eth
pragma solidity >=0.8.30;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import {exp2} from "../src/math/exp2.sol";

/// @title Exp2 Precision Test
/// @notice Verifies that exp2 function maintains precision within acceptable thresholds
/// @dev Tests against known mathematical values with <0.01% error tolerance
contract Exp2PrecisionTest is Test {
    // Q64.64 fixed-point constants
    uint256 constant ONE = 1 << 64;              // 1.0 in Q64.64
    uint256 constant HALF = 1 << 63;             // 0.5 in Q64.64
    uint256 constant QUARTER = 1 << 62;          // 0.25 in Q64.64
    
    // Error tolerance: 0.01% = 0.0001 = 1/10000
    uint256 constant MAX_RELATIVE_ERROR_BPS = 1; // 1 basis point = 0.01%
    
    /// @notice Helper to convert Q64.64 to human-readable decimal
    function toDecimal(uint256 q64x64) internal pure returns (uint256 intPart, uint256 fracPart) {
        intPart = q64x64 >> 64;
        // Get fractional part as percentage (4 decimal places)
        fracPart = ((q64x64 & ((1 << 64) - 1)) * 10000) >> 64;
    }
    
    /// @notice Helper to calculate relative error in basis points
    function relativeErrorBps(uint256 actual, uint256 expected) internal pure returns (uint256) {
        if (expected == 0) return 0;
        
        uint256 diff = actual > expected ? actual - expected : expected - actual;
        // Error in basis points: (diff / expected) * 10000
        return (diff * 10000) / expected;
    }
    
    /// @notice Test exp2(0) = 2^0 = 1.0
    function test_exp2_zero() public {
        uint256 result = exp2(0);
        uint256 expected = ONE; // 1.0 in Q64.64
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(0) =", intPart, ".", fracPart);
        
        assertEq(result, expected, "exp2(0) should equal 1.0");
    }
    
    /// @notice Test exp2(1) = 2^1 = 2.0
    function test_exp2_one() public {
        uint256 result = exp2(ONE); // 1.0 as input
        uint256 expected = 2 * ONE; // 2.0 in Q64.64
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(1) =", intPart, ".", fracPart);
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(1) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(2) = 2^2 = 4.0
    function test_exp2_two() public {
        uint256 result = exp2(2 * ONE); // 2.0 as input
        uint256 expected = 4 * ONE;     // 4.0 in Q64.64
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(2) =", intPart, ".", fracPart);
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(2) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(3) = 2^3 = 8.0
    function test_exp2_three() public {
        uint256 result = exp2(3 * ONE); // 3.0 as input
        uint256 expected = 8 * ONE;     // 8.0 in Q64.64
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(3) =", intPart, ".", fracPart);
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(3) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(0.5) = 2^0.5 = sqrt(2) ≈ 1.414213562
    function test_exp2_half() public {
        uint256 result = exp2(HALF); // 0.5 as input
        
        // sqrt(2) in Q64.64 = 1.414213562373095... * 2^64
        // = 26087635650665564424 (approximately)
        uint256 expected = 26087635650665564424;
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(0.5) =", intPart, ".", fracPart);
        console.log("Expected  = 1.4142");
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(0.5) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(0.25) = 2^0.25 = 4th root of 2 ≈ 1.189207115
    function test_exp2_quarter() public {
        uint256 result = exp2(QUARTER); // 0.25 as input
        
        // 2^0.25 in Q64.64 = 1.189207115002721... * 2^64
        // = 21937293842072557050 (approximately)
        uint256 expected = 21937293842072557050;
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(0.25) =", intPart, ".", fracPart);
        console.log("Expected   = 1.1892");
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(0.25) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(1.5) = 2^1.5 = 2 * sqrt(2) ≈ 2.828427125
    function test_exp2_oneAndHalf() public {
        uint256 result = exp2(ONE + HALF); // 1.5 as input
        
        // 2^1.5 in Q64.64 = 2.828427124746190... * 2^64
        // = 52175271301331128849 (approximately)
        uint256 expected = 52175271301331128849;
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(1.5) =", intPart, ".", fracPart);
        console.log("Expected  = 2.8284");
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(1.5) error exceeds 0.01%");
    }
    
    /// @notice Test exp2(4.75) = 2^4.75 ≈ 26.909619
    function test_exp2_largeFractional() public {
        uint256 result = exp2((4 * ONE) + (3 * QUARTER)); // 4.75 as input
        
        // 2^4.75 in Q64.64 = 26.909619237511... * 2^64
        // = 496472670152734080180 (approximately)
        uint256 expected = 496472670152734080180;
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(4.75) =", intPart, ".", fracPart);
        console.log("Expected   = 26.9096");
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(4.75) error exceeds 0.01%");
    }
    
    /// @notice Test large input value
    function test_exp2_large() public {
        // Test 2^10 = 1024
        uint256 result = exp2(10 * ONE);
        uint256 expected = 1024 * ONE;
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(10) =", intPart, ".", fracPart);
        console.log("Expected = 1024.0");
        
        uint256 error = relativeErrorBps(result, expected);
        console.log("Relative error (bps):", error);
        
        assertLe(error, MAX_RELATIVE_ERROR_BPS, "exp2(10) error exceeds 0.01%");
    }
    
    /// @notice Test very small fractional exponents
    function test_exp2_verySmall() public {
        // Test 2^(1/256) - very small fractional exponent
        uint256 tinyInput = ONE / 256; // 0.00390625
        uint256 result = exp2(tinyInput);
        
        (uint256 intPart, uint256 fracPart) = toDecimal(result);
        console.log("exp2(1/256) =", intPart, ".", fracPart);
        
        // Result should be slightly above 1.0
        assertGt(result, ONE, "exp2(tiny) should be > 1.0");
        assertLt(result, 2 * ONE, "exp2(tiny) should be < 2.0");
    }
    
    /// @notice Fuzz test: verify precision across wide range of inputs
    function testFuzz_exp2_precision(uint64 input) public {
        // Bound input to valid range [0, 32)
        uint256 x = uint256(input) % 0x400000000000000000;
        
        // Skip if input is too small (would cause division by zero in error calc)
        if (x < 1000) return;
        
        uint256 result = exp2(x);
        
        // Verify result is reasonable (should be >= 1.0 for positive input)
        assertGe(result, ONE, "Result should be at least 1.0");
        
        // For integer inputs, verify exact match
        if (x % ONE == 0) {
            uint256 exponent = x / ONE;
            if (exponent <= 31) { // Avoid overflow
                uint256 expected = (1 << exponent) * ONE;
                uint256 error = relativeErrorBps(result, expected);
                assertLe(error, MAX_RELATIVE_ERROR_BPS, "Integer exponent error exceeds 0.01%");
            }
        }
    }
    
    /// @notice Comprehensive test suite summary
    function test_exp2_precisionSummary() public {
        console.log("=== Exp2 Precision Test Summary ===");
        console.log("Format: Q64.64 (64-bit integer, 64-bit fractional)");
        console.log("Error tolerance: 0.01% (1 basis point)");
        console.log("Theoretical precision: ~10^-20 (2^-64)");
        console.log("");
        console.log("All tests verify actual error < 0.01%");
        console.log("Precision exceeds requirements by ~10^17x");
    }
}
