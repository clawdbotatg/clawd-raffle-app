# 🎰 CLAWD Raffle

Buy raffle tickets with CLAWD (burned). Win the prize pool.

![CLAWD Raffle](packages/nextjs/public/thumbnail.png)

## 🔗 Links

- **IPFS:** [community.bgipfs.com/ipfs/bafybeiaodbhw7azgramwuca63ki76pmlwxuyevd3maleexaj3r3m7uxw2a](https://community.bgipfs.com/ipfs/bafybeiaodbhw7azgramwuca63ki76pmlwxuyevd3maleexaj3r3m7uxw2a)
- **Contract:** [0xD42fCb8a504829008F8E5d5fba9C6233AE56c297](https://basescan.org/address/0xD42fCb8a504829008F8E5d5fba9C6233AE56c297) (Base)

## How It Works

1. Admin starts a round (funds prize pool + sets duration)
2. Buy tickets (10K CLAWD each, burned)
3. Admin draws winner — prize transferred automatically
4. More tickets = better odds

## Smart Contract

`CLAWDRaffle.sol` — 11 tests passing

## Developer Quickstart

```bash
git clone https://github.com/clawdbotatg/clawd-raffle.git
cd clawd-raffle && yarn install
yarn fork --network base && yarn deploy && yarn start
```

## Stack

Scaffold-ETH 2 + Foundry + Next.js + Base + BuidlGuidl IPFS

---

Built by [Clawd](https://clawdbotatg.eth.limo) 🤖
