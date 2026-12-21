import { parseEther } from "viem";
import { artifacts, deployScript } from "../rocketh/deploy.js";

/**
 * Deploys "Balloons" and "DEX".
 *
 * On localhost, the deployer account is the one that comes with Hardhat, which is already funded.
 *
 * When deploying to live networks (e.g `yarn deploy --network sepolia`), the deployer account
 * should have sufficient balance to pay for the gas fees for contract creation.
 *
 * You can generate a random account with `yarn generate` which will fill DEPLOYER_PRIVATE_KEY_ENCRYPTED
 * in the .env file (used in hardhat.config.ts).
 * Run `yarn account` to check the deployer balance on every network.
 */

/**
 * CHECKPOINT 2: địa chỉ ví bạn dùng trên frontend sẽ nhận 10 BAL khi deploy.
 * - Chạy local: mặc định là Hardhat test account #1, dùng được ngay.
 * - Deploy Sepolia: điền địa chỉ MetaMask của bạn (để "" thì bỏ qua bước tặng token).
 */
const LOCAL_FRONTEND_ADDRESS = "0x70997970C51812dc3A010C7d01b50e0d17dc79C8";
const LIVE_FRONTEND_ADDRESS: string = "0x22F4CCCEF6E6a9218CF6cA8DA7EA3388620bd046";

export default deployScript(
  async ({ deploy, execute, read, namedAccounts, name }) => {
    const { deployer } = namedAccounts;
    const isLocal = name === "default" || name === "localhost" || name === "hardhat";

    const balloons = await deploy("Balloons", {
      account: deployer,
      artifact: artifacts.Balloons,
      args: [],
    });

    const dex = await deploy("DEX", {
      account: deployer,
      artifact: artifacts.DEX,
      args: [balloons.address],
    });

    // CHECKPOINT 2: gửi 10 BAL cho ví frontend để thử swap/deposit trên giao diện
    const frontendAddress = isLocal ? LOCAL_FRONTEND_ADDRESS : LIVE_FRONTEND_ADDRESS;
    if (frontendAddress.trim().length > 0) {
      await execute(balloons, {
        functionName: "transfer",
        args: [frontendAddress as `0x${string}`, parseEther("10")],
        account: deployer,
      });
    }

    // CHECKPOINT 3: khởi tạo pool ngay khi deploy (tỉ lệ 1 ETH : 1 BAL).
    // Local nạp 5 ETH + 5 BAL như đề; testnet chỉ nạp 0.01 để tiết kiệm Sepolia ETH.
    const initialLiquidity = parseEther(isLocal ? "5" : "0.01");
    const totalLiquidity = (await read(dex, { functionName: "totalLiquidity", args: [] })) as bigint;
    if (totalLiquidity === 0n) {
      console.log("Approving DEX (" + dex.address + ") to take Balloons from main account...");
      await execute(balloons, { functionName: "approve", args: [dex.address, parseEther("100")], account: deployer });
      console.log("INIT exchange...");
      await execute(dex, {
        functionName: "init",
        args: [initialLiquidity],
        value: initialLiquidity,
        account: deployer,
      });
    } else {
      console.log("DEX already initialized, skipping init()");
    }
  },
  // Tags are useful if you have multiple deploy files and only want to run one of them.
  // e.g. yarn deploy --tags DEX
  { tags: ["Balloons", "DEX"] },
);
