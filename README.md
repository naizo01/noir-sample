# Noir Sample Project

## インストール手順

### 1. Nargo のインストール

```bash
curl -L https://raw.githubusercontent.com/noir-lang/noirup/refs/heads/main/install | bash
```

```bash
noirup
```

**パスが通っていない場合：**

```bash
# シェルの設定ファイルに追加（例: ~/.zshrc または ~/.bashrc）
export PATH="$HOME/.noirup/bin:$PATH"

# 設定を再読み込み
source ~/.zshrc  # または source ~/.bashrc
```

**インストール確認：**

```bash
nargo --version
```

### 2. Barretenberg (bb) のインストール

```bash
curl -L https://raw.githubusercontent.com/AztecProtocol/aztec-packages/refs/heads/next/barretenberg/bbup/install | bash
```

```bash
bbup
```

**パスが通っていない場合：**

`bb` コマンドは `~/.bb/bb` にインストールされますが、PATH に追加する必要があります。

```bash
# シェルの設定ファイルに追加（例: ~/.zshrc または ~/.bashrc）
echo 'export PATH="$HOME/.bb:$PATH"' >> ~/.zshrc

# 設定を再読み込み
source ~/.zshrc  # または source ~/.bashrc
```

**インストール確認：**

```bash
bb --version
```

### 1. 新しいプロジェクトを作成

```bash
nargo new hello_world
cd hello_world
```

### 2. 回路の説明

`hello_world/src/main.nr` には以下の回路が定義されています：

```rust
fn main(age: u8, min_age: pub u8) {
    assert(age >= min_age);
}
```

- `age`: 秘密の入力（証明者は年齢を明かさずに証明できる）
- `min_age`: 公開入力（検証者は最小年齢を知ることができる）

この回路により、証明者は自分の年齢が最小年齢以上であることを、実際の年齢を明かすことなく証明できます。

### 3. 回路をチェック

```bash
nargo check --overwrite
```

### 4. Prover.toml に入力値を設定

`hello_world/Prover.toml` に以下を設定：

```toml
age = "25"
min_age = "18"
```

### 5. コンパイルと実行

```bash
nargo execute
```

## 証明の生成と検証

### 証明を生成

```bash
# 通常の証明（Solidity Verifier を使用しない場合）
bb prove -b ./target/hello_world.json -w ./target/hello_world.gz --write_vk -o ./target
```

**重要**: Solidity Verifier を使用する場合は、`--oracle_hash keccak` フラグが必要です。

### 証明を検証

```bash
bb verify -p ./target/proof -k ./target/vk
```

## Solidity Verifier の生成

### 検証鍵を生成

```bash
bb write_vk -b ./target/hello_world.json -o ./target --oracle_hash keccak
```

### Verifier コントラクトを生成

```bash
bb write_solidity_verifier -k ./target/vk -o ./Verifier.sol
cd ..
```

生成されたファイル：
- `hello_world/Verifier.sol` - Solidity Verifier コントラクト

## Foundry でのテスト

### 1. Foundry プロジェクトのセットアップ

```bash
# Foundry プロジェクトを作成
mkdir onchain-verification
cd onchain-verification
forge init --force

# Verifier.sol をコピー
cp ../hello_world/Verifier.sol src/
```

### 2. 証明の生成（Verifier で検証するため）

**重要**: Verifier を生成する際に `--oracle_hash keccak` を使用した場合、証明を生成する際にも同じフラグが必要です。

```bash
cd ../hello_world

# 証明を生成（--oracle_hash keccak が必要）
bb prove -b ./target/hello_world.json -w ./target/hello_world.gz -o ./target --oracle_hash keccak

cd ../onchain-verification/
```

これにより以下が生成されます：
- `hello_world/target/proof` - 証明データ（バイナリ形式、約16KB）
- `hello_world/target/public_inputs` - 公開入力（バイナリ形式、32バイト × 公開入力数）

**エラーが発生する場合**: `ProofLengthWrongWithLogN` エラーが出る場合は、証明生成時に `--oracle_hash keccak` フラグが欠けている可能性があります。

### 3. テストファイルの作成

`onchain-verification/test/Verifier.t.sol` を作成：

```solidity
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
```

### 4. foundry.toml の設定

`onchain-verification/foundry.toml` にファイルシステムアクセス許可を追加：

```toml
[profile.default]
src = "src"
out = "out"
libs = ["lib"]

# ファイルシステムアクセス許可（親ディレクトリのproofファイルにアクセスするため）
fs_permissions = [
    { access = "read", path = "../hello_world/target" }
]
```

### 5. テストの実行

```bash
forge test
```

**エラーが発生する場合**:
- `vm.readFileBinary: the path is not allowed` → `foundry.toml` の `fs_permissions` を確認
- `ProofLengthWrongWithLogN` → 証明生成時に `--oracle_hash keccak` フラグを使用しているか確認
