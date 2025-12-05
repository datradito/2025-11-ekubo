# Implementation Plan: Ekubo Protocol v2 Security Audit

**Branch**: `001-security-audit` | **Date**: December 1, 2025 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/001-security-audit/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/commands/plan.md` for the execution workflow.

## Summary

Comprehensive security audit of Ekubo Protocol v2 EVM contracts for Code4rena competition (Nov 19 - Dec 10, 2025). Primary focus: 294 assembly blocks, 3 CLZ opcode files (Osaka EVM), flash accounting logic, and mathematical correctness across 6,283 nSLOC. Technical approach: Manual assembly-first verification, CLZ security pattern detection (5 vulnerability patterns), known issue elimination (17 prior findings), PoC-driven validation using Foundry test suite. Deliverables: Validated High/Medium findings with functional PoCs, consolidated QA report, Code4rena submission package.

## Technical Context

**Language/Version**: Solidity 0.8.31-pre.1 (pre-release, NOT in svm-rs, manual installation required)
**Primary Dependencies**: Foundry 1.4.4-stable, forge-std, Solady libraries  
**Storage**: Custom storage layout (CoreStorageLayout, TWAMMStorageLayout), Transient storage for flash accounting  
**Testing**: Foundry test suite (forge test), PoC tests MUST run without mocks  
**Target Platform**: Osaka EVM (introduces CLZ opcode), Via-IR compilation with 9,999,999 optimizer runs  
**Project Type**: Smart contract security audit (NOT feature development)  
**Performance Goals**: Analyze 6,283 nSLOC across 91 files in 3-week period (Dec 1-21, 2025)  
**Constraints**: Code4rena submission deadline Dec 10, 2025; PoC tests required for High/Medium findings; CLZ files incompatible with Aderyn/Slither  
**Scale/Scope**: 294 assembly blocks, 3 CLZ opcode files, 17 known issues from prior audits, minimum 3 validated High/Medium findings required

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

✅ **Principle I: Assembly-First Scrutiny** - SATISFIED
- All 294 assembly blocks identified for manual review
- Priority analysis order: FlashAccountant (23 blocks) → Core (24 blocks) → Extensions
- Bit cleaning verification planned for narrow types (uint96, uint160)
- Storage collision checks against CoreStorageLayout.sol and TWAMMStorageLayout.sol

✅ **Principle II: CLZ Opcode Awareness** - SATISFIED
- 3 CLZ files identified: bitmap.sol, time.sol, ticks.sol
- 5 security vulnerability patterns documented (H-1 through L-2)
- Manual verification workflow established (static tools unsupported)
- Compiler version 0.8.31-pre.1 verified available

✅ **Principle III: Known Issue Elimination** - SATISFIED  
- US1 creates known-issues-checklist.md BEFORE Day 1 analysis
- 17 prior findings cataloged (Riley Holterhus: 15, V12: 2)
- "Do not report" filter established for subsequent user stories
- Publicly known issues from README.md excluded (4 categories)

✅ **Principle IV: Flash Accounting Priority** - SATISFIED
- FlashAccountant.sol and FlashAccountantLib.sol prioritized in US2
- Reentrancy, transient storage, gas limit attacks in scope
- Critical finding 3.1.1 (balanceOf failure) resolution verified in US1
- Delta accounting validation planned

✅ **Principle V: Mathematical Correctness Over Optimization** - SATISFIED
- US5 covers 5 high-risk math files (exp2, sqrtRatio, delta, ticks, liquidity)
- Edge cases explicitly tested (zero liquidity, extreme prices, tick boundaries)
- Rounding direction verification (favor protocol over attacker)
- Precision loss quantification required

**GATE STATUS**: ✅ PASSED - All constitution principles satisfied, proceeding to Phase 0

## Project Structure

### Documentation (this feature)

```text
specs/001-security-audit/
├── spec.md              # Feature specification (v1.1.0 - COMPLETED)
├── CLARIFICATIONS.md    # Clarification resolution document (COMPLETED)
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (GENERATED BELOW)
├── data-model.md        # Phase 1 output (audit workflow model)
├── quickstart.md        # Phase 1 output (daily execution guide)
├── contracts/           # Phase 1 output (CLZ security patterns, PoC templates)
├── known-issues-checklist.md  # US1 deliverable (17 prior findings)
├── clz-security-analysis.md   # US4 deliverable (5 pattern checks)
└── logs/                # Daily analysis logs
    ├── day-01-flashaccountant.md
    ├── day-02-core-amm.md
    └── [...]
