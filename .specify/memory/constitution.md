<!--
SYNC IMPACT REPORT
==================
Version: 0.0.0 → 1.0.0
Rationale: Initial constitution creation for Ekubo Protocol audit project

Modified Principles: N/A (initial version)

Added Sections:
  - Core Audit Principles (5 security-focused principles)
    I. Assembly-First Scrutiny (294 assembly blocks)
    II. CLZ Opcode Awareness (Osaka EVM experimental)
    III. Known Issue Elimination (prior audits)
    IV. Flash Accounting Priority (highest impact surface)
    V. Mathematical Correctness Over Optimization
  - Known Technical Constraints (compiler, EVM, tools)
  - Audit Workflow Standards (3-week schedule, PoC requirements)
  - Governance (versioning, compliance, conflict resolution)

Templates Requiring Updates:
  ✅ plan-template.md - Reviewed, no constitutional conflicts (feature development focus)
  ✅ spec-template.md - Reviewed, no constitutional conflicts (user stories focus)
  ✅ tasks-template.md - Reviewed, no constitutional conflicts (task organization focus)
  ✅ checklist-template.md - Not reviewed (standard checklist format)
  ✅ agent-file-template.md - Not reviewed (agent workspace format)
  
Template Analysis:
  - Templates focus on feature development workflows
  - Constitution focuses on security audit principles
  - No conflicts identified: templates are for building features, constitution governs audit process
  - Templates may be useful for documenting findings and remediation plans

Follow-up TODOs:
  - Consider creating audit-specific templates for:
    - Finding report template (severity, impact, PoC, recommendation)
    - Daily analysis log template (files reviewed, patterns found, issues identified)
    - PoC test case template (conforming to Code4rena requirements)
  - Update version to 1.1.0 when manual analysis framework is completed
  - Add new principles if Osaka EVM patterns reveal new security classes
-->


# Ekubo Protocol Audit Constitution

**Project**: Ekubo Protocol v2 EVM Contracts (Code4rena Competition)  
**Audit Period**: November 19 - December 10, 2025  
**Scope**: 6,283 nSLOC across 91 Solidity files

## Core Principles

### I. Assembly-First Scrutiny (NON-NEGOTIABLE)

Every assembly block MUST be treated as high-risk and analyzed with extreme prejudice. The codebase contains 294 assembly blocks across 91 files, representing critical optimization logic.

**Requirements**:
- All assembly blocks MUST be manually reviewed for bit cleaning, overflow checks, and storage collisions
- Functions using assembly MUST validate that narrow type inputs (uint96, uint160, etc.) have clean upper bits
- Storage layout in assembly MUST be verified against CoreStorageLayout and TWAMMStorageLayout definitions
- Custom storage slots MUST be checked for collisions with OpenZeppelin or standard patterns

**Rationale**: The ABDK audit and Riley Holterhus audit identified multiple vulnerabilities where uncleaned bits or storage assumptions led to critical issues. Assembly usage is the #1 attack surface.

### II. CLZ Opcode Awareness (Osaka EVM)

All code using the `clz` (Count Leading Zeros) opcode MUST receive special handling and cannot be validated by standard static analysis tools.

**CLZ Usage Locations**:
- `src/types/bitmap.sol` (lines 55, 71)
- `src/math/time.sol` (line 23)
- `src/math/ticks.sol` (lines 115-118)

**Requirements**:
- CLZ-using files MUST be manually verified for correctness
- Any static analysis of CLZ files requires the temporary workaround scripts in `scripts/`
- Changes to CLZ logic MUST include comprehensive unit tests
- Compiler version 0.8.31-pre.1 MUST be used (manual installation required)

**Rationale**: Osaka EVM is experimental; standard tools (Aderyn 0.6.5, Slither 0.11.3) do not support it. CLZ failures could break core AMM tick/time logic.

### III. Known Issue Elimination (Prior Audit Context)

All findings from previous audits MUST be verified as resolved and MUST NOT be re-reported.

**Previous Audit Sources**:
- Riley Holterhus Audit (November 18, 2025): 2 Critical, 1 High, 4 Medium, 3 Low, 2 Informational
- V12 AI Audit (Zellic): 2 Low findings (self-transfer, uncollected fees)
- ABDK Audit (referenced): Bit cleaning issues in narrow types

**Requirements**:
- Check `audits/Ekubo-Riley-Holterhus-Audit.md` before submitting findings
- Check `2025-11-ekubo_V12.md` for AI-identified issues
- Do NOT report publicly known issues from README.md (non-standard tokens, extension freezing, TWAMM price guarantees, compiler vulnerabilities)

**Rationale**: Code4rena invalidates duplicate findings. Wasted effort on known issues reduces time for novel vulnerability discovery.

### IV. Flash Accounting Priority

Flash loan accounting logic in FlashAccountant and FlashAccountantLib MUST be analyzed first as the highest-impact vulnerability surface.

**Critical Files**:
- `src/base/FlashAccountant.sol` (232 LOC, 10 assembly blocks)
- `src/libraries/FlashAccountantLib.sol` (152 LOC, 13 assembly blocks)

