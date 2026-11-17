import { testPool } from './db';

/**
 * Cho nhân viên test đủ hai ca mọi ngày trong khoảng và đánh dấu đã gửi lịch các tuần đó, để test chia đơn cũ không
 * vướng chặn theo lịch (specs/014 US3). Mặc định từ đầu 2026 (ngày cố định trong test) tới một năm sau hôm nay
 * (các test dùng ngày theo đồng hồ thật).
 */
const yearFromNow = () => new Date(Date.now() + 366 * 86_400_000).toISOString().slice(0, 10);

export async function giveFullSchedule(userId: string, from = '2026-01-01', to = yearFromNow()): Promise<void> {
  const pool = testPool();
  try {
    await pool.query(
      `INSERT INTO work_weeks (user_id, week_start, submitted_at)
       SELECT $1, d::date, now() FROM generate_series(date_trunc('week', $2::date), $3::date, interval '7 days') AS d
       ON CONFLICT DO NOTHING`,
      [userId, from, to],
    );
    await pool.query(
      `INSERT INTO work_days (user_id, day, morning, afternoon, updated_at)
       SELECT $1, d::date, true, true, now() FROM generate_series($2::date, $3::date, interval '1 day') AS d
       ON CONFLICT (user_id, day) DO UPDATE SET morning = true, afternoon = true`,
      [userId, from, to],
    );
  } finally {
    await pool.end();
  }
}

/** Ghi lịch một ngày (và đánh dấu đã gửi tuần chứa ngày đó) cho nhân viên test. */
export async function setDay(userId: string, day: string, morning: boolean, afternoon: boolean): Promise<void> {
  const pool = testPool();
  try {
    await pool.query(
      `INSERT INTO work_weeks (user_id, week_start, submitted_at) VALUES ($1, date_trunc('week', $2::date)::date, now())
       ON CONFLICT DO NOTHING`,
      [userId, day],
    );
    await pool.query(
      `INSERT INTO work_days (user_id, day, morning, afternoon, updated_at) VALUES ($1, $2::date, $3, $4, now())
       ON CONFLICT (user_id, day) DO UPDATE SET morning = $3, afternoon = $4`,
      [userId, day, morning, afternoon],
    );
  } finally {
    await pool.end();
  }
}
