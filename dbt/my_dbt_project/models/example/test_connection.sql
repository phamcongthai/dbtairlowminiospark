-- Sanity-check model: if `dbt run` succeeds, dbt -> Spark Thrift Server -> Spark
-- cluster -> (eventually) MinIO is wired correctly end to end.
select 1 as test_col