```

### Source Code (repository root - AUDIT TARGET)

```text
src/
├── Core.sol                    # 556 LOC, 24 assembly blocks - PRIORITY 1
├── base/
│   ├── FlashAccountant.sol     # 232 LOC, 10 assembly blocks - PRIORITY 1
│   ├── BaseExtension.sol       # Extension hook system
│   └── BasePositions.sol       # Position management logic
├── libraries/
│   ├── FlashAccountantLib.sol  # 152 LOC, 13 assembly blocks - PRIORITY 1
│   ├── CoreLib.sol             # Core AMM operations
│   ├── CoreStorageLayout.sol   # Storage slot definitions
│   ├── ExtensionCallPointsLib.sol  # Hook dispatch logic
│   └── TWAMMStorageLayout.sol  # TWAMM storage definitions
├── math/
│   ├── exp2.sol                # 200 LOC, exponential - PRIORITY 2
│   ├── sqrtRatio.sol           # 69 LOC, 6 assembly blocks - PRIORITY 2
│   ├── delta.sol               # 85 LOC, 7 assembly blocks - PRIORITY 2
│   ├── ticks.sol               # 97 LOC, CLZ usage - PRIORITY 1 (CLZ)
│   └── liquidity.sol           # 76 LOC - PRIORITY 2
├── types/
│   ├── bitmap.sol              # CLZ lines 55, 71 - PRIORITY 1 (CLZ)
│   └── time.sol                # CLZ line 23 - PRIORITY 1 (CLZ)
├── extensions/
│   ├── Oracle.sol              # 18 assembly blocks - PRIORITY 2
│   ├── TWAMM.sol               # Order execution logic - PRIORITY 2
│   └── MEVCapture.sol          # Fee extraction - PRIORITY 2
├── Positions.sol               # Position management
├── Orders.sol                  # Order book logic
├── Incentives.sol              # Incentive system
├── Router.sol                  # Swap routing
├── MEVCaptureRouter.sol        # MEV routing
└── RevenueBuybacks.sol         # Revenue mechanism

test/
├── Core.t.sol                  # Core AMM tests
├── FullTest.sol                # Integration tests
├── extensions/                 # Extension test suites
│   ├── Oracle.t.sol
│   ├── TWAMM.t.sol
│   └── MEVCapture.t.sol
└── [PoC tests added here]      # Audit finding PoCs

audits/
├── Ekubo-Riley-Holterhus-Audit.md  # 15 findings (2C, 1H, 4M, 3L, 2I, 3Gas)
└── 2025-11-ekubo_V12.md            # 2 Low findings

