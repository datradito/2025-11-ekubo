# 📊 Manual Static Analysis Framework for Ekubo Protocol

## 🚀 Quick Start

Since automated tools (Slither, Aderyn) don't support the `clz` opcode, we've built a complete manual analysis framework.

**Start here**: [`ANALYSIS_SETUP_SUMMARY.md`](ANALYSIS_SETUP_SUMMARY.md)

## 📚 Documentation Index

### Main Guides

1. **[ANALYSIS_SETUP_SUMMARY.md](ANALYSIS_SETUP_SUMMARY.md)** ⭐ START HERE
   - Overview of entire setup
   - What we've created
   - Why manual analysis is needed
   - Quick links to all resources

2. **[QUICK_START.md](QUICK_START.md)** - Your 3-week roadmap
   - Day-by-day analysis schedule
   - Assembly & CLZ statistics
   - Priority file rankings
   - Essential commands

3. **[MANUAL_ANALYSIS_GUIDE.md](MANUAL_ANALYSIS_GUIDE.md)** - Comprehensive reference
   - Detailed vulnerability checklists
   - Known issues from audits
   - Testing strategies
   - Search patterns

4. **[FINDINGS_TEMPLATE.md](FINDINGS_TEMPLATE.md)** - Standardized reporting
   - High/Medium/Low templates
   - PoC structure
   - Gas optimization format

### Tools

- **[scripts/analysis-helpers.sh](scripts/analysis-helpers.sh)** - 18 automated analysis functions
  ```bash
  bash scripts/analysis-helpers.sh        # Show menu
  bash scripts/analysis-helpers.sh all    # Run all checks
  ```

### Reference Documents

- **[STATIC_ANALYSIS_GUIDE.md](STATIC_ANALYSIS_GUIDE.md)** ⭐ NEW - Run Aderyn & Slither
- **[ADERYN_ISSUE.md](ADERYN_ISSUE.md)** - Why Aderyn/Slither don't work natively
- **[audits/Ekubo-Riley-Holterhus-Audit.md](audits/Ekubo-Riley-Holterhus-Audit.md)** - Previous audit
- **[2025-11-ekubo_V12.md](2025-11-ekubo_V12.md)** - AI audit (out of scope)

## 🎯 Initial Analysis Results

### Files with Most Assembly (Top 10)

1. `src/Core.sol` - **24 assembly blocks** (598 LOC) ⚠️
2. `src/extensions/Oracle.sol` - **18 blocks** (271 LOC)
3. `src/libraries/ExtensionCallPointsLib.sol` - **16 blocks** (188 LOC)
4. `src/types/poolConfig.sol` - **13 blocks** (114 LOC)
5. `src/libraries/FlashAccountantLib.sol` - **13 blocks** (152 LOC) ⚠️
6. `src/base/FlashAccountant.sol` - **10 blocks** (232 LOC) ⚠️
7. `src/types/swapParameters.sol` - **8 blocks** (64 LOC)
8. `src/types/buybacksState.sol` - **8 blocks** (69 LOC)
9. `src/math/delta.sol` - **7 blocks** (85 LOC)
10. `src/libraries/CoreStorageLayout.sol` - **7 blocks** (65 LOC) ⚠️

**Total: 294 assembly blocks across entire codebase**

### CLZ Opcode Usage (Osaka EVM)

Found in **5 locations** across **3 files**:
- `src/types/bitmap.sol` (2 uses)
- `src/math/time.sol` (1 use)
- `src/math/ticks.sol` (1 use)

## 🔧 Helper Commands

### Static Analysis (NEW!)

```bash
# Run Aderyn & Slither safely (automatically handles CLZ files)
bash scripts/safe-static-analysis.sh both

# Run only Aderyn
bash scripts/safe-static-analysis.sh aderyn

# Run only Slither
bash scripts/safe-static-analysis.sh slither
```

See [STATIC_ANALYSIS_GUIDE.md](STATIC_ANALYSIS_GUIDE.md) for details.

