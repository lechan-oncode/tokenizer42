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

    event Transfer(address indexed _from, address indexed _to, uint256 _value);

    constructor() {
        owner = msg.sender;
        uint256 initialSupply = 1_000_000 * 10 ** decimals;
        totalSupply = initialSupply;
        balanceOf[msg.sender] = initialSupply;
        emit Transfer(address(0), msg.sender, initialSupply);
    }

    function transfer(address _to, uint256 _value) public returns (bool success) {
        require(_to != address(0), "lechan92: transfer to zero address"); 
        require(balanceOf[msg.sender] >= _value, "lechan42: balance too low");
        balanceOf[msg.sender] -= _value;
        balanceOf[_to] += _value;

        emit Transfer(msg.sender, _to, _value);

        return true;
   }

}
