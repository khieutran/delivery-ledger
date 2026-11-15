import type { PoolClient } from "pg";
import { testPool } from "./support/db";

// Lược đồ Phase 8 (specs/014-work-schedule/data-model.md).
const testDatabaseUrl = process.env.TEST_DATABASE_URL;
if (!testDatabaseUrl)
  throw new Error(
    "TEST_DATABASE_URL is required for PostgreSQL integration tests",
  );
const pool = testPool(testDatabaseUrl);

async function inTransaction(
  run: (client: PoolClient) => Promise<void>,
): Promise<void> {
  const client = await pool.connect();
  try {
    await client.query("BEGIN");
    await run(client);
  } finally {
    await client.query("ROLLBACK");
    client.release();
  }
}

async function courier(client: PoolClient): Promise<string> {
  const result = await client.query<{ id: string }>(
    "INSERT INTO users (full_name, phone, role) VALUES ('Nhân Viên Lịch', '0900000961', 'COURIER') RETURNING id",
  );
  return result.rows[0].id;
}

async function rejects(
  client: PoolClient,
  sql: string,
  params: unknown[],
): Promise<void> {
  await client.query("SAVEPOINT s");
  await expect(client.query(sql, params)).rejects.toThrow();
  await client.query("ROLLBACK TO SAVEPOINT s");
}

afterAll(async () => pool.end());

describe("Phase 8 schema", () => {
  it("has the new tables and notification kinds", async () => {
    const tables = await pool.query<{ table_name: string }>(
      `SELECT table_name FROM information_schema.tables WHERE table_schema = 'public'
       AND table_name IN ('work_weeks', 'work_days', 'work_day_changes', 'schedule_reminders') ORDER BY table_name`,
    );
    expect(tables.rows.map((row) => row.table_name)).toEqual([
      "schedule_reminders",
      "work_day_changes",
      "work_days",
      "work_weeks",
    ]);
    const kinds = await pool.query<{ kind: string }>(
      "SELECT unnest(enum_range(NULL::notification_kind))::text AS kind",
    );
    expect(kinds.rows.map((row) => row.kind)).toEqual(
      expect.arrayContaining(["SCHEDULE_REMINDER", "SCHEDULE_CHANGED"]),
    );
  });

  it("a week starts on Monday; a day note is at most 200 characters", async () => {
    await inTransaction(async (client) => {
      const id = await courier(client);
      await client.query(
        "INSERT INTO work_weeks (user_id, week_start, submitted_at) VALUES ($1, $2, now())",
        [id, "2026-11-16"],
      );
      await rejects(
        client,
        "INSERT INTO work_weeks (user_id, week_start, submitted_at) VALUES ($1, $2, now())",
        [id, "2026-11-17"],
      );
      await client.query(
        "INSERT INTO work_days (user_id, day, morning, note) VALUES ($1, '2026-11-16', true, $2)",
        [id, "x".repeat(200)],
      );
      await rejects(
        client,
        "INSERT INTO work_days (user_id, day, note) VALUES ($1, '2026-11-17', $2)",
        [id, "x".repeat(201)],
      );
      const day = await client.query(
        "SELECT morning, afternoon FROM work_days WHERE user_id = $1",
        [id],
      );
      expect(day.rows[0]).toEqual({ morning: true, afternoon: false });
    });
  });

  it("deleting a user deletes their schedule; a reminder week is recorded once", async () => {
    await inTransaction(async (client) => {
      const id = await courier(client);
      await client.query(
        "INSERT INTO work_weeks (user_id, week_start, submitted_at) VALUES ($1, $2, now())",
        [id, "2026-11-16"],
      );
      await client.query(
        "INSERT INTO work_days (user_id, day, afternoon) VALUES ($1, '2026-11-18', true)",
        [id],
      );
      await client.query(
        `INSERT INTO work_day_changes (user_id, day, actor_id, before, after) VALUES ($1, '2026-11-18', $1, NULL, $2)`,
        [id, JSON.stringify({ morning: false, afternoon: true, note: "" })],
      );
      await client.query("DELETE FROM users WHERE id = $1", [id]);
      for (const table of ["work_weeks", "work_days", "work_day_changes"]) {
        expect(
          (
            await client.query(`SELECT 1 FROM ${table} WHERE user_id = $1`, [
              id,
            ])
          ).rowCount,
        ).toBe(0);
      }
      await client.query(
        "INSERT INTO schedule_reminders (week_start) VALUES ('2026-11-16')",
      );
      await rejects(
        client,
        "INSERT INTO schedule_reminders (week_start) VALUES ('2026-11-16')",
        [],
      );
    });
  });
});
