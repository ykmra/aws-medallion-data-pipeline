States.Format(
  'DELETE FROM sample_data_db.fact_production_detail
   WHERE ingest_batch_id = \'{}\'' ,
  $.LambdaResult.Payload.ingest_batch_id
),

States.Format(
  'INSERT INTO sample_data_db.fact_production_detail
   SELECT
       record_id,
       ingest_batch_id,
       timestamp,
       machine_id,
       product_id,
       lot_name,
       md_length,
       td_position,
       td_zone,
       thickness,
       is_out_of_spec,
       pump_speed,
       Defect_Count
   FROM sample_data_db.silver_production
   WHERE ingest_batch_id = \'{}\'' ,
  $.LambdaResult.Payload.ingest_batch_id
)
