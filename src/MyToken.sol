// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

//import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MyToken {

    //ERC20 metadata
    string public name;
    string public symbol;
    uint8 public decimals;
    uint256 public totalSupply;

    //ERC20 core state
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;

    //ERC20 envents
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    //ERC20 constructor
    constructor(string memory _name, string memory _symbol, uint256 _initialSupply, uint8 _decimals){
        name = _name;
        symbol = _symbol;
        decimals = _decimals;

        uint256 scaledSupply = _initialSupply * (10 ** uint256(decimals));
        totalSupply = scaledSupply;

        _balances[msg.sender] = scaledSupply;

        emit Transfer(address(0), msg.sender, scaledSupply);
    }
    
    //Public functions

    function balanceOf(address owner) external view returns (uint256){
        return _balances[owner];
    }

    function allowance(address owner, address spender) external view returns (uint256){
        return _allowances[owner][spender];
    }

    function transfer(address to, uint256 amount) external returns (bool){
        _transfer(msg.sender, to, amount);
        return true;
    }

    function approve(address spender, uint256 amount) external returns (bool){
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool){
        uint256 currentAllowance = _allowances[from][msg.sender];
        require(currentAllowance >= amount, "ERC20: insufficient allowance");

        if (currentAllowance != type(uint256).max){
            uint256 newAllowance = currentAllowance - amount;
            _approve(from, msg.sender, newAllowance);
        }

        _transfer(from, to, amount);
        return true;
    }

    //Internal functions

    function _transfer(address from, address to, uint256 amount) internal{
        require(from != address(0), "ERC20: error 'from' _transfer");
        require(to != address(0), "ERC20: error 'to' _transfer");
        require(_balances[from] >= amount, "ERC20: Insufficient amount for transfer");

        _balances[from] -= amount;
        _balances[to] += amount;

        emit Transfer(from, to, amount);
    }

    function _approve(address owner, address spender, uint256 amount) internal{
        require(spender != address(0), "ERC20: approve to zero address");
        require(owner != address(0), "ERC20: error 'owner' _approve");

        _allowances[owner][spender] = amount;

        emit Approval(owner, spender, amount);
    }

}

