import { spawnSync } from "node:child_process";
import { join } from "node:path";
import { startServer } from "./start-server";
import { login } from "./support/api";
import { testPool } from "./support/db";
import { addDays, todayVn, weekStartOf } from "../src/schedules/week";

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl)
  throw new Error("TEST_DATABASE_URL is required for seed integration tests");
const pool = testPool(testDatabaseUrl);
const seedPath = join(__dirname, "../dist/seed/seed.js");

function runSeed(appEnv = "development") {
  return spawnSync("node", [seedPath], {
    cwd: join(__dirname, ".."),
    env: { ...process.env, DATABASE_URL: testDatabaseUrl, APP_ENV: appEnv },
    encoding: "utf8",
  });
}

async function users() {
  const result = await pool.query<{ phone: string; role: string }>(
    "SELECT phone, role FROM users ORDER BY phone",
  );
  return result.rows;
}

beforeEach(async () => {
  await pool.query("TRUNCATE users, packages, ceremony_templates CASCADE");
});
afterAll(async () => {
  await pool.end();
});

describe("seed with real PostgreSQL", () => {
  it("lets both sample accounts sign in and keeps a changed password on a second run", async () => {
    expect(runSeed().status).toBe(0);
    const server = await startServer();
    try {
      expect(
        (await login(server.url, "0900000001", "123456", "ADMIN_WEB")).status,
      ).toBe(200);
      expect(
        (await login(server.url, "0900000002", "123456", "COURIER_APP")).status,
      ).toBe(200);

      await pool.query(
        "UPDATE users SET password_hash = 'changed' WHERE phone = '0900000002'",
      );
      expect(runSeed().status).toBe(0);
      const kept = await pool.query<{ password_hash: string }>(
        "SELECT password_hash FROM users WHERE phone = '0900000002'",
      );
      expect(kept.rows[0].password_hash).toBe("changed");
    } finally {
      await server.stop();
    }
  });

  it("creates exactly one ADMIN and one COURIER and stays idempotent after three runs", async () => {
    for (let index = 0; index < 3; index++) {
      const run = runSeed();
      expect(run.status).toBe(0);
      expect(await users()).toEqual([
        { phone: "0900000001", role: "ADMIN" },
        { phone: "0900000002", role: "COURIER" },
      ]);
    }
  });

  it("rejects production and leaves existing data unchanged", async () => {
    await pool.query(
      "INSERT INTO users (full_name, phone, role) VALUES ($1, $2, $3)",
      ["Người Kiểm Tra", "0900000099", "ADMIN"],
    );
    const before = await users();
    const run = runSeed("production");
    expect(run.status).not.toBe(0);
    expect(run.stderr + run.stdout).toMatch(/production/i);
    expect(await users()).toEqual(before);
  });

  it("creates the sample packages and templates once and keeps edited prices", async () => {
    expect(runSeed().status).toBe(0);
    const packages = await pool.query<{ name: string; price_vnd: number }>(
      "SELECT name, price_vnd FROM packages ORDER BY sort_order",
    );
    expect(packages.rows).toEqual([
      { name: "Gói 1", price_vnd: 999000 },
      { name: "Gói 2", price_vnd: 1990000 },
      { name: "Gói Mụ cao cấp", price_vnd: 2450000 },
      { name: "Gói Đầy tháng cao cấp", price_vnd: 3290000 },
      { name: "Gói Thần tài", price_vnd: 1490000 },
      { name: "Gói Nhà mới", price_vnd: 2890000 },
      { name: "Gói Xe", price_vnd: 790000 },
    ]);
    const templates = await pool.query<{ name: string }>(
      "SELECT name FROM ceremony_templates ORDER BY name",
    );
    expect(templates.rows.map((row) => row.name)).toEqual(
      expect.arrayContaining([
        "Đầy tháng bé gái",
        "Thôi nôi bé trai",
        "Cúng mụ bé gái",
        "Thần tài thổ địa",
        "Nhà mới",
        "Cúng xe mới",
      ]),
    );
    expect(templates.rows.length).toBe(9);
    // Hàng chuẩn nằm ở gói (specs/013 R1): mỗi gói mẫu có ít nhất 3 món.
    const packageItems = await pool.query<{ items: number }>(
      "SELECT count(i.id)::int AS items FROM packages p LEFT JOIN package_items i ON i.package_id = p.id GROUP BY p.id",
    );
    expect(packageItems.rows.every((row) => row.items >= 3)).toBe(true);

    await pool.query(
      "UPDATE packages SET price_vnd = 1000000 WHERE name = 'Gói 1'",
    );
    expect(runSeed().status).toBe(0);
    const again = await pool.query<{ count: number; price: number }>(
      "SELECT (SELECT count(*)::int FROM packages) AS count, " +
        "(SELECT price_vnd FROM packages WHERE name = 'Gói 1') AS price",
    );
    expect(again.rows[0]).toEqual({ count: 7, price: 1000000 });
    expect(
      (await pool.query("SELECT count(*)::int AS n FROM ceremony_templates"))
        .rows[0].n,
    ).toBe(9);
  });

  it("gives the sample courier a schedule for this week only and never overwrites it", async () => {
    const thisWeek = weekStartOf(todayVn(new Date()));
    const days = () =>
      pool.query<{
        day: string;
        morning: boolean;
        afternoon: boolean;
        note: string;
      }>(
        `SELECT d.day::text AS day, d.morning, d.afternoon, d.note FROM work_days d
           JOIN users u ON u.id = d.user_id WHERE u.phone = '0900000002' ORDER BY d.day`,
      );
    const weeks = () =>
      pool.query<{ week: string }>(
        `SELECT w.week_start::text AS week FROM work_weeks w JOIN users u ON u.id = w.user_id
           WHERE u.phone = '0900000002' ORDER BY w.week_start`,
      );
    expect(runSeed().status).toBe(0);
    expect((await weeks()).rows).toEqual([{ week: thisWeek }]);
    const seeded = (await days()).rows;
    expect(seeded).toHaveLength(6);
    expect(seeded.every((row) => row.morning && row.afternoon)).toBe(true);
    expect(seeded.map((row) => row.day)).not.toContain(addDays(thisWeek, 6));

    await pool.query(
      `UPDATE work_days SET afternoon = false WHERE day = $1::date`,
      [thisWeek],
    );
    expect(runSeed().status).toBe(0);
    expect((await weeks()).rows).toEqual([{ week: thisWeek }]);
    expect((await days()).rows[0]).toMatchObject({
      day: thisWeek,
      morning: true,
      afternoon: false,
    });
  });
});
