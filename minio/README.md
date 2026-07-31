# minio/

No custom config needed — MinIO runs from the stock `minio/minio` image
(see the `minio` service in the root `docker-compose.yml`). This folder
exists only to keep the project layout explicit; the `lakehouse` bucket is
created automatically by the one-shot `minio-init` service using the MinIO
`mc` client.
