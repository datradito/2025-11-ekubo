# Quick Start: Manual Analysis of Ekubo Protocol

## Initial Analysis Results

### Assembly Usage Statistics

**Total assembly blocks in codebase: 294**

**Top 10 files by assembly block count:**
1. `src/Core.sol` - 24 blocks (598 LOC) ⚠️ **CRITICAL PRIORITY**
2. `src/extensions/Oracle.sol` - 18 blocks (271 LOC) 🔍 HIGH PRIORITY
3. `src/libraries/ExtensionCallPointsLib.sol` - 16 blocks (188 LOC)
4. `src/types/poolConfig.sol` - 13 blocks (114 LOC)
5. `src/libraries/FlashAccountantLib.sol` - 13 blocks (152 LOC) ⚠️ **CRITICAL PRIORITY**
6. `src/base/FlashAccountant.sol` - 10 blocks (232 LOC) ⚠️ **CRITICAL PRIORITY**
7. `src/types/swapParameters.sol` - 8 blocks (64 LOC)
8. `src/types/buybacksState.sol` - 8 blocks (69 LOC)
9. `src/math/delta.sol` - 7 blocks (85 LOC)
10. `src/libraries/CoreStorageLayout.sol` - 7 blocks (65 LOC) ⚠️ **CRITICAL PRIORITY**

### CLZ Opcode Usage (Osaka EVM Feature)

Found in **5 locations**:

1. `src/types/bitmap.sol:55` - MSB calculation
2. `src/types/bitmap.sol:71` - LSB calculation  
3. `src/math/time.sol:23` - Time bucket MSB
4. `src/math/ticks.sol:115-118` - Tick log2 calculation (main usage)

**Note**: These files are using cutting-edge EVM features and require extra scrutiny.

## Recommended Analysis Order

### Week 1: Core Infrastructure (Dec 1-7)

**Day 1-2: Flash Accounting System**
- [ ] `src/base/FlashAccountant.sol` (232 LOC, 10 assembly blocks)
- [ ] `src/libraries/FlashAccountantLib.sol` (152 LOC, 13 assembly blocks)
- Focus: Reentrancy, debt tracking, transient storage

**Day 3-4: Core AMM Logic**
- [ ] `src/Core.sol` (598 LOC, 24 assembly blocks)
- [ ] `src/libraries/CoreLib.sol` (62 LOC, 4 assembly blocks)
- [ ] `src/libraries/CoreStorageLayout.sol` (65 LOC, 7 assembly blocks)
- Focus: Storage collisions, pool state management, swap logic

**Day 5-6: Extension System**
- [ ] `src/libraries/ExtensionCallPointsLib.sol` (188 LOC, 16 assembly blocks)
- [ ] `src/base/BaseExtension.sol` (44 LOC)
- Focus: Hook security, initialization, access control

**Day 7: Router & Entry Points**
- [ ] `src/Router.sol` (256 LOC, 3 assembly blocks)
- [ ] `src/base/BaseLocker.sol` (50 LOC, 3 assembly blocks)
- Focus: User interaction, input validation, multicall safety

### Week 2: Extensions & Math (Dec 8-14)

**Day 8-9: TWAMM Extension**
- [ ] `src/extensions/TWAMM.sol` (464 LOC, 6 assembly blocks)
- [ ] `src/libraries/TWAMMLib.sol` (87 LOC)
- [ ] `src/libraries/TWAMMStorageLayout.sol` (44 LOC, 5 assembly blocks)
- [ ] `src/math/twamm.sol` (83 LOC, 4 assembly blocks)
- Focus: Order management, sale rate constraints, virtual order execution

**Day 10: Oracle Extension**
- [ ] `src/extensions/Oracle.sol` (271 LOC, 18 assembly blocks)
- [ ] `src/libraries/OracleLib.sol` (34 LOC)
- Focus: TWAP manipulation, observation arrays, time-weighting

**Day 11: MEV Capture**
- [ ] `src/extensions/MEVCapture.sol` (189 LOC, 5 assembly blocks)
- Focus: Fee extraction, tick manipulation, initialization

**Day 12-13: Math Libraries**
- [ ] `src/math/ticks.sol` (97 LOC, 3 assembly blocks) - **Uses CLZ**
- [ ] `src/math/exp2.sol` (200 LOC) - Complex exponential math
- [ ] `src/math/sqrtRatio.sol` (69 LOC, 6 assembly blocks)
- [ ] `src/math/delta.sol` (85 LOC, 7 assembly blocks)
- [ ] `src/math/liquidity.sol` (76 LOC, 1 assembly block)
- Focus: Overflow/underflow, rounding errors, precision loss

**Day 14: Time & Bitmap Math**
- [ ] `src/math/time.sol` (41 LOC, 4 assembly blocks) - **Uses CLZ**
- [ ] `src/math/timeBitmap.sol` (50 LOC, 3 assembly blocks)
- [ ] `src/math/tickBitmap.sol` (73 LOC, 2 assembly blocks)
- [ ] `src/types/bitmap.sol` (27 LOC, 5 assembly blocks) - **Uses CLZ (2x)**
- Focus: Bit manipulation correctness

### Week 3: Integration & Edge Cases (Dec 15-21)

