// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test, console} from "forge-std/Test.sol";
import {HonkVerifier} from "../src/Verifier.sol";

contract VerifierTest is Test {
    HonkVerifier verifier;

    function setUp() public {
        verifier = new HonkVerifier();
    }

    function testVerifyProof() public {
        // proof と public_inputs を読み込む
        bytes memory proof = vm.readFileBinary("../hello_world/target/proof");
        bytes memory publicInputs = vm.readFileBinary("../hello_world/target/public_inputs");
        
        // public_inputs を bytes32[] に変換
        bytes32[] memory inputs = new bytes32[](publicInputs.length / 32);
        for (uint i = 0; i < inputs.length; i++) {
            bytes32 input;
            assembly {
                input := mload(add(add(publicInputs, 0x20), mul(i, 0x20)))
            }
            inputs[i] = input;
        }
        
        // 証明を検証
        bool verified = verifier.verify(proof, inputs);
        assertTrue(verified, "Proof verification failed");
    }
}