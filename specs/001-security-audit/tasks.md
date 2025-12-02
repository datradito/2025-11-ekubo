# Tasks: Ekubo Protocol v2 Security Audit

**Input**: Design documents from `/specs/001-security-audit/`  
**Prerequisites**: spec.md (7 user stories), plan.md (audit methodology), research.md (8 research tasks)

**Project Scope**: Security audit (NOT feature development) - 6,283 nSLOC across 91 Solidity files  
**Deadline**: Code4rena submission December 10, 2025  
**Tech Stack**: Solidity 0.8.31-pre.1, Foundry, Aderyn, Slither

---

## Format: `- [ ] [ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: User story label (US1, US2, US3, US4, US5, US6, US7)
- All file paths are absolute from repository root

**IMPORTANT**: This is an AUDIT task list, not development. Tasks analyze existing code, create findings, write PoCs.

---

## Phase 1: Setup (Audit Infrastructure)

**Purpose**: Initialize audit workspace and tools before Day 1 analysis

- [ ] T001 Create audit workspace directory `specs/001-security-audit/logs/`
- [ ] T002 [P] Setup Foundry with Solidity 0.8.31-pre.1 compiler (verify CLZ opcode support)
- [ ] T003 [P] Install Aderyn 0.6.5 and Slither 0.11.3 static analysis tools
- [ ] T004 [P] Create finding report template in `specs/001-security-audit/contracts/finding-report-template.md`
- [ ] T005 [P] Create PoC test template in `specs/001-security-audit/contracts/poc-test-template.sol`
- [ ] T006 Create CLZ security patterns reference in `specs/001-security-audit/contracts/clz-security-patterns.md`
- [ ] T007 Create assembly security checklist in `specs/001-security-audit/contracts/assembly-security-checklist.md`

---

## Phase 2: Foundational (Known Issues - MUST Complete First)

**Purpose**: Create "do not report" filter BEFORE any vulnerability analysis

**⚠️ CRITICAL**: Per Constitution Principle III and spec US1, this MUST be done FIRST to avoid duplicate findings

### User Story 1 - Known Issue Elimination (Priority: P1) 🎯 **[FILTER FIRST]**

**Goal**: Create checklist of 17 prior audit findings and establish "do not report" filter

**Independent Test**: Checklist complete with resolution status for all Riley Holterhus (15) and V12 (2) findings

- [ ] T008 [US1] Create known-issues-checklist.md template in `specs/001-security-audit/known-issues-checklist.md`
- [ ] T009 [US1] Document Riley Holterhus Critical 3.1.1 (balanceOf failure) - verify PR #299 fix in `src/base/FlashAccountant.sol`
- [ ] T010 [US1] Document Riley Holterhus Critical 3.1.2 (setExtraData arbitrary writes) - verify fix in `src/Core.sol`
- [ ] T011 [P] [US1] Document Riley Holterhus High finding - verify resolution status
- [ ] T012 [P] [US1] Document Riley Holterhus Medium findings (4 total) - verify resolution status
- [ ] T013 [P] [US1] Document Riley Holterhus Low findings (3 total) - mark as resolved
- [ ] T014 [P] [US1] Document Riley Holterhus Informational findings (2 total) - mark as resolved
- [ ] T015 [P] [US1] Document Riley Holterhus Gas findings (3 total) - mark as resolved
- [ ] T016 [P] [US1] Document V12 Low finding 1 (self-transfer invariant) - verify in `src/TokenWrapper.sol`
- [ ] T017 [P] [US1] Document V12 Low finding 2 (uncollected fee loss) - verify in `src/Core.sol` updatePosition()
- [ ] T018 [US1] Document publicly known issues from README.md (non-standard tokens, extensions, TWAMM, compiler)
- [ ] T019 [US1] Create "do not report" filter rules for all subsequent user stories

**Deliverable**: `known-issues-checklist.md` with 17 findings mapped and resolution status verified

**Checkpoint**: Known issues filter ready - can now begin vulnerability analysis without risking duplicates

