// SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

/**
 * @title OptimisticOracle - oracle "lạc quan" cho câu hỏi đúng/sai (theo thiết kế OO của UMA)
 * @notice Vòng đời một assertion:
 *         1. Asserter đặt câu hỏi + tiền thưởng (reward).
 *         2. Trong [startTime, endTime], một proposer đề xuất đáp án và ký quỹ bond = 2 × reward.
 *         3. Trong DISPUTE_WINDOW sau đó, ai thấy sai có thể dispute với bond bằng đúng như vậy.
 *         4. Không ai dispute => đáp án được chấp nhận, proposer nhận reward + bond.
 *            Có dispute => Decider phân xử; người đúng nhận reward + bond của mình, Decider nhận bond bên thua.
 *         5. Không ai propose trước endTime => asserter được hoàn reward.
 * @dev "Lạc quan" vì hệ thống mặc định tin đề xuất, chỉ tốn công phân xử khi có tranh chấp.
 *      Mọi hàm chuyển ETH đều đánh dấu `claimed` trước khi gửi (chống reentrancy).
 */
contract OptimisticOracle {
    ////////////////
    /// Enums //////
    ////////////////

    enum State {
        Invalid,
        Asserted,
        Proposed,
        Disputed,
        Settled,
        Expired
    }

    /////////////////
    /// Errors //////
    /////////////////

    error AssertionNotFound();
    error AssertionProposed();
    error InvalidValue();
    error InvalidTime();
    error ProposalDisputed();
    error NotProposedAssertion();
    error AlreadyClaimed();
    error AlreadySettled();
    error AwaitingDecider();
    error NotDisputedAssertion();
    error OnlyDecider();
    error OnlyOwner();
    error TransferFailed();

    //////////////////////
    /// State Variables //
    //////////////////////

    struct EventAssertion {
        address asserter;
        address proposer;
        address disputer;
        bool proposedOutcome;
        bool resolvedOutcome;
        uint256 reward;
        uint256 bond;
        uint256 startTime;
        uint256 endTime;
        bool claimed;
        address winner;
        string description;
    }

    uint256 public constant MINIMUM_ASSERTION_WINDOW = 3 minutes;
    uint256 public constant DISPUTE_WINDOW = 3 minutes;
    address public decider;
    address public owner;
    uint256 public nextAssertionId = 1;
    mapping(uint256 => EventAssertion) public assertions;

    ////////////////
    /// Events /////
    ////////////////

    event EventAsserted(uint256 assertionId, address asserter, string description, uint256 reward);
    event OutcomeProposed(uint256 assertionId, address proposer, bool outcome);
    event OutcomeDisputed(uint256 assertionId, address disputer);
    event AssertionSettled(uint256 assertionId, bool outcome, address winner);
    event DeciderUpdated(address oldDecider, address newDecider);
    event RewardClaimed(uint256 assertionId, address winner, uint256 amount);
    event RefundClaimed(uint256 assertionId, address asserter, uint256 amount);

    ///////////////////
    /// Modifiers /////
    ///////////////////

    /**
     * @notice Modifier to restrict function access to the designated decider
     * @dev Ensures only the decider can settle disputed assertions
     */
    modifier onlyDecider() {
        if (msg.sender != decider) revert OnlyDecider();
        _;
    }

    /**
     * @notice Modifier to restrict function access to the contract owner
     * @dev Ensures only the owner can update critical contract parameters
     */
    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    ///////////////////
    /// Constructor ///
    ///////////////////

    constructor(address _decider) {
        decider = _decider;
        owner = msg.sender;
    }

    ///////////////////
    /// Functions /////
    ///////////////////

    /**
     * @notice Updates the decider address (only contract owner)
     * @param _decider The new address that will act as decider for disputed assertions
     */
    function setDecider(address _decider) external onlyOwner {
        address oldDecider = address(decider);
        decider = _decider;
        emit DeciderUpdated(oldDecider, _decider);
    }

    /**
     * @notice Returns the complete assertion details for a given assertion ID
     * @param assertionId The unique identifier of the assertion to retrieve
     * @return The complete EventAssertion struct containing all assertion data
     */
    function getAssertion(uint256 assertionId) external view returns (EventAssertion memory) {
        return assertions[assertionId];
    }

    /**
     * @notice Creates a new assertion about an event with a true/false outcome
     * @param description Human-readable description of the event (e.g. "Did X happen by time Y?")
     * @param startTime When proposals can begin (0 for current block timestamp)
     * @param endTime When the assertion expires (0 for startTime + minimum window)
     * @return The unique assertion ID for the newly created assertion
     */
    function assertEvent(
        string memory description,
        uint256 startTime,
        uint256 endTime
    ) external payable returns (uint256) {
        if (msg.value == 0) revert InvalidValue();

        if (startTime == 0) startTime = block.timestamp;
        if (endTime == 0) endTime = startTime + MINIMUM_ASSERTION_WINDOW;

        // Không cho mở cửa sổ trong quá khứ, và cửa sổ phải đủ dài để mọi người kịp phản hồi
        if (startTime < block.timestamp) revert InvalidTime();
        if (endTime < startTime + MINIMUM_ASSERTION_WINDOW) revert InvalidTime();

        uint256 assertionId = nextAssertionId;
        nextAssertionId++;

        assertions[assertionId] = EventAssertion({
            asserter: msg.sender,
            proposer: address(0),
            disputer: address(0),
            proposedOutcome: false,
            resolvedOutcome: false,
            reward: msg.value,
            bond: msg.value * 2, // bond gấp đôi reward: đề xuất bừa sẽ lỗ nhiều hơn phần thưởng
            startTime: startTime,
            endTime: endTime,
            claimed: false,
            winner: address(0),
            description: description
        });

        emit EventAsserted(assertionId, msg.sender, description, msg.value);
        return assertionId;
    }

    /**
     * @notice Proposes the outcome (true or false) for an asserted event
     * @param assertionId The unique identifier of the assertion to propose an outcome for
     * @param outcome The proposed boolean outcome (true or false) for the event
     */
    function proposeOutcome(uint256 assertionId, bool outcome) external payable {
        EventAssertion storage a = assertions[assertionId];
        if (a.asserter == address(0)) revert AssertionNotFound();
        if (a.proposer != address(0)) revert AssertionProposed();
        if (block.timestamp < a.startTime || block.timestamp > a.endTime) revert InvalidTime();
        if (msg.value != a.bond) revert InvalidValue();

        a.proposer = msg.sender;
        a.proposedOutcome = outcome;
        // Từ đây endTime là hạn chót để dispute
        a.endTime = block.timestamp + DISPUTE_WINDOW;

        emit OutcomeProposed(assertionId, msg.sender, outcome);
    }

    /**
     * @notice Disputes a proposed outcome by bonding ETH
     * @param assertionId The unique identifier of the assertion to dispute
     */
    function disputeOutcome(uint256 assertionId) external payable {
        EventAssertion storage a = assertions[assertionId];
        if (a.proposer == address(0)) revert NotProposedAssertion();
        if (a.disputer != address(0)) revert ProposalDisputed();
        if (block.timestamp > a.endTime) revert InvalidTime();
        if (msg.value != a.bond) revert InvalidValue();

        a.disputer = msg.sender;

        emit OutcomeDisputed(assertionId, msg.sender);
    }

    /**
     * @notice Claims reward for undisputed assertions after dispute window expires
     * @dev Anyone can trigger this function. Transfers reward + bond to the proposer.
     * @param assertionId The unique identifier of the assertion to claim rewards for
     */
    function claimUndisputedReward(uint256 assertionId) external {
        EventAssertion storage a = assertions[assertionId];
        if (a.proposer == address(0)) revert NotProposedAssertion();
        if (a.disputer != address(0)) revert ProposalDisputed();
        if (block.timestamp <= a.endTime) revert InvalidTime();
        if (a.claimed) revert AlreadyClaimed();

        a.claimed = true;
        a.resolvedOutcome = a.proposedOutcome;
        a.winner = a.proposer;

        uint256 amount = a.reward + a.bond;
        (bool ok, ) = payable(a.proposer).call{ value: amount }("");
        if (!ok) revert TransferFailed();

        emit RewardClaimed(assertionId, a.proposer, amount);
    }

    /**
     * @notice Claims reward for disputed assertions after decider settlement
     * @dev Anyone can trigger this function. Pays the loser's bond to the decider, then reward + bond to the winner.
     * @param assertionId The unique identifier of the disputed assertion to claim rewards for
     */
    function claimDisputedReward(uint256 assertionId) external {
        EventAssertion storage a = assertions[assertionId];
        if (a.proposer == address(0)) revert NotProposedAssertion();
        if (a.disputer == address(0)) revert NotDisputedAssertion();
        if (a.winner == address(0)) revert AwaitingDecider();
        if (a.claimed) revert AlreadyClaimed();

        a.claimed = true;

        // Bond của bên thua là phí trả cho người phân xử
        (bool deciderOk, ) = payable(decider).call{ value: a.bond }("");
        if (!deciderOk) revert TransferFailed();

        uint256 amount = a.reward + a.bond;
        (bool winnerOk, ) = payable(a.winner).call{ value: amount }("");
        if (!winnerOk) revert TransferFailed();

        emit RewardClaimed(assertionId, a.winner, amount);
    }

    /**
     * @notice Claims refund for assertions that receive no proposals before deadline
     * @dev Anyone can trigger this function. Returns the original reward to the asserter.
     * @param assertionId The unique identifier of the expired assertion to claim refund for
     */
    function claimRefund(uint256 assertionId) external {
        EventAssertion storage a = assertions[assertionId];
        if (a.proposer != address(0)) revert AssertionProposed();
        if (block.timestamp <= a.endTime) revert InvalidTime();
        if (a.claimed) revert AlreadyClaimed();

        a.claimed = true;

        (bool ok, ) = payable(a.asserter).call{ value: a.reward }("");
        if (!ok) revert TransferFailed();

        emit RefundClaimed(assertionId, a.asserter, a.reward);
    }

    /**
     * @notice Resolves disputed assertions by determining the correct outcome (only decider)
     * @param assertionId The unique identifier of the disputed assertion to settle
     * @param resolvedOutcome The decider's determination of the true outcome
     */
    function settleAssertion(uint256 assertionId, bool resolvedOutcome) external onlyDecider {
        EventAssertion storage a = assertions[assertionId];
        if (a.proposer == address(0)) revert NotProposedAssertion();
        if (a.disputer == address(0)) revert NotDisputedAssertion();
        if (a.winner != address(0)) revert AlreadySettled();

        a.resolvedOutcome = resolvedOutcome;
        // Ai đúng với phán quyết thì thắng
        a.winner = resolvedOutcome == a.proposedOutcome ? a.proposer : a.disputer;

        emit AssertionSettled(assertionId, resolvedOutcome, a.winner);
    }

    /**
     * @notice Returns the current state of an assertion based on its lifecycle stage
     * @param assertionId The unique identifier of the assertion to check state for
     * @return The current State enum value representing the assertion's status
     */
    function getState(uint256 assertionId) external view returns (State) {
        EventAssertion storage a = assertions[assertionId];
        if (a.asserter == address(0)) return State.Invalid;
        if (a.winner != address(0)) return State.Settled;
        if (a.disputer != address(0)) return State.Disputed;
        if (a.proposer == address(0)) {
            return block.timestamp > a.endTime ? State.Expired : State.Asserted;
        }
        // Có đề xuất, không bị dispute: hết cửa sổ dispute thì coi như đã chốt
        return block.timestamp > a.endTime ? State.Settled : State.Proposed;
    }

    /**
     * @notice Returns the final resolved outcome of a settled assertion
     * @param assertionId The unique identifier of the assertion to get resolution for
     * @return The final boolean outcome of the assertion
     */
    function getResolution(uint256 assertionId) external view returns (bool) {
        EventAssertion storage a = assertions[assertionId];
        if (a.asserter == address(0)) revert AssertionNotFound();
        // Hết hạn mà không ai đề xuất thì không có kết quả hợp lệ
        if (a.proposer == address(0)) revert NotProposedAssertion();

        if (a.disputer == address(0)) {
            if (block.timestamp <= a.endTime) revert InvalidTime();
            return a.proposedOutcome;
        }
        if (a.winner == address(0)) revert AwaitingDecider();
        return a.resolvedOutcome;
    }
}
