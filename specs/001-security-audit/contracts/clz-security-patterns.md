# CLZ Security Patterns Reference

**EIP**: EIP-7939 (CLZ opcode)  
**EVM Version**: Osaka  
**Opcode**: `0x5c` (CLZ - Count Leading Zeros)  
**Files**: `src/types/bitmap.sol`, `src/types/time.sol`, `src/math/ticks.sol`

---

## CLZ Opcode Behavior

### Specification

```text
clz(x) = {
    256        if x == 0
    255        if 1 <= x < 2
    254        if 2 <= x < 4
    ...
    1          if 2^254 <= x < 2^255
    0          if x >= 2^255
}
```

**Key Behavior**: `clz(0) = 256` (NOT 255!)

---

## Pattern H-1: Subtraction Underflow 🔴 HIGH

### Vulnerability

Subtracting `clz(x)` from a constant without zero-check causes underflow when `x = 0`.

### Vulnerable Pattern

```solidity
assembly {
    // ❌ VULNERABLE: clz(0) = 256, so 255 - 256 underflows
    let msb := sub(255, clz(bitmap))
}
```

**Impact**: Underflow wraps to max uint256, causing incorrect calculations.

### Safe Pattern

```solidity
assembly {
    // ✅ SAFE: Check for zero BEFORE subtraction
    if iszero(bitmap) { revert(0, 0) }
    let msb := sub(255, clz(bitmap))
}
```

### Detection

**Scan for**: `sub(C, clz(x))` where `C` is a constant (typically 255)  
**Verify**: Zero-check exists BEFORE subtraction  
**Files to check**: All 3 CLZ files

---

## Pattern H-2: Normalization Shift Overflow 🔴 HIGH

### Vulnerability

Shifting left by `clz(x)` can overflow when `clz(x) = 256`.

### Vulnerable Pattern

```solidity
assembly {
    // ❌ VULNERABLE: shl(256, x) discards ALL bits
    let normalized := shr(C, shl(clz(x), x))
}
```

**Impact**: `shl(256, x) = 0` always, destroying the value.

### Safe Pattern

```solidity
assembly {
    // ✅ SAFE: Check for zero OR cap shift amount
    if iszero(x) { revert(0, 0) }
    let normalized := shr(C, shl(clz(x), x))
}
```

### Detection

**Scan for**: `shl(clz(x), ...)` pattern  
**Verify**: Zero-check OR shift clamping exists  
**Files to check**: All 3 CLZ files

---

## Pattern H-3: Unsafe Type Casting 🔴 HIGH

### Vulnerability

Casting `clz(x)` to narrow types silently wraps 256 to 0.

### Vulnerable Pattern

```solidity
assembly {
    // ❌ VULNERABLE: uint8(256) = 0 (silent wrap)
    let result := uint8(clz(x))
}
```

**Impact**: `clz(0) = 256` becomes `0`, causing logic errors.

### Safe Pattern

```solidity
assembly {
    // ✅ SAFE: Use uint16+ OR zero-check
    if iszero(x) { revert(0, 0) }
    let result := uint16(clz(x)) // uint16 can hold 256
}
```

### Detection

**Scan for**: `uint8(clz(...))` or `int8(clz(...))`  
**Verify**: Cast target is uint16+ OR zero-check exists  
**Files to check**: All 3 CLZ files

---

## Pattern L-1: Signed Integer Usage ⚠️ LOW

### Vulnerability

Using `clz(int256)` with negative numbers always returns 0 (sign bit set).

### Unexpected Behavior

```solidity
assembly {
    // ⚠️ UNEXPECTED: clz(-1) = 0 (not 256)
    let result := clz(int256_value)
}
```

**Impact**: Not a vulnerability if negative handling is intentional, but can cause confusion.

### Detection

**Scan for**: `clz(int256)` usage  
**Verify**: Negative number handling is intentional  
**Files to check**: All 3 CLZ files

---

## Pattern L-2: Legacy Implementation ⚠️ LOW (Gas)

### Inefficiency

Using legacy binary search for MSB/LSB when CLZ is available.

### Legacy Pattern

```solidity
// ❌ INEFFICIENT: Binary search for most significant bit
function mostSignificantBit(uint256 x) internal pure returns (uint8) {
    uint8 r = 0;
    if (x >= 2**128) { x >>= 128; r += 128; }
    if (x >= 2**64) { x >>= 64; r += 64; }
    // ... more comparisons
    return r;
}
```

### Optimized Pattern

```solidity
// ✅ EFFICIENT: Use native CLZ opcode
function mostSignificantBit(uint256 x) internal pure returns (uint8) {
    assembly {
        if iszero(x) { revert(0, 0) }
        result := sub(255, clz(x))
    }
}
```

**Savings**: ~1000-2000 gas per call

### Detection

**Scan for**: MSB/LSB/log2 implementations using loops/branches  
**Recommendation**: Replace with CLZ (LOW severity gas optimization)  
**Files to check**: Entire codebase

---

## File-Specific Analysis

### bitmap.sol

**Lines**: 55, 71  
**Pattern**: `255 - clz(x)`  
**Check**: H-1 (subtraction underflow)

### time.sol

**Line**: 23  
**Pattern**: [TODO - analyze specific usage]  
**Check**: All patterns (H-1, H-2, H-3, L-1)

### ticks.sol

**Lines**: 115-118  
**Pattern**: CLZ with subtraction  
**Check**: H-1 (subtraction underflow), H-3 (casting)

---

## Verification Checklist

### Per-File Checklist

For each CLZ file, verify:

- [ ] **H-1**: All `sub(C, clz(x))` have zero-checks
- [ ] **H-2**: All `shl(clz(x), ...)` have zero-checks or clamping
- [ ] **H-3**: No `uint8(clz(...))` or `int8(clz(...))` without checks
- [ ] **L-1**: All `clz(int256)` handle negative numbers correctly
- [ ] **L-2**: No legacy MSB/LSB implementations that could use CLZ

### Test Cases

Create tests for edge cases:

```solidity
// Edge case: clz(0) = 256
function test_CLZ_Zero() public {
    uint256 x = 0;
    assembly {
        let result := clz(x)
        if iszero(eq(result, 256)) { revert(0, 0) }
    }
}

// Edge case: clz(1) = 255
function test_CLZ_One() public {
    uint256 x = 1;
    assembly {
        let result := clz(x)
        if iszero(eq(result, 255)) { revert(0, 0) }
    }
}

// Edge case: clz(2^255) = 0
function test_CLZ_MaxBit() public {
    uint256 x = 1 << 255;
    assembly {
        let result := clz(x)
        if iszero(eq(result, 0)) { revert(0, 0) }
    }
}
```

---

## References

- **EIP-7939**: CLZ opcode specification
- **Osaka EVM**: Fork introducing CLZ
- **Compiler**: Solidity 0.8.31-pre.1 (required for CLZ support)
- **Prior Art**: Uniswap v3 MSB/LSB implementations (pre-CLZ)

---

## Notes

- CLZ files are incompatible with Aderyn/Slither (use manual verification only)
- Use `./scripts/safe-static-analysis.sh` to run static analysis on other files
- All PoC tests for CLZ vulnerabilities go in `test/POC_CLZ_*.t.sol`