---

## Phase 3: User Story 2 - Critical Vulnerability Detection (Priority: P1) 🎯

**Goal**: Identify and validate NOVEL critical/high-severity vulnerabilities (excluding known issues from US1)

**Independent Test**: At least 3 validated High/Medium findings with working PoC tests

### Analysis Tasks

- [ ] T020 [P] [US2] Analyze FlashAccountant.sol (232 LOC, 10 assembly blocks) for NEW reentrancy patterns in `src/base/FlashAccountant.sol`
- [ ] T021 [P] [US2] Analyze FlashAccountantLib.sol (152 LOC, 13 assembly blocks) for transient storage issues in `src/libraries/FlashAccountantLib.sol`
- [ ] T022 [US2] Test flash accounting for gas limit attacks (EIP-150 63/64 rule) - create analysis log
- [ ] T023 [P] [US2] Analyze Core.sol swap logic (24 assembly blocks) for solvency violations in `src/Core.sol`
- [ ] T024 [P] [US2] Review mathematical operations in `src/math/exp2.sol` (200 LOC) for overflow/precision loss
- [ ] T025 [P] [US2] Review sqrtRatio.sol (6 assembly blocks) for rounding exploits in `src/math/sqrtRatio.sol`
- [ ] T026 [P] [US2] Review delta.sol (7 assembly blocks) for calculation errors in `src/math/delta.sol`
- [ ] T027 [P] [US2] Analyze ExtensionCallPointsLib.sol for hook bypass vulnerabilities in `src/libraries/ExtensionCallPointsLib.sol`

### Finding Documentation & PoC Tasks

- [ ] T028 [US2] Create finding report for Critical vulnerability 1 (if found)
- [ ] T029 [US2] Write PoC test for Critical finding 1 in `test/POC_Critical_01.t.sol`
- [ ] T030 [US2] Create finding report for High vulnerability 1 (if found)
- [ ] T031 [US2] Write PoC test for High finding 1 in `test/POC_High_01.t.sol`
- [ ] T032 [US2] Create finding report for High vulnerability 2 (if found)
- [ ] T033 [US2] Write PoC test for High finding 2 in `test/POC_High_02.t.sol`
- [ ] T034 [US2] Validate all PoCs compile with `forge build --use 0.8.31`
- [ ] T035 [US2] Validate all PoCs execute successfully with `forge test --match-contract POC_`

**Deliverable**: Daily log `logs/day-01-critical-vulnerabilities.md` with findings and PoC tests

**Checkpoint**: Critical/High vulnerabilities identified, validated, and documented with working PoCs

---

## Phase 4: User Story 3 - Assembly Security Verification (Priority: P1) 🎯

**Goal**: Systematically review all 294 assembly blocks for bit cleaning, storage collisions, unchecked operations

**Independent Test**: Assembly security analysis complete with checklist for all 294 blocks

### Layer 1: Bit Cleaning (Narrow Types)

- [ ] T036 [P] [US3] Scan for uint96/uint160/uint128 parameters in assembly functions using `scripts/analysis-helpers.sh`
- [ ] T037 [US3] Review Core.sol assembly blocks for narrow type bit cleaning in `src/Core.sol` (24 blocks)
- [ ] T038 [P] [US3] Review FlashAccountant assembly for narrow type handling in `src/base/FlashAccountant.sol` (10 blocks)
- [ ] T039 [P] [US3] Review FlashAccountantLib assembly in `src/libraries/FlashAccountantLib.sol` (13 blocks)

### Layer 2: Storage Collision Detection

- [ ] T040 [US3] Review CoreStorageLayout.sol for custom storage slot definitions in `src/libraries/CoreStorageLayout.sol`
- [ ] T041 [P] [US3] Review TWAMMStorageLayout.sol for slot collisions in `src/libraries/TWAMMStorageLayout.sol`
- [ ] T042 [US3] Verify no collisions with OpenZeppelin proxy slots (EIP-1967)
- [ ] T043 [P] [US3] Analyze all sstore/sload operations in assembly blocks for collision risks

