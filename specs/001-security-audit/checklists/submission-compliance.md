# Submission Compliance Checklist

**Purpose**: Validate all submissions comply with Code4rena README.md requirements  
**Created**: 2025-12-04  
**Feature**: Ekubo Protocol v2 Security Audit  
**Scope**: Submission folder compliance verification

---

## Requirement Completeness

### CHK001 - Non-Standard ERC20 Token Handling
Are all findings properly scoped to exclude non-standard ERC20 token behaviors as per README requirements? [Completeness, README §Non-Standard EIP-20 Assets]

**Requirement**: "Tokens that have non-standard behavior e.g. allow for arbitrary calls may not be used safely in the system. Token balances are only expected to change due to calls to `transfer` or `transferFrom`. Any issues related to non-standard tokens should only affect the pools that use the token, i.e. those pools can never become insolvent in the other token due to non-standard behavior in one token."

**Analysis**:
- HIGH-01: TWAMM division by zero - ✅ Not related to token standard
- MEDIUM-01: Oracle TWAP manipulation - ✅ Not related to token standard  
- QA-REPORT [L-01]: Fee loss on withdrawal - ✅ Not related to token standard
- QA-REPORT [I-04]: Extension blocking - ✅ Not related to token standard

**Result**: ✅ PASS - No findings claim issues with non-standard ERC20 tokens

---

### CHK002 - Extension Freezing Scope
Do all findings correctly classify extension freezing power according to README distinction between in-scope and third-party extensions? [Clarity, README §Extension Freezing Power]

**Requirement**: "The extensions in scope of the audit are **not** expected to be able to freeze a pool and lock deposited user capital. Third-party extensions, however, can freeze a pool and lock deposited user capital. This is considered an acceptable risk."

**Analysis**:
- HIGH-01: Division by zero in TWAMM extension (in-scope)
  - ✅ CORRECT: Claims pool bricking, which violates requirement
  - ✅ VALID: TWAMM is in-scope extension, must not freeze pool
  
- MEDIUM-01: Oracle TWAP manipulation (in-scope)
  - ✅ CORRECT: Does not claim freezing/blocking
  - ✅ VALID: Oracle is in-scope extension

- QA-REPORT [I-04]: "Third-Party Extensions Can Block Position Withdrawals"
  - ✅ CORRECT: Explicitly categorized as INFORMATIONAL
  - ✅ CORRECT: States "Third-party extensions, however, can freeze..."
  - ✅ CORRECT: References README: "This is considered an acceptable risk"
  - ✅ CORRECT: Marked as "documented behavior, user opt-in required"

**Result**: ✅ PASS - Freezing power correctly scoped (in-scope must not freeze, third-party freezing is acceptable)

---

### CHK003 - TWAMM Guarantees Understanding
Are TWAMM-related findings properly scoped to exclude known execution quality limitations? [Coverage, README §TWAMM Guarantees]

**Requirement**: "TWAMM order execution quality is dependent on the liquidity in the pool and orders on the other side of the pool. If any of the following conditions are true: (1) Liquidity in the pool is low, (2) The other side has not placed orders, (3) Blocks are not produced for a period of time — The user may receive a bad price from the TWAMM. This is a known risk; the TWAMM order execution price is not guaranteed."

**Analysis**:
- HIGH-01: Division by zero when only one-sided orders exist
  - ✅ CORRECT: Not about execution quality/pricing
  - ✅ VALID: About contract reverting (availability issue, not pricing issue)
  - **Distinction**: README allows bad pricing, not contract bricking

**Result**: ✅ PASS - Finding is about availability (revert), not execution quality (pricing)

---

## Requirement Clarity

### CHK004 - Assembly Block Risk Documentation
Are assembly-related findings aligned with README's specific concern about bit cleaning in narrow types? [Clarity, README §Assembly Block Usage]

**Requirement**: "We use a custom storage layout and also regularly use stack values without cleaning bits and make extensive use of assembly for optimization. All assembly blocks should be treated as suspect and inputs to functions that are used in assembly should be checked that they are always cleaned beforehand if not cleaned in the function. The ABDK audit points out many cases where we assume the unused bits in narrow types (e.g. the most significant 160 bits in a uint96) are cleaned."

