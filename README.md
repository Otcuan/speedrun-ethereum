# SpeedRunEthereum – Challenge 0 đến 5

Bài tập cá nhân môn Blockchain và ứng dụng (CSC15010), Khoa CNTT – Trường ĐH Khoa học Tự nhiên, ĐHQG-HCM.

Sinh viên: Lê Công Tuấn – 23127509

Repo này là bài làm 6 challenge đầu của [SpeedRunEthereum](https://speedrunethereum.com). Mỗi challenge là một project Scaffold-ETH 2 riêng, tạo bằng lệnh `npx create-eth@2.1.0 -e challenge-<tên> -s hardhat` như đề hướng dẫn, sau đó mình viết thêm phần hợp đồng và mở các phần giao diện mà đề yêu cầu.

## Kết quả

Cả 6 challenge đều đã được chấm Accepted trên SpeedRunEthereum ([trang cá nhân](https://speedrunethereum.com/builders/0x22F4CCCEF6E6a9218CF6cA8DA7EA3388620bd046)). Hợp đồng deploy lên mạng Sepolia và đã verify trên Etherscan.

| # | Challenge | Frontend | Hợp đồng nộp | Test | Kết quả |
|---|---|---|---|---|---|
| 0 | Tokenization | [sre-ch0-tokenization.vercel.app](https://sre-ch0-tokenization.vercel.app) | [YourCollectible](https://sepolia.etherscan.io/address/0x6727087afdae45705bca3ec8684134bc23575fac) | 3/3 | Accepted |
| 1 | Crowdfunding | [sre-ch1-crowdfunding.vercel.app](https://sre-ch1-crowdfunding.vercel.app) | [CrowdFund](https://sepolia.etherscan.io/address/0x5b73315e4f9fc523023e3bd2a7df9ed4df36a2b9) | 13/13 | Accepted |
| 2 | Token Vendor | [sre-ch2-token-vendor.vercel.app](https://sre-ch2-token-vendor.vercel.app) | [Vendor](https://sepolia.etherscan.io/address/0xe148efa3a0038a30622cd4c1d1416fbfb32d751b) | 13/13 | Accepted |
| 3 | Dice Game | [sre-ch3-dice-game.vercel.app](https://sre-ch3-dice-game.vercel.app) | [RiggedRoll](https://sepolia.etherscan.io/address/0x2feb60c2606bc9e16909f5bbb6a2b4dcdd3428a3) | 8/8 | Accepted |
| 4 | Build a DEX | [sre-ch4-dex.vercel.app](https://sre-ch4-dex.vercel.app) | [DEX](https://sepolia.etherscan.io/address/0x40f6a95a8de939ff0c4d8560a8bde68e4e61cb4c) | 12/12 | Accepted |
| 5 | Oracles | [sre-ch5-oracles.vercel.app](https://sre-ch5-oracles.vercel.app) | [OptimisticOracle](https://sepolia.etherscan.io/address/0xb24cc1a05e822bbdc3fb8312c8feb9b03745e017) | 81/81 | Accepted |

Cột Test là số test của đề chạy bằng `yarn test` trên máy.

## Nội dung từng challenge

- **Challenge 0 – Tokenization:** hợp đồng NFT `YourCollectible` (ERC-721) có sẵn, bài này chủ yếu để làm quen Scaffold-ETH, mint/chuyển NFT và deploy lên testnet.
- **Challenge 1 – Crowdfunding:** viết `CrowdFund.sol`. Người dùng góp ETH bằng `contribute`, hết hạn thì gọi `execute`: đủ ngưỡng 1 ETH thì chuyển tiền sang `FundingRecipient`, không đủ thì mở cho mọi người rút lại bằng `withdraw`. Deadline để 2 giờ sau khi deploy.
- **Challenge 2 – Token Vendor:** token ERC-20 `YourToken` (1000 GLD) và hợp đồng `Vendor` bán token giá 100 GLD/ETH. Muốn bán lại token thì phải `approve` trước rồi Vendor mới `transferFrom` được, owner rút ETH bằng `withdraw`.
- **Challenge 3 – Dice Game:** `RiggedRoll` tính trước kết quả xúc xắc từ `blockhash` của block trước, địa chỉ DiceGame và `nonce`, chỉ gọi `rollTheDice` khi chắc thắng. Bài này cho thấy không nên lấy số ngẫu nhiên từ dữ liệu có sẵn trên chain.
- **Challenge 4 – Build a DEX:** sàn AMM theo công thức x·y = k, phí 0,3%, có swap ETH ↔ BAL và nạp/rút thanh khoản.
- **Challenge 5 – Oracles:** làm 3 kiểu oracle: whitelist (lấy trung vị giá các node), staking (stake token ORA, báo giá sai bị slash) và optimistic oracle (assert, propose, dispute, settle). Bài này dài nhất, có 81 test.

## Chạy thử

Cần Node.js 22.13 trở lên và Yarn (repo có sẵn Yarn 4 trong `.yarn/releases`, máy chỉ cần có lệnh `yarn`).

```bash
cd challenge-2-token-vendor    # vào thư mục challenge muốn chạy
yarn install
yarn test
```

Mỗi thư mục là một project riêng, chạy `yarn` ở thư mục gốc sẽ báo không tìm thấy `package.json`.

Frontend đang để mạng Sepolia. Muốn chạy với chuỗi local thì đổi `targetNetworks` trong `packages/nextjs/scaffold.config.ts` thành `[chains.hardhat]`, rồi mở 3 terminal chạy `yarn chain`, `yarn deploy`, `yarn start` và vào http://localhost:3000.

## Deploy

Các bước mình làm cho từng challenge:

```bash
yarn generate                    # tạo ví deployer, chỉ làm 1 lần (file .env không commit)
yarn deploy --network sepolia
yarn verify --network sepolia
yarn vercel --prod
```

Ở challenge 2, 3, 4 mình điền địa chỉ ví MetaMask vào `FRONTEND_ADDRESS` / `LIVE_FRONTEND_ADDRESS` trong file deploy để ví đó làm owner (challenge 4 thì nhận 10 BAL để thử swap).

## Ghi chú khi làm

- Faucet QuickNode đòi ví phải có ETH trên mainnet nên mình lấy ETH Sepolia bằng faucet PoW (sepolia-faucet.pk910.de).
- Link "Production" Vercel in ra phải đăng nhập Vercel mới xem được, nên khi nộp phải dùng link ngắn dạng `<tên-project>.vercel.app`.
- Challenge 3 lúc đầu `RiggedRoll` chưa được verify nên Etherscan báo Unverified, chạy lại `yarn verify` là được.
- Challenge 5 verify bị lỗi "Max calls per sec rate limit reached" (do dùng chung API key Etherscan) và "Unable to locate ContractCode" (hợp đồng vừa deploy, Etherscan chưa cập nhật). Đợi một lúc rồi chạy lại `yarn verify` thì xong.
