// Chờ DB test nhận kết nối thật qua cổng của máy, không chỉ dựa vào container báo khỏe.
// Dùng: node test/wait-for-db.mjs <url>  (tối đa 60 giây)
import pg from 'pg';

const { Client } = pg;

const url = process.argv[2];
const deadline = Date.now() + 60_000;

async function tryOnce() {
  const client = new Client({ connectionString: url, connectionTimeoutMillis: 3000 });
  try {
    await client.connect();
    await client.query('SELECT 1');
    return true;
  } catch {
    return false;
  } finally {
    await client.end().catch(() => {});
  }
}

(async () => {
  while (Date.now() < deadline) {
    if (await tryOnce()) process.exit(0);
    await new Promise((resolve) => setTimeout(resolve, 1000));
  }
  console.error('DB test không nhận kết nối sau 60 giây.');
  process.exit(1);
})();
