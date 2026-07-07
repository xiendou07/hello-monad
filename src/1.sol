// SPDX-License-Identifier: MIT
pragma solidity ^0.8.13;

contract HelloWorld {
    string public greeting = "Hello, Web3!";

    function setGreeting(string memory newGreeting) public {
        greeting = newGreeting;
    }
}
