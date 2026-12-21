// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; // Do not change the solidity version as it negatively impacts submission grading

import "hardhat/console.sol";
import "./FundingRecipient.sol";

/**
 * @title CrowdFund - gây quỹ nhóm "tin vào code, không cần tin nhau"
 * @notice Mọi người góp ETH trước `deadline`. Hết hạn, bất kỳ ai cũng gọi được `execute()`:
 *         - đủ `threshold` => chuyển toàn bộ ETH cho FundingRecipient qua `complete()`;
 *         - không đủ      => mở cửa cho từng người `withdraw()` lại đúng phần mình đã góp.
 */
contract CrowdFund {
    /////////////////
    /// Errors //////
    /////////////////

    error NotOpenToWithdraw();
    error WithdrawTransferFailed(address to, uint256 amount);
    error TooEarly(uint256 deadline, uint256 currentTimestamp);
    error AlreadyCompleted();

    //////////////////////
    /// State Variables //
    //////////////////////

    FundingRecipient public fundingRecipient;

    /// @notice Số ETH mỗi địa chỉ đã góp (dùng để hoàn tiền khi gây quỹ thất bại)
    mapping(address => uint256) public balances;

    /// @notice Chỉ bật thành true khi đã quá hạn mà chưa đạt ngưỡng
    bool public openToWithdraw;

    /// @notice Hạn chót góp quỹ. Đặt 2 giờ để kịp thử trên testnet (đề gợi ý khi deploy lên mạng thật)
    uint256 public deadline = block.timestamp + 2 hours;

    /// @notice Ngưỡng tối thiểu để coi là gây quỹ thành công
    uint256 public constant threshold = 1 ether;

    ////////////////
    /// Events /////
    ////////////////

    // Giữ tham số không đặt tên vì trang /contributions đọc theo chỉ số args[0], args[1]
    event Contribution(address, uint256);

    ///////////////////
    /// Modifiers /////
    ///////////////////

    /// @dev Side quest "It's a trap!": khi FundingRecipient đã nhận tiền thì khóa mọi thao tác,
    ///      tránh trường hợp ai đó gửi thêm ETH vào và bị kẹt vĩnh viễn trong hợp đồng.
    modifier notCompleted() {
        if (fundingRecipient.completed()) revert AlreadyCompleted();
        _;
    }

    ///////////////////
    /// Constructor ///
    ///////////////////

    constructor(address fundingRecipientAddress) {
        fundingRecipient = FundingRecipient(fundingRecipientAddress);
    }

    ///////////////////
    /// Functions /////
    ///////////////////

    /// @notice Góp ETH vào quỹ; số tiền được cộng dồn theo địa chỉ người gửi
    function contribute() public payable notCompleted {
        balances[msg.sender] += msg.value;
        emit Contribution(msg.sender, msg.value);
    }

    /// @notice Rút lại toàn bộ phần đã góp (chỉ khi gây quỹ thất bại)
    function withdraw() public notCompleted {
        if (!openToWithdraw) revert NotOpenToWithdraw();

        // Checks-Effects-Interactions: xóa số dư TRƯỚC khi gửi ETH để chống reentrancy
        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;

        (bool success, ) = msg.sender.call{ value: amount }("");
        if (!success) revert WithdrawTransferFailed(msg.sender, amount);
    }

    /// @notice Chốt kết quả sau deadline; ai gọi cũng được vì hợp đồng không tự chạy
    function execute() public notCompleted {
        if (block.timestamp <= deadline) revert TooEarly(deadline, block.timestamp);

        if (address(this).balance >= threshold) {
            fundingRecipient.complete{ value: address(this).balance }();
        } else {
            openToWithdraw = true;
        }
    }

    /// @notice Gửi ETH thẳng vào địa chỉ hợp đồng cũng được tính là góp quỹ
    receive() external payable {
        contribute();
    }

    ////////////////////////
    /// View Functions /////
    ////////////////////////

    /// @notice Số giây còn lại trước deadline (0 nếu đã quá hạn)
    function timeLeft() public view returns (uint256) {
        return deadline > block.timestamp ? deadline - block.timestamp : 0;
    }
}
