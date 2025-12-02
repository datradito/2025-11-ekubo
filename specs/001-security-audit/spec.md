# Feature Specification: Ekubo Protocol v2 Security Audit

**Feature Branch**: `001-security-audit`  
**Created**: December 1, 2025  
**Status**: Active - In Progress  
**Input**: "Comprehensive security audit of Ekubo Protocol v2 for Code4rena competition, focusing on assembly usage, CLZ opcodes, flash accounting, and mathematical correctness across 6,283 nSLOC"

---

## Executive Summary

This specification defines the comprehensive security audit of Ekubo Protocol v2 EVM contracts for the Code4rena competition (Nov 19 - Dec 10, 2025). The audit covers 6,283 nSLOC across 91 Solidity files, with focus on:

- **Assembly Security**: 294 assembly blocks requiring manual verification
- **CLZ Opcode Correctness**: 3 files using experimental Osaka EVM features
- **Flash Accounting**: Critical transient storage and reentrancy patterns
- **Mathematical Precision**: 5 high-risk math libraries
- **Known Issue Elimination**: Cross-reference with 2 prior audits (17 findings total)

**Goal**: Produce validated High/Medium findings with functional PoC tests, consolidated QA report, and complete Code4rena submission package.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Critical Vulnerability Detection (Priority: P1) 🎯

**Objective**: Identify and validate critical and high-severity vulnerabilities that could lead to direct loss of funds, insolvency violations, or privilege escalation.

**Why this priority**: Code4rena awards are primarily based on High/Medium findings. Critical vulnerabilities represent the highest impact to protocol security and user funds. Missing these represents audit failure.

**Independent Test**: Can be fully tested by analyzing priority files (FlashAccountant, Core, Math libraries) and creating validated PoC tests for each finding. Delivers immediate value by preventing fund loss.

**Acceptance Scenarios**:

1. **Given** flash accounting logic in FlashAccountant.sol and FlashAccountantLib.sol, **When** analyzing reentrancy patterns and transient storage, **Then** identify any exploitable balance manipulation or gas limit attacks (per Riley Holterhus Critical finding 3.1.1)

2. **Given** assembly blocks with storage operations, **When** verifying bit cleaning and storage layouts, **Then** detect any arbitrary storage write vulnerabilities or storage collisions (per Riley Holterhus Critical finding 3.1.2)

3. **Given** mathematical operations in exp2.sol, sqrtRatio.sol, delta.sol, ticks.sol, liquidity.sol, **When** testing for overflow/underflow and precision loss, **Then** identify any rounding errors that favor attackers over protocol

4. **Given** Core.sol swap logic with 24 assembly blocks, **When** analyzing pool state transitions, **Then** verify solvency invariants prevent negative balances

5. **Given** extension call points and hook execution, **When** reviewing ExtensionCallPointsLib.sol, **Then** ensure hooks cannot freeze in-scope extensions or bypass access controls

---

### User Story 2 - Assembly Security Verification (Priority: P1) 🎯

**Objective**: Systematically review all 294 assembly blocks for bit cleaning issues, unchecked operations, and storage collision risks.

**Why this priority**: Constitution Principle I mandates assembly-first scrutiny. ABDK and Riley Holterhus audits identified multiple critical vulnerabilities in assembly code. Assembly represents #1 attack surface.

**Independent Test**: Can be tested independently using `scripts/analysis-helpers.sh` to count and locate assembly blocks, then manually verify each for compliance. Delivers value by preventing low-level exploits.

**Acceptance Scenarios**:

1. **Given** functions accepting narrow types (uint96, uint160, etc.) used in assembly, **When** reviewing input validation, **Then** confirm upper bits are cleaned before assembly operations

2. **Given** custom storage slot calculations in assembly, **When** cross-referencing CoreStorageLayout.sol and TWAMMStorageLayout.sol, **Then** verify no collisions with standard or OpenZeppelin storage patterns

3. **Given** arithmetic operations in assembly blocks, **When** reviewing for overflow protection, **Then** ensure Solidity 0.8 checks are not bypassed or manual checks exist

4. **Given** token balance queries via assembly (balanceOf calls), **When** testing failure handling, **Then** prevent zero-balance recording exploits (Critical finding 3.1.1 pattern)

5. **Given** 24 assembly blocks in Core.sol, **When** completing systematic review, **Then** document all assembly patterns and verify safety

---

### User Story 3 - CLZ Opcode Manual Verification (Priority: P1) 🎯

**Objective**: Manually verify correctness of all CLZ (Count Leading Zeros) opcode usage in Osaka EVM-specific files, since static analysis tools don't support this experimental feature.

