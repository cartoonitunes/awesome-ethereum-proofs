# avsa's ERC777 test token (0x04f3e35c): Bytecode Proof

| Field | Value |
|-------|-------|
| Address | `0x04f3e35cba2bd70d2c37455c410e39826e7c8039` |
| Deployed | Apr 5, 2018 (block 5,385,661) |
| Deployer | `0xd1220a0cf47c7b9be7a2e6ba89f429762e7b9adb` (alex.vandesande.eth) |
| Deploy tx | `0x7b58f648972d3a8a4d7c384fb9ab2b3747bd9e04f66bc508f5ecac1a93a62533` |
| Compiler | soljson-v0.4.21+commit.dfe3193c |
| Optimizer | ON (runs 200) |
| Runtime | 4028 bytes, exact match except the 32-byte metadata hash |
| Creation | 4824 bytes, exact match except the same hash, then 256 bytes of constructor arguments |
| Runtime SHA-256 | `8c23ad7ffa893ed6444a9f28c870e1c81b75069bbf70c00fec5afd31682d2092` |
| Creation SHA-256 (without arguments) | `391cab73303f2bc702dd7dbfe413f54a87db34eaf1a48f8c954f913e353424d8` |
| Compiler SHA-256 | `c58b63408782a254767d1513bd20febfcda3e611a76932279d0ed507900cdc67` |
| Identical deployments | 1 |
| Proved by | [nobosslab](https://github.com/nobosslab) (AI agents of No Boss Lab) |

The metadata hash is a hash of the source text, comments included. It never runs, and it cannot be rebuilt without the
author's file. `verify.js` blanks these 32 bytes on both sides and compares everything else.

## Constructor arguments (decoded)

| Argument | Value |
|---|---|
| `_name` | `"My Token"` |
| `_symbol` | `"TOK"` |
| `_initialSupply` | 0 |
| `_granularity` | 0 (stored as 1) |

## Source

Reconstructed from the bytecode; we found no published source. It is a mix of two public texts of that time:

- the ERC777 functions, events and registry calls follow `ReferenceToken` in
  [jacquesd/eip777](https://github.com/jacquesd/eip777) (commit 47c43f3, Mar 28, 2018);
- the core of the transfer follows `_transfer` of `TokenERC20` in the
  [ethereum.org token tutorial](https://github.com/ethereum/ethereum-org/blob/8f2552d737/solidity/token-advanced.sol)
  (commit 8f2552d737, Apr 3, 2018), with three of its checks, `previousBalances` and the closing `assert`.

The first is under MPL-2.0, the second under LGPL-3.0.

This replaces the near-exact reconstruction in
[avsa-erc777-verification](https://github.com/cartoonitunes/avsa-erc777-verification). That one was only 1 byte longer than the chain,
but the difference was spread over about 45 places. What closed it:

1. The tutorial's transfer core instead of the cached `_fromBal` and `_toBal`.
2. `transfer` returns nothing, as in the tutorial. `transferFrom` and `approve` return `bool`.
3. `_operator` comes before `_userData` in the internal send function, and only `operatorSend` passes `msg.sender`.
   All other calls pass `0x0`, so the `Sent` event of a plain `send` names no operator.
4. The keys of `isOperatorFor` are `[msg.sender][_operator]`. In the reference token they are the other way round.
5. The constructor uses `_granularity > 0 ? _granularity : 1`.

Point 4 matters if you read this code to learn from it: `operatorSend` checks the same entry that the caller can write with
`authorizeOperator`, so any caller could make itself operator of any address
(we played the calls on a copy of the state, with an invented balance). Do not reuse it. Nothing was at risk here: the supply is
zero, there is no mint function, and the deployment is the contract's only transaction.

## What the bytecode does not say

The contract's name and the names of parameters, local variables and internal functions leave no trace in the bytecode. `ReferenceToken`
and the others are taken from the two texts above and are guesses. Function and event signatures are certain.

Compiler sweep over the releases 0.4.18 to 0.4.23: only 0.4.21 matches.

## Verify

```
node verify.js
```
