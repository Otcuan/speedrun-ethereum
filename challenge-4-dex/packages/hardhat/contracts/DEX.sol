// SPDX-License-Identifier: MIT
pragma solidity 0.8.20; //Do not change the solidity version as it negatively impacts submission grading

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title DEX - sàn hoán đổi ETH <-> BAL theo mô hình AMM tích hằng số (x * y = k)
 * @notice Kho dự trữ (reserves) gồm ETH và token BAL nằm ngay trong hợp đồng. Giá không do ai đặt
 *         mà suy ra từ tỉ lệ hai kho: ai bán vào kho nào thì kho đó phình ra và giá tài sản đó giảm.
 *         Mỗi giao dịch trả phí 0,3% (giữ lại trong pool), là phần thưởng cho nhà cung cấp thanh khoản.
 *         `liquidity`/`totalLiquidity` là "LP token" nội bộ: phần sở hữu của mỗi LP trong pool.
 */
contract DEX {
    /////////////////
    /// Errors //////
    /////////////////

    error DexAlreadyInitialized();
    error TokenTransferFailed();
    error InvalidEthAmount();
    error InvalidTokenAmount();
    error InsufficientTokenBalance(uint256 available, uint256 required);
    error InsufficientTokenAllowance(uint256 available, uint256 required);
    error EthTransferFailed(address to, uint256 amount);
    error InsufficientLiquidity(uint256 available, uint256 required);

    //////////////////////
    /// State Variables //
    //////////////////////

    IERC20 public immutable token;

    /// @notice Tổng số LP token đang lưu hành
    uint256 public totalLiquidity;

    /// @notice Số LP token của từng nhà cung cấp thanh khoản
    mapping(address => uint256) public liquidity;

    ////////////////
    /// Events /////
    ////////////////

    event EthToTokenSwap(address swapper, uint256 tokenOutput, uint256 ethInput);
    event TokenToEthSwap(address swapper, uint256 tokensInput, uint256 ethOutput);
    event LiquidityProvided(address liquidityProvider, uint256 liquidityMinted, uint256 ethInput, uint256 tokensInput);
    event LiquidityRemoved(address liquidityRemover, uint256 liquidityWithdrawn, uint256 tokensOutput, uint256 ethOutput);

    ///////////////////
    /// Constructor ///
    ///////////////////

    constructor(address tokenAddr) {
        token = IERC20(tokenAddr);
    }

    ///////////////////
    /// Functions /////
    ///////////////////

    /**
     * @notice Khởi tạo pool lần đầu: nạp ETH (msg.value) và `tokens` BAL.
     * @dev Người gọi phải approve cho DEX ít nhất `tokens` BAL trước. Số LP ban đầu = số ETH nạp vào.
     */
    function init(uint256 tokens) public payable returns (uint256 initialLiquidity) {
        if (totalLiquidity != 0) revert DexAlreadyInitialized();

        // ETH gửi kèm đã có trong balance trước khi thân hàm chạy
        initialLiquidity = address(this).balance;
        totalLiquidity = initialLiquidity;
        liquidity[msg.sender] = initialLiquidity;

        if (!token.transferFrom(msg.sender, address(this), tokens)) revert TokenTransferFailed();
        return initialLiquidity;
    }

    /**
     * @notice Số y nhận được khi bán xInput vào pool có kho (xReserves, yReserves), đã trừ phí 0,3%.
     * @dev Từ (x + dx·0,997)(y − dy) = x·y  =>  dy = dx·0,997·y / (x + dx·0,997).
     *      Solidity không có số thực nên nhân 997 rồi chia 1000 (nhân cả tử và mẫu với 1000).
     */
    function price(uint256 xInput, uint256 xReserves, uint256 yReserves) public pure returns (uint256 yOutput) {
        uint256 xInputWithFee = xInput * 997;
        uint256 numerator = xInputWithFee * yReserves;
        uint256 denominator = (xReserves * 1000) + xInputWithFee;
        return numerator / denominator;
    }

    /// @notice Số LP token mà `lp` đang nắm giữ
    function getLiquidity(address lp) public view returns (uint256 lpLiquidity) {
        return liquidity[lp];
    }

    /// @notice Bán ETH (msg.value) lấy BAL
    function ethToToken() public payable returns (uint256 tokenOutput) {
        if (msg.value == 0) revert InvalidEthAmount();

        // Kho ETH TRƯỚC giao dịch = số dư hiện tại trừ phần vừa gửi vào
        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = token.balanceOf(address(this));

        tokenOutput = price(msg.value, ethReserve, tokenReserve);

        if (!token.transfer(msg.sender, tokenOutput)) revert TokenTransferFailed();
        emit EthToTokenSwap(msg.sender, tokenOutput, msg.value);
        return tokenOutput;
    }

    /// @notice Bán `tokenInput` BAL lấy ETH (cần approve cho DEX trước)
    function tokenToEth(uint256 tokenInput) public returns (uint256 ethOutput) {
        if (tokenInput == 0) revert InvalidTokenAmount();

        uint256 userBalance = token.balanceOf(msg.sender);
        if (userBalance < tokenInput) revert InsufficientTokenBalance(userBalance, tokenInput);
        uint256 allowance = token.allowance(msg.sender, address(this));
        if (allowance < tokenInput) revert InsufficientTokenAllowance(allowance, tokenInput);

        // Tính giá theo kho TRƯỚC khi nhận token vào
        uint256 tokenReserve = token.balanceOf(address(this));
        ethOutput = price(tokenInput, tokenReserve, address(this).balance);

        if (!token.transferFrom(msg.sender, address(this), tokenInput)) revert TokenTransferFailed();
        (bool sent, ) = msg.sender.call{ value: ethOutput }("");
        if (!sent) revert EthTransferFailed(msg.sender, ethOutput);

        emit TokenToEthSwap(msg.sender, tokenInput, ethOutput);
        return ethOutput;
    }

    /**
     * @notice Thêm thanh khoản: gửi ETH, DEX tự kéo lượng BAL tương ứng để giữ nguyên tỉ lệ kho.
     * @dev tokenDeposit làm tròn LÊN (+1 wei) vì phép chia nguyên luôn làm tròn xuống;
     *      nhờ vậy LP không bao giờ nạp thiếu token so với tỉ lệ hiện tại.
     */
    function deposit() public payable returns (uint256 tokensDeposited) {
        if (msg.value == 0) revert InvalidEthAmount();

        uint256 ethReserve = address(this).balance - msg.value;
        uint256 tokenReserve = token.balanceOf(address(this));
        uint256 tokenDeposit = ((msg.value * tokenReserve) / ethReserve) + 1;

        uint256 userBalance = token.balanceOf(msg.sender);
        if (userBalance < tokenDeposit) revert InsufficientTokenBalance(userBalance, tokenDeposit);
        uint256 allowance = token.allowance(msg.sender, address(this));
        if (allowance < tokenDeposit) revert InsufficientTokenAllowance(allowance, tokenDeposit);

        // LP mới được đúc theo tỉ lệ phần ETH đóng góp so với kho ETH hiện có
        uint256 liquidityMinted = (msg.value * totalLiquidity) / ethReserve;
        liquidity[msg.sender] += liquidityMinted;
        totalLiquidity += liquidityMinted;

        if (!token.transferFrom(msg.sender, address(this), tokenDeposit)) revert TokenTransferFailed();

        emit LiquidityProvided(msg.sender, liquidityMinted, msg.value, tokenDeposit);
        return tokenDeposit;
    }

    /**
     * @notice Rút thanh khoản: đốt `amount` LP, nhận lại ETH và BAL theo đúng tỉ lệ sở hữu pool.
     * @dev Phí giao dịch tích lũy trong pool làm mỗi LP token "đáng giá" hơn theo thời gian.
     */
    function withdraw(uint256 amount) public returns (uint256 ethAmount, uint256 tokenAmount) {
        uint256 available = liquidity[msg.sender];
        if (available < amount) revert InsufficientLiquidity(available, amount);

        uint256 ethReserve = address(this).balance;
        uint256 tokenReserve = token.balanceOf(address(this));
        ethAmount = (amount * ethReserve) / totalLiquidity;
        tokenAmount = (amount * tokenReserve) / totalLiquidity;

        // Cập nhật sổ sách trước khi chuyển tiền (Checks-Effects-Interactions)
        liquidity[msg.sender] -= amount;
        totalLiquidity -= amount;

        (bool sent, ) = payable(msg.sender).call{ value: ethAmount }("");
        if (!sent) revert EthTransferFailed(msg.sender, ethAmount);
        if (!token.transfer(msg.sender, tokenAmount)) revert TokenTransferFailed();

        emit LiquidityRemoved(msg.sender, amount, tokenAmount, ethAmount);
        return (ethAmount, tokenAmount);
    }
}
