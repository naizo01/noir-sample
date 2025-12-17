# Onchain Verification

Noir回路で生成されたSolidity VerifierをテストするFoundryプロジェクトです。

## 構成

- `src/Verifier.sol` - Noir回路から生成されたVerifierコントラクト
- `test/Verifier.t.sol` - Verifierの証明検証テスト

## テストの実行

```bash
forge test
```

## ビルド

```bash
forge build
```
