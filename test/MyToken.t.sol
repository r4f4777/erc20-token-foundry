// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// Import Test
import "forge-std/Test.sol";

// Import the contract
import "../src/MyToken.sol";

contract MyTokenTest is Test {
    
    MyToken myToken;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    address alice = makeAddr("alice");
    address bob = makeAddr("bob");
    address spender = makeAddr("spender");

    // Runs before each test — deploys a fresh MyToken contract
    function setUp() public {
        myToken = new MyToken("My Token", "MTK", 1_000_000, 18);
    }

    //Tests: Constructor 

    function test_constructor_mints_initial_supply_to_deployer() public view {
        uint256 initialSupply = 1_000_000;
        uint8 decimals = 18;

        uint256 expectedTotalSupply = initialSupply * (10 ** uint256(decimals));
        address deployer = address(this);

        assertEq(myToken.totalSupply(), expectedTotalSupply);
        assertEq(myToken.balanceOf(deployer), expectedTotalSupply);
        assertEq(myToken.balanceOf(alice), 0);
        assertEq(myToken.balanceOf(bob), 0);
    }


    function test_constructor_emits_transfer_from_zero() public {
        uint256 initialSupply = 1_000_000;
        uint8 decimals = 18;

        uint256 expectedTotalSupply = initialSupply * (10 ** uint256(decimals));
        address deployer = address(this);

        vm.expectEmit(true, true, false, true); //transfer: [true = from, true = to, false = topic3 (it does not exist), true = value]
        emit Transfer(address(0), deployer, expectedTotalSupply);
        new MyToken("My Token", "MTK", initialSupply, decimals);
    }

    //Test: Transfer happy path 

    function test_transfer_moves_balance_and_emits_transfer() public {
        uint256 initialToAlice = 1000;
        uint256 amount = 250;

        myToken.transfer(alice, initialToAlice); 
        assertEq(myToken.balanceOf(alice), initialToAlice);
        assertEq(myToken.balanceOf(bob), 0);

        vm.expectEmit(true, true, false, true);
        emit Transfer(alice, bob, amount);

        vm.prank(alice);
        myToken.transfer(bob, amount);

        assertEq(myToken.balanceOf(alice), initialToAlice - amount);     
        assertEq(myToken.balanceOf(bob), amount);
    }

    //Tests: Transfer revert

    function test_transfer_reverts_if_insufficient_balance() public {
        uint256 initialToAlice = 10;
        uint256 transferAmount = 100;

        myToken.transfer(alice, initialToAlice);
        assertEq(myToken.balanceOf(alice), initialToAlice);
        assertEq(myToken.balanceOf(bob), 0);

        vm.prank(alice);
        vm.expectRevert(bytes("ERC20: Insufficient amount for transfer"));
        myToken.transfer(bob, transferAmount);

        assertEq(myToken.balanceOf(alice), initialToAlice);
        assertEq(myToken.balanceOf(bob), 0);
    }

    function test_transfer_reverts_if_to_is_zero() public {
        uint256 initialToAlice = 10;
        uint256 transferAmount = 5;

        myToken.transfer(alice, initialToAlice);
        assertEq(myToken.balanceOf(alice), initialToAlice);

        vm.prank(alice);
        vm.expectRevert(bytes("ERC20: error 'to' _transfer"));
        myToken.transfer(address(0), transferAmount);

        assertEq(myToken.balanceOf(alice), initialToAlice);
    }

    //Test: Approve happy path

    function test_approve_sets_allowance_and_emits_approval() public {
        address owner = address(this);
        uint256 amount = 123;

        vm.expectEmit(true, true, false, true);
        emit Approval(owner, spender, amount);

        bool ok = myToken.approve(spender, amount);

        assertTrue(ok);
        assertEq(myToken.allowance(owner, spender), amount);
    }

    //Test: Approve revert

    function test_approve_reverts_if_spender_is_zero() public {
        uint256 amount = 123;

        vm.expectRevert(bytes("ERC20: approve to zero address")); 
        myToken.approve(address(0), amount);
    }

    //Test: transferFrom happy path

    function test_transferFrom_spends_allowance_moves_balances_emits_events() public {
        address owner = address(this);
        uint256 allowanceAmount = 100;
        uint256 amount = 40;

        myToken.approve(spender, allowanceAmount);
        assertEq(myToken.allowance(owner, spender), allowanceAmount);

        uint256 newAllowance = allowanceAmount - amount;

        vm.expectEmit(true, true, false, true);
        emit Approval(owner, spender, newAllowance);

        vm.expectEmit(true, true, false, true);
        emit Transfer(owner, bob, amount);

        vm.prank(spender);
        bool ok = myToken.transferFrom(owner, bob, amount);

        assertTrue(ok);
        assertEq(myToken.balanceOf(bob), amount);
        assertEq(myToken.allowance(owner, spender), newAllowance);
    }

    //Tests: transferFrom reverts

    function test_transferFrom_reverts_if_allowance_insufficient() public {
        address owner = address(this);
        uint256 allowanceAmount = 10;
        uint256 amount = 40;

        myToken.approve(spender, allowanceAmount);
        assertEq(myToken.allowance(owner, spender), allowanceAmount);
        assertEq(myToken.balanceOf(bob), 0);

        vm.prank(spender);
        vm.expectRevert(bytes("ERC20: insufficient allowance"));
        myToken.transferFrom(owner, bob, amount);

        assertEq(myToken.allowance(owner, spender), allowanceAmount);
        assertEq(myToken.balanceOf(bob), 0);

    }

    function test_transferFrom_reverts_if_owner_balance_insufficient() public {
        uint256 amount = 40;
        uint256 allowanceAmount = 100;

        vm.prank(alice);
        myToken.approve(spender, allowanceAmount);

        assertEq(myToken.allowance(alice, spender), allowanceAmount);
        assertEq(myToken.balanceOf(bob), 0);
        assertEq(myToken.balanceOf(alice), 0);

        vm.prank(spender);
        vm.expectRevert(bytes("ERC20: Insufficient amount for transfer"));
        myToken.transferFrom(alice, bob, amount);

        assertEq(myToken.allowance(alice, spender), allowanceAmount);
        assertEq(myToken.balanceOf(bob), 0);
    }

    //Test: infinite allowance

    function test_transferFrom_does_not_decrease_allowance_if_max_uint() public {
        address owner = address(this);
        uint256 allowanceAmount = type(uint256).max;
        uint256 amount = 40;
        uint256 ownerBalBefore = myToken.balanceOf(owner);

        myToken.approve(spender, allowanceAmount);
        assertEq(myToken.allowance(owner, spender), allowanceAmount);

        vm.expectEmit(true, true, false, true);
        emit Transfer(owner, bob, amount);

        vm.prank(spender);
        bool ok = myToken.transferFrom(owner, bob, amount);

        assertTrue(ok);
        assertEq(myToken.balanceOf(bob), amount);
        assertEq(myToken.allowance(owner, spender), type(uint256).max);
        assertEq(myToken.balanceOf(owner), ownerBalBefore - amount);
    }

}