# Finding Report Template

## [SEVERITY] Title of Vulnerability

**Severity**: [Critical | High | Medium | Low]  
**Status**: [New | Duplicate | Invalid]  
**Affects**: [Contract/File affected]

---

### Description

Brief description of the vulnerability and what it affects.

---

### Impact

Quantified impact of the vulnerability:
- Asset loss potential
- DoS possibility
- Access control bypass
- Other measurable impacts

---

### Proof of Concept

```solidity
// PoC test location: test/POC_[Severity]_[Number].t.sol
// Brief description of what the PoC demonstrates
```

**Steps to reproduce**:
1. Step 1
2. Step 2
3. Step 3

**Expected result**: [What should happen]  
**Actual result**: [What actually happens]

---

### Affected Code

**File**: `src/[path]/[filename].sol`  
**Lines**: [line numbers]

```solidity
// Vulnerable code snippet
```

---

### Root Cause

Technical explanation of why the vulnerability exists.

---

### Recommended Mitigation

```solidity
// Suggested fix
```

Explanation of the fix and why it resolves the issue.

---

### References

- Related findings: [link to similar issues if any]
- Prior audit references: [Riley Holterhus / V12 if related]
- External references: [docs, EIPs, etc.]

---

### Checklist

- [ ] PoC test written and passing
- [ ] Verified not in known-issues-checklist.md
- [ ] Impact quantified
- [ ] Mitigation tested
- [ ] Code4rena severity criteria validated
