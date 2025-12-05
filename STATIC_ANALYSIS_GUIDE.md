# Running Static Analysis on Ekubo Protocol

## The Problem

Ekubo Protocol uses the `clz` (count leading zeros) opcode which requires **Osaka EVM version**. However, both Aderyn and Slither don't support Osaka EVM and fail when trying to analyze the code.

**Files using CLZ opcode:**
- `src/types/bitmap.sol` (2 uses)
- `src/math/time.sol` (1 use)
- `src/math/ticks.sol` (1 use)

## Solution: Safe Static Analysis

We've created a solution that **temporarily disables CLZ opcodes**, runs static analysis, then **automatically restores** the original files.

### Quick Start

```bash
# Run both Aderyn and Slither safely
bash scripts/safe-static-analysis.sh both

# Run only Aderyn
bash scripts/safe-static-analysis.sh aderyn

# Run only Slither
bash scripts/safe-static-analysis.sh slither
```

The script will:
1. ✅ Backup original CLZ files
2. ✅ Temporarily disable CLZ opcodes
3. ✅ Run static analysis
4. ✅ Automatically restore original files
5. ✅ Generate reports

### Generated Reports

After running, you'll get:
- `aderyn-report.md` - Aderyn findings
- `slither-report.md` - Slither findings (Markdown)
- `slither-report.json` - Slither findings (JSON)
- `slither-output.txt` - Full Slither output

## Manual CLZ Workaround (Advanced)

If you need more control:

```bash
# Step 1: Disable CLZ opcodes
bash scripts/clz-workaround.sh disable

# Step 2: Run your analysis
aderyn .
slither .

# Step 3: Restore original files (IMPORTANT!)
bash scripts/clz-workaround.sh restore
```

⚠️ **IMPORTANT**: Always restore files after analysis! Don't commit disabled files.

## What Gets Analyzed?

### ✅ Fully Analyzed (88 files)

All files **except** the 3 CLZ files get full static analysis:
- Core AMM logic
- Flash accounting
- Extensions (MEVCapture, Oracle, TWAMM)
- Router and position management
- Token handling
- Most math libraries
- All type definitions (except bitmap)

### ⚠️ Partially Analyzed (3 files)

These files are analyzed but with **disabled CLZ opcodes**:
- `src/types/bitmap.sol` - MSB/LSB calculations replaced with `0`
- `src/math/time.sol` - Time bucket MSB replaced with `0`
- `src/math/ticks.sol` - Tick log2 calculation replaced with `0`

**Impact**: Static analysis will run, but logic involving CLZ is incomplete. 

### ❌ Requires Manual Review (3 files)

You must manually review these files since CLZ logic is disabled:
- **bitmap.sol** - Check bit manipulation correctness
- **time.sol** - Verify time bucket calculations
- **ticks.sol** - Validate tick/sqrtRatio conversions

See `MANUAL_ANALYSIS_GUIDE.md` for detailed review checklist.

## Configuration Files

### `aderyn.toml`

```toml
exclude = [
    "lib/",
    "src/types/bitmap.sol",
    "src/math/time.sol", 
    "src/math/ticks.sol"
]
```

Note: Due to imports, Aderyn still compiles these files. The safe script handles this.

### `slither.config.json`

```json
{
  "filter_paths": "lib/|src/types/bitmap.sol|src/math/time.sol|src/math/ticks.sol",
  "solc": "solc-0.8.31",
  ...
}
```

## Installation

### Install Aderyn

```bash
cargo install aderyn-cli
```

### Install Slither

```bash
pip3 install slither-analyzer
```

### Verify Installation

```bash
aderyn --version
slither --version
```

## Recommended Workflow

### 1. Run Safe Static Analysis

```bash
bash scripts/safe-static-analysis.sh both
```

### 2. Review Reports

```bash
# Open Aderyn report
open aderyn-report.md

# Open Slither report
open slither-report.md

# Or use VS Code
code aderyn-report.md slither-report.md
```

### 3. Manual Review of CLZ Files