### Layer 3: Unchecked Arithmetic

- [ ] T044 [P] [US3] Scan assembly blocks for add/sub/mul/div without overflow checks
- [ ] T045 [US3] Review Core.sol arithmetic operations in assembly in `src/Core.sol`
- [ ] T046 [P] [US3] Review math library assembly arithmetic in `src/math/sqrtRatio.sol` and `src/math/delta.sol`

### Layer 4: External Call Failure Handling

- [ ] T047 [P] [US3] Scan assembly for call/staticcall/delegatecall operations
- [ ] T048 [US3] Verify Riley Holterhus 3.1.1 fix (balanceOf success check) still present in `src/base/FlashAccountant.sol`
- [ ] T049 [P] [US3] Review all token interaction assembly for return value validation

### Finding Documentation

- [ ] T050 [US3] Create findings for any assembly vulnerabilities discovered
- [ ] T051 [US3] Write PoC tests for assembly findings in `test/POC_Assembly_*.t.sol`

**Deliverable**: Daily log `logs/day-02-assembly-security.md` with analysis of all 294 assembly blocks

**Checkpoint**: All assembly blocks reviewed, vulnerabilities (if any) documented with PoCs

---

## Phase 5: User Story 4 - CLZ Opcode Security Verification (Priority: P1) 🎯 **[OSAKA EVM]**

**Goal**: Manually verify CLZ opcode security across 3 files using 5 vulnerability patterns

**Independent Test**: CLZ security analysis report with all 5 patterns checked across bitmap.sol, time.sol, ticks.sol

### Pattern H-1: Subtraction Underflow Detection

- [ ] T052 [US4] Scan `src/types/bitmap.sol` lines 55, 71 for `255 - clz(x)` pattern
- [ ] T053 [US4] Scan `src/math/ticks.sol` lines 115-118 for subtraction with CLZ
- [ ] T054 [US4] Verify zero-check exists BEFORE all `255 - clz()` operations
- [ ] T055 [US4] Test edge case: `clz(0) = 256` causes underflow - create test in `test/CLZ_Subtraction.t.sol`

### Pattern H-2: Normalization Shift Overflow Detection

- [ ] T056 [P] [US4] Scan for `shr(C, shl(clz(x), x))` pattern in all 3 CLZ files
- [ ] T057 [US4] Test edge case: `shl(256, x)` discards all bits - create test in `test/CLZ_Normalization.t.sol`

### Pattern H-3: Unsafe Type Casting Detection

- [ ] T058 [P] [US4] Scan for `uint8(clz(...))` or `int8(clz(...))` in all 3 CLZ files
- [ ] T059 [US4] Verify cast target is uint16+ or zero-check exists
- [ ] T060 [US4] Test edge case: `uint8(256) = 0` silent wrap - create test if vulnerable

### Pattern L-1: Signed Integer Usage Detection

- [ ] T061 [P] [US4] Scan for `clz(int256)` usage in all 3 CLZ files
- [ ] T062 [US4] Verify negative number handling (clz of negative always 0)

### Pattern L-2: Legacy Implementation Detection

- [ ] T063 [P] [US4] Scan entire codebase for legacy MSB/log2 binary search patterns
- [ ] T064 [US4] Identify gas optimization opportunities (replace with native CLZ)
- [ ] T065 [US4] Document as LOW severity gas optimization if found

### CLZ Analysis Consolidation

- [ ] T066 [US4] Create CLZ security analysis report in `specs/001-security-audit/clz-security-analysis.md`
- [ ] T067 [US4] Document all 5 pattern checks (H-1, H-2, H-3, L-1, L-2) with results
- [ ] T068 [US4] Create findings for any CLZ vulnerabilities discovered
- [ ] T069 [US4] Write PoC tests for CLZ findings in `test/POC_CLZ_*.t.sol`

**Deliverable**: `clz-security-analysis.md` with 5 pattern checks + findings (if any)

**Checkpoint**: All CLZ files verified against 5 security patterns, manual verification complete

