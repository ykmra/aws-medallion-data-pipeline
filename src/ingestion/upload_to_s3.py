import os
import datetime
import boto3
from botocore.exceptions import ClientError

# ==========================================
# 設定項目
# ==========================================
AWS_REGION = "ap-northeast-1"
S3_BUCKET_NAME = "YOUR-BUCKET-NAME"
S3_PREFIX = "bronze/csv/"
# 読み取る対象のデータのディレクトリ
CSV_FOLDER_PATH = r"/Users/user/sample-data/data_for_datalake"

def upload_to_s3(file_path, bucket, object_name):
    """S3にファイルをアップロードする"""
    # S3クライアントの初期化
    s3_client = boto3.client('s3', region_name=AWS_REGION)
    
    try:
        print(f"[{datetime.datetime.now()}] アップロードを開始します: {file_path}")
        s3_client.upload_file(file_path, bucket, object_name)
        print(f"[{datetime.datetime.now()}] アップロード成功: s3://{bucket}/{object_name}")
    except ClientError as e:
        print(f"[{datetime.datetime.now()}] S3へのアップロードに失敗しました: {e}")
    except Exception as e:
        print(f"[{datetime.datetime.now()}] 予期せぬエラーが発生しました: {e}")

def main():
    # 毎日0:00に実行されるため、「前日」の日付を取得する
    yesterday = datetime.datetime.now() - datetime.timedelta(days=1)
    yesterday_str = yesterday.strftime('%Y%m%d')
    
    file_name = f"historical_data{yesterday_str}.csv"
    file_path = os.path.join(CSV_FOLDER_PATH, file_name)
    
    # S3の保存先パス
    s3_object_name = f"{S3_PREFIX}{file_name}"
    
    # ファイルが存在するか確認してからアップロード
    if os.path.exists(file_path):
        upload_to_s3(file_path, S3_BUCKET_NAME, s3_object_name)
    else:
        print(f"[{datetime.datetime.now()}] エラー: 対象のファイルが見つかりません ({file_path})")

if __name__ == "__main__":
    main()