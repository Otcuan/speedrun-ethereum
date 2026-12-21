pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading
// SPDX-License-Identifier: MIT

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

// learn more: https://docs.openzeppelin.com/contracts/5.x/erc20

/**
 * @title YourToken (GLD) - token ERC-20 kế thừa OpenZeppelin
 * @notice Cung cấp cố định 1000 token. ERC-20 mặc định 18 chữ số thập phân nên
 *         `1000 ether` chính là 1000 * 10^18 đơn vị nhỏ nhất.
 */
contract YourToken is ERC20 {
    constructor() ERC20("Gold", "GLD") {
        _mint(msg.sender, 1000 ether);
    }
}