**Requirements**:
- Reentrancy patterns MUST be exhaustively tested
- Transient storage MUST be validated for cross-call isolation
- `startPayments()` / `completePayments()` delta accounting MUST prevent balance manipulation
- Gas limit attacks (EIP-150 63/64 rule) MUST be considered

**Rationale**: Riley Holterhus identified Critical finding (3.1.1) where `balanceOf()` failures in `startPayments()` allowed zero-balance exploitation. Flash accounting directly controls solvency invariants.

### V. Mathematical Correctness Over Optimization

Complex mathematical operations (exp2, sqrtRatio, ticks, liquidity) MUST prioritize correctness over gas savings.

**High-Risk Math Files**:
- `src/math/exp2.sol` (200 LOC, exponential calculations)
- `src/math/sqrtRatio.sol` (69 LOC, 6 assembly blocks)
- `src/math/delta.sol` (85 LOC, 7 assembly blocks)
- `src/math/ticks.sol` (97 LOC, uses CLZ)
- `src/math/liquidity.sol` (76 LOC)

**Requirements**:
- Overflow/underflow MUST be checked even with Solidity 0.8 safeguards
- Rounding direction MUST favor the protocol (never the attacker)
- Precision loss in multi-step calculations MUST be quantified
- Edge cases (zero liquidity, extreme prices, min/max ticks) MUST have unit tests

**Rationale**: AMM pricing errors compound across swaps. A single rounding error can drain pools or lock positions. Math is non-negotiable correctness territory.

## Known Technical Constraints

### Compiler & EVM Version
- **Solidity**: 0.8.31-pre.1 (pre-release, NOT in svm-rs)
- **EVM**: Osaka (introduces `clz` opcode)
- **Foundry**: 1.4.4-stable minimum
- **Via-IR**: Required (9,999,999 optimizer runs)

### Static Analysis Limitations
- **Aderyn 0.6.5**: Does NOT support Osaka EVM (falls back to Cancun)
- **Slither 0.11.3**: Does NOT support Osaka EVM
- **Workaround**: Use `scripts/safe-static-analysis.sh` to temporarily disable CLZ opcodes

### Storage Architecture
- Custom storage layout (NOT standard Solidity)
- Transient storage used for flash accounting
- Extension call points use inline assembly for hook dispatch
- Storage slot collisions are a known risk area

### Third-Party Extension Risks
- Extensions CAN freeze pools and lock user capital (acceptable risk per README)
- In-scope extensions (Oracle, TWAMM, MEVCapture) MUST NOT freeze pools
- Extension initialization MUST be access-controlled

## Audit Workflow Standards

### Analysis Execution Order
1. **Week 1 (Dec 1-7)**: Flash accounting → Core AMM → Extension system → Router
2. **Week 2 (Dec 8-14)**: TWAMM extension → Oracle → MEVCapture → Math libraries → Bitmap/time logic
3. **Week 3 (Dec 15-21)**: Position management → Orders/Incentives → Revenue buybacks → Integration testing

### Proof of Concept Requirements (Code4rena Mandatory)
- PoCs MUST run in the provided Foundry test suite
- PoCs MUST NOT mock contract-initiated calls
- PoCs MUST NOT use mock contracts instead of in-scope implementations
- PoCs MUST execute successfully and demonstrate the vulnerability
- Exception: PoC optional for wardens with signal ≥ 0.68

### Finding Severity Guidelines
- **Critical/High**: Direct loss of funds, insolvency invariant violation, privilege escalation
- **Medium**: Conditional loss, griefing with material impact, broken core functionality
- **Low**: Edge case issues, informational improvements, gas inefficiencies
- **Downgraded Low findings**: Ineligible for awards (per Code4rena rules)

### Documentation Usage
- **Manual Analysis Guide**: `MANUAL_ANALYSIS_GUIDE.md` (500+ lines, 10 focus areas)
- **Quick Start Schedule**: `QUICK_START.md` (3-week day-by-day plan)
- **Analysis Helpers**: `scripts/analysis-helpers.sh` (18 automated pattern detection functions)
- **Previous Findings**: `audits/Ekubo-Riley-Holterhus-Audit.md`, `2025-11-ekubo_V12.md`

## Governance

This constitution supersedes all other development practices for the duration of the Ekubo Protocol audit. AI agents MUST verify constitution compliance before creating tasks, generating findings, or proposing code changes.

**Amendment Procedure**:
- Constitution changes require user approval
- Version increments follow semantic versioning:
  - **MAJOR**: Backward-incompatible principle removal/redefinition
  - **MINOR**: New principle added or material expansion
  - **PATCH**: Clarifications, wording fixes, non-semantic refinements
- All amendments MUST update the Sync Impact Report

**Compliance Validation**:
- Every finding submission MUST check against known issues (Principles III, IV)
- Every code analysis session MUST prioritize assembly blocks (Principle I)
- Every math-related finding MUST include correctness proof (Principle V)
- CLZ files MUST use manual verification (Principle II)

**Conflict Resolution**:
- Code4rena rules override constitution where conflicts exist
- When severity assessment is ambiguous, default to higher severity with justification
- When multiple audit paths are valid, prioritize flash accounting → core → extensions

**Version**: 1.0.0 | **Ratified**: 2025-12-01 | **Last Amended**: 2025-12-01
