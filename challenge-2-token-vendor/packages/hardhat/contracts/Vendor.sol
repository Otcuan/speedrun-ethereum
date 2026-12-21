pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading
// SPDX-License-Identifier: MIT

import "@openzeppelin/contracts/access/Ownable.sol";
import "./YourToken.sol";

/**
 * @title Vendor - "máy bán hàng tự động" cho token GLD
 * @notice Mua: gửi ETH, nhận GLD theo tỉ giá cố định `tokensPerEth`.
 *         Bán: người dùng `approve` cho Vendor trước, rồi gọi `sellTokens`; Vendor dùng
 *         `transferFrom` kéo token về và trả lại ETH theo đúng tỉ giá ngược.
 * @dev Cố ý KHÔNG có receive()/fallback: ETH chỉ đi vào qua buyTokens().
 */
contract Vendor is Ownable {
    /////////////////
    /// Errors //////
    /////////////////

    error InvalidEthAmount();
    error InsufficientVendorTokenBalance(uint256 available, uint256 required);
    error EthTransferFailed(address to, uint256 amount);
    error InvalidTokenAmount();
    error InsufficientVendorEthBalance(uint256 available, uint256 required);

    //////////////////////
    /// State Variables //
    //////////////////////

    YourToken public immutable yourToken;

    /// @notice 1 ETH đổi được 100 GLD (token và ETH cùng 18 chữ số thập phân)
    uint256 public constant tokensPerEth = 100;

    ////////////////
    /// Events /////
    ////////////////

    event BuyTokens(address indexed buyer, uint256 amountOfETH, uint256 amountOfTokens);
    event SellTokens(address indexed seller, uint256 amountOfTokens, uint256 amountOfETH);

    ///////////////////
    /// Constructor ///
    ///////////////////

    constructor(address tokenAddress) Ownable(msg.sender) {
        yourToken = YourToken(tokenAddress);
    }

    ///////////////////
    /// Functions /////
    ///////////////////

    /// @notice Mua token bằng ETH gửi kèm giao dịch
    function buyTokens() external payable {
        if (msg.value == 0) revert InvalidEthAmount();

        // Cả wei lẫn đơn vị token đều có 18 số lẻ, nên chỉ cần nhân với tỉ giá
        uint256 amountOfTokens = msg.value * tokensPerEth;

        uint256 vendorBalance = yourToken.balanceOf(address(this));
        if (vendorBalance < amountOfTokens) revert InsufficientVendorTokenBalance(vendorBalance, amountOfTokens);

        // ERC20 của OpenZeppelin v5 tự revert nếu chuyển thất bại
        yourToken.transfer(msg.sender, amountOfTokens);

        emit BuyTokens(msg.sender, msg.value, amountOfTokens);
    }

    /// @notice Chủ sở hữu rút toàn bộ ETH mà Vendor đã thu được
    function withdraw() public onlyOwner {
        uint256 amount = address(this).balance;
        // Dùng call thay cho transfer(): transfer chỉ chuyển 2300 gas nên dễ hỏng với ví hợp đồng
        (bool success, ) = owner().call{ value: amount }("");
        if (!success) revert EthTransferFailed(owner(), amount);
    }

    /// @notice Bán lại `amount` đơn vị token cho Vendor (phải approve cho Vendor trước)
    function sellTokens(uint256 amount) public {
        if (amount == 0) revert InvalidTokenAmount();

        uint256 amountOfETH = amount / tokensPerEth;
        uint256 vendorEthBalance = address(this).balance;
        if (vendorEthBalance < amountOfETH) revert InsufficientVendorEthBalance(vendorEthBalance, amountOfETH);

        // Bước 2 của mẫu approve: dùng hạn mức người dùng đã cấp để kéo token về Vendor.
        // Nếu chưa approve đủ, token sẽ revert (ERC20InsufficientAllowance).
        yourToken.transferFrom(msg.sender, address(this), amount);

        (bool success, ) = msg.sender.call{ value: amountOfETH }("");
        if (!success) revert EthTransferFailed(msg.sender, amountOfETH);

        emit SellTokens(msg.sender, amount, amountOfETH);
    }
}
