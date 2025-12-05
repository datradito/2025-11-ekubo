# [LOW] TokenWrapper Self-Transfer Invariant Violation

**Severity**: Low  
**Status**: New  
**Affects**: `src/TokenWrapper.sol`

---

### Description

The `transfer()` function in TokenWrapper allows users to transfer tokens to themselves without any validation. For non-CORE addresses, the function subtracts the amount from `msg.sender`'s balance and then re-adds it to the same address, resulting in zero net balance change while still emitting a `Transfer` event.

This breaks the ERC20 invariant that when `transfer(to, amount)` is called, the balance of `to` should increase by `amount` (except for special addresses like the zero address).

---

### Impact

**Severity: Low**
- No direct loss of funds
- No protocol-level security impact
- Affects off-chain accounting and event-driven systems

**Affected Parties**:
- Off-chain indexers and analytics platforms
- Event-driven smart contracts that track transfers
- Accounting systems that derive state from events

**Consequences**:
1. Event logs show transfers that didn't change balances
2. External accounting systems become inconsistent with on-chain state
3. Event replay or historical analysis produces incorrect results
4. Potential issues with integrations that assume standard ERC20 behavior

---

### Proof of Concept

**PoC Location**: `test/POC_Low_01_SelfTransfer.t.sol`

**Execution**:
```bash
forge test --match-contract POC_Low_01_SelfTransfer -vvv
```

**Demonstration**:
1. User has balance of 100 tokens
2. User calls `transfer(user, 10)`
3. Balance remains 100 tokens (unchanged)
4. `Transfer(user, user, 10)` event emitted
5. Event observers record a transfer that didn't happen

---

### Affected Code

**File**: `src/TokenWrapper.sol`  
**Lines**: 96-117

```solidity
function transfer(address to, uint256 amount) external returns (bool) {
    // note we do not need to check that core balance is sufficient as the sender
    // even if the caller gets core to withdraw to itself, as part of a payment, it will net to 0 with the Core#withdraw call
    if (msg.sender != address(CORE)) {
        uint256 balance = _balanceOf[msg.sender];
        if (balance < amount) {
            revert InsufficientBalance();
        }
        // since we already checked balance >= amount
        unchecked {
            _balanceOf[msg.sender] = balance - amount;  // ❌ Subtracts from sender
        }
    }
    if (to == address(CORE)) {
        coreBalance += amount;
    } else if (to != address(0)) {
        // we save storage writes on burn by checking to != address(0)
        _balanceOf[to] += amount;  // ❌ Adds to recipient (same as sender!)
    }
    emit Transfer(msg.sender, to, amount);  // ❌ Event always emitted
    return true;
}
```

---

### Root Cause

The function lacks a check for `to == msg.sender`. When this condition is true:

1. Line 106: `_balanceOf[msg.sender] = balance - amount` (subtract)
2. Line 115: `_balanceOf[to] += amount` where `to == msg.sender` (add back)
3. Net effect: `balance - amount + amount = balance` (no change)
4. Line 117: `Transfer` event still emitted

---

### Recommended Mitigation

**Option 1: Revert on self-transfer (strict ERC20 compliance)**
```solidity
function transfer(address to, uint256 amount) external returns (bool) {
    // Add self-transfer check
    if (to == msg.sender) {
        revert SelfTransferNotAllowed();
    }
    
    // ... rest of existing logic
}
```

**Option 2: Early return on self-transfer (gas optimization)**
```solidity
function transfer(address to, uint256 amount) external returns (bool) {
    // Skip redundant operations for self-transfers
    if (to == msg.sender) {
        emit Transfer(msg.sender, to, amount);
        return true;
    }
    
    // ... rest of existing logic
}
```

**Option 3: Skip event emission for self-transfer (most accurate)**
```solidity
function transfer(address to, uint256 amount) external returns (bool) {
    // Only emit event if actual state change occurs
    bool isStateChange = (to != msg.sender);
    
    if (msg.sender != address(CORE) && isStateChange) {
        uint256 balance = _balanceOf[msg.sender];
        if (balance < amount) {
            revert InsufficientBalance();
        }
        unchecked {
            _balanceOf[msg.sender] = balance - amount;
        }
    }
    
    if (to == address(CORE)) {
        coreBalance += amount;
    } else if (to != address(0) && isStateChange) {
        _balanceOf[to] += amount;
    }
    
    if (isStateChange) {
        emit Transfer(msg.sender, to, amount);
    }
    
    return true;
}
```

**Recommendation**: Option 1 or Option 2 depending on whether self-transfers should be allowed.

---

### References

- Related findings: V12-L1 (Code4rena audit)
- ERC20 Standard: Self-transfers are generally disallowed or optimized away
- Similar issues: Many ERC20 implementations explicitly check `from != to`

---

### Checklist

- [X] PoC test written and passing
- [X] Verified not in known-issues-checklist.md (V12-L1 is NOT FIXED)
- [X] Impact quantified (off-chain accounting inconsistency)
- [X] Mitigation provided (3 options)
- [X] Code4rena severity criteria validated (Low severity)