---

## Phase 6: User Story 5 - Mathematical Correctness Analysis (Priority: P2)

**Goal**: Verify mathematical correctness across 5 high-risk math files using invariant-based approach

**Independent Test**: Math verification report with invariants tested for exp2, sqrtRatio, delta, ticks, liquidity

### Invariant 1: Solvency (Pool Balance ≥ Owed Liquidity)

- [ ] T070 [P] [US5] Create solvency invariant test in `test/invariants/Solvency.t.sol`
- [ ] T071 [US5] Test solvency after swaps, liquidity changes, position updates

### Invariant 2: Price Monotonicity (sqrtRatio Bounds)

- [ ] T072 [P] [US5] Review `src/math/sqrtRatio.sol` (69 LOC, 6 assembly blocks) for bounds violations
- [ ] T073 [US5] Create price monotonicity test in `test/invariants/PriceMonotonicity.t.sol`
- [ ] T074 [US5] Test MIN_SQRT_RATIO ≤ price ≤ MAX_SQRT_RATIO for all operations

### Invariant 3: Rounding Direction (Favor Protocol)

- [ ] T075 [P] [US5] Review `src/math/delta.sol` (85 LOC, 7 assembly blocks) for rounding direction
- [ ] T076 [US5] Verify token amounts OUT round DOWN (user gets less)
- [ ] T077 [US5] Verify token amounts IN round UP (user pays more)
- [ ] T078 [US5] Create rounding direction test in `test/invariants/Rounding.t.sol`

### Invariant 4: Exp2 Precision Bounds

- [ ] T079 [P] [US5] Review `src/math/exp2.sol` (200 LOC) for precision errors
- [ ] T080 [US5] Test exponential calculations against known values
- [ ] T081 [US5] Verify precision within acceptable threshold (<0.01% error)
- [ ] T082 [US5] Create exp2 precision test in `test/invariants/Exp2Precision.t.sol`

### Invariant 5: Tick Boundary Integrity

- [ ] T083 [P] [US5] Review `src/math/ticks.sol` (97 LOC) for tick bounds violations
- [ ] T084 [US5] Test MIN_TICK ≤ tick ≤ MAX_TICK for all price operations
- [ ] T085 [US5] Verify CLZ usage in ticks.sol doesn't violate H-1 pattern (from US4)
- [ ] T086 [US5] Create tick boundary test in `test/invariants/TickBounds.t.sol`

### Math Analysis Consolidation

- [ ] T087 [US5] Analyze `src/math/liquidity.sol` (76 LOC) for division by zero edge cases
- [ ] T088 [US5] Create findings for any math correctness issues discovered
- [ ] T089 [US5] Write PoC tests for math findings in `test/POC_Math_*.t.sol`

**Deliverable**: Daily log `logs/day-03-math-correctness.md` with invariant analysis

**Checkpoint**: All 5 math files verified, invariants tested, findings documented

---

## Phase 7: User Story 6 - Medium Risk Pattern Detection (Priority: P2)

**Goal**: Identify medium-severity issues (conditional loss, griefing, broken functionality)

**Independent Test**: Medium findings identified with severity justification per Code4rena criteria

### Oracle Extension Analysis

- [ ] T090 [P] [US6] Analyze Oracle.sol (18 assembly blocks) for TWAP manipulation in `src/extensions/Oracle.sol`
- [ ] T091 [US6] Test oracle manipulation scenarios with price swings

### TWAMM Extension Analysis

- [ ] T092 [P] [US6] Analyze TWAMM.sol order execution for economic attacks in `src/extensions/TWAMM.sol`
- [ ] T093 [US6] Review sale rate constraints and order validation

### MEVCapture Extension Analysis

- [ ] T094 [P] [US6] Analyze MEVCapture.sol fee extraction for griefing vectors in `src/extensions/MEVCapture.sol`
- [ ] T095 [US6] Test tick manipulation scenarios during MEV capture

### Position Management Analysis

