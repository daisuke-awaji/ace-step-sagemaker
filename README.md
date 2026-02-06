# ACE-Step 1.5 on SageMaker - 最小構成

## 概要

SageMaker で ACE-Step 1.5 を最小構成で試す手順です。

## 前提条件

- AWS CLI 設定済み
- Docker インストール済み
- GPU インスタンスへのクォータ（ml.g5.xlarge）

## クイックスタート（約30分）

### Step 1: モデルのダウンロードとS3アップロード（15分）

```bash
# 作業ディレクトリ
cd ace-step-sagemaker-minimal

# モデルダウンロード用スクリプト実行
./scripts/download_and_upload_model.sh
```

### Step 2: コンテナのビルドとECRプッシュ（10分）

```bash
./scripts/build_and_push.sh
```

### Step 3: SageMaker エンドポイント作成（5分）

```bash
./scripts/create_endpoint.sh
```

### Step 4: テスト

```bash
python scripts/test_endpoint.py
```

## ファイル構成

```
ace-step-sagemaker-minimal/
├── Dockerfile              # 推論コンテナ
├── code/
│   └── inference.py        # SageMaker推論スクリプト
├── scripts/
│   ├── download_and_upload_model.sh
│   ├── build_and_push.sh
│   ├── create_endpoint.sh
│   ├── delete_endpoint.sh
│   └── test_endpoint.py
└── README.md
```

## コスト概算

| 項目 | コスト |
|------|--------|
| ml.g5.xlarge | $1.41/時間 |
| S3 (モデル約10GB) | ~$0.23/月 |
| ECR (イメージ約5GB) | ~$0.50/月 |

**注意**: エンドポイント停止を忘れないでください！

```bash
./scripts/delete_endpoint.sh
```
