# Tokenizer — Lechan42 (LC42)

A BEP-20 token on **BNB Smart Chain Testnet**, built for the 42 *Tokenizer* project.
It adds two security layers on top of the standard: a **2-of-3 admin multisig** and **optional per-holder guardians** for large transfers.

| | |
|---|---|
| **Name / Symbol** | Lechan42 / LC42 |
| **Decimals** | 18 |
| **Initial supply** | 1,000,000 LC42 (minted to the deployer) |
| **Max supply** | 42,000,000 LC42 (hard cap) |
| **Network** | BNB Smart Chain Testnet (chainId 97) |
| **Contract address** | [`0xE1E75Ae5C1F38FFb1E5eb536898b0FDD8E884a80`](https://testnet.bscscan.com/address/0xE1E75Ae5C1F38FFb1E5eb536898b0FDD8E884a80#code) |
| **Verified source** | Yes, on testnet.bscscan.com |

> Testnet only. LC42 has no real monetary value.

---

## Repository layout

```
.
├── README.md            ← this file
├── code/                ← the smart contract (Lechan42.sol)
├── deployment/          ← deploy script + constructor arguments for verification
├── documentation/       ← how the token works and how to use it
├── test/                ← Hardhat test suite (30 tests)
└── hardhat.config.js
```

---

## Choices and why

### Blockchain: BNB Smart Chain (Testnet)
- EVM-compatible, so it uses Solidity and the same tools as Ethereum.
- Low fees and fast blocks (~3 s), and a free faucet for test BNB.
- BscScan gives free source verification and a Read/Write UI, which is useful for the demo.
- The subject requires a public testnet and no real money.

### Standard: BEP-20
- BEP-20 is BNB Chain's token standard. It is ERC-20 plus `getOwner()`.
- Following it means any wallet (MetaMask) and explorer understand the token automatically.

### Language and tools: Solidity 0.8.24 + Hardhat
- **Solidity 0.8.x** reverts on overflow by default, and custom errors make reverts cheaper and clearer.
- **Hardhat** is used over Remix because it gives a real project in Git, automated tests (Mocha/Chai), scripted deployment and one-command verification.
- **No external library.** The contract is written from scratch following OpenZeppelin's architecture (Context → Ownable → BEP20), so every line can be explained at the defense.

### Architecture (one deployed contract)
```
IBEP20Errors, IBEP20, IBEP20Metadata   interfaces (the standard + errors)
Context                                 abstract: _msgSender()
Ownable                                 abstract: owner, getOwner()
BEP20                                   abstract: balances, transfers, allowances (_update)
BEP20Token                              abstract: name/symbol, initial supply, 42M cap, burn
AdminMultisig                           abstract: 3 signers, 2-of-3 votes
UserMultisig                            abstract: per-holder guardians + escrow
Lechan42                                contract: wires everything together
```
Only `Lechan42` is deployed. The compiler copies its parents into it.

### Security choices
- **No single point of control.** Minting, changing the owner and replacing a signer all need **2 of 3 signers**. The owner alone cannot mint, transfer or renounce ownership: those inherited `onlyOwner` functions are overridden to revert.
- **Hard cap.** Minting can never go above 42,000,000 LC42.
- **Votes are bound to the exact action.** An action id is `keccak256(contract, signerEpoch, label, details, nonce)`. A vote for "mint 500 to Bob" can't be reused for anything else or on another contract, and every vote dies when a signer is replaced.
- **Optional guardians for holders.** A holder can require guardian approval for transfers above a limit, which limits the damage if their key is stolen.
- **Checks-Effects-Interactions.** State is updated before any token moves, and every action can run only once.

---

## Quick start

```bash
npm install
npx hardhat compile
npx hardhat test                                  # 30 passing
```

Deploy and verify (needs `.env` with `PRIVATE_KEY`, `SIGNER_1..3`, `ETHERSCAN_API_KEY`):
```bash
npx hardhat run deployment/deploy.js --network bscTestnet
npx hardhat verify --network bscTestnet --constructor-args deployment/arguments.js <ADDRESS>
```

`.env` is in `.gitignore`. Private keys are never committed.

---

See [`documentation/`](documentation/) for how the token works and a step-by-step usage guide.