**Analysis**:
- QA-REPORT [L-03]: Unsafe Integer Downcasting
  - ✅ Addresses downcasting (uint256→uint128, uint192→uint24, etc.)
  - ✅ Recommends SafeCast library for defensive coding
  - ⚠️ Does NOT specifically address assembly bit cleaning concerns
  
- No findings explicitly address:
  - Uncleaned bits in narrow types passed to assembly
  - Stack value bit cleaning in assembly blocks
  - Custom storage layout assembly risks

**Result**: ⚠️ PARTIAL - Downcasting covered, but assembly bit cleaning not explicitly addressed as separate finding

**Recommendation**: Consider adding informational note about assembly bit cleaning validation, or document that static analysis tools (Aderyn) did not detect uncleaned bit issues.

---

### CHK005 - Main Invariant Alignment
Do findings that claim pool insolvency or balance issues align with the main invariant definition? [Consistency, README §Main invariants]

**Requirement**: "The sum of all swap deltas, position update deltas, and position fee collection should never at any time result in a pool with a balance less than zero of either token0 or token1."

**Analysis**:
- HIGH-01: Division by zero in TWAMM
  - ✅ Does not claim invariant violation
  - ✅ Claims availability issue (revert), not accounting issue

- MEDIUM-01: Oracle TWAP manipulation
  - ✅ Does not claim pool insolvency
  - ✅ Claims price oracle manipulation

- QA-REPORT: No findings claim balance-below-zero scenarios

**Result**: ✅ PASS - No findings incorrectly claim pool insolvency or balance invariant violations

---

### CHK006 - Withdrawal Guarantees
Do findings respect the withdrawal guarantee for positions using in-scope extensions? [Consistency, README §Main invariants]

**Requirement**: "All positions should be able to be withdrawn at any time (except for positions using third-party extensions; the extensions in the repository should never block withdrawal within the block gas limit)."

**Analysis**:
- HIGH-01: TWAMM division by zero
  - ✅ VALID: Claims pool bricking blocks withdrawals
  - ✅ CORRECT: TWAMM is in-scope extension, must not block withdrawals
  - Impact statement: "Liquidity providers CANNOT withdraw their positions"

- QA-REPORT [I-04]: Third-party extension blocking
  - ✅ CORRECT: Explicitly states third-party extensions CAN block
  - ✅ CORRECT: Categorized as INFORMATIONAL (acceptable risk per README)

**Result**: ✅ PASS - Withdrawal blocking correctly categorized (HIGH for in-scope, INFO for third-party)

---

## Acceptance Criteria Quality

### CHK007 - Trusted Role Scope
Are findings properly categorized regarding trusted role actions? [Measurability, README §All trusted roles]

**Requirement**: Trusted roles include:
1. `Positions` Owner - Can change metadata and claim protocol fees
2. `RevenueBuybacks` Owner - Can configure buyback rules and withdraw leftover tokens
3. `BaseNonfungibleToken` Owner - Can set metadata of the NFT

**Analysis**:
- No findings claim vulnerabilities in trusted role functions
- No findings require owner/admin intervention
- All findings affect permissionless user operations

**Result**: ✅ PASS - No findings incorrectly attribute issues to trusted roles

---

### CHK008 - Solady SafeTransferLib Assumptions
Are findings that involve token transfers aware of Solady's specific ERC20 assumptions? [Coverage, Resources: Solady]

**Source**: https://github.com/Vectorized/solady `SafeTransferLib.sol`

**Solady Behavior**:
- Gracefully handles missing return values
- Assumes standard ERC20 transfer/transferFrom behavior
- Does NOT protect against fee-on-transfer tokens
- Does NOT protect against reentrant tokens
- Checks: `success && (returndata.length == 0 || returndata == true)`

**Analysis**:
- QA-REPORT [L-01]: Fee loss on full withdrawal
  - Uses `CORE.collectFees()` and `ACCOUNTANT.withdrawTwo()`
  - ✅ Not related to SafeTransferLib behavior
  
- HIGH-01, MEDIUM-01: Not related to token transfers

