// SPDX-License-Identifier: MIT
pragma solidity ^0.8.23;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

contract Avax0BondingPool is ReentrancyGuard, Ownable {
    using SafeERC20 for IERC20;

    IERC20 public immutable AVAX0;
    uint256 public rateWad;
    address public treasury;

    uint256 public totalDepositedAvax;
    mapping(address => uint256) public depositedAvax;
    mapping(address => uint256) public lastDepositAt;

    event Deposited(address indexed user, uint256 avaxIn, uint256 avax0Out, uint256 rateWad);
    event RateUpdated(uint256 oldRateWad, uint256 newRateWad);
    event TreasuryUpdated(address indexed oldTreasury, address indexed newTreasury);
    event AvaxWithdrawn(address indexed treasury, uint256 amount);
    event TokenWithdrawn(address indexed token, address indexed to, uint256 amount);

    error ZeroAddress();
    error ZeroValue();
    error ZeroRate();
    error InsufficientAvax0Balance(uint256 required, uint256 available);

    constructor(address avax0Token, uint256 initialRateWad, address initialTreasury)
        Ownable(msg.sender)
    {
        if (avax0Token == address(0)) revert ZeroAddress();
        if (initialTreasury == address(0)) revert ZeroAddress();
        if (initialRateWad == 0) revert ZeroRate();

        AVAX0 = IERC20(avax0Token);
        rateWad = initialRateWad;
        treasury = initialTreasury;

    }

    function quote(uint256 avaxAmount) public view returns (uint256) {
        return (avaxAmount * rateWad) / 1e18;
    }

    function deposit() external payable nonReentrant {
        if (msg.value == 0) revert ZeroValue();

        uint256 avax0Out = quote(msg.value);
        uint256 available = AVAX0.balanceOf(address(this));
        if (avax0Out > available) revert InsufficientAvax0Balance(avax0Out, available);

        totalDepositedAvax += msg.value;
        depositedAvax[msg.sender] += msg.value;
        lastDepositAt[msg.sender] = block.timestamp;

        AVAX0.safeTransfer(msg.sender, avax0Out);

        // logs
        emit Deposited(msg.sender, msg.value, avax0Out, rateWad);
    }

    function setRateWad(uint256 newRateWad) external onlyOwner {
        if (newRateWad == 0) revert ZeroRate();
        uint256 old = rateWad;
        rateWad = newRateWad;
        emit RateUpdated(old, newRateWad);
    }

    function setTreasury(address newTreasury) external onlyOwner {
        if (newTreasury == address(0)) revert ZeroAddress();
        address old = treasury;
        treasury = newTreasury;
        emit TreasuryUpdated(old, newTreasury);
    }

    function withdrawAvax(uint256 amount) external onlyOwner nonReentrant {
        if (amount == 0) revert ZeroValue();
        (bool success, ) = treasury.call{value: amount}("");
        require(success, "AVAX_TRANSFER_FAILED");
        emit AvaxWithdrawn(treasury, amount);
    }

    function withdrawToken(address token, address to, uint256 amount) external onlyOwner nonReentrant {
        if (token == address(0) || to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroValue();
        IERC20(token).safeTransfer(to, amount);
        emit TokenWithdrawn(token, to, amount);
    }

    receive() external payable {
        // Treat direct AVAX transfers as deposits (prevents lost funds).
        if (msg.value == 0) revert ZeroValue();

        uint256 avax0Out = quote(msg.value);
        uint256 available = AVAX0.balanceOf(address(this));
        if (avax0Out > available) revert InsufficientAvax0Balance(avax0Out, available);

        totalDepositedAvax += msg.value;
        depositedAvax[msg.sender] += msg.value;
        lastDepositAt[msg.sender] = block.timestamp;

        AVAX0.safeTransfer(msg.sender, avax0Out);

        emit Deposited(msg.sender, msg.value, avax0Out, rateWad);
    }
}



