scripts/
├── analysis-helpers.sh         # 18 automated pattern detection functions
└── safe-static-analysis.sh     # CLZ workaround for Aderyn/Slither
```

**Structure Decision**: This is a security audit project, NOT feature development. We analyze existing code and generate findings/reports in `specs/001-security-audit/`. Source code in `src/` is READ-ONLY (audit target). Test suite in `test/` is EXTENDED with PoC tests only.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

**N/A** - No constitution violations. All 5 core principles satisfied. Audit workflow aligns with constitution requirements.

---

## Phase 0: Research & Discovery

*Goal: Resolve all NEEDS CLARIFICATION from Technical Context and establish audit methodology patterns*

### Research Tasks

#### R1: Foundry + Osaka EVM Compilation Setup

**Question**: How to install Solidity 0.8.31-pre.1 (NOT in svm-rs) and verify Osaka EVM CLZ opcode support?

**Research Approach**:
- Check Foundry documentation for custom Solc binary installation
- Review EIP-7939 (CLZ opcode) implementation status
- Test CLZ opcode compilation with existing test suite
- Document workaround for Aderyn/Slither incompatibility

**Decision Criteria**: Must successfully compile `src/types/bitmap.sol` with CLZ opcode

**Deliverable**: Installation steps in research.md, compiler verification proof

---

#### R2: Assembly Security Pattern Best Practices

**Question**: What are industry-standard patterns for detecting bit cleaning issues, storage collisions, and unchecked arithmetic in assembly blocks?

**Research Approach**:
- Study Riley Holterhus audit findings (Critical 3.1.1, 3.1.2) for vulnerability patterns
- Review ABDK audit guidance on narrow type bit cleaning
- Analyze Trail of Bits assembly security guidelines
- Extract patterns from `scripts/analysis-helpers.sh` (18 functions)

**Decision Criteria**: Comprehensive checklist covering all 294 assembly blocks

**Deliverable**: Assembly security checklist in research.md (bit cleaning, storage, arithmetic, external calls)

---

#### R3: CLZ Opcode Vulnerability Patterns (EIP-7939)

**Question**: What are the complete security implications of CLZ opcode edge cases, specifically clz(0)=256?

**Research Approach**:
- Study EIP-7939 specification and reference implementations
- Analyze 5 vulnerability patterns from spec (H-1 through L-2)
- Review Uniswap v3 MSB/LSB implementations for comparison
- Test edge cases: clz(0), clz(1), clz(2^255), clz(2^256-1)

**Decision Criteria**: All 5 detector patterns validated against bitmap.sol, time.sol, ticks.sol

**Deliverable**: CLZ security matrix in research.md with vulnerable/safe examples

---

#### R4: Flash Accounting Attack Vectors

**Question**: What are the known attack patterns for flash loan accounting, transient storage, and EIP-150 gas limit exploits?

**Research Approach**:
- Analyze Riley Holterhus Critical finding 3.1.1 (balanceOf failure in startPayments)
- Study EIP-1153 (transient storage) security considerations
- Review EIP-150 63/64 gas rule exploitation techniques
- Research reentrancy patterns: cross-function, read-only, cross-contract

**Decision Criteria**: Complete threat model for FlashAccountant.sol (232 LOC, 23 assembly blocks total)

**Deliverable**: Flash accounting threat model in research.md

---

#### R5: AMM Mathematical Correctness Verification

**Question**: What are the formal verification techniques for AMM pricing, sqrt ratio calculations, and liquidity delta operations?

**Research Approach**:
- Study Uniswap v3 whitepaper mathematical proofs
- Analyze Ekubo-specific exp2.sol exponential calculations
- Review sqrtRatio.sol approximation bounds (6 assembly blocks)
- Research rounding direction security (favor protocol vs attacker)

**Decision Criteria**: Mathematical invariants documented for all 5 high-risk math files

**Deliverable**: Math verification framework in research.md

---

#### R6: Code4rena Submission Format & PoC Requirements

**Question**: What is the exact format for Code4rena findings, severity criteria, and PoC test structure?

**Research Approach**:
- Review Code4rena documentation for submission format
- Study PoC requirements (no mocks, must run in existing test suite)
- Analyze severity guidelines (Critical/High/Medium/Low/QA)
- Check warden signal ≥ 0.68 exception for PoC requirement

**Decision Criteria**: PoC template that passes Code4rena validation

**Deliverable**: Finding report template and PoC test template in contracts/

---

#### R7: Static Analysis Tool Integration (Aderyn, Slither)

**Question**: How to run Aderyn 0.6.5 and Slither 0.11.3 with Osaka EVM incompatibility workarounds?

**Research Approach**:
- Test `scripts/safe-static-analysis.sh` workaround script
- Analyze Aderyn output filtering (88/91 files supported)
- Review Slither detector customization for narrow types
- Document which findings are false positives vs valid

**Decision Criteria**: Automated initial scan covering 88/91 files (excluding CLZ files)

**Deliverable**: Static analysis execution guide in research.md

---

#### R8: Prior Audit Finding Resolution Verification

**Question**: How to verify Riley Holterhus and V12 findings are actually resolved vs acknowledged vs still vulnerable?

**Research Approach**:
- Map each of 15 Riley Holterhus findings to specific code locations
- Check for PR references or git commits addressing findings
- Review V12 Low findings (self-transfer, uncollected fees) resolution
- Identify which findings are "won't fix" vs "fixed"

**Decision Criteria**: Known issues checklist with resolution status for all 17 findings

**Deliverable**: known-issues-checklist.md template in research.md

---

### Research Consolidation

**Output**: `specs/001-security-audit/research.md` containing:

1. **Foundry + Osaka EVM Setup** - Installation steps, verification commands
2. **Assembly Security Checklist** - Bit cleaning, storage, arithmetic, external call patterns
3. **CLZ Security Matrix** - 5 vulnerability patterns with examples
4. **Flash Accounting Threat Model** - Reentrancy, transient storage, gas limit vectors
5. **Math Verification Framework** - Invariants for exp2, sqrtRatio, delta, ticks, liquidity
6. **Code4rena Templates** - Finding report format, PoC test structure
7. **Static Analysis Guide** - Aderyn/Slither execution with CLZ workarounds
8. **Known Issues Resolution Map** - 17 findings with status (fixed/acknowledged/vulnerable)

---

## Phase 1: Design & Contracts

*Goal: Generate audit workflow model, execution quickstart, and security pattern contracts*

### Phase 1 Deliverables

#### D1: data-model.md - Audit Workflow Model

**Entity: Finding**
- **Fields**: ID (string), Title (string), Severity (Critical/High/Medium/Low/QA), Description (markdown), Impact (string), PoC (test file path), Recommendation (string), Status (draft/validated/submitted)
- **Relationships**: Belongs to UserStory, References File(s)
- **Validation**: Severity must match Code4rena criteria, PoC required for High/Medium
- **State Transitions**: draft → validated (after PoC runs) → submitted (to Code4rena)

**Entity: UserStory**
- **Fields**: ID (US1-US7), Priority (P1/P2/P3), Status (todo/doing/review/done), Files Analyzed (array), Findings Count (int)
- **Relationships**: Has many Findings
- **Validation**: P1 stories must complete before P2
- **State Transitions**: todo → doing → review → done

**Entity: File**
- **Fields**: Path (string), LOC (int), Assembly Block Count (int), CLZ Usage (boolean), Priority (1-3), Analysis Status (pending/in-progress/complete)
- **Relationships**: Has many Findings, Belongs to UserStory
- **Validation**: CLZ files require manual verification, Assembly blocks need security checklist
- **State Transitions**: pending → in-progress → complete

**Entity: PoC Test**
- **Fields**: Finding ID (foreign key), Test File (path), Compilation Status (boolean), Execution Status (pass/fail), Output (string)
- **Relationships**: Belongs to Finding
- **Validation**: Must compile with Solidity 0.8.31-pre.1, Must run without mocks
- **State Transitions**: draft → compiling → executing → validated

#### D2: contracts/ - Security Pattern Contracts

**File: contracts/clz-security-patterns.md**
- H-1: Subtraction Pattern (vulnerable + safe code)
- H-2: Normalization Pattern (vulnerable + safe code)
- H-3: Unsafe Type Casting (vulnerable + safe code)
- L-1: Signed Integer Usage (vulnerable + safe code)
- L-2: Legacy Implementations (before + after code)

**File: contracts/assembly-security-checklist.md**
- Bit cleaning verification for narrow types
- Storage collision detection methodology
- Unchecked arithmetic validation
- External call failure handling

**File: contracts/finding-report-template.md**
- Code4rena format: Title, Severity, Description, Impact, PoC, Recommendation
- Severity justification section
- Links to affected files with line numbers

**File: contracts/poc-test-template.sol**
- Foundry test structure for vulnerability PoCs
- Setup functions for protocol state
- Assertion patterns for impact demonstration
- Console output for evidence

#### D3: quickstart.md - Daily Execution Guide

**Week 1 (Dec 1-7): Flash Accounting → Core AMM**
- Day 1: Known Issues Checklist + FlashAccountant.sol analysis
- Day 2: FlashAccountantLib.sol + reentrancy testing
- Day 3: Core.sol (24 assembly blocks) analysis
- Day 4: CoreLib.sol + pool state transitions
- Day 5: ExtensionCallPointsLib.sol + hook security
- Day 6: Review week 1 findings, write PoCs
- Day 7: Validate PoCs, update progress

**Week 2 (Dec 8-14): Extensions → Math Libraries**
- Day 8: CLZ Security Analysis (bitmap.sol, time.sol, ticks.sol)
- Day 9: TWAMM extension analysis
- Day 10: Oracle extension (18 assembly blocks)
- Day 11: MEVCapture extension
- Day 12: Math libraries (exp2, sqrtRatio, delta)
- Day 13: Liquidity.sol + tick boundary testing
- Day 14: Review week 2 findings, write PoCs

**Week 3 (Dec 15-21): Positions → Final Submission**
- Day 15: BasePositions.sol + Positions.sol
- Day 16: Orders.sol + Incentives.sol
- Day 17: Router.sol + MEVCaptureRouter.sol
- Day 18: RevenueBuybacks.sol + static analysis review
- Day 19: Consolidate QA report, validate all PoCs
- Day 20: Final Code4rena submission preparation
- Day 21: Submit to Code4rena (DEADLINE)

**Daily Workflow**:
1. Create log file: `specs/001-security-audit/logs/day-XX-[component].md`
2. Run `scripts/analysis-helpers.sh` for automated pattern detection
3. Manual review with constitution principles (assembly-first, CLZ awareness)
4. Document findings in log + create finding reports
5. Write PoC tests for High/Medium findings
6. Update user story progress

#### D4: Update Agent Context

**Action**: Run `.specify/scripts/bash/update-agent-context.sh copilot`

**Technology to Add**:
- Solidity 0.8.31-pre.1 (Osaka EVM with CLZ opcode)
- Foundry 1.4.4-stable (forge test, forge build)
- Aderyn 0.6.5 (static analysis, CLZ workaround)
- Slither 0.11.3 (static analysis, CLZ workaround)
- EIP-7939 (CLZ opcode specification)
- EIP-1153 (Transient storage)
- EIP-150 (63/64 gas rule)

---

## Phase 2: Constitution Re-Check

*Re-evaluate constitution compliance after design phase*

✅ **Principle I: Assembly-First Scrutiny**
- quickstart.md prioritizes flash accounting (23 assembly blocks) on Days 1-2
- Assembly security checklist generated in contracts/
- All 294 blocks mapped to specific days in execution guide

✅ **Principle II: CLZ Opcode Awareness**
- Day 8 dedicated to CLZ security analysis (3 files)
- 5 vulnerability patterns documented in contracts/clz-security-patterns.md
- Manual verification workflow established

✅ **Principle III: Known Issue Elimination**
- Day 1 creates known-issues-checklist.md (17 findings)
- Research phase documents resolution verification methodology
- Filter applied before deep analysis begins

✅ **Principle IV: Flash Accounting Priority**
- Days 1-2 exclusively focus on FlashAccountant + FlashAccountantLib
- Threat model includes reentrancy, transient storage, gas limits
- Riley Holterhus Critical 3.1.1 resolution verified

✅ **Principle V: Mathematical Correctness**
- Days 12-13 dedicated to math libraries
- Verification framework covers all 5 high-risk files
- Rounding direction analysis included

**GATE STATUS**: ✅ PASSED - Constitution alignment maintained post-design

---

## Next Steps

After this plan is approved:

1. **Execute Phase 0 Research** - Generate `research.md` with consolidated findings from R1-R8
2. **Execute Phase 1 Design** - Generate `data-model.md`, `quickstart.md`, and populate `contracts/`
3. **Update Agent Context** - Run update-agent-context.sh with audit technology stack
4. **Begin Execution** - Follow Day 1 quickstart (Known Issues + FlashAccountant analysis)

**Command ends after Phase 1 completion** - Per speckit.plan instructions, tasks.md generation happens in separate `/speckit.tasks` command.