```bash
# Analyze CLZ files manually
bash scripts/analysis-helpers.sh analyze_file src/types/bitmap.sol
bash scripts/analysis-helpers.sh analyze_file src/math/time.sol
bash scripts/analysis-helpers.sh analyze_file src/math/ticks.sol
```

### 4. Cross-Reference with Previous Audits

- Check `audits/Ekubo-Riley-Holterhus-Audit.md`
- Check `2025-11-ekubo_V12.md`
- Avoid reporting duplicates

### 5. Document Findings

Use `FINDINGS_TEMPLATE.md` to document any issues found.

## Troubleshooting

### "Aderyn not found"

```bash
cargo install aderyn-cli
```

### "Slither not found"

```bash
pip3 install slither-analyzer
```

### "Files not restored"

```bash
# Manually restore
bash scripts/clz-workaround.sh restore

# Or from git
git checkout src/types/bitmap.sol src/math/time.sol src/math/ticks.sol
```

### Compilation errors

The safe script should handle these automatically. If you still get errors:

```bash
# Check if files were restored
git status

# Restore if needed
git checkout src/types/bitmap.sol src/math/time.sol src/math/ticks.sol
```

## Understanding the Results

### Aderyn Report Structure

- **High Severity** - Critical vulnerabilities
- **Medium Severity** - Important issues
- **Low Severity** - Minor problems
- **Informational** - Code quality suggestions

### Slither Detectors

Slither runs 90+ detectors. Common important ones:
- **reentrancy-eth** - Reentrancy vulnerabilities
- **uninitialized-storage** - Storage issues
- **arbitrary-send-eth** - Unsafe transfers
- **controlled-delegatecall** - Delegatecall risks
- **timestamp** - Time manipulation

Filter out:
- Low-confidence findings
- False positives (common in optimized code)
- Library-specific issues (if in lib/)

## Known Limitations

### CLZ Files

⚠️ Static analysis on CLZ files is **incomplete**:
- Logic is disabled (replaced with `0`)
- Control flow is preserved
- Other vulnerabilities may still be detected
- Manual review is **required**

### False Positives

Expect false positives due to:
- Heavy assembly usage (294 blocks)
- Custom storage layout
- Extreme optimizations
- Via-IR compilation

### Files Using CLZ by Import

These files import CLZ modules but can still be analyzed:
- `src/Core.sol` (imports ticks.sol)
- `src/base/BasePositions.sol` (imports ticks.sol)
- `src/math/tickBitmap.sol` (imports bitmap.sol)
- `src/math/timeBitmap.sol` (imports bitmap.sol and time.sol)
- And others...

Static analysis will see the disabled versions.

## Integration with Manual Analysis

Combine static analysis with manual review:

```bash
# 1. Run static analysis
bash scripts/safe-static-analysis.sh both

# 2. Run manual analysis helpers
bash scripts/analysis-helpers.sh all

# 3. Review high-risk patterns
bash scripts/analysis-helpers.sh find_high_risk_patterns

# 4. Analyze complex files
bash scripts/analysis-helpers.sh analyze_file src/Core.sol
```

## Summary

✅ **What Works**:
- Aderyn analysis on 88/91 in-scope files
- Slither analysis on 88/91 in-scope files
- Automatic backup/restore of CLZ files
- Safe execution with cleanup on exit

⚠️ **What's Limited**:
- CLZ files analyzed with disabled logic
- Manual review required for CLZ files
- Some false positives expected

❌ **What Doesn't Work**:
- Full static analysis of CLZ opcode logic
- Osaka EVM support in Aderyn/Slither

## Quick Commands Reference

```bash
# Safe static analysis (recommended)
bash scripts/safe-static-analysis.sh both

# Manual helpers
bash scripts/analysis-helpers.sh all

# Check installation
bash scripts/safe-static-analysis.sh help

# Manual CLZ management
bash scripts/clz-workaround.sh disable  # Before analysis
bash scripts/clz-workaround.sh restore  # After analysis
```

---

**Ready to run static analysis!** Start with:

```bash
bash scripts/safe-static-analysis.sh both
```