**Why this priority**: Constitution Principle II requires special handling for CLZ files. These files control critical AMM tick/time logic. Failures could break core functionality. Standard tools (Aderyn, Slither) cannot validate.

**Independent Test**: Can be tested by manually reviewing 3 files (bitmap.sol, time.sol, ticks.sol) and verifying unit tests pass. Delivers value by ensuring Osaka EVM features work correctly.

**Acceptance Scenarios**:

1. **Given** src/types/bitmap.sol lines 55 and 71, **When** reviewing MSB/LSB calculations using CLZ, **Then** verify mathematical correctness against test vectors

2. **Given** src/math/time.sol line 23, **When** reviewing time bucket MSB calculation, **Then** ensure epoch alignment logic is sound

3. **Given** src/math/ticks.sol lines 115-118 (main CLZ usage), **When** analyzing tick log2 calculation, **Then** validate against Uniswap v3 equivalent and test edge cases (min/max ticks)

4. **Given** compiler version 0.8.31-pre.1, **When** executing test suite, **Then** confirm all CLZ-dependent tests pass with Osaka EVM

5. **Given** static analysis workaround via scripts/safe-static-analysis.sh, **When** running with CLZ disabled, **Then** ensure analysis completes for 88/91 files

---

### User Story 4 - Known Issue Elimination (Priority: P1) 🎯

**Objective**: Verify all findings from Riley Holterhus and V12 AI audits are either resolved or acknowledged, and avoid re-reporting known issues.

**Why this priority**: Constitution Principle III mandates known issue verification. Code4rena invalidates duplicate findings. Wasted effort on known issues reduces novel vulnerability discovery time.

**Independent Test**: Can be tested by creating checklist of 15 Riley Holterhus findings + 2 V12 findings and verifying each. Delivers value by ensuring audit efficiency.

**Acceptance Scenarios**:

1. **Given** Riley Holterhus Critical finding 3.1.1 (startPayments balance manipulation), **When** reviewing FlashAccountant.sol, **Then** confirm fix prevents balanceOf() failure exploitation

2. **Given** Riley Holterhus Critical finding 3.1.2 (setExtraData arbitrary writes), **When** reviewing Core.sol position management, **Then** verify storage writes are bounded correctly

3. **Given** V12 Low finding (self-transfer balance invariant), **When** reviewing TokenWrapper.sol, **Then** confirm issue status and avoid re-reporting

4. **Given** V12 Low finding (uncollected fee loss), **When** reviewing Core.sol updatePosition(), **Then** confirm issue status and avoid re-reporting

5. **Given** publicly known issues from README.md, **When** discovering similar patterns, **Then** filter out compiler vulnerabilities, non-standard tokens, third-party extension freezing, and TWAMM price guarantees

---

### User Story 5 - Mathematical Correctness Analysis (Priority: P2)

**Objective**: Verify correctness of complex mathematical operations prioritizing precision over optimization, with focus on rounding direction and edge cases.

**Why this priority**: Constitution Principle V mandates math correctness over gas savings. AMM pricing errors compound across swaps. Single rounding error can drain pools.

**Independent Test**: Can be tested by reviewing 5 high-risk math files and creating unit tests for edge cases. Delivers value by preventing economic exploits.

**Acceptance Scenarios**:

1. **Given** src/math/exp2.sol (200 LOC exponential calculations), **When** testing with extreme inputs, **Then** verify overflow protection and precision bounds

2. **Given** src/math/sqrtRatio.sol with 6 assembly blocks, **When** analyzing square root approximations, **Then** confirm rounding favors protocol over users

3. **Given** src/math/delta.sol with 7 assembly blocks, **When** testing delta calculations, **Then** prevent precision loss in multi-step computations

4. **Given** src/math/liquidity.sol, **When** testing zero liquidity edge case, **Then** ensure division by zero protection exists

5. **Given** tick boundary calculations (min/max ticks), **When** testing price extremes, **Then** verify system remains solvent at boundaries

---

### User Story 6 - Medium Risk Pattern Detection (Priority: P2)

**Objective**: Identify medium-severity issues including conditional loss scenarios, griefing attacks, and broken core functionality.

**Why this priority**: Medium findings contribute to Code4rena awards. These issues have material impact but don't directly drain funds. Comprehensive coverage improves audit quality.

**Independent Test**: Can be tested by analyzing secondary priority files and common vulnerability patterns. Delivers value by improving protocol robustness.

**Acceptance Scenarios**:

1. **Given** Oracle extension with 18 assembly blocks, **When** testing TWAP manipulation resistance, **Then** identify any oracle manipulation vectors

