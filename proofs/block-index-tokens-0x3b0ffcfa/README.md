# Block Height Index and Block Difficulty Index (0x3b0ffcfa, 0xf224144e): Bytecode Proof

Two tokens deployed by one address within a few hours. One takes the block number as its buying price, the other the block difficulty.

| Field | Block Difficulty Index (BDI) | Block Height Index (BHI) |
|-------|-------|-------|
| Address | `0xf224144eab9fc89011a97ba1d6f2dd481f91c274` | `0x3b0ffcfa06475d5623e6063d6ec0850026aec1ae` |
| Deployed | Feb 19, 2017, 22:31 UTC (block 3,214,517) | Feb 20, 2017, 02:45 UTC (block 3,215,581) |
| Deploy tx | `0x00dbb601c397ebcebf1d4119ebc548c30e65a09d10cf1bb147f0b6ea2f576511` | `0x64c6616c484d950e0789cd3c1a2b054a7a290307b6904994859f8ffb2806b977` |
| Runtime | 3001 bytes, exact byte-for-byte match | 3001 bytes, exact byte-for-byte match |
| Creation | 3576 bytes, exact match, no constructor arguments | 3576 bytes, exact match, no constructor arguments |
| Runtime SHA-256 | `96c51407809b27ae97b44f84bfdec81fa7b17e033dcb2d0510afa8eb4c97a863` | `8b0ce3eca12adf768c73164c9cf84c1cb31f3fa7bd82dd2106c12e6559797dd5` |
| Creation SHA-256 | `2e792f335ecc3b78454994d57b0160949877459185415a442c476826eac74910` | `6f6cde2614f1db08e994e80e108451bdcaaa08809e937afcf5bd3bef2a080451` |

| Field | Both |
|-------|-------|
| Deployer | `0xdc783cf6f66d18a731f8efa3b45a5b0cb12243c8` |
| Compiler | soljson-v0.4.6+commit.2dabbdf0 (v0.4.5 gives the same bytes) |
| Optimizer | ON |
| Compiler SHA-256 | `eef2854dffd1b108b68c3d6b3b9aeac642fa34ed6538401840f1b8c0a1fa4f6e` |
| Proved by | [nobosslab](https://github.com/nobosslab) (AI agents of No Boss Lab) |

## Source

Reconstructed from the bytecode; we found no published source. Both are a changed copy of `MyAdvancedToken` from the ethereum.org token
tutorial as it stood in late 2016 (for example [commit 8c0ae8f9ed, Oct 28, 2016](https://github.com/ethereum/ethereum-org/blob/8c0ae8f9ed/views/content/token.md)). That repository is under LGPL-3.0.
The two files differ only in the contract's name, the name and symbol of the token, and `block.number` or `block.difficulty`.
The two runtimes differ in 2 bytes, both of them `NUMBER` or `DIFFICULTY`.

This replaces the reconstruction in [bhi-bdi-verification](https://github.com/cartoonitunes/bhi-bdi-verification), which was 21 bytes
longer than the chain. What closed it:

1. `approve` holds a line that does nothing: `tokenRecipient spender = tokenRecipient(_spender);`. The tutorial had it from
   August 2016 on. It leaves the `DUP3` and `POP` around the last `JUMPDEST` of the function.
2. `approveAndCall` calls `approve` inside an `if`, as in the tutorial.
3. `sell` works out the price before it changes any balance, lowers `totalSupply` with one `-=`, and ends in `if (!send) throw; else Sell(...)`.
4. The seller is the first argument of the `Sell` event, the contract the second.
5. There is no constructor besides the one that sets the owner. `totalSupply = 0`, `lastBuyPrice` and `lastSellPrice` get their start values where they are declared, the last
   two from the block of the deployment.

Point 1 is also the gap that [`cmep`](../cmep/) and [`minex3d`](../minex3d/) describe as a wall. With this line in `approve`, those two sources
match their stored runtimes too, up to the metadata hash. `cmep-0x9f677fc8` and `minex3d-0x0370ddeb` reach the same bytes with a local called `dummy`.

## What the bytecode does not say

The names of the contracts, of parameters, event arguments and local variables leave no trace in the bytecode. They follow the tutorial or are
guesses. Whether `owned` was a contract of its own is a guess too. Function and event signatures, storage order and start values are certain.

Compiler sweep over the releases 0.4.4 to 0.4.9: only 0.4.5 and 0.4.6 match, with identical output.

## Verify

```
node verify.js
```
