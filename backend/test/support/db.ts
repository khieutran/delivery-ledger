import { Pool } from 'pg';

/** Kết nối mở lúc container test vừa dựng có thể treo mãi; giới hạn để test báo lỗi thay vì đứng im. */
const CONNECT_TIMEOUT_MS = 10_000;

/** Kết nối tới DB test. `pg` chỉ nhận thời gian chờ truyền ở đây, không đọc từ chuỗi kết nối. */
export function testPool(connectionString = process.env.TEST_DATABASE_URL): Pool {
  return new Pool({ connectionString, connectionTimeoutMillis: CONNECT_TIMEOUT_MS });
}
