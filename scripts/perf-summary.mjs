// In tóm tắt số đo vuốt từ build/integration_response_data.json của app nhân viên (specs/010-ui-polish R8).
// Dùng: node scripts/perf-summary.mjs apps/mobile/build/integration_response_data.json
import { readFileSync } from 'node:fs';

const file = process.argv[2];
if (!file) {
  console.error('Usage: node scripts/perf-summary.mjs <integration_response_data.json>');
  process.exit(1);
}
const data = JSON.parse(readFileSync(file, 'utf8'));
const ms = (values) => values.map((value) => value.toFixed(1)).join(' / ');

for (const [key, v] of Object.entries(data)) {
  console.log(`${key}: ${v.frame_count} khung`);
  console.log(`  khung trễ: dựng ${v.missed_frame_build_budget_count}, vẽ ${v.missed_frame_rasterizer_budget_count}`);
  console.log(
    `  dựng TB / 90% / 99% / tệ nhất: ${ms([
      v.average_frame_build_time_millis,
      v['90th_percentile_frame_build_time_millis'],
      v['99th_percentile_frame_build_time_millis'],
      v.worst_frame_build_time_millis,
    ])} ms`,
  );
  console.log(
    `  vẽ   TB / 90% / 99% / tệ nhất: ${ms([
      v.average_frame_rasterizer_time_millis,
      v['90th_percentile_frame_rasterizer_time_millis'],
      v['99th_percentile_frame_rasterizer_time_millis'],
      v.worst_frame_rasterizer_time_millis,
    ])} ms`,
  );
}