- [ ] T096 [P] [US6] Analyze BasePositions.sol for withdrawal edge cases in `src/base/BasePositions.sol`
- [ ] T097 [US6] Verify positions can always be withdrawn (except third-party extensions)

### Access Control Analysis

- [ ] T098 [P] [US6] Analyze PositionsOwner.sol for unauthorized actions in `src/PositionsOwner.sol`
- [ ] T099 [US6] Verify role restrictions for metadata and fee collection

### Medium Finding Documentation

- [ ] T100 [US6] Create findings for Medium severity vulnerabilities
- [ ] T101 [US6] Write PoC tests for Medium findings in `test/POC_Medium_*.t.sol`

**Deliverable**: Daily log `logs/day-04-medium-risks.md` with extension and position analysis

**Checkpoint**: Medium risk patterns identified and documented

---

## Phase 8: User Story 7 - Gas Optimization & Low Risk Issues (Priority: P3)

**Goal**: Document gas optimizations and low-severity findings for QA report

**Independent Test**: Consolidated QA report with gas optimizations and informational findings

### Static Analysis Execution

- [ ] T102 [US7] Run Aderyn 0.6.5 using `./scripts/safe-static-analysis.sh aderyn`
- [ ] T103 [US7] Run Slither 0.11.3 using `./scripts/safe-static-analysis.sh slither`
- [ ] T104 [US7] Filter Aderyn/Slither output for valid LOW/Informational findings
- [ ] T105 [US7] Cross-reference static analysis findings with known-issues-checklist.md (remove duplicates)

### Gas Optimization Analysis

- [ ] T106 [P] [US7] Run `forge test --gas-report` to identify gas-heavy operations
- [ ] T107 [US7] Identify optimization opportunities that don't compromise security
- [ ] T108 [US7] Document CLZ replacement opportunities (Pattern L-2 from US4)

### Code Quality Review

- [ ] T109 [P] [US7] Document dead code and unused imports
- [ ] T110 [P] [US7] Note inconsistent naming or documentation gaps
- [ ] T111 [P] [US7] Provide constructive recommendations for code quality

### QA Report Consolidation

- [ ] T112 [US7] Consolidate all LOW severity findings into QA report
- [ ] T113 [US7] Consolidate all gas optimizations into QA report
- [ ] T114 [US7] Consolidate all informational findings into QA report
- [ ] T115 [US7] Create `specs/001-security-audit/qa-report.md` with categorized findings

**Deliverable**: `qa-report.md` with LOW/Gas/Informational findings

**Checkpoint**: QA report complete, all severity levels documented

---

## Phase 9: Polish & Code4rena Submission

**Purpose**: Final validation and submission preparation

### PoC Validation

- [ ] T116 Compile all PoC tests: `forge build --use 0.8.31`
- [ ] T117 Execute all PoC tests: `forge test --match-contract POC_ -vvvv`
- [ ] T118 Verify console output clearly demonstrates impact for each PoC
- [ ] T119 Ensure no PoCs use mocked contracts (per Code4rena rules)

### Finding Quality Assurance

- [ ] T120 Review all Critical/High findings against Code4rena severity criteria
- [ ] T121 Verify all findings have quantified impact (not just "bad things happen")
- [ ] T122 Cross-check all findings against known-issues-checklist.md (final duplicate check)
- [ ] T123 Verify no publicly known issues from README.md are included

### Submission Package Preparation

- [ ] T124 Create final submission directory `specs/001-security-audit/submission/`
- [ ] T125 Copy all Critical/High finding reports to submission directory
- [ ] T126 Copy all Medium finding reports to submission directory
- [ ] T127 Copy QA report to submission directory
- [ ] T128 Copy all PoC tests to submission directory
- [ ] T129 Create submission summary document with statistics (total findings, severities, PoC count)

### Final Submission

- [ ] T130 Submit findings to Code4rena platform
- [ ] T131 Verify submission confirmation received
- [ ] T132 Archive audit workspace in `specs/001-security-audit/archive/`

