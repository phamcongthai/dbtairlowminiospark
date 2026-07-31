# dbt Lakehouse Lab (MinIO + Spark + dbt + Airflow)

Project học tập cá nhân để hiểu cách vận hành một lakehouse hiện đại:
**MinIO (S3-compatible storage) → Apache Spark (compute + Thrift/JDBC SQL
endpoint) → dbt (transform qua SQL) → Airflow (orchestration)**.

Chưa cấu hình Oracle ở bước này — xem phần "Bước tiếp theo: Oracle" cuối
file.

## Kiến trúc & version

| Thành phần | Version | Ghi chú |
|---|---|---|
| MinIO | `minio/minio:latest` | S3 API cổng 9000, Console cổng 9001 |
| Apache Spark | **3.5.9** (build chính thức Apache, hadoop3, KHÔNG dùng Bitnami) | build từ `spark/Dockerfile`, tải tarball gốc từ `dlcdn.apache.org` |
| Hadoop (bundled trong Spark) | 3.3.4 | quyết định version `hadoop-aws` phải khớp |
| hadoop-aws / aws-java-sdk-bundle | 3.3.4 / 1.12.262 | cặp version tương thích chính thức, cho phép Spark đọc/ghi MinIO qua S3A |
| Spark Thrift Server | port 10000 | chạy foreground trong container `spark-thrift`, dùng chung binary Spark |
| dbt-core / dbt-spark | 1.9.x, extra `[PyHive]` | method `thrift`, container riêng (`dbt/Dockerfile`, python:3.11-slim) |
| Apache Airflow | 3.3.0, `LocalExecutor` | không dùng Redis/Celery; metadata DB là Postgres riêng cho Airflow |
| Python (dbt & Airflow) | 3.11 | tương thích tốt nhất với dbt 1.9 và Airflow 3.3 |

### Cấu trúc thư mục

```
dbtsparkminio/
├── docker-compose.yml
├── .env                      # toàn bộ credentials/version — SỬA Ở ĐÂY nếu cần
├── spark/
│   ├── Dockerfile            # build từ Apache Spark chính thức
│   ├── entrypoint.sh          # master | worker | thrift
│   ├── conf/                  # spark-defaults.conf, hive-site.xml, log4j2.properties
│   └── jars/                  # nơi bỏ ojdbc8.jar (Oracle) sau này
├── minio/
├── dbt/
│   ├── Dockerfile
│   ├── profiles.yml           # adapter spark, method thrift
│   └── my_dbt_project/
├── airflow/
│   ├── Dockerfile             # apache/airflow:3.3.0-python3.11 + dbt
│   └── dags/dbt_run_dag.py    # DAG mẫu: dbt debug -> dbt run
└── README.md
```

## Khởi động

Từ thư mục `D:\dbtsparkminio`:

```powershell
docker compose build
docker compose up -d
```

Lần đầu build sẽ khá lâu (Spark image phải tải tarball ~400MB + 2 jar S3A).

## Kiểm tra tuần tự từng service

### 1. MinIO

- Console UI: http://localhost:9001 — đăng nhập bằng `MINIO_ROOT_USER` /
  `MINIO_ROOT_PASSWORD` trong `.env` (mặc định `minioadmin` /
  `minioadmin123`).
- Xác nhận bucket `lakehouse` đã được tạo (service `minio-init` tạo tự động
  khi `docker compose up`, có thể xem log: `docker compose logs minio-init`).
- Health check nhanh: `curl http://localhost:9000/minio/health/live` → phải
  trả về 200.

### 2. Spark (Master + Worker)

- Spark Master UI: http://localhost:8080 — phải thấy 1 worker "ALIVE" trong
  danh sách Workers.
- Spark Worker UI: http://localhost:8081
- Kiểm tra log nếu worker không kết nối được master:
  `docker compose logs spark-worker`

### 3. Spark Thrift Server (JDBC endpoint, port 10000)

- Xác nhận đang lắng nghe: `docker compose logs spark-thrift` — tìm dòng
  `Starting ThriftBinaryCLIService` / `Started`.
- Test bằng `beeline` (có sẵn trong image Spark, không cần cài thêm gì):

  ```powershell
  docker compose exec spark-thrift beeline -u jdbc:hive2://localhost:10000
  ```

  Trong beeline, thử:

  ```sql
  SHOW DATABASES;
  SELECT 1;
  ```

  Nếu kết nối được và trả về kết quả, Thrift Server hoạt động đúng.

### 4. dbt

```powershell
docker compose exec dbt dbt debug
```

Kỳ vọng: tất cả các mục check (`profiles.yml`, `dbt_project.yml`, kết nối)
đều `[OK]`. Nếu lỗi kết nối, kiểm tra lại bước 3 (Thrift Server phải chạy
trước).

