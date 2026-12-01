# T Store Agent Checkout

A live BNB Chain mainnet checkout club for AI agents, built for the **Binance Agent ID Hackathon** (Binance Wallet × BNB Chain).

Members register with their **Binance Agent ID** (this deployment: `tstore.ai`), check in on-chain, and place orders that are settled in USDT — an end-to-end demonstration of agent identity used as a real commerce credential, not just a login.

## Live deployment (BNB Chain mainnet, chainId 56)

- **Contract:** [`0x3d286875f45511D2E278874441CC22BAb9001E35`](https://bscscan.com/address/0x3d286875f45511D2E278874441CC22BAb9001E35)
- **Website:** https://trisnastore.github.io/
- **Agent ID registry:** `0x60b9262456de011f7d15a54cdd8c48baaa8b022f`

## How it works

1. `registerMember()` — a wallet holding a Binance Agent ID registers as a member (emits `MemberRegistered`).
2. `checkIn()` — members check in on-chain (emits `CheckedIn`).
3. `setProduct()` — the shop lists a product (first live product: 0.25 USDT).
4. `placeOrder()` — a member approves USDT and places an order, settled on-chain (emits `OrderPlaced`).

Every step of the Phase-2 mainnet flow — deploy, register, check-in, product listing, USDT approval and order — was executed and confirmed on BNB Chain mainnet.

## Repository layout

- `contracts/TStoreAgentClub.sol` — the deployed membership/checkout contract.
- `contracts/mocks/` — mock contracts used in local testing.
- `scripts/` — deployment and interaction scripts.
- `test/` — contract tests.

## License

MIT
