# AWSサーバーレスサービスを活用したデータパイプライン

AWSサーバーレスサービスを活用し、製造現場の生データ（CSV/JSON）を分析可能な状態へ自動加工・可視化するデータパイプラインのサンプル実装です。

メダリオンアーキテクチャを採用し、データの加工度合いに応じて3つの層（Bronze / Silver / Gold）で管理。テーブルフォーマットにApache Icebergを採用することで、S3上のデータに対してトランザクション特性を持たせ、効率的なUPSERTを実現しています。

![System Architecture](images/medallion_architecture.png)

## このアーキテクチャのメリット

- **データのサイロ化解消**​: CSV（機器データ）やJSON（製品マスタ）に分散していた製造データを一元管理できる。
- **運用の完全自動化**​: EventBridgeとStep Functionsにより、データの取り込みから集計、可視化までを人手を介さず実行できる。
- **分析クエリの高速化**​: スタースキーマによるデータマート構築により、QuickSightからの検索パフォーマンスが向上する。

## 実装のポイント

データ基盤特有の課題に対して、以下のアプローチで解決を図っています。

### 1. 冪等性の担保

LambdaによるSilver層へのデータ書き込み時、`awswrangler` の `overwrite_partitions` モードを使用しています。
バッチ処理が再実行された場合でも、対象パーティション（バッチID）を自動で洗い替えすることで、データの重複登録を完全に防ぐ設計にしています。

### 2. Apache Icebergによる効率的なUPSERT

S3上のデータレイクでありながら、Athena上で `MERGE INTO` 構文を使用し、製品マスタやロット情報の変更分のみを効率的に更新（UPSERT）しています。これにより、全件洗い替えのコストと時間を削減しています。

### 3. パフォーマンス維持の自動化

ストリーミングや小バッチ処理で発生しやすいIceberg特有の「スモールファイル問題」を防ぐため、Step Functionsで日次のメンテナンスバッチを実装しています。

- `OPTIMIZE ... REWRITE DATA`: 小さなファイルを結合し、読み取り速度を向上。
- `VACUUM`: 不要になった古いスナップショットを物理削除し、ストレージ容量を節約。

## アーキテクチャと使用技術

| 層 / 役割         | 処理内容                                       | 使用技術                                     |
| :---------------- | :--------------------------------------------- | :------------------------------------------- |
| **Bronze**        | 生データの保管（CSV / JSON）                   | Amazon S3                                    |
| **Silver**        | クレンジング・正規化・異常値フラグ付与         | AWS Lambda (Python 3.12, AWS SDK for pandas) |
| **Gold**          | ビジネスロジックに基づく集計・スタースキーマ化 | Amazon Athena, Apache Iceberg                |
| **Orchestration** | 処理フローの制御・エラーハンドリング           | AWS Step Functions, Amazon EventBridge       |
| **Visualization** | ダッシュボードによる可視化                     | Amazon QuickSight                            |

## ディレクトリ構成

本リポジトリは、データパイプラインのコード資産（Lambdaロジック、SQL、Step Functions定義）を管理するためのものです。

```text
.
├── README.md                    # プロジェクト概要・セットアップ手順
├── .gitignore                   # Git管理外ファイルの指定
│
├── images/                        # ドキュメント類
│   └── medallion_architecture.png         # システム構成図
│
├── data/                        # サンプルデータ・マスタデータ
│   ├── master/
│   │   └── product_spec.json    # 製品マスタ（S3配置用）
│   └── sample_data/
│       └── historical_data.csv  # テスト用生データ（CSV）
│
├── src/                         # アプリケーションロジック
│   ├── ingestion/
│   │   └── upload_to_s3.py      # S3へのデータアップロードスクリプト
│   └── bronze_to_silver/
│       └── lambda_function.py   # データ前処理用Lambda関数
│
├── sql/                         # Athena/Iceberg用SQLクエリ
│   ├── ddl/
│   │   ├── create_database.sql # データベース作成
│   │   └── create_tables.sql   # テーブル作成（Bronze/Silver/Gold）
│   └── dml/
│       ├── merge_dim_product.sql  # 製品マスタのUPSERT
│       ├── merge_dim_lot.sql      # ロットマスタのUPSERT
│       ├── reload_fact_production_detail_by_batch.sql   # 詳細データの重複排除と追加
│       ├── refresh_fact_production_hourly.sql  # ダッシュボード用集計データの更新
│       └── optimize_maintenance.sql  # Icebergテーブルの最適化・保守
│
└── workflows/                   # Step Functions 定義ファイル (ASL)
    ├── main_pipeline.asl.json     # メインのデータ処理パイプライン
    └── maintenance_pipeline.asl.json # 日次メンテナンスパイプライン
```

## 今後の展望

以下のような点を改善していければと考えています。

- **データ品質チェックの強化**: Silver層への保存前に、レコード数・NULL件数・値域チェックを行い、異常があればパイプラインを停止してデータ汚染を防ぐ仕組みを追加する。
- **運用監視とアラート通知**: Step Functionsの実行失敗時やデータ異常検知時に、Amazon SNS経由でSlackやメールへ即時通知する仕組みを構築する。
- **ストレージコストの最適化**: S3ライフサイクルポリシーを設定し、一定期間経過したBronze層の生データをS3 Glacierへ自動移行する運用を追加する。
- **IaC化とCI/CDの導入**: AWS CDKやTerraform を用いてインフラ構築をコード化し、GitHub Actionsによる自動デプロイパイプラインを構築して再現性を高める。
