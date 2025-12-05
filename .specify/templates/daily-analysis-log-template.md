# Daily Analysis Log - [DAY_NAME]

**Date**: [DATE]  
**Week**: [1/2/3] - [WEEK_FOCUS]  
**Auditor**: [NAME]  
**Session Duration**: [HOURS] hours

---

## Today's Focus Area

**Planned Scope** (from QUICK_START.md):
- [ ] [FILE_1] ([LOC] LOC, [N] assembly blocks)
- [ ] [FILE_2] ([LOC] LOC, [N] assembly blocks)
- [ ] [FILE_3] ([LOC] LOC, [N] assembly blocks)

**Priority Files**: [List critical files from today's plan]

**Key Security Concerns**: [Assembly usage, CLZ opcodes, flash accounting, math operations, etc.]

---

## Analysis Activity Log

### Session 1: [TIME_RANGE] ([DURATION])

**Files Reviewed**:
- `[FILE_PATH]` - [REVIEW_STATUS: Complete/Partial/Deferred]

**Focus Areas**:
- [Pattern/concern being analyzed]
- [Specific functions examined]
- [Assembly blocks reviewed]

**Findings**:
- [FINDING_ID or Note]: [Brief description]
- [Pattern]: [Observation]

**Questions/Blockers**:
- [Question requiring clarification]
- [Dependency blocking analysis]

### Session 2: [TIME_RANGE] ([DURATION])

**Files Reviewed**:
- `[FILE_PATH]` - [REVIEW_STATUS]

**Focus Areas**:
- [Pattern/concern being analyzed]

**Findings**:
- [FINDING_ID or Note]: [Brief description]

**Questions/Blockers**:
- [Any blockers encountered]

---

## Patterns Detected

### Assembly Usage Patterns

**Files Analyzed**: [COUNT] files, [COUNT] assembly blocks

| File | Line | Pattern | Risk Level | Notes |
|------|------|---------|------------|-------|
| [FILE] | [LINE] | [bit manipulation/storage/etc.] | [High/Medium/Low] | [Observation] |

**Helper Script Used**: 
```bash
bash scripts/analysis-helpers.sh
# Selected option: [N] - [FUNCTION_NAME]
```

### Mathematical Operations

**Operations Reviewed**:
- [File]: [Operation type] - [Safe/Unsafe/Needs Review]
- [Rounding direction verified]: [For protocol/Against]

### Storage Layout Analysis

**Custom Storage Slots Identified**:
- [Slot calculation in FILE at LINE]
- [Collision risk]: [Yes/No/Unknown]

### External Call Patterns

**External Calls Found**:
- [FILE]: [Function at LINE] - [Call type] - [Reentrancy protected: Yes/No]

---

## Static Analysis Results

### Aderyn/Slither Execution

**Command Used**:
```bash
bash scripts/safe-static-analysis.sh [aderyn/slither/both]
```

**Results Summary**:
- Total findings: [COUNT]
- Critical: [COUNT]
- High: [COUNT]
- Medium: [COUNT]
- Low: [COUNT]
- Informational: [COUNT]

**Filtered Findings** (after manual review):
- [FINDING]: [Valid/False Positive/Known Issue]
- [FINDING]: [Valid/False Positive/Known Issue]

**New Issues to Investigate**:
- [Finding description requiring manual verification]

---

## Findings Created Today

### High/Medium Findings
- [H/M-##]: [Brief title] - Status: [Draft/Validated]

### Low/Informational Findings
- [L/I-##]: [Brief title] - Status: [Draft/Validated]

### Gas Optimizations
- [G-##]: [Brief title] - Status: [Draft/Validated]

**Total New Findings**: [COUNT]

---

## Test Development

### PoC Tests Written

**Test File**: `test/audit/[TestFile].t.sol`

**Tests Created**:
- `test_[FINDING_ID]_[Description]()` - Status: [Passing/Failing/Incomplete]
- `test_[FINDING_ID]_[Description]()` - Status: [Passing/Failing/Incomplete]

**Execution Results**:
```bash
forge test --match-test test_[FINDING_ID] -vvv
[TEST_OUTPUT]
```

---

## Constitution Compliance Check

**Assembly-First Scrutiny (Principle I)**:
- Assembly blocks reviewed today: [COUNT]
- Bit cleaning verified: [Yes/No/Partial]
- Storage collision checks: [Yes/No/Partial]

**CLZ Opcode Awareness (Principle II)**:
- CLZ files encountered: [Yes/No - List files]
- Manual verification required: [Yes/No]

**Known Issue Elimination (Principle III)**:
- Cross-referenced Riley Holterhus audit: [Yes/No]
- Cross-referenced V12 AI audit: [Yes/No]
- Checked publicly known issues: [Yes/No]

**Flash Accounting Priority (Principle IV)**:
- Flash accounting files reviewed: [Yes/No/N/A]
- Reentrancy patterns examined: [Yes/No/N/A]

**Mathematical Correctness (Principle V)**:
- Math operations verified: [COUNT]
- Rounding direction checked: [Yes/No/N/A]
- Edge cases tested: [Yes/No/N/A]

---

## Code Coverage Progress

**Files Completed**:
- ✅ [FILE_1] - [COMPLETION_PERCENTAGE]%
- ✅ [FILE_2] - [COMPLETION_PERCENTAGE]%

**Files In Progress**:
- ⏳ [FILE_3] - [COMPLETION_PERCENTAGE]%

**Deferred Files**:
- ⏸️ [FILE_4] - Reason: [DEPENDENCY/COMPLEXITY/etc.]

**Total Progress**: [XX]/[TOTAL] files analyzed ([PERCENTAGE]%)

---

## Notes for Tomorrow

**Priority Actions**:
1. [Follow up on specific finding]
2. [Complete analysis of deferred file]
3. [Validate PoC for specific issue]

**Questions to Resolve**:
- [Question requiring research or team input]

**Areas Requiring Deeper Analysis**:
- [FILE/PATTERN]: [Reason for deeper dive]

**Tools to Use**:
- [ ] Run full static analysis suite
- [ ] Execute specific analysis helper function
- [ ] Review previous audit sections for context

---

## Time Allocation Summary

| Activity | Time Spent | Notes |
|----------|------------|-------|
| File Review | [HOURS]h [MINS]m | [Files covered] |
| Static Analysis | [HOURS]h [MINS]m | [Tools used] |
| Finding Documentation | [HOURS]h [MINS]m | [# findings] |
| PoC Development | [HOURS]h [MINS]m | [# tests] |
| Research/Documentation | [HOURS]h [MINS]m | [Topics] |
| **Total** | **[HOURS]h [MINS]m** | |

---

## Assembly Blocks Reviewed Detail

**Critical Priority** (Core.sol, FlashAccountant.sol, etc.):
- [FILE]:[LINES] - [Pattern] - [Risk]: [High/Medium/Low] - [Notes]

**High Priority** (Extension logic, Storage layouts):
- [FILE]:[LINES] - [Pattern] - [Risk]: [High/Medium/Low] - [Notes]

**Standard Priority**:
- [FILE]:[LINES] - [Pattern] - [Risk]: [High/Medium/Low] - [Notes]

**Total Assembly Blocks Today**: [COUNT]/294

---

## References Used

- [ ] MANUAL_ANALYSIS_GUIDE.md
- [ ] QUICK_START.md - Day [N] checklist
- [ ] audits/Ekubo-Riley-Holterhus-Audit.md
- [ ] 2025-11-ekubo_V12.md
- [ ] scripts/analysis-helpers.sh
- [ ] Constitution principles

---

**End of Day Status**: [On Track/Behind Schedule/Ahead of Schedule]  
**Overall Confidence Level**: [High/Medium/Low]  
**Morale**: [Good/Neutral/Challenging]
