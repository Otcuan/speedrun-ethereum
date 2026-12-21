# SpeedRunEthereum – Challenge 0 → 5

Bài làm cá nhân môn **CSC15010 – Blockchain và ứng dụng** (Khoa CNTT, ĐH Khoa học Tự nhiên – ĐHQG TP.HCM): hoàn thành 6 challenge đầu tiên của [SpeedRunEthereum](https://speedrunethereum.com) bằng Scaffold-ETH 2 (Hardhat 3, Next.js).

Mỗi thư mục là một project Scaffold-ETH 2 độc lập, tạo bằng lệnh chính thức `npx create-eth@2.1.0 -e challenge-<tên> -s hardhat` của đề, rồi bổ sung phần code đề yêu cầu.

| # | Challenge | Thư mục | Code đã viết | Test của đề | Hợp đồng nộp lên SRE |
|---|---|---|---|---|---|
| 0 | Tokenization (NFT ERC-721) | [`challenge-0-tokenization`](challenge-0-tokenization) | Hợp đồng có sẵn; cấu hình mạng Sepolia | 3/3 ✅ | `YourCollectible` |
| 1 | Crowdfunding | [`challenge-1-crowdfunding`](challenge-1-crowdfunding) | `CrowdFund.sol`: `contribute`, `withdraw`, `execute`, `timeLeft`, `receive`, modifier `notCompleted` | 13/13 ✅ | `CrowdFund` |
| 2 | Token Vendor | [`challenge-2-token-vendor`](challenge-2-token-vendor) | `YourToken.sol` (mint 1000 GLD), `Vendor.sol`: `buyTokens`, `withdraw`, `sellTokens` (mẫu approve/transferFrom); mở khóa UI mua/bán | 13/13 ✅ | `Vendor` |
| 3 | Dice Game | [`challenge-3-dice-game`](challenge-3-dice-game) | `RiggedRoll.sol`: dự đoán kết quả từ `blockhash`, `riggedRoll`, `withdraw`, `receive`; mở khóa nút Rigged Roll | 8/8 ✅ | `RiggedRoll` |
| 4 | Build a DEX | [`challenge-4-dex`](challenge-4-dex) | `DEX.sol`: `init`, `price` (x·y = k, phí 0,3%), `ethToToken`, `tokenToEth`, `deposit`, `withdraw`, LP nội bộ | 12/12 ✅ | `DEX` |
| 5 | Oracles | [`challenge-5-oracles`](challenge-5-oracles) | `WhitelistOracle.sol`, `StakingOracle.sol` (stake ORA, bucket, trung vị, slash), `OptimisticOracle.sol` (assert/propose/dispute/settle) | 81/81 ✅ | `OptimisticOracle` |

Code Solidity có chú thích tiếng Việt giải thích từng bước. Kết quả test chạy bằng `yarn test` trong từng thư mục.

## Kết quả nộp bài

Cả 6 challenge đã được SpeedRunEthereum chấm **Accepted** ([trang cá nhân](https://speedrunethereum.com/builders/0x22F4CCCEF6E6a9218CF6cA8DA7EA3388620bd046)). Hợp đồng deploy trên Sepolia và đã verify mã nguồn trên Etherscan.

| # | Link frontend (Vercel) | Hợp đồng trên Sepolia Etherscan | Trạng thái SRE |
|---|---|---|---|
| 0 | [sre-ch0-tokenization.vercel.app](https://sre-ch0-tokenization.vercel.app) | [YourCollectible](https://sepolia.etherscan.io/address/0x6727087afdae45705bca3ec8684134bc23575fac) | ✅ Accepted |
| 1 | [sre-ch1-crowdfunding.vercel.app](https://sre-ch1-crowdfunding.vercel.app) | [CrowdFund](https://sepolia.etherscan.io/address/0x5b73315e4f9fc523023e3bd2a7df9ed4df36a2b9) | ✅ Accepted |
| 2 | [sre-ch2-token-vendor.vercel.app](https://sre-ch2-token-vendor.vercel.app) | [Vendor](https://sepolia.etherscan.io/address/0xe148efa3a0038a30622cd4c1d1416fbfb32d751b) | ✅ Accepted |
| 3 | [sre-ch3-dice-game.vercel.app](https://sre-ch3-dice-game.vercel.app) | [RiggedRoll](https://sepolia.etherscan.io/address/0x2feb60c2606bc9e16909f5bbb6a2b4dcdd3428a3) | ✅ Accepted |
| 4 | [sre-ch4-dex.vercel.app](https://sre-ch4-dex.vercel.app) | [DEX](https://sepolia.etherscan.io/address/0x40f6a95a8de939ff0c4d8560a8bde68e4e61cb4c) | ✅ Accepted |
| 5 | [sre-ch5-oracles.vercel.app](https://sre-ch5-oracles.vercel.app) | [OptimisticOracle](https://sepolia.etherscan.io/address/0xb24cc1a05e822bbdc3fb8312c8feb9b03745e017) | ✅ Accepted |

## Yêu cầu môi trường

- Node.js ≥ 22.13, Git
- Yarn: project dùng Yarn 4 qua file `.yarn/releases` có sẵn, chỉ cần có lệnh `yarn` (bản 1 hay 4 đều được; nếu chưa có thì chạy `corepack enable`)
- Ví MetaMask có SepoliaETH (để thao tác trên giao diện và đăng nhập SpeedRunEthereum)

## Chạy thử trên máy (mạng local)

```bash
cd challenge-2-token-vendor     # hoặc thư mục challenge khác
yarn install
yarn test                       # chạy bộ test của đề
```

Muốn mở giao diện với chuỗi local: đổi `targetNetworks` trong `packages/nextjs/scaffold.config.ts` thành `[chains.hardhat]`, rồi mở 3 terminal: `yarn chain`, `yarn deploy`, `yarn start` và vào http://localhost:3000. Nhớ đổi lại `[chains.sepolia]` trước khi deploy Vercel.

## Deploy lên Sepolia và nộp SpeedRunEthereum

Các bước này cần ví và tài khoản của chính bạn nên phải tự làm. Làm lần lượt cho từng challenge, theo đúng thứ tự: **deploy hợp đồng → verify → deploy frontend → nộp**.

### 1. Tạo ví deployer (làm một lần)

```bash
cd challenge-0-tokenization
yarn install
yarn generate          # đặt mật khẩu, nhớ kỹ mật khẩu này
yarn account           # xem địa chỉ deployer và số dư
```

Lệnh `generate` tạo khóa mới, mã hóa và lưu vào `packages/hardhat/.env` (file này đã nằm trong `.gitignore`, **không commit**). Dùng chung deployer cho cả 6 challenge bằng cách chép file `.env` sang các project khác:

```bash
for d in ../challenge-{1,2,3,4,5}-*; do cp packages/hardhat/.env "$d/packages/hardhat/.env"; done
```

Nạp SepoliaETH cho địa chỉ deployer từ faucet (Google Cloud, Alchemy, Infura… như đề gợi ý). Cả 6 challenge tốn khoảng 0,05–0,1 SepoliaETH tùy giá gas.

### 2. Sửa địa chỉ ví frontend (challenge 2, 3, 4)

Điền địa chỉ MetaMask của bạn để ví đó làm owner / nhận token khi deploy:

| Challenge | File | Biến |
|---|---|---|
| 2 – Token Vendor | `packages/hardhat/deploy/01_deploy_vendor.ts` | `FRONTEND_ADDRESS` (owner của Vendor, gọi được `withdraw`) |
| 3 – Dice Game | `packages/hardhat/deploy/01_deploy_riggedRoll.ts` | `FRONTEND_ADDRESS` (owner của RiggedRoll) |
| 4 – DEX | `packages/hardhat/deploy/00_deploy_dex.ts` | `LIVE_FRONTEND_ADDRESS` (nhận 10 BAL để thử swap) |

Để trống thì mặc định dùng ví deployer, vẫn nộp bài được bình thường.

### 3. Deploy, verify, đưa frontend lên Vercel (từng challenge)

```bash
cd challenge-1-crowdfunding
yarn install                    # nếu chưa cài
yarn deploy --network sepolia   # nhập mật khẩu deployer
yarn verify --network sepolia   # verify mã nguồn trên Etherscan
yarn vercel:login               # chỉ cần lần đầu
yarn vercel --prod              # trả về link https://....vercel.app
```

- `yarn deploy --network sepolia` sinh lại `packages/nextjs/contracts/deployedContracts.ts` với địa chỉ Sepolia; phải chạy bước này **trước** `yarn vercel`, nếu không bản build sẽ báo lỗi kiểu dữ liệu vì chưa có hợp đồng trên Sepolia.
- Frontend đã được cấu hình sẵn `targetNetworks: [chains.sepolia]`.
- Lấy địa chỉ hợp đồng cần nộp (cột cuối bảng đầu trang) trong output của lệnh deploy, rồi tra trên https://sepolia.etherscan.io để có link dạng `https://sepolia.etherscan.io/address/0x...`.

Ghi chú riêng:
- **Challenge 1:** `deadline` đặt 2 giờ sau khi deploy (đề khuyên dùng khi thử trên mạng thật). Ngưỡng 1 ETH khó đạt trên Sepolia nên sau deadline gọi `execute()` sẽ mở chế độ rút tiền.
- **Challenge 3:** script deploy nạp 0,01 ETH vào DiceGame làm quỹ thưởng (local là 0,05). Muốn chơi thì gửi ≥ 0,002 ETH vào địa chỉ RiggedRoll rồi bấm *Rigged Roll!*.
- **Challenge 4:** trên Sepolia pool được khởi tạo 0,01 ETH + 0,01 BAL (local là 5 + 5) để tiết kiệm ETH.
- **Challenge 5:** deploy cả 3 hệ oracle; trên mạng thật script không tạo sẵn các node mẫu. Nộp địa chỉ `OptimisticOracle`.

### 4. Nộp trên SpeedRunEthereum

1. Vào https://speedrunethereum.com, kết nối ví MetaMask và đăng ký (ký xác nhận).
2. Mở trang challenge tương ứng, phần nộp bài yêu cầu 2 link: link frontend Vercel và link hợp đồng trên Sepolia Etherscan.
3. Chờ kết quả chấm tự động; trạng thái hiện trên trang cá nhân (portfolio) của bạn.
4. Chụp màn hình kết quả từng challenge và trang cá nhân để đưa vào báo cáo `MSSV.pdf`.

### 5. Đưa bài lên GitHub cá nhân

Tạo repo trống (ví dụ `speedrun-ethereum`) trên GitHub rồi:

```bash
cd speedrun-ethereum
git init -b main
git add .
git commit -m "SpeedRunEthereum challenge 0-5"
git remote add origin https://github.com/<tài-khoản>/speedrun-ethereum.git
git push -u origin main
```

Sau khi deploy Sepolia, commit thêm thư mục `packages/hardhat/deployments/sepolia` và file `deployedContracts.ts` mới để repo lưu lại địa chỉ đã nộp. Kiểm tra lại không có file `.env` nào bị commit.