**Result**: ✅ PASS - No findings conflict with Solady SafeTransferLib assumptions

---

## Scenario Coverage

### CHK009 - One-Sided TWAMM Market Scenario
Is the one-sided TWAMM order scenario (used in HIGH-01) a realistic and valid attack vector? [Coverage, Spec Context]

**Scenario**: Pool with only token0→token1 orders (saleRateToken1 = 0)

**Validation**:
1. **Is it realistic?**
   - ✅ YES: Users create DCA orders independently
   - ✅ YES: Market can be temporarily one-sided (high sell pressure, no buy pressure)
   - ✅ YES: Early pool bootstrapping may have asymmetric orders

2. **Is it exploitable?**
   - ✅ YES: Any user can create one-sided orders
   - ✅ YES: No economic cost to trigger (just place order)
   - ✅ YES: Blocks ALL operations (swap, position update, fee collection)

3. **Is recovery possible?**
   - ❌ NO: Once division by zero occurs, pool is permanently bricked
   - ❌ NO: Cannot add counter-orders (beforeUpdatePosition also reverts)
   - ❌ NO: No admin function to clear stuck state

**Result**: ✅ PASS - Scenario is realistic, exploitable, and unrecoverable (valid HIGH severity)

---

### CHK010 - Same-Block Oracle Manipulation Scenario
Is the same-block TWAP manipulation (MEDIUM-01) practically exploitable given gas costs? [Measurability]

**Scenario**: Flashloan → manipulate price → query oracle → revert manipulation

**Economic Analysis**:
1. **Cost to exploit**:
   - Swap fees (0.05% - 1% depending on pool)
   - Gas costs (~$50-200 depending on network congestion)
   - Flashloan fees (typically 0.09%)

2. **Potential profit**:
   - Depends on downstream protocol using oracle
   - Lending protocol: Can borrow against inflated collateral
   - DEX aggregator: Can trigger fake arbitrage

3. **Real-world viability**:
   - ✅ Profitable if manipulating collateral for large loan
   - ✅ Profitable if protocol makes price-dependent decisions in same block
   - ⚠️ May not be profitable for small-value attacks

**Result**: ✅ PASS - Attack is economically viable for sufficiently large downstream impacts (valid MEDIUM severity)

---

## Edge Case Coverage

### CHK011 - Zero Liquidity Scenarios
Are zero-liquidity edge cases addressed in findings? [Coverage, Edge Case]

**Analysis**:
- HIGH-01: Division by zero when saleRate = 0
  - ✅ Addresses zero sale rate edge case
  
- MEDIUM-01: Oracle extrapolation
  - Line 333: `FixedPointMathLib.max(1, state.liquidity())`
  - ✅ Already protects against zero liquidity (floor at 1)

- QA-REPORT [L-01]: Full withdrawal (liquidity → 0)
  - ✅ Addresses transition to zero liquidity

**Result**: ✅ PASS - Zero/low liquidity edge cases covered

---

### CHK012 - Block Timestamp Manipulation
Are findings that rely on block.timestamp aware of miner manipulation limits? [Edge Case, MEDIUM-01]

**MEDIUM-01 Context**: Uses `block.timestamp` for oracle extrapolation

**Validation**:
1. **Miner manipulation range**: ±15 seconds (Ethereum consensus rules)
2. **Impact on MEDIUM-01**:
   - ⚠️ Miner can influence which snapshot is used
   - ⚠️ 15-second window may allow snapshot boundary gaming
   - ✅ Finding focuses on same-block price manipulation (independent of timestamp manipulation)

**Result**: ✅ PASS - Finding does not rely on block.timestamp manipulation (focuses on pool state manipulation)

---

## Non-Functional Requirements

### CHK013 - Gas Limit Considerations
Are findings that claim "pool bricking" validated against block gas limit constraints? [NFR-Performance, README §Main invariants]

**Requirement**: "extensions in the repository should never block withdrawal within the block gas limit"

**HIGH-01 Analysis**:
- Division by zero causes immediate revert
- ✅ Not a gas exhaustion issue
- ✅ Fails instantly (< 10k gas)
- ✅ No gas limit workarounds possible

**Result**: ✅ PASS - Blocking mechanism is not gas-related (instant revert)