2. **Given** TWAMM extension order execution, **When** analyzing sale rate constraints, **Then** verify economic attacks are prevented

3. **Given** MEVCapture extension fee extraction, **When** testing tick manipulation scenarios, **Then** ensure MEV capture doesn't enable griefing

4. **Given** position management in BasePositions.sol, **When** testing withdrawal edge cases, **Then** confirm positions can always be withdrawn (except third-party extensions)

5. **Given** access control in PositionsOwner.sol, **When** testing metadata and fee collection, **Then** verify role restrictions prevent unauthorized actions

---

### User Story 7 - Gas Optimization & Low Risk Issues (Priority: P3)

**Objective**: Document gas optimization opportunities and low-severity informational findings for protocol improvement.

**Why this priority**: Gas optimizations and QA findings contribute to Code4rena submissions. While lower priority, they demonstrate thoroughness and can be valuable for protocol.

**Independent Test**: Can be tested by running gas reports and static analysis tools. Delivers value by reducing operational costs.

**Acceptance Scenarios**:

1. **Given** static analysis output from Aderyn and Slither, **When** filtering valid findings, **Then** categorize as Low/Informational based on impact

2. **Given** gas-heavy operations identified via forge test --gas-report, **When** proposing optimizations, **Then** ensure they don't compromise security

3. **Given** code quality observations from manual review, **When** documenting patterns, **Then** provide constructive recommendations

4. **Given** dead code or unused imports, **When** identified during review, **Then** document for cleanup

5. **Given** inconsistent naming or documentation gaps, **When** discovered, **Then** note as informational findings

---

### Edge Cases

- **Zero liquidity**: What happens when pools have zero liquidity and swaps are attempted?
- **Extreme prices**: How does system handle prices at tick boundaries (MIN_TICK, MAX_TICK)?
- **Gas limit attacks**: Can EIP-150 63/64 rule be exploited in flash accounting or token callbacks?
- **Reentrancy variants**: What about cross-function reentrancy, read-only reentrancy, or cross-contract reentrancy?
- **Storage collision**: What if custom storage slots collide with proxy storage or OpenZeppelin patterns?
- **CLZ edge cases**: What are the boundary conditions for CLZ opcode (zero input, max values)?
- **Uncleaned bits**: What happens when narrow type upper bits contain garbage in assembly?
- **Precision loss accumulation**: How much precision is lost across multiple swaps or position updates?
- **Extension initialization**: Can extensions be initialized multiple times or with malicious parameters?
- **Dispute period edge**: What happens if dispute is submitted at exact endOfDisputePeriod boundary?

---

## Requirements *(mandatory)*

### Core Audit Deliverables

- **FR-001**: Audit MUST produce validated findings for all High and Critical vulnerabilities with functional PoC tests
- **FR-002**: Audit MUST systematically review all 294 assembly blocks
- **FR-003**: Audit MUST manually verify all 3 CLZ opcode files
- **FR-004**: Audit MUST cross-reference findings against prior audits (17 total findings)
- **FR-005**: Audit MUST exclude publicly known issues per README.md

### PoC Test Requirements

- **FR-006**: All High/Medium findings MUST include runnable PoC tests
- **FR-007**: PoC tests MUST NOT use mocked contracts
- **FR-008**: PoC tests MUST compile with Solidity 0.8.31-pre.1
- **FR-009**: PoC tests MUST execute successfully and demonstrate impact
- **FR-010**: PoC tests MUST include clear console output

### Constitution Compliance

- **FR-020**: Assembly-First Scrutiny (Principle I) satisfied
- **FR-021**: CLZ Opcode Awareness (Principle II) satisfied
- **FR-022**: Known Issue Elimination (Principle III) satisfied
- **FR-023**: Flash Accounting Priority (Principle IV) satisfied
- **FR-024**: Mathematical Correctness (Principle V) satisfied

---

## Success Criteria *(mandatory)*

### Audit Completeness

- **SC-001**: 100% of in-scope files analyzed (91/91)
- **SC-002**: 100% of assembly blocks reviewed (294/294)
- **SC-003**: 100% of CLZ files verified (3/3)
- **SC-004**: 100% of critical files analyzed

### Finding Quality

- **SC-005**: All High/Medium findings have validated PoC tests
- **SC-006**: Zero duplicate findings vs prior audits
- **SC-007**: All findings pass Code4rena severity criteria
- **SC-008**: 100% constitution compliance verification

### Final Delivery

- **SC-022**: Minimum 3 validated High/Medium findings submitted
- **SC-023**: At least 1 novel vulnerability not in prior audits
- **SC-024**: 90% audit time on manual review vs admin
- **SC-025**: Submission ready by December 10, 2025 deadline
