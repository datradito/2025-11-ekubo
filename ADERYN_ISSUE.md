# Aderyn EVM Version Compatibility Issue

## Problem Summary

Aderyn v0.6.5 is unable to compile this project because:

1. **Your code requires Osaka EVM version** - The project uses the `clz` (count leading zeros) assembly instruction which was introduced in the Osaka EVM version
2. **Aderyn doesn't fully support Osaka** - Despite detecting `evm_version = 'osaka'` from `foundry.toml`, Aderyn's internal compiler still tries to compile for Cancun

## Error Message

```
Compilation Error: Error (4948): The "clz" instruction is only available for Osaka-compatible VMs 
(you are currently compiling for "cancun").
   --> src/math/ticks.sol:118:33:
    |
118 |             msbHigh := sub(255, clz(hi))
    |                                 ^^^
```

## Root Cause

The `clz` opcode was introduced for Osaka-compatible EVMs and is used in:
- `src/math/ticks.sol` (line 118)
- Potentially other math files

Your `foundry.toml` correctly specifies:
```toml
evm_version = 'osaka'
solc = '0.8.31-pre.1'
```

However, Aderyn appears to have a bug where it:
1. **Reads** the `evm_version = 'osaka'` from foundry.toml (shown in its output)
2. **Ignores** it during compilation and falls back to Cancun

## Attempted Solutions

### ✅ What Was Done

1. **Created `aderyn.toml`** with proper configuration:
   ```toml
   version = 1
   root = "."
   src = "src/"
   exclude = ["lib/"]
   
   [env]
   FOUNDRY_PROFILE = "default"
   ```

2. **Updated `foundry.toml`** to ensure ALL profiles have `evm_version = 'osaka'`:
   - `[profile.default]` ✓
   - `[profile.ci]` ✓  
   - `[profile.superfuzz]` ✓
   - `[profile.all_ticks]` ✓

3. **Verified forge config**:
   ```bash
   forge config --json | grep -i "evm_version"
   # Output: "evm_version": "osaka",
   ```

### ❌ Why These Don't Work

Aderyn v0.6.5 has a limitation where it doesn't properly pass the EVM version to its internal Solidity compiler, even though it correctly reads and displays it from the configuration.

## Workarounds

### Option 1: Use Slither Instead (Recommended)

Slither is another static analysis tool that properly respects foundry configuration:

```bash
# Install slither
pip3 install slither-analyzer

# Run slither
slither .
```

Slither will use forge's compilation output and should work correctly with the Osaka EVM version.

### Option 2: Wait for Aderyn Update

Monitor the Aderyn repository for updates:
- GitHub: https://github.com/cyfrin/aderyn
- Check for issues related to Osaka EVM support
- File a bug report if one doesn't exist

### Option 3: Temporarily Downgrade EVM Version (Not Recommended)

You could temporarily change to Cancun, but this would break your code since it uses `clz`:

```toml
# DON'T DO THIS - it will break your code
evm_version = 'cancun'
```

This is not viable since your code explicitly requires the `clz` instruction.

### Option 4: Run Aderyn on Individual Files

You could try analyzing files that don't use `clz`:

```bash
# Example: analyze a specific file
aderyn -i src/Core.sol
```

However, this defeats the purpose of comprehensive static analysis.

## Recommended Action

**Use Slither for static analysis** until Aderyn adds proper Osaka EVM support.

Alternatively, consider:
1. Filing a bug report with Aderyn: https://github.com/cyfrin/aderyn/issues
2. Checking for Aderyn updates: `cargo install --force aderyn-cli`
3. Using other static analysis tools compatible with cutting-edge Solidity features

## Additional Context

This project uses:
- **Solidity**: `0.8.31-pre.1` (pre-release)
- **EVM Version**: Osaka
- **Special Features**: `clz` assembly instruction for gas optimization
- **Compilation**: Via IR (`via_ir = true`) with extreme optimization (`optimizer_runs = 9999999`)

The combination of pre-release Solidity version and Osaka EVM features makes this an edge case that static analysis tools may not yet fully support.

## Files Modified

- ✅ `aderyn.toml` - Created with proper exclusions
- ✅ `foundry.toml` - Added `evm_version = 'osaka'` to all profiles

## References

- Foundry EVM Versions: https://book.getfoundry.sh/reference/config/solidity-compiler#evm_version
- Aderyn Documentation: https://cyfrin.gitbook.io/cyfrin-docs/aderyn-cli
- Solidity 0.8.31 Release: https://github.com/ethereum/solidity/releases/tag/v0.8.31