### Manual Analysis

```bash
# Show all available commands
bash scripts/analysis-helpers.sh

# Run comprehensive analysis
bash scripts/analysis-helpers.sh all

# Find high-risk patterns
bash scripts/analysis-helpers.sh find_high_risk_patterns

# Analyze specific file
bash scripts/analysis-helpers.sh analyze_file src/Core.sol

# Generate progress checklist
bash scripts/analysis-helpers.sh generate_checklist
```

### Testing

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vvvv

# Test specific function
forge test --match-test testName -vvvv

# Gas report
forge test --gas-report
```

## 📅 Timeline

- **Competition**: Nov 19 - Dec 10, 2025 (21 days)
- **Week 1**: Core infrastructure (FlashAccountant, Core, Extensions)
- **Week 2**: Extensions & Math (TWAMM, Oracle, Math libs)
- **Week 3**: Integration & PoC development

## ✅ Requirements

- PoC required for High/Medium findings
- PoCs must use provided test suite
- No mocked contracts
- Must be runnable

## ❌ Out of Scope

- V12 AI audit findings
- Riley Holterhus audit findings (fixed)
- Compiler vulnerabilities (0.8.31-pre.1)
- Non-standard tokens
- TWAMM price guarantees

## 🔍 Focus Areas

1. **Assembly blocks** - 294 total, uncleaned bits risk
2. **Storage layout** - Custom layout, collision risk
3. **Flash loans** - Reentrancy, debt tracking
4. **Math operations** - Overflow, casting, rounding
5. **Extensions** - Initialization, access control
6. **CLZ usage** - New opcode, extra scrutiny

## 📖 Resources

- **Project Docs**: https://docs.ekubo.org/
- **Code4rena**: https://docs.code4rena.com/
- **Repository**: code-423n4/2025-11-ekubo

## 🎓 How to Use This Framework

### 1. Orientation (30 mins)
- Read [`ANALYSIS_SETUP_SUMMARY.md`](ANALYSIS_SETUP_SUMMARY.md)
- Review [`QUICK_START.md`](QUICK_START.md)
- Run `bash scripts/analysis-helpers.sh all`

### 2. Planning (1 hour)
- Read previous audits thoroughly
- Review V12 findings (to avoid duplicates)
- Understand architecture from docs

### 3. Systematic Analysis (3 weeks)
- Follow day-by-day plan in [`QUICK_START.md`](QUICK_START.md)
- Use helper scripts for pattern detection
- Document findings in [`FINDINGS_TEMPLATE.md`](FINDINGS_TEMPLATE.md)

### 4. PoC Development (as needed)
- Write exploits in `test/` folder
- Verify they execute successfully
- Document reproduction steps

### 5. Submission
- Ensure all High/Medium have PoCs
- Verify no duplicates
- Follow Code4rena guidelines

## 🛠️ Available Tools

| Tool | Purpose | Command |
|------|---------|---------|
| **safe-static-analysis.sh** | Run Aderyn & Slither safely | `bash scripts/safe-static-analysis.sh both` |
| **analysis-helpers.sh** | Pattern detection | `bash scripts/analysis-helpers.sh` |
| **forge test** | Run test suite | `forge test -vvvv` |
| **grep/search** | Code search | See MANUAL_ANALYSIS_GUIDE.md |
| **forge coverage** | Coverage report | `forge coverage` |

## 📊 Statistics

- **Total nSLOC**: 6,283
- **Files in scope**: 91
- **Assembly blocks**: 294
- **CLZ usage**: 5 instances
- **Test files**: 68 (out of scope)

## 🎯 Success Metrics

- Thorough coverage of critical files
- High-quality, runnable PoCs
- Clear, well-documented findings
- No duplicate submissions
- Respect for competition rules

---

**Ready to begin? Start with [ANALYSIS_SETUP_SUMMARY.md](ANALYSIS_SETUP_SUMMARY.md)!** 🚀