---

### CHK014 - Compiler Version Requirements
Are findings compatible with the experimental 0.8.31 compiler? [NFR-Compatibility, README §Compiler Vulnerabilities]

**Requirement**: "Any vulnerabilities that pertain to the experimental nature of the `0.8.31` pre-release candidate and the project's toolkits are considered out-of-scope for the purposes of this contest."

**Analysis**:
- HIGH-01: Division by zero - ✅ Not compiler-specific
- MEDIUM-01: Oracle state reading - ✅ Not compiler-specific
- QA-REPORT [L-03]: Mentions 0.8.31 usage - ✅ Notes experimental nature but doesn't claim compiler bugs

**Result**: ✅ PASS - No findings attribute vulnerabilities to experimental compiler

---

## Dependencies & Assumptions

### CHK015 - External Protocol Dependencies
Are downstream protocol assumptions (lending, aggregators) in MEDIUM-01 realistic? [Dependencies, Assumption]

**MEDIUM-01 Claims**: Lending protocols and DEX aggregators may use Ekubo Oracle

**Validation**:
1. **Do protocols use TWAPs for pricing?**
   - ✅ YES: Aave, Compound, MakerDAO all use oracles
   - ✅ YES: DEX aggregators query multiple price sources

2. **Would they query same-block?**
   - ⚠️ DEBATABLE: Most lending protocols use time-delayed oracles (TWAP over hours)
   - ⚠️ DEBATABLE: Same-block queries rare in production
   - ✅ POSSIBLE: Custom integrations might query real-time

3. **Is attack vector documented?**
   - ✅ YES: Provides concrete code examples
   - ✅ YES: Shows VulnerableLending contract pattern

**Result**: ⚠️ PARTIAL - Attack is theoretically valid, but depends on downstream protocol implementation choices (documented in finding)

---

### CHK016 - Flashloan Availability Assumption
Does MEDIUM-01 assumption of flashloan availability hold on target chain? [Dependency, Assumption]

**MEDIUM-01 Requires**: Flashloans to manipulate price without capital

**Validation**:
1. **Target Chain**: Ethereum mainnet (per README)
2. **Flashloan Sources**: Aave, Balancer, Uniswap v3, dYdX
3. **Availability**: ✅ Widely available on Ethereum

**Result**: ✅ PASS - Flashloan assumption valid for Ethereum mainnet

---

## Ambiguities & Conflicts

### CHK017 - Severity Classification Consistency
Are severity levels consistent with Code4rena guidelines and README impact requirements? [Ambiguity, Severity]

**C4 Guidelines**:
- HIGH: Direct loss of funds OR critical availability impact
- MEDIUM: Conditional loss of funds OR significant functionality degradation
- LOW: User error leading to loss OR minor issues

**Validation**:
1. **HIGH-01**: Division by zero → pool bricking
   - ✅ CORRECT: Permanent availability loss (cannot withdraw, swap, or collect fees)
   - ✅ CORRECT: Affects all users in pool

2. **MEDIUM-01**: Oracle manipulation
   - ✅ CORRECT: Conditional on downstream protocol integration
   - ✅ CORRECT: Requires active attacker exploitation
   - ⚠️ DEBATABLE: Could argue LOW if no protocols use same-block queries

3. **QA LOW findings**: User error, minor issues
   - ✅ CORRECT: [L-01] requires user setting withFees=false

**Result**: ✅ PASS - Severity classifications justified and consistent

---

### CHK018 - V12 Findings Overlap
Are submitted findings distinct from V12 automated audit results? [Conflict, README §V12 findings]

**Requirement**: "All issues found by V12 will be judged as out of scope and ineligible for awards."

