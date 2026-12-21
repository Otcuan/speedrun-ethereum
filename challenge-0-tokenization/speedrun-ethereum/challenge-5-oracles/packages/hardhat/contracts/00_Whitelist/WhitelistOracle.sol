//SPDX-License-Identifier: MIT
pragma solidity >=0.8.0 <0.9.0;

import "./SimpleOracle.sol";
import { StatisticsUtils } from "../utils/StatisticsUtils.sol";

/**
 * @title WhitelistOracle - tổng hợp giá từ một danh sách nguồn được chủ sở hữu chỉ định
 * @notice Mô hình "factory": owner tạo các SimpleOracle, mỗi cái do một nhà cung cấp dữ liệu cập nhật.
 *         Giá cuối cùng là TRUNG VỊ của các giá còn "tươi" (cập nhật trong STALE_DATA_WINDOW),
 *         nên một vài nguồn báo sai hoặc ngừng cập nhật không kéo lệch được kết quả.
 * @dev Điểm yếu: phải tin owner (có thể thêm/bớt nguồn tùy ý) và tin đa số nguồn trong danh sách.
 */
contract WhitelistOracle {
    using StatisticsUtils for uint256[];

    /////////////////
    /// Errors //////
    /////////////////

    error OnlyOwner();
    error IndexOutOfBounds();
    error NoOraclesAvailable();

    //////////////////////
    /// State Variables //
    //////////////////////

    address public owner;
    SimpleOracle[] public oracles;
    uint256 public constant STALE_DATA_WINDOW = 24 seconds;

    ////////////////
    /// Events /////
    ////////////////

    event OracleAdded(address oracleAddress, address oracleOwner);
    event OracleRemoved(address oracleAddress);

    ///////////////////
    /// Modifiers /////
    ///////////////////

    /**
     * @notice Modifier to restrict function access to the contract owner
     * @dev Currently disabled to make it easy for you to impersonate the owner
     */
    modifier onlyOwner() {
        // if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    ///////////////////
    /// Constructor ///
    ///////////////////

    constructor() {
        owner = msg.sender;
    }

    ///////////////////
    /// Functions /////
    ///////////////////

    /**
     * @notice Adds a new oracle to the whitelist by deploying a SimpleOracle contract (only contract owner)
     * @param _owner The address that will own the newly created oracle and can update its price
     */
    function addOracle(address _owner) public onlyOwner {
        SimpleOracle newOracle = new SimpleOracle(_owner);
        oracles.push(newOracle);
        emit OracleAdded(address(newOracle), _owner);
    }

    /**
     * @notice Removes an oracle from the whitelist by its array index (only contract owner)
     * @dev Swap-and-pop: chép phần tử cuối vào vị trí cần xóa rồi pop, chi phí O(1), không giữ thứ tự.
     * @param index The index of the oracle to remove from the oracles array
     */
    function removeOracle(uint256 index) public onlyOwner {
        uint256 length = oracles.length;
        if (index >= length) revert IndexOutOfBounds();

        address removed = address(oracles[index]);
        if (index != length - 1) {
            oracles[index] = oracles[length - 1];
        }
        oracles.pop();

        emit OracleRemoved(removed);
    }

    /**
     * @notice Returns the aggregated price from all active oracles using median calculation
     * @dev Bỏ qua giá cũ hơn STALE_DATA_WINDOW rồi lấy trung vị của phần còn lại.
     * @return The median price from all active oracles
     */
    function getPrice() public view returns (uint256) {
        uint256 length = oracles.length;
        if (length == 0) revert NoOraclesAvailable();

        uint256[] memory fresh = new uint256[](length);
        uint256 count = 0;
        for (uint256 i = 0; i < length; i++) {
            (uint256 price, uint256 timestamp) = oracles[i].getPrice();
            if (block.timestamp - timestamp < STALE_DATA_WINDOW) {
                fresh[count] = price;
                count++;
            }
        }
        // Tất cả nguồn đều đã cũ thì coi như không có oracle nào khả dụng
        if (count == 0) revert NoOraclesAvailable();

        // Thu gọn mảng về đúng số phần tử hợp lệ trước khi sắp xếp và lấy trung vị
        uint256[] memory validPrices = new uint256[](count);
        for (uint256 i = 0; i < count; i++) {
            validPrices[i] = fresh[i];
        }
        validPrices.sort();
        return validPrices.getMedian();
    }

    /**
     * @notice Returns the addresses of all oracles that have updated their price within the last STALE_DATA_WINDOW
     * @return An array of addresses representing the currently active oracle contracts
     */
    function getActiveOracleNodes() public view returns (address[] memory) {
        uint256 length = oracles.length;
        address[] memory temp = new address[](length);
        uint256 count = 0;
        for (uint256 i = 0; i < length; i++) {
            (, uint256 timestamp) = oracles[i].getPrice();
            if (block.timestamp - timestamp < STALE_DATA_WINDOW) {
                temp[count] = address(oracles[i]);
                count++;
            }
        }

        address[] memory active = new address[](count);
        for (uint256 i = 0; i < count; i++) {
            active[i] = temp[i];
        }
        return active;
    }
}