**Deliverable**: Code4rena submission complete before December 10, 2025 deadline

---

## Dependencies & Execution Order

### Critical Path (MUST be sequential):
1. **Phase 1** (Setup) → **Phase 2** (Known Issues US1) → **Phase 3-8** (Analysis US2-US7) → **Phase 9** (Submission)

### Parallelization Opportunities:

**After Phase 2 Complete** (Known Issues Filter Ready):
- US2 (Critical Vulnerabilities) - can run in parallel with US3, US4
- US3 (Assembly Security) - can run in parallel with US2, US4
- US4 (CLZ Security) - can run in parallel with US2, US3

**After Phase 5 Complete** (P1 stories done):
- US5 (Math Correctness) - can run in parallel with US6, US7
- US6 (Medium Risks) - can run in parallel with US5, US7
- US7 (Gas/QA) - can run in parallel with US5, US6

### Task Ownership Suggestions:

**High Priority (P1) - Focus Here First**:
- US1: Known Issues (T008-T019) - 1-2 hours
- US2: Critical Vulns (T020-T035) - 2-3 days
- US3: Assembly (T036-T051) - 2-3 days
- US4: CLZ Security (T052-T069) - 1 day

**Medium Priority (P2) - After P1 Complete**:
- US5: Math (T070-T089) - 2 days
- US6: Medium Risks (T090-T101) - 1-2 days

**Low Priority (P3) - Final Week**:
- US7: QA/Gas (T102-T115) - 1 day

**Submission** (Final 2 days):
- Phase 9 (T116-T132) - 2 days

---

## Success Metrics

**Minimum Requirements** (from spec.md success criteria):
- [ ] ✅ SC-001: 100% of in-scope files analyzed (91/91)
- [ ] ✅ SC-002: 100% of assembly blocks reviewed (294/294)
- [ ] ✅ SC-003: 100% of CLZ files verified (3/3)
- [ ] ✅ SC-005: All High/Medium findings have validated PoC tests
- [ ] ✅ SC-006: Zero duplicate findings vs prior audits
- [ ] ✅ SC-022: Minimum 3 validated High/Medium findings submitted
- [ ] ✅ SC-023: At least 1 novel vulnerability not in prior audits
- [ ] ✅ SC-025: Submission ready by December 10, 2025 deadline

**Constitution Compliance**:
- [ ] ✅ FR-020: Assembly-First Scrutiny (Principle I) - US3 complete
- [ ] ✅ FR-021: CLZ Opcode Awareness (Principle II) - US4 complete
- [ ] ✅ FR-022: Known Issue Elimination (Principle III) - US1 complete
- [ ] ✅ FR-023: Flash Accounting Priority (Principle IV) - US2 prioritizes FlashAccountant
- [ ] ✅ FR-024: Mathematical Correctness (Principle V) - US5 complete

---

## Notes

**This is a SECURITY AUDIT task list**, not feature development. Key differences:
- Tasks ANALYZE existing code (read-only), not build new features
- Tasks CREATE findings and PoCs, not implement functionality
- Success = vulnerabilities found and documented, not features shipped
- Deadline is FIXED (Dec 10, 2025) - cannot slip

**Task Organization**:
- Organized by USER STORY (US1-US7) per spec.md
- Each user story is INDEPENDENT and TESTABLE
- US1 is BLOCKING - must complete before others (known issues filter)
- US2-US4 are P1 (parallel after US1)
- US5-US6 are P2 (parallel after P1)
- US7 is P3 (final QA consolidation)

**Daily Execution**:
- Follow quickstart.md schedule (21 days)
- Create daily logs in `logs/day-XX-[component].md`
- Use `scripts/analysis-helpers.sh` for automated pattern detection
- Apply constitution principles (assembly-first, CLZ awareness, known issue filter)

**Archon MCP Integration**:
- Tasks will be synced to Archon MCP for project management
- Use Archon task status tracking (todo → doing → review → done)
- Assignee defaults to "User" for human-led audit tasks
- Feature label: "Security Audit"