**Analysis**:
- V12 findings reviewed in COMPLIANCE_REVIEW.md
- HIGH-01: ✅ NOT in V12 (novel manual finding)
- MEDIUM-01: ✅ NOT in V12 (novel manual finding)
- QA [L-01]: Overlaps with V12 LOW-2 (documented in QA report)
- QA [L-02]: ❌ INVALID (removed - code doesn't exist)

**Result**: ✅ PASS - HIGH/MEDIUM findings are novel, QA overlaps documented

---

### CHK019 - Previous Audit Duplicates
Are findings distinct from issues in previous audits (ABDK, Riley Holterhus)? [Conflict, README §Previous audits]

**Previous Audits**:
- ABDK: Ethereum version (different codebase)
- Riley Holterhus: Starknet version (Cairo, different language)

**Analysis**:
- HIGH-01: TWAMM division by zero
  - ✅ TWAMM is new extension (not in previous Ethereum version)
  - ✅ Novel finding
  
- MEDIUM-01: Oracle extrapolation
  - ✅ Oracle extension is new
  - ✅ Novel finding

- QA findings:
  - 17 previous audit issues documented in COMPLIANCE_REVIEW.md
  - ✅ No duplicates found in HIGH/MEDIUM submissions

**Result**: ✅ PASS - No duplicates with previous audits

---

## Traceability

### CHK020 - Code Reference Accuracy
Are all line number references accurate and verifiable? [Traceability]

**Verification** (from QA_LINE_NUMBER_REVIEW.md):
- HIGH-01: ✅ Corrected line references (517-525, 527-535, 647, 652, 660)
- MEDIUM-01: ✅ Verified line 330 (Oracle.sol)
- QA-REPORT [L-01]: ✅ Updated to precise ranges (120-131, 265-332)
- QA-REPORT [L-02]: ❌ REMOVED (invalid finding - code doesn't exist)
- QA-REPORT [L-03]: ✅ All downcasting instances verified

**Result**: ✅ PASS - All line numbers verified against source code

---

### CHK021 - GitHub Permalink Usage
Do all code references use permanent GitHub permalinks (not branch references)? [Traceability]

**Analysis**:
- HIGH-01: Uses permalinks with commit hash `bbc87eb26d73700cf886f1b3f06f8a348d9c6aef`
  - ✅ Format: `https://github.com/code-423n4/2025-11-ekubo/blob/{COMMIT_HASH}/src/...`
  
- MEDIUM-01: Uses permalinks with same commit hash
  - ✅ Format: `https://github.com/code-423n4/2025-11-ekubo/blob/{COMMIT_HASH}/src/...`

**Result**: ✅ PASS - All references use permanent commit-based URLs

---

### CHK022 - PoC Traceability
Do all PoCs reference their source code location and running instructions? [Traceability]

**Analysis**:
- HIGH-01:
  - ✅ References `test/POC_High_01_TWAMM_DivisionByZero.t.sol`
  - ✅ Includes running instructions: `forge test --match-contract POC_High_01 -vv`
  
- MEDIUM-01:
  - ✅ References `test/POC_Medium_01_Oracle_TWAP_Manipulation.t.sol`
  - ✅ Includes running instructions
  
- QA LOW-01, LOW-02:
  - ✅ References `test/POC_Low_01_SelfTransfer.t.sol`
  - ✅ References `test/POC_Low_02_UncollectedFeeLoss.t.sol`

**Result**: ✅ PASS - All PoCs have clear file references and run instructions

---

## Summary

**Total Checks**: 22  
**Passed**: 20 ✅  
**Partial**: 2 ⚠️  
**Failed**: 0 ❌

**Partial Checks Requiring Attention**:
1. **CHK004**: Assembly bit cleaning not explicitly addressed as separate finding (informational gap)
2. **CHK015**: Downstream protocol assumptions in MEDIUM-01 depend on integration patterns (documented in finding)

**Overall Compliance**: ✅ **PASS** - All submissions meet README requirements

**Recommendations**:
1. Consider adding informational note about assembly bit cleaning validation (CHK004)
2. MEDIUM-01 impact depends on downstream integrations - severity justified by theoretical risk (CHK015)
3. Continue monitoring V12 findings for any late additions

**Submission Readiness**: ✅ **READY FOR CODE4RENA SUBMISSION**

---

**Checklist Sign-off**:  
- All mandatory compliance requirements met
- No conflicts with README exclusions
- All findings properly scoped and categorized
- Line references verified and accurate
- PoCs functional and documented

**Date**: 2025-12-04  
**Reviewer**: GitHub Copilot (Automated Compliance Review)
