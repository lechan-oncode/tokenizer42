// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title lechan42 (LC42)
/// @notice A BEP-20 token for the 42 Tokenizer project

contract lechan42 {
    string public name = "lechan42";
    string public symbol = "LC42";
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    uint256 public constant MAX_SUPPLY = 42_000_000 * 10 ** decimals;
    address public owner;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed _from, address indexed _to, uint256 _value);
    event Approval(address indexed _owner, address indexed _spender, uint256 _value);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier onlyOwner() {
        require(msg.sender == owner, "lechan42: caller is not the owner");
        _;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
        _mint(msg.sender, 1_000_000 * 10 ** decimals);
    }

    function transfer(address _to, uint256 _value) public returns (bool success) {
        _transfer(msg.sender, _to, _value);

        return true;
    }

    function approve(address _spender, uint256 _value) public returns (bool success) {
        require(_spender != address(0), "lechan42: approve to zero address");
        allowance[msg.sender][_spender] = _value;
        emit Approval(msg.sender, _spender, _value);

        return true;
    }

    function transferFrom(address _from, address _to, uint256 _value) public returns (bool success) {
        require(allowance[_from][msg.sender] >= _value, "lechan42: allowance too low");
        allowance[_from][msg.sender] -= _value;
        _transfer(_from, _to, _value);

        return true;
    }

    function _transfer(address _from, address _to, uint256 _value) internal {
        require(_to != address(0), "lechan92: transfer to zero address"); 
        require(balanceOf[_from] >= _value, "lechan42: balance too low");
        balanceOf[_from] -= _value;
        balanceOf[_to] += _value;

        emit Transfer(_from, _to, _value);
    }

    function getOwner() external view returns (address) {
        return owner;
    }

    function mint(address _to, uint256 _value) public onlyOwner {
        _mint(_to, _value);
    }

    function burn(uint256 _value) public {
        require(balanceOf[msg.sender] >= _value, "lechan42: burn exceeds balance");
        balanceOf[msg.sender] -= _value;
        totalSupply -= _value;

        emit Transfer(msg.sender, address(0), _value);
    }

    function transferOwnership(address _newOwner) public onlyOwner {
        require(_newOwner != address(0), "lechan42: new owner is zero address");
        emit OwnershipTransferred(owner, _newOwner);
    }

    function _mint(address _to, uint256 _value) internal {
        require(_to != address(0), "lechan42: mint to zero address");
        require(totalSupply + _value <= MAX_SUPPLY, "lechan42: max supply exceeded");
        totalSupply += _value;
        balanceOf[_to] += _value;
        emit Transfer(address(0), _to, _value);
    }

}
