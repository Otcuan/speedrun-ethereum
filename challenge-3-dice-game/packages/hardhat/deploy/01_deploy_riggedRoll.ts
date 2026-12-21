import { artifacts, deployScript } from "../rocketh/deploy.js";

/**
 * Địa chỉ ví bạn dùng trên frontend (MetaMask trên Sepolia, hoặc burner wallet khi chạy local).
 * Ví này sẽ là owner của RiggedRoll để gọi được withdraw().
 * Để trống ("") thì owner vẫn là ví deployer.
 */
const FRONTEND_ADDRESS: string = "0x22F4CCCEF6E6a9218CF6cA8DA7EA3388620bd046";

export default deployScript(
  async env => {
    const diceGame = env.get("DiceGame");
    const diceGameAddress = diceGame.address;

    const riggedRoll = await env.deploy("RiggedRoll", {
      account: env.namedAccounts.deployer,
      artifact: artifacts.RiggedRoll,
      args: [diceGameAddress],
    });

    if (FRONTEND_ADDRESS.trim().length > 0) {
      try {
        await env.execute(riggedRoll, {
          functionName: "transferOwnership",
          args: [FRONTEND_ADDRESS as `0x${string}`],
          account: env.namedAccounts.deployer,
        });
      } catch (err) {
        console.log(err);
      }
    }
  },
  { tags: ["RiggedRoll"] },
);
