// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title lechan42 (LC42)
/// @notice A BEP-20 token for the 42 Tokenizer project

contract lechan42 {
    string public name = "lechan42";
    string public symbol = "LC42";
    uint8 public decimals = 18;
    uint256 public totalSupply;
    address public owner;

    mapping(address => uint256) public balanceOf;

    constructor() {
        owner = msg.sender;
        uint256 initialSupply = 1_000_000 * 10 ** decimals;
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
    }
}