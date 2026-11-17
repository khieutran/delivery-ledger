import { spawn, type ChildProcess } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { createServer } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

async function freePort(): Promise<number> {
  const server = createServer();
  await new Promise<void>((resolve) => server.listen(0, '127.0.0.1', resolve));
  const address = server.address();
  if (!address || typeof address === 'string') throw new Error('Could not allocate test port');
  await new Promise<void>((resolve) => server.close(() => resolve()));
  return address.port;
}

export async function startServer(
  extraEnv: Record<string, string> = {},
): Promise<{ url: string; uploadDir: string; stop: () => Promise<void> }> {
  const port = await freePort();
  // Mỗi server test có thư mục ảnh tạm riêng, xóa khi dừng.
  const uploadDir = extraEnv.UPLOAD_DIR ?? mkdtempSync(join(tmpdir(), 'sgh-uploads-'));
  const child: ChildProcess = spawn('node', [join(__dirname, '../dist/main.js')], {
    cwd: join(__dirname, '..'),
    env: {
      ...process.env,
      PORT: String(port),
      DATABASE_URL: process.env.TEST_DATABASE_URL,
      // Test không bao giờ gửi thông báo thật.
      PUSH_DRIVER: 'fake',
      // Nhắc lịch Chủ nhật (specs/014) chỉ bật trong test nhắc, để test khác không có thông báo lạ.
      SCHEDULE_REMINDERS: 'off',
      UPLOAD_DIR: uploadDir,
      ...extraEnv,
    },
    stdio: ['ignore', 'pipe', 'pipe'],
  });
  let output = '';
  child.stdout?.on('data', (chunk: Buffer) => { output += chunk.toString(); });
  child.stderr?.on('data', (chunk: Buffer) => { output += chunk.toString(); });
  const url = `http://127.0.0.1:${port}`;
  for (let attempt = 0; attempt < 50; attempt++) {
    if (child.exitCode !== null) throw new Error(`Backend exited: ${output}`);
    try {
      await fetch(url);
      return {
        url,
        uploadDir,
        stop: async () => {
          child.kill('SIGTERM');
          await new Promise<void>((resolve) => child.once('exit', () => resolve()));
          if (!extraEnv.UPLOAD_DIR) rmSync(uploadDir, { recursive: true, force: true });
        },
      };
    } catch {
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
  }
  child.kill('SIGTERM');
  throw new Error(`Backend did not start: ${output}`);
}
