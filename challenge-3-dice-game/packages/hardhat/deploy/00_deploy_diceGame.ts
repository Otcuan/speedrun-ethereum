import { artifacts, deployScript } from "../rocketh/deploy.js";
import { parseEther, formatEther } from "viem";

export default deployScript(
  async env => {
    const { deployer } = env.namedAccounts;

    const diceGame = await env.deploy("DiceGame", {
      account: deployer,
      artifact: artifacts.DiceGame,
      args: [],
    });

    const getBalance = async () =>
      BigInt(
        (await env.network.provider.request({
          method: "eth_getBalance",
          params: [diceGame.address, "latest"],
        })) as `0x${string}`,
      );

    // env.deploy ignores `value`; fund the contract separately (DiceGame has receive())
    // Chỉ nạp quỹ thưởng khi hợp đồng còn trống (chạy lại `yarn deploy` không nạp thêm).
    // Testnet dùng 0.01 ETH để tiết kiệm ETH xin từ faucet; local giữ 0.05 ETH như đề.
    const isLocal = env.name === "default" || env.name === "localhost" || env.name === "hardhat";
    if ((await getBalance()) === 0n) {
      await env.tx({
        account: deployer,
        to: diceGame.address,
        value: parseEther(isLocal ? "0.05" : "0.01"),
      });
    }

    console.log("Deployed Dice Game Contract Address", diceGame.address);
    console.log("Deployed Dice Game Contract Balance", formatEther(await getBalance()));
  },
  { tags: ["DiceGame"] },
);
