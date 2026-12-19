# Lechan42 (LC42) — Documentation

1. [Overview](#1-overview)
2. [Token basics (BEP-20)](#2-token-basics-bep-20)
3. [Admin multisig (2-of-3)](#3-admin-multisig-2-of-3)
4. [Guardians (per-holder protection)](#4-guardians-per-holder-protection)
5. [How to use it on BscScan](#5-how-to-use-it-on-bscscan)
6. [Security model](#6-security-model)
7. [Function reference](#7-function-reference)

---

## 1. Overview

Lechan42 is a BEP-20 token on BNB Smart Chain Testnet with:
- a fixed **initial supply** of 1,000,000 LC42 and a **hard cap** of 42,000,000 LC42;
- an **admin multisig**: 3 signers, and every sensitive action needs 2 of them;
- **optional guardians**: any holder can protect large transfers with approvals from people they trust.

Contract: [`0xE1E75Ae5C1F38FFb1E5eb536898b0FDD8E884a80`](https://testnet.bscscan.com/address/0xE1E75Ae5C1F38FFb1E5eb536898b0FDD8E884a80#code) (BSC Testnet, chainId 97).

---

## 2. Token basics (BEP-20)

| Function | What it does |
|---|---|
| `name()`, `symbol()`, `decimals()` | "Lechan42", "LC42", 18 |
| `totalSupply()` | Tokens in existence |
| `balanceOf(addr)` | Balance of an address |
| `getOwner()` | Official owner (BEP-20 requirement) |
| `transfer(to, value)` | Send your own tokens |
| `approve(spender, value)` | Allow `spender` to spend up to `value` of your tokens |
| `allowance(owner, spender)` | Remaining allowance |
| `transferFrom(from, to, value)` | Spender moves tokens using an allowance |
| `burn(value)` | Destroy your own tokens |
| `burnFrom(from, value)` | Destroy someone's tokens using an allowance |

**Units:** amounts are in the smallest unit. With 18 decimals, `1 LC42 = 1000000000000000000`.

An allowance of `type(uint256).max` is treated as **infinite** and is never reduced.

---

## 3. Admin multisig (2-of-3)

### Who are the signers?
Three addresses given at deployment. Anyone can see them with `getSigners()`. They are public on purpose: security comes from needing 2 private keys, not from hiding who holds them.

### Which actions are protected?
| Action | Function | Action id helper |
|---|---|---|
| Create tokens | `mint(to, value, nonce)` | `mintActionId(to, value, nonce)` |
| Change owner | `transferOwnership(newOwner, nonce)` | `transferOwnershipActionId(newOwner, nonce)` |
| Replace a signer | `replaceSigner(old, new, nonce)` | `replaceSignerActionId(old, new, nonce)` |

The inherited one-person `transferOwnership(address)` and `renounceOwnership()` always revert with `Lechan42UseMultisig`.

### The flow (example: mint 500 LC42 to Bob)
1. Any signer calls the **free** view `mintActionId(bob, 500e18, 1)` and gets an id (a `bytes32` hash).
2. Signer A calls `approveAction(id)`.
3. Signer B calls `approveAction(id)`.
4. Any signer calls `mint(bob, 500e18, 1)`, with the same values. It succeeds once; calling it again reverts with `AdminMultisigAlreadyExecuted`.

A signer can call `revokeAction(id)` to take back a vote before execution.

### Why a hash as the id?
`id = keccak256(address(this), signerEpoch, label, details, nonce)`:
- **details** (to, value…): a vote is valid only for that exact action;
- **label** ("mint", "transferOwnership", "replaceSigner"): different actions never share an id;
- **address(this)**: votes can't be replayed on another deployment;
- **nonce**: the same action can be run again later with fresh votes;
- **signerEpoch**: goes up by 1 when a signer is replaced, so every pending vote becomes invalid.

---

## 4. Guardians (per-holder protection)

Optional. A holder who sets nothing transfers normally.

### Set up (once)
`setGuardian([g1, g2, g3], required, limit)`
- 1 to 5 guardians, `1 ≤ required ≤ guardians`, `limit > 0`;
- you can't be your own guardian, and there are no duplicates or zero addresses;
- it only works the **first** time, so a thief with your key can't simply replace your guardians.

### The limit
Any `transfer` or `transferFrom` **above `limit`** reverts with `AboveLimit`. The check is inside the internal `_transfer`, so an allowance can't be used to get around it.

### Big transfers
1. Holder: `requestTransfer(to, value)`. The tokens move into **escrow** (the contract's own address) and the call returns a request id (also in the `TransferRequested` event).
2. Guardians: `approveTransfer(id)`, until `required` approvals are reached.
3. Holder or a guardian: `executeTransfer(id)`. The tokens go to `to`.
- The holder can `cancelTransfer(id)` at any time before execution and gets the tokens back.
- `required` is **copied into the request** when it's created, so later setting changes don't affect it.

### Changing or removing guardians
1. Holder: `proposeGuardianChange(newList, newRequired, newLimit)`. An empty list with `0, 0` removes protection.
2. It can then be applied with `executeGuardianChange()` when **either**:
   - enough **current** guardians called `approveGuardianChange(holder)`, **or**
   - **7 days** have passed (for lost guardian keys).
3. The holder **or any current guardian** can `cancelGuardianChange(holder)`. If a thief proposes removing your guardians and waits 7 days, one guardian can stop it.

When a change is applied:
- old guardians lose their rights and new ones gain them;
- the holder's `epoch` goes up by 1, so every pending request becomes `RequestExpired`;
- **all** escrowed tokens go back to the holder in **one** transfer (O(1), no loop, so there is no gas-limit risk).

---

## 5. How to use it on BscScan

Open the [contract page](https://testnet.bscscan.com/address/0xE1E75Ae5C1F38FFb1E5eb536898b0FDD8E884a80#code), then:

**Read Contract** (free, no wallet needed):
`name`, `symbol`, `totalSupply`, `balanceOf`, `getOwner`, `getSigners`, `mintActionId`, `approvals(id)`, `getGuardian(holder)`…

**Write Contract** (click *Connect to Web3*, MetaMask on BSC Testnet):
- **Transfer:** `transfer(to, value)` with `value` in smallest units.
- **2-of-3 mint demo:**
  1. Read `mintActionId(to, value, 1)` and copy the id.
  2. Signer account 1: `approveAction(id)`.
  3. Switch MetaMask to signer account 2: `approveAction(id)`.
  4. `mint(to, value, 1)`, then check `balanceOf(to)` and `totalSupply`.
- **Owner alone is blocked:** `transferOwnership(address)` reverts with `Lechan42UseMultisig`.

**Add LC42 to MetaMask:** Import tokens, then paste the contract address. Symbol and decimals fill in automatically.

---

## 6. Security model

| Threat | Protection |
|---|---|
| One admin key stolen | Needs 2 of 3 signers to mint or change the owner |
| Owner acting alone | `onlyOwner` shortcuts are disabled; the owner has no special power |
| Infinite minting | Hard cap of 42,000,000 LC42 |
| Reusing a vote | Ids bind the exact details, contract, nonce and signer epoch; `executed[id]` stops a second run |
| Removed signer's old votes | `signerEpoch` changes every id |
| Holder's key stolen | Optional guardians and a limit; big transfers need approval |
| Thief replacing guardians | `setGuardian` only once; a change needs current guardians or a 7-day wait that any guardian can cancel |
| Pending requests after a guardian change | Epoch expires them; escrow is refunded in one move |
| Double spending escrowed tokens | Tokens physically move to the contract while pending |
| Reentrancy | No external calls; state is updated before tokens move |

**Known limits:**
- The guardian limit is per transaction, not per day, so many small transfers are still possible.
- Signers can't be removed or added, only replaced, which keeps exactly 3.

---

## 7. Function reference

**AdminMultisig:** `approveAction(id)`, `revokeAction(id)`, `replaceSigner(old,new,nonce)`, `getSigners()`, `isSigner(addr)`, `approvals(id)`, `approved(id,addr)`, `executed(id)`, `signerEpoch()`, `SIGNER_COUNT` (3), `REQUIRED` (2).

**Lechan42:** `mint(to,value,nonce)`, `transferOwnership(newOwner,nonce)`, `mintActionId(...)`, `transferOwnershipActionId(...)`, `MAX_SUPPLY`, `INITIAL_SUPPLY`.

**UserMultisig:** `setGuardian`, `getGuardian`, `hasGuardian`, `isGuardianOf`, `requestTransfer`, `approveTransfer`, `executeTransfer`, `cancelTransfer`, `transferRequests(id)`, `escrowedOf(holder)`, `proposeGuardianChange`, `approveGuardianChange`, `cancelGuardianChange`, `executeGuardianChange`, `getGuardianChange`, `MAX_GUARDIANS` (5), `GUARDIAN_CHANGE_DELAY` (7 days).

**Events:** `Transfer`, `Approval`, `OwnershipTransferred`, `ActionApproved`, `ActionRevoked`, `ActionExecuted`, `SignerReplaced`, `GuardiansSet`, `TransferRequested`, `TransferApproved`, `TransferExecuted`, `TransferCancelled`, `GuardianChangeProposed`, `GuardianChangeApproved`, `GuardianChangeCancelled`, `EscrowRefunded`.
