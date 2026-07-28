# Haskell Blockchain

A minimal blockchain implemented as an HTTP API in Haskell, built as an exercise
to learn both Haskell and Blockchain fundamentals. It follows the concepts from
[Learn Blockchains by Building One](https://medium.com/@vanflymen/learn-blockchains-by-building-one-117428612f46),
implemented idiomatically in Haskell using [Scotty](https://hackage.haskell.org/package/scotty).

## What it does

The application runs a single-node blockchain with a HTTP API:

- **Blocks** are chained together, each referencing the SHA-256 hash of the
  previous block (`previousHash`). The first block (the *genesis* block) has no
  predecessor, represented as `null`.
- **Transactions** are queued as "pending" and get bundled into the next mined block.
- **Mining** uses a simple Proof-of-Work: find a number (`proof`) such that the
  SHA-256 hash of `(previousProof, proof)` begins with `"0000"`. Successful mining
  also mints a **reward transaction** (`sender: "0"`, meaning newly created by the
  network) paid to the node.
- **State** (the chain and pending transactions) is held in memory and shared
  across requests. It resets when the process restarts.

### Data model

```
Transaction { sender, recipient, amount }
Block       { index, timestamp, transactions, previousHash, proof }
Blockchain  { chain, pendingTransactions }
```

## API

| Method | Path             | Description                                                        |
|--------|------------------|--------------------------------------------------------------------|
| GET    | `/chain`         | Return the full chain of blocks.                                   |
| POST   | `/transactions`  | Queue a new transaction. Returns the index of the block that will contain it. |
| POST   | `/mine`          | Run Proof-of-Work, forge a new block (including pending + reward), and return it. |

The server listens on **port 3000**.

## Running

### Option 1: Local (cabal)

Requires GHC 9.10.3 and cabal (installed via [GHCup](https://www.haskell.org/ghcup/)).

```sh
cabal run haskell-blockchain
```

The server starts on `http://localhost:3000` and blocks; stop it with `Ctrl-C`.

### Option 2: Docker

Builds the app and all its dependencies in a reproducible, production-like image
(multi-stage build: `haskell:9.10.3` to compile, `debian:bookworm-slim` to run as a
non-root user).

```sh
# Build the image
docker build -t haskell-blockchain:v1 .

# Run it, mapping port 3000
docker run --rm -p 3000:3000 haskell-blockchain:v1
```

Dependency versions are pinned via `cabal.project.freeze` for reproducible builds.

## Testing with curl

With the server running (either option), in another terminal:

### 1. Inspect the chain (genesis block only)

```sh
curl -s localhost:3000/chain
```

```json
[{"index":1,"previousHash":null,"proof":100,"timestamp":"2026-07-28T00:00:00Z","transactions":[]}]
```

### 2. Queue a transaction

```sh
curl -s -X POST localhost:3000/transactions \
  -H 'Content-Type: application/json' \
  -d '{"sender":"alice","recipient":"bob","amount":5}'
```

```json
{"index":2}
```

The transaction is now pending; it is not yet in a block.

### 3. Mine a block

```sh
curl -s -X POST localhost:3000/mine
```

```json
{
  "index": 2,
  "previousHash": "b949910e8e3af705ef23f569ebeb85903b55e70df4572d5388366d4a302a0520",
  "proof": 35293,
  "timestamp": "2026-07-28T22:17:16.097851596Z",
  "transactions": [
    {"amount": 5, "recipient": "bob", "sender": "alice"},
    {"amount": 1, "recipient": "node", "sender": "0"}
  ]
}
```

The mined block contains the pending `alice -> bob` transaction plus the minted
mining reward (`sender: "0"`, `amount: 1`).

### 4. Inspect the chain again (two linked blocks)

```sh
curl -s localhost:3000/chain
```

The chain now has two blocks; block 2's `previousHash` equals the SHA-256 hash of
block 1.

## Notes / known limitations

- Single node, in-memory state only (no persistence, no peer-to-peer consensus).
- The mining reward recipient is a hard-coded `"node"` identifier.
- Intended as a learning exercise, not for production use.