Chạy model mẫu:

```powershell
docker compose exec dbt dbt run
```

Model `models/example/test_connection.sql` chỉ là `SELECT 1 as test_col` —
`dbt run` thành công nghĩa là toàn bộ chuỗi dbt → Thrift Server → Spark hoạt
động end-to-end.

### 5. Airflow

Airflow 3 mặc định dùng **Simple Auth Manager** (chỉ dành cho dev/test),
KHÔNG phải Flask-AppBuilder như Airflow 2 — nên không có lệnh
`airflow users create`. User `admin` (role admin) được đăng ký qua
`AIRFLOW__CORE__SIMPLE_AUTH_MANAGER_USERS` trong `docker-compose.yml`,
nhưng **mật khẩu được sinh tự động** ở lần khởi động đầu tiên. Lấy mật khẩu
bằng:

```powershell
docker compose exec airflow-apiserver cat /opt/airflow/simple_auth_manager_passwords.json.generated
```

- Airflow UI: http://localhost:8082 (đã đổi sang 8082 vì Spark Master UI
  chiếm 8080) — đăng nhập username `admin` + password lấy từ lệnh trên.
- Vào DAG `dbt_run_example`, **bật toggle DAG ở đầu hàng (nó mặc định ở
  trạng thái paused)** rồi trigger thủ công (nút ▶) để chạy task
  `dbt_debug` → `dbt_run` thông qua `BashOperator`. Trigger một DAG đang
  paused vẫn tạo ra DAG run nhưng scheduler sẽ không thực thi task nào cho
  tới khi bạn bật DAG lên.
- Nếu task fail, xem log trực tiếp trong Airflow UI (Grid view → click task
  → Logs) — thường là do Thrift Server hoặc Postgres của Airflow chưa sẵn
  sàng, chờ thêm rồi retry.

## Dừng / dọn dẹp

```powershell
docker compose down          # dừng, giữ lại volume (data MinIO, Postgres, metastore)
docker compose down -v       # dừng + xoá toàn bộ volume (reset sạch)
```

## Vì sao chọn các cấu hình này

- **Spark 3.5.9 thay vì Spark 4.x**: dbt-spark/PyHive tại thời điểm viết
  project này chưa được xác minh ổn định với Spark 4 (thay đổi lớn về
  Scala 2.13, một số API). 3.5.x là dòng ổn định lâu nhất và được test kỹ
  với Hive Thrift Server.
- **method: thrift (không dùng http/session)**: bạn yêu cầu rõ; `thrift`
  cũng là cách gần nhất với việc dùng HiveServer2/beeline thật, giúp hiểu
  bản chất giao thức JDBC hơn so với `http` (dùng Livy) hay `session`
  (chạy embedded, không qua network).
- **Không dùng Bitnami image**: theo yêu cầu — build trực tiếp từ tarball
  Apache Spark chính thức để thấy rõ cấu hình gốc (`spark-defaults.conf`,
  `hive-site.xml`) không bị Bitnami override hay ẩn đi.
- **Airflow LocalExecutor + Postgres riêng (không Redis/Celery)**: theo
  yêu cầu — LocalExecutor chạy task song song trên 1 máy, không cần queue
  phân tán. Postgres là bắt buộc (SQLite không hỗ trợ LocalExecutor vì
  không xử lý tốt nhiều kết nối đồng thời).
- **EnvironmentVariableCredentialsProvider cho S3A**: để credentials MinIO
  chỉ tồn tại ở một nơi (`.env`) thay vì hardcode trong
  `spark-defaults.conf`.

## Bước tiếp theo: Oracle (chưa làm ở bước này)

Khi khung này chạy ổn định, để kết nối Spark tới Oracle training instance:

1. Tự tải Oracle JDBC driver (`ojdbc8.jar` hoặc `ojdbc11.jar`, tuỳ Oracle
   version) từ trang chính thức Oracle (cần Oracle account, có license
   riêng, không thể auto-download):
   https://www.oracle.com/database/technologies/appdev/jdbc-downloads.html
2. Đặt file `.jar` vào `spark/jars/` — file này được mount tự động vào mọi
   container Spark (`master`, `worker`, `thrift`) và copy vào
   `$SPARK_HOME/jars` mỗi khi container khởi động (xem `spark/entrypoint.sh`).
3. Chạy lại `docker compose up -d spark-master spark-worker spark-thrift`
   để container pick up jar mới.
4. Từ đó có thể dùng `spark.read.format("jdbc").option("driver",
   "oracle.jdbc.OracleDriver")...` hoặc khai báo Oracle connection trong
   dbt (cần thêm adapter riêng, ví dụ qua Spark JDBC data source, không
   phải qua dbt-spark trực tiếp).
#   d b t a i r l o w m i n i o s p a r k  
 