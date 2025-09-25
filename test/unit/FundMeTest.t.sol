// SPDX-License-Identifier

pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";

contract FundMeTest is Test {
    FundMe fundMe;

    address USER = makeAddr("user");
    uint256 constant SEND_VALUE = 0.1 ether;
    uint256 constant STARTING_BALANCE = 10 ether;
    uint256 constant GAS_PRICE = 1;

    function setUp() external {
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();
        vm.deal(USER, STARTING_BALANCE);
    }

    function testMinimumDollarIsFive() public view {
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public view {
        console.log("msg.sender: ", msg.sender);
        console.log("i_owner: ", fundMe.getOwner());
        assertEq(fundMe.getOwner(), msg.sender);
    }

    function testPriceFeedVersionIsAccurate() public view {
        uint256 version = fundMe.getVersion();
        console.log("version: ", version);
        if (block.chainid == 1) {
            assertEq(version, 6);
        } else {
            assertEq(version, 4);
        }
    }

    function testFundFailsWithoutEnoughETH() public {
        vm.expectRevert(); // the next line should revert!
        // assert(This tx fails/reverts)
        fundMe.fund();
    }

    function testFundUpdatesFundedDataStructure() public {
        vm.prank(USER); // The next transaction will be send by user

        fundMe.fund{value: SEND_VALUE}();
        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);
        assertEq(amountFunded, SEND_VALUE);
    }

    function testAddFunderToArrayOfFunders() public funded {
        address funder = fundMe.getFunder(0);
        assertEq(USER, funder);
    }

    modifier funded() {
        vm.prank(USER);
        fundMe.fund{value: SEND_VALUE}();
        _;
    }

    function testOnlyOwnerCanWithdraw() public funded {
        // Expect revertion when another user perfoms withdraw
        vm.prank(USER);
        vm.expectRevert();
        fundMe.withdraw();
    }

    function testWithdrawWithASingleFunder() public funded {
        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // ACT
        uint256 gasStart = gasleft();
        vm.txGasPrice(GAS_PRICE);
        vm.prank(fundMe.getOwner());
        fundMe.withdraw();
        uint256 gasEnd = gasleft();

        uint256 gasused = (gasStart - gasEnd) * tx.gasprice;
        console.log(gasused);

        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(
            startingFundMeBalance + startingOwnerBalance,
            endingOwnerBalance
        );
    }

    // function testWithdawFromMultipleFunders() public {
    //     // Arrange
    //     // Funder #1
    //     address funderOne = makeAddr("annet");
    //     address funderTwo = makeAddr("paul");

    //     // -- fund addreses
    //     vm.deal(funderOne, STARTING_BALANCE);
    //     vm.deal(funderTwo, STARTING_BALANCE);

    //     console.log(address(funderOne).balance);
    //     console.log(address(funderTwo).balance);

    //     // uint256 startingFundMeBalance = address(fundMe).balance;

    //     // Act
    //     vm.prank(funderOne);
    //     fundMe.fund{value: SEND_VALUE}();

    //     vm.prank(funderTwo);
    //     fundMe.fund{value: SEND_VALUE}();

    //     // -- withdraw
    //     vm.prank(fundMe.getOwner());
    //     console.log("Starting fundMe Balance", address(fundMe).balance);
    //     fundMe.withdraw();

    //     // Assert
    //     // -- assert ending balance == 0  after withdraw
    //     uint256 endingOwnerBalance = fundMe.getOwner().balance;
    //     uint256 endingFundMeBalance = address(fundMe).balance;

    //     console.log("Ending owner balance: ", endingOwnerBalance);

    //     assertEq(funderOne.balance, STARTING_BALANCE - SEND_VALUE);
    //     assertEq(funderTwo.balance, STARTING_BALANCE - SEND_VALUE);
    //     assertEq(endingFundMeBalance, 0);

    // }

    function testWithdrawFromMultipleFundersCheaper() public {
        uint256 numberOfFunders = 10;
        uint256 startingFunderIndex = 1;

        for (uint256 i = startingFunderIndex; i < numberOfFunders; i++) {
            address funder = vm.addr(i);
            hoax(funder, SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();

        // Assert
        assert(address(fundMe).balance == 0);
        assert(
            startingFundMeBalance + startingOwnerBalance ==
                fundMe.getOwner().balance
        );
    }

    function testWithdrawFromMultipleFunders() public {
        uint256 numberOfFunders = 10;
        uint256 startingFunderIndex = 1;

        for (uint256 i = startingFunderIndex; i < numberOfFunders; i++) {
            address funder = vm.addr(i);
            hoax(funder, SEND_VALUE);
            fundMe.fund{value: SEND_VALUE}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        vm.startPrank(fundMe.getOwner());
        fundMe.cheaperWithdraw();
        vm.stopPrank();

        // Assert
        assert(address(fundMe).balance == 0);
        assert(
            startingFundMeBalance + startingOwnerBalance ==
                fundMe.getOwner().balance
        );
    }
}
