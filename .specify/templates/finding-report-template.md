# Finding Report: [FINDING_TITLE]

**Finding ID**: [UNIQUE_ID] (e.g., H-01, M-01, L-01, I-01, G-01)  
**Severity**: [Critical/High/Medium/Low/Informational/Gas]  
**Status**: [Draft/Validated/Submitted/Resolved]  
**Date**: [DISCOVERY_DATE]

---

## Summary

[One-sentence description of the vulnerability or issue]

---

## Vulnerability Details

### Description

[Detailed explanation of the vulnerability, including technical mechanism and root cause]

**Location**: `[FILE_PATH]#L[LINE_NUMBERS]`

```solidity
// Code snippet showing vulnerable pattern
[VULNERABLE_CODE_SNIPPET]
```

### Root Cause

[Explain WHY this vulnerability exists - design flaw, missing validation, incorrect assumption, etc.]

### Impact Analysis

**Severity Justification**: [Explain why this severity level was chosen based on Code4rena criteria]

**Impact Categories**:
- **Direct Loss**: [Yes/No - Can funds be directly stolen or locked?]
- **Conditional Loss**: [Yes/No - Requires specific conditions?]
- **Protocol Disruption**: [Yes/No - Breaks core functionality?]
- **Privilege Escalation**: [Yes/No - Unauthorized access?]

**Estimated Impact**:
- [Quantify if possible: e.g., "Up to 100% of pool liquidity", "All pending positions", etc.]

### Attack Vector

**Prerequisites**:
- [List conditions required for exploit]
- [Attacker capabilities needed]
- [Any setup requirements]

**Attack Steps**:
1. [Step-by-step exploitation process]
2. [Include specific function calls]
3. [Show state transitions]

**Attack Cost**: [Gas costs, capital requirements, timing constraints]

---

## Proof of Concept

### Test Implementation

**File**: `test/audit/[TestFileName].t.sol`

```solidity
// @audit [FINDING_ID]: [Brief description]
function test_[FINDING_ID]_[Description]() public {
    // Setup
    [SETUP_CODE]
    
    // Execute exploit
    [EXPLOIT_CODE]
    
    // Verify impact
    [ASSERTIONS]
}
```

### Execution Instructions

```bash
# Run the PoC test
forge test --match-test test_[FINDING_ID] -vvvv

# Expected output:
[EXPECTED_TEST_OUTPUT]
```

### Validation Results

```
[ACTUAL_TEST_RESULTS_OR_CONSOLE_OUTPUT]
```

---

## Recommended Mitigation

### Primary Fix

```solidity
// Recommended implementation
[FIXED_CODE_SNIPPET]
```

### Alternative Approaches

1. **Option 1**: [Alternative mitigation approach]
   - Pros: [Benefits]
   - Cons: [Drawbacks]

2. **Option 2**: [Another alternative]
   - Pros: [Benefits]
   - Cons: [Drawbacks]

### Gas Impact

[Estimate gas cost changes if mitigation is implemented]

---

## Related Findings

- [FINDING_ID]: [Brief description of related issue]
- Similar pattern in: `[OTHER_FILES]`

---

## Constitution Compliance

**Principle I (Assembly-First Scrutiny)**: [✅/❌/N/A]  
**Principle II (CLZ Opcode Awareness)**: [✅/❌/N/A]  
**Principle III (Known Issue Elimination)**: [✅/❌/N/A]  
- Checked Riley Holterhus audit: [✅/❌]
- Checked V12 AI audit: [✅/❌]
- Not in publicly known issues: [✅/❌]

**Principle IV (Flash Accounting Priority)**: [✅/❌/N/A]  
**Principle V (Mathematical Correctness)**: [✅/❌/N/A]

---

## References

- Previous Audit: [Link to similar finding if exists]
- Documentation: [Relevant doc section]
- Code4rena Severity Criteria: [Link or justification]

---

## Notes

[Any additional context, edge cases, or considerations for judges/developers]
