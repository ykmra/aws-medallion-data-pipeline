import awswrangler as wr
import pandas as pd
import hashlib
from datetime import datetime
import json
import boto3

def lambda_handler(event, context):
    bucket = 'YOUR-BUCKET-NAME' # ★バケット名を変更してください
    ingest_batch_id = datetime.now().strftime('%Y%m%d_%H00')
    
    # 1. JSONマスタの読み込み
    s3_client = boto3.client('s3')
    response = s3_client.get_object(Bucket=bucket, Key='bronze/master/product_spec.json')
    master_data = json.loads(response['Body'].read().decode('utf-8'))
    
    master_df = pd.DataFrame.from_dict(master_data, orient='index').reset_index()
    master_df.rename(columns={
        'index': 'product_id', 'spec_min': 'master_spec_min',
        'spec_max': 'master_spec_max', 'target_thickness': 'master_target_thickness'
    }, inplace=True)
    
    # 2. CSVの読み込み
    df_csv = wr.s3.read_csv(path=f's3://{bucket}/bronze/csv/', dataset=True)
    
    # 3. 結合と派生列の追加
    df = pd.merge(df_csv, master_df, on='product_id', how='left')
    df['ingest_batch_id'] = ingest_batch_id
    
    # record_idの生成
    df['record_id'] = df.apply(lambda row: hashlib.sha256(f"{row['machine_id']}_{row['timestamp']}_{row['td_position']}".encode()).hexdigest(), axis=1)
    
    # td_zoneの判定
    df['td_zone'] = df['td_position'].apply(lambda x: 'Left' if x < 100 else ('Center' if x <= 200 else 'Right'))
    
    # is_out_of_specの判定
    df['is_out_of_spec'] = (df['thickness'] < df['master_spec_min']) | (df['thickness'] > df['master_spec_max'])
    
     # フィルタリング
    df = df[
        (df['line_speed'] == df['base_line_speed']) &
        (df['pump_speed'] >= df['base_pump_speed'] * 0.995) &
        (df['pump_speed'] <= df['base_pump_speed'] * 1.005) &
        (df['td_position'] >= 50) &
        (df['td_position'] <= 550)
    ]

    # timestamp型への変換
    df['timestamp'] = pd.to_datetime(df['timestamp'])
    
    # 4. Silver層へParquet保存
    wr.s3.to_parquet(
        df=df,
        path=f's3://{bucket}/silver/production_data/',
        dataset=True,
        mode="overwrite_partitions",
        partition_cols=["ingest_batch_id"],
        database="sample_data_db",
        table="silver_production"
    )
    
    return {'statusCode': 200, 'ingest_batch_id': ingest_batch_id}