**Day 15-16: Position Management**
- [ ] `src/base/BasePositions.sol` (184 LOC)
- [ ] `src/Positions.sol` (28 LOC)
- [ ] `src/PositionsOwner.sol` (37 LOC, 1 assembly block)
- Focus: NFT minting/burning, position updates, fee collection

**Day 17: Orders & Incentives**
- [ ] `src/Orders.sol` (104 LOC)
- [ ] `src/Incentives.sol` (79 LOC, 7 assembly blocks)
- [ ] `src/libraries/IncentivesLib.sol` (47 LOC)
- Focus: Order execution, Merkle claims, bitmap storage

**Day 18: Token Handling**
- [ ] `src/TokenWrapper.sol` (109 LOC)
- [ ] `src/TokenWrapperFactory.sol` (17 LOC)
- Focus: Wrapped tokens, balance tracking, transfer hooks

**Day 19: Revenue & Buybacks**
- [ ] `src/RevenueBuybacks.sol` (100 LOC, 5 assembly blocks)
- [ ] `src/libraries/RevenueBuybacksLib.sol` (16 LOC)
- Focus: Fee distribution, buyback mechanics

**Day 20: Type System Review**
- [ ] All files in `src/types/` (focus on complex ones with assembly)
- [ ] `src/types/poolConfig.sol` (114 LOC, 13 assembly blocks)
- [ ] `src/types/swapParameters.sol` (64 LOC, 8 assembly blocks)
- [ ] `src/types/sqrtRatio.sol` (104 LOC, 6 assembly blocks)
- Focus: Packing/unpacking correctness, bit masking

**Day 21: PoC Development**
- Write and test exploits for any findings
- Ensure all PoCs are runnable in the test suite
- Document reproduction steps

## Key Vulnerabilities to Look For

### Critical Priority

1. **Storage Collision** (Storage Layout Files)
   - Hash-based slot calculations
   - Transient vs permanent storage
   - Offset calculations
   
2. **Reentrancy** (FlashAccountant, Core, Router)
   - External calls before state changes
   - Cross-function reentrancy
   - Read-only reentrancy
   
3. **Arithmetic Issues** (Math Libraries)
   - Unsafe casts (especially int128/uint128)
   - Division by zero
   - Rounding errors
   - Unchecked blocks

4. **Access Control** (Extensions, Positions)
   - Missing modifiers
   - Initialization vulnerabilities
   - Ownership bypass

### High Priority

5. **Assembly Correctness**
   - Uncleaned bits in narrow types
   - Memory-safety violations
   - Incorrect masking
   
6. **Price Manipulation** (Oracle, MEVCapture)
   - TWAP manipulation
   - Flash loan attacks
   - Sandwich attacks
   
7. **DoS Attacks**
   - Gas limit exploitation
   - Unbounded loops
   - Storage griefing

8. **Token Handling**
   - Non-standard tokens
   - Transfer return values
   - Balance accounting

## Quick Commands

### Run Analysis
```bash
# Show menu
bash scripts/analysis-helpers.sh

# Quick overview
bash scripts/analysis-helpers.sh all

# Analyze specific file
bash scripts/analysis-helpers.sh analyze_file src/Core.sol

# Find high-risk patterns
bash scripts/analysis-helpers.sh find_high_risk_patterns
```

### Run Tests
```bash
# All tests
forge test

# Specific test with verbose output
forge test --match-test testFunctionName -vvvv

# Gas report
forge test --gas-report

# With trace
forge test --match-test testName -vvvv --trace
```

### Code Navigation
```bash
# Find all functions in a file
grep "function " src/Core.sol

# Find storage variables
grep "storage" src/Core.sol

# Find modifiers
grep "modifier" src/ -r

# Search for specific pattern
grep -r "pattern" src/
```

## First Steps Checklist

- [x] Set up analysis environment
- [x] Create helper scripts
- [x] Identify high-risk files
- [x] Plan analysis schedule
- [ ] Read Riley Holterhus audit thoroughly
- [ ] Read V12 findings (to avoid duplicates)
- [ ] Run existing test suite
- [ ] Begin Core.sol analysis
- [ ] Begin FlashAccountant analysis

## Resources

- **Manual Analysis Guide**: `MANUAL_ANALYSIS_GUIDE.md`
- **Findings Template**: `FINDINGS_TEMPLATE.md`
- **Helper Scripts**: `scripts/analysis-helpers.sh`
- **Previous Audit**: `audits/Ekubo-Riley-Holterhus-Audit.md`
- **V12 Findings**: `2025-11-ekubo_V12.md`
- **Documentation**: https://docs.ekubo.org/

## Notes

- PoC required for all High/Medium findings (unless signal ≥ 0.68)
- PoCs must use the provided test suite
- Must not duplicate V12 or Riley Holterhus findings
- Competition ends December 10, 2025 20:00 UTC
- Focus on assembly blocks and storage layout
- CLZ opcode is new - extra scrutiny needed

## Contact for Questions

If stuck or need clarification:
1. Check documentation: https://docs.ekubo.org/
2. Review previous audits
3. Ask in Code4rena Discord
4. Check GitHub issues/discussions

---

**Good luck with your analysis! 🔍**